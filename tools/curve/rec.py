"""录影共用的部分（shots.py / big.py / publish.py 都用这里），Windows 和 Linux 通用。
   Godot 在哪里：先看环境变量 GODOT，再找 PATH 里的 godot4 / godot，Windows 再找 Steam 的安装位置。
   Linux 用虚拟屏幕（xvfb-run）；Windows 直接开窗口录：不抢键盘，只开在你没在用的屏幕
   （最前面的窗口和鼠标都不在那里）；没有空着的屏幕就不录，录到一半你换过去也会停。真的要录就设 CAT_ANY_SCREEN=1。"""
import atexit, glob, os, re, shutil, signal, struct, subprocess, sys, tempfile, threading, time
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
WIN = os.name == 'nt'; FPS = 30
STEAM = [r'C:\Program Files (x86)\Steam\steamapps\common\Godot Engine\godot.windows.opt.tools.64.exe']

def utf8():                                     # Windows 把输出存成文件时默认不是 UTF-8，中文会出错
    for s in (sys.stdout, sys.stderr): s.reconfigure(encoding='utf-8', errors='replace')

def godot():
    g = os.environ.get('GODOT')
    if g:
        if not (os.path.isfile(g) or shutil.which(g)): sys.exit(f'环境变量 GODOT 指的文件不存在：{g}')
        return g
    g = shutil.which('godot4') or shutil.which('godot') or next((p for p in STEAM if WIN and os.path.isfile(p)), None)
    return g or sys.exit('找不到 Godot。把环境变量 GODOT 设成 Godot 4.7.2 执行档的完整路径。')

def copy_project(display):                      # 复制一份工程，只改 project.godot 的 [display] 设定；原本的工程不动
    t = tempfile.mkdtemp(); atexit.register(shutil.rmtree, t, ignore_errors=True)
    p = os.path.join(t, 'godot'); shutil.copytree(os.path.join(ROOT, 'godot'), p); f = os.path.join(p, 'project.godot')
    s = open(f, encoding='utf-8').read()
    for k in display: s = re.sub(rf'(?m)^{re.escape(k)}=.*\n', '', s)
    s, n = re.subn(r'(?m)^\[display\]\n', lambda m: m[0] + ''.join(f'{k}={v}\n' for k, v in display.items()), s)
    if n != 1: sys.exit('project.godot 找不到 [display]')
    open(f, 'w', encoding='utf-8', newline='\n').write(s); return p

QUIET = {'window/size/no_focus': 'true'}        # 窗口出现时不抢键盘
_lock = threading.Lock(); _quiet = None
def quiet_project():
    global _quiet
    with _lock: _quiet = _quiet or copy_project(QUIET)
    return _quiet

def free_screen(mons, used):
    """mons = {屏幕编号: (左, 上)}，used = 正在用的屏幕编号。return (编号, Godot 的坐标)；Godot 的坐标从所有屏幕的最左上角算起。"""
    free = [h for h in mons if h not in used] or (list(mons) if os.environ.get('CAT_ANY_SCREEN') == '1' else [])
    if not free: return None, ''
    ox, oy = min(m[0] for m in mons.values()), min(m[1] for m in mons.values()); x, y = mons[free[0]]
    return free[0], f'{x + 40 - ox},{y + 40 - oy}'

def screens():                                  # 只在 Windows 用。return (全部屏幕, 正在用的屏幕：最前面的窗口和鼠标所在)
    import ctypes; from ctypes import wintypes as w
    u = ctypes.WinDLL('user32'); mons = {}
    try: ctypes.WinDLL('shcore').SetProcessDpiAwareness(2)      # 屏幕有放大比例时，也拿真实像素
    except (OSError, AttributeError): pass
    CB = ctypes.WINFUNCTYPE(w.BOOL, w.HMONITOR, w.HDC, ctypes.POINTER(w.RECT), w.LPARAM)
    u.EnumDisplayMonitors.argtypes = [w.HDC, ctypes.c_void_p, CB, w.LPARAM]
    u.GetForegroundWindow.restype = w.HWND; u.GetCursorPos.argtypes = [ctypes.POINTER(w.POINT)]
    u.MonitorFromWindow.argtypes = [w.HWND, w.DWORD]; u.MonitorFromPoint.argtypes = [w.POINT, w.DWORD]
    u.MonitorFromWindow.restype = u.MonitorFromPoint.restype = w.HMONITOR
    def add(h, _dc, rc, _): mons[h] = (rc.contents.left, rc.contents.top); return True
    u.EnumDisplayMonitors(None, None, CB(add), 0)
    used = set(); f = u.GetForegroundWindow(); c = w.POINT()
    if f: used.add(u.MonitorFromWindow(f, 2))
    if u.GetCursorPos(ctypes.byref(c)): used.add(u.MonitorFromPoint(c, 2))
    return mons, used if used else set(mons)     # 看不出在用哪个，就当全部都在用

def _wait(p, limit, screen):                    # 等录完；你换到录影那个屏幕（连续约 1 秒）就停
    end = time.monotonic() + limit; near = 0
    while p.poll() is None:
        if time.monotonic() > end: _kill(p); p.wait(); return ''
        if screen is not None and os.environ.get('CAT_ANY_SCREEN') != '1':
            near = near + 1 if screen in screens()[1] else 0
            if near >= 4: _kill(p); p.wait(); return '你换到录影用的屏幕了，先停下，重跑一次就好'
        time.sleep(.25)
    return ''

def _kill(p):                                   # 连同它开的程序一起关（xvfb-run 里面还有 Godot）
    if WIN: subprocess.run(['taskkill', '/T', '/F', '/PID', str(p.pid)], capture_output=True)
    else: os.killpg(p.pid, signal.SIGTERM)

def record(out, frames, size, action='all', stop='', project=None, args=(), check=False, limit=100, screen='1600x1800x24'):
    """录 frames 帧到 out/f*.png，画面数据和引擎信息在 out/log.txt。录不完整就 return 问题说明，正常 return ''。"""
    out = os.path.abspath(out); os.makedirs(out, exist_ok=True)
    for f in glob.glob(glob.escape(out) + '/f*.png'): os.remove(f)
    env = dict(os.environ, CAT_LOCK='1', CAT_PLAY=action, CAT_STOP=stop)
    if check: env['CAT_CHECK'] = '1'
    scr = None
    if WIN:
        project = project or quiet_project(); scr, pos = free_screen(*screens())
        if scr is None: return '没有空着的屏幕（你的窗口或鼠标在每个屏幕上），没有录'
        args = (*args, '--position', pos)
    cmd = [godot(), '--path', project or os.path.join(ROOT, 'godot'), *args, '--fixed-fps', str(FPS), '--write-movie', os.path.join(out, 'f.png'),
           '--quit-after', str(frames), 'res://curve_test.tscn']
    if sys.platform.startswith('linux'):
        if not shutil.which('xvfb-run'): sys.exit('缺 xvfb-run（虚拟屏幕）')
        cmd = ['xvfb-run', '-a', '-s', f'-screen 0 {screen}'] + cmd
    with open(os.path.join(out, 'log.txt'), 'wb') as log:
        p = subprocess.Popen(cmd, env=env, stdin=subprocess.DEVNULL, stdout=log, stderr=subprocess.STDOUT, start_new_session=not WIN)
        moved = _wait(p, limit, scr)
    if moved: return moved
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
