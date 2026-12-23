"""录影共用的部分（shots.py / big.py / publish.py 都用这里），Windows 和 Linux 通用。
   Godot 在哪里：先看环境变量 GODOT，再找 PATH 里的 godot4 / godot，Windows 再找 Steam 的安装位置。
   Linux 用虚拟屏幕（xvfb-run）；Windows 直接开窗口录，录的时候不要把窗口最小化。"""
import glob, os, shutil, signal, struct, subprocess, sys
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
WIN = os.name == 'nt'; FPS = 30
STEAM = [r'E:\SteamLibrary\steamapps\common\Godot Engine\godot.windows.opt.tools.64.exe',
         r'C:\Program Files (x86)\Steam\steamapps\common\Godot Engine\godot.windows.opt.tools.64.exe']

def utf8():                                     # Windows 把输出存成文件时默认不是 UTF-8，中文会出错
    for s in (sys.stdout, sys.stderr): s.reconfigure(encoding='utf-8', errors='replace')

def godot():
    g = os.environ.get('GODOT')
    if g:
        if not (os.path.isfile(g) or shutil.which(g)): sys.exit(f'环境变量 GODOT 指的文件不存在：{g}')
        return g
    g = shutil.which('godot4') or shutil.which('godot') or next((p for p in STEAM if WIN and os.path.isfile(p)), None)
    return g or sys.exit('找不到 Godot。把环境变量 GODOT 设成 Godot 4.7.2 执行档的完整路径。')

def _kill(p):                                   # 连同它开的程序一起关（xvfb-run 里面还有 Godot）
    if WIN: subprocess.run(['taskkill', '/T', '/F', '/PID', str(p.pid)], capture_output=True)
    else: os.killpg(p.pid, signal.SIGTERM)

def record(out, frames, size, action='all', stop='', project=None, args=(), check=False, limit=100, screen='1600x1800x24'):
    """录 frames 帧到 out/f*.png，画面数据和引擎信息在 out/log.txt。录不完整就 return 问题说明，正常 return ''。"""
    out = os.path.abspath(out); os.makedirs(out, exist_ok=True)
    for f in glob.glob(glob.escape(out) + '/f*.png'): os.remove(f)
    env = dict(os.environ, CAT_LOCK='1', CAT_PLAY=action, CAT_STOP=stop)
    if check: env['CAT_CHECK'] = '1'
    cmd = [godot(), '--path', project or os.path.join(ROOT, 'godot'), *args, '--fixed-fps', str(FPS), '--write-movie', os.path.join(out, 'f.png'),
           '--quit-after', str(frames), 'res://curve_test.tscn']
    if sys.platform.startswith('linux'):
        if not shutil.which('xvfb-run'): sys.exit('缺 xvfb-run（虚拟屏幕）')
        cmd = ['xvfb-run', '-a', '-s', f'-screen 0 {screen}'] + cmd
    with open(os.path.join(out, 'log.txt'), 'wb') as log:
        p = subprocess.Popen(cmd, env=env, stdin=subprocess.DEVNULL, stdout=log, stderr=subprocess.STDOUT, start_new_session=not WIN)
        try: p.wait(limit)
        except subprocess.TimeoutExpired: _kill(p); p.wait()
    log = open(os.path.join(out, 'log.txt'), encoding='utf-8', errors='replace').read().splitlines()
    for l in [l for l in log if 'ERROR' in l or 'SCRIPT' in l][:5]: print(l)
    return problem(out, frames, size)

def problem(out, frames, size):
    """录影本身可不可信：帧数够、尺寸对、没有卡住（Windows 窗口被最小化或被屏幕挤小时会这样）。"""
    fs = sorted(glob.glob(glob.escape(out) + '/f*.png'))
    if len(fs) != frames: return f'录影不完整：要 {frames} 帧，只有 {len(fs)} 帧（看 {os.path.join(out, "log.txt")}）'
    prev, run = None, 0
    for f in fs:
        d = open(f, 'rb').read(); wh = struct.unpack('>II', d[16:24])
        if wh != tuple(size): return f'画面尺寸不对：要 {size[0]}x{size[1]}，录到 {wh[0]}x{wh[1]}（窗口可能被屏幕挤小）'
        run = run + 1 if d == prev else 0; prev = d
        if run >= 15: return f'录影卡住：{os.path.basename(f)} 之前连续 {run + 1} 帧一模一样（窗口可能被最小化），重录'
    return ''

def finish(out, bad):                           # shots.py / big.py 的结尾：印帧数，录坏了退出 1
    print(len(glob.glob(glob.escape(os.path.abspath(out)) + '/f*.png')))
    if bad: sys.exit(bad)
