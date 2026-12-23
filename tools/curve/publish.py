"""曲线猫导出到 play/curve/：先录真游戏、自动检查，全部合格才导出。不合格就停，不能跳过。
   用法：python3 tools/curve/publish.py（Windows 上 python3 换成 py）。Godot 路径怎么设定看 rec.py。"""
import filecmp, os, re, shutil, subprocess, sys, tempfile
from concurrent.futures import ThreadPoolExecutor
import rec
from shots import shots
# 每个动作单独录、单独检查，最后才是连起来的整段（动作 秒数 几秒后叫停）
VERSION = '4.7.2'                               # 跟 play/ 的引擎一样；最后还会比对 index.wasm
LIST = '''
sit 4
doze 6
stand_up 4
idle 4
stretch 7
walk 6 3
all 17
'''

def stop(why=''): sys.exit((why + '\n' if why else '') + '没有导出。先修好再来。')

text = lambda b: b.decode('utf-8', 'replace').replace('\r\n', '\n')      # Windows 的换行

def godot(*a):                                  # 不开窗口跑 Godot，return (退出码, 输出)
    r = subprocess.run([rec.godot(), '--headless', '--path', os.path.join(rec.ROOT, 'godot'), *a], stdin=subprocess.DEVNULL, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
    return r.returncode, text(r.stdout)

def one(T, a, s, x=''):                         # 录一个动作再检查，return (合格吗, 检查结果)
    d = os.path.join(T, a); bad = shots(d, s, '390x844', a, x)
    r = subprocess.run([sys.executable, os.path.join(rec.ROOT, 'tools', 'curve', 'check.py'), d], stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
    txt = text(r.stdout) + (f'不合格  录影：{bad}\n' if bad else '')
    open(os.path.join(T, a + '.txt'), 'w', encoding='utf-8').write(txt)
    return r.returncode == 0 and not bad, txt

def main():
    T = tempfile.mkdtemp(); open(os.path.join(tempfile.gettempdir(), 'curve_shots_dir'), 'w', encoding='utf-8').write(T + '\n')
    v = godot('--version')[1].strip().split('\n')[-1]      # 先查，免得白录一轮；新版 Godot 一打开还会改掉工程里的 .import
    if not v.startswith(VERSION + '.'): stop(f'要用 Godot {VERSION}，现在这个是 {v}（{rec.godot()}）')
    godot('--import')
    log = godot('--script', 'res://tools/check_actions.gd')[1]
    open(os.path.join(T, 'act.log'), 'w', encoding='utf-8').write(log); print('\n'.join(l for l in log.splitlines() if '合格' in l), flush=True)
    if '不合格' in log or 'ERROR' in log or '合格' not in log: stop()
    # 先单独开一次：新电脑第一次录时，几个 Godot 同时建着色器缓存文件夹会互相撞，报引擎错误
    rec.record(os.path.join(T, '_first'), 2, (390, 844), args=('--resolution', '390x844'))
    jobs = [l.split() for l in LIST.split('\n') if l.strip()]
    with ThreadPoolExecutor(1 if rec.WIN else len(jobs)) as ex:      # Windows 一次只开一个窗口
        res = list(ex.map(lambda j: one(T, *j), jobs))
    for (a, *_), (_, txt) in zip(jobs, res): print('== ' + a + '\n' + '\n'.join(l for l in txt.splitlines() if not l.startswith('合格')))
    if not all(ok for ok, _ in res): stop(f'（录影和检查结果在 {T}）')
    web = os.path.join(T, 'web'); play = os.path.join(rec.ROOT, 'play'); os.makedirs(web)
    code, log = godot('--export-release', 'Curve', os.path.join(web, 'index.html'))
    open(os.path.join(T, 'export.log'), 'w', encoding='utf-8').write(log)
    if code or not all(os.path.isfile(os.path.join(web, f)) for f in ('index.wasm', 'index.pck')): stop('Godot 导出失败（网页导出模板装了吗？）：\n' + log[-1500:])
    if not filecmp.cmp(os.path.join(web, 'index.wasm'), os.path.join(play, 'index.wasm'), shallow=False): sys.exit('Godot 版本跟 play/ 的引擎不一样，不能共用')
    pck = os.path.join(play, 'curve', 'index.pck'); html = os.path.join(play, 'curve', 'index.html'); shutil.copyfile(os.path.join(web, 'index.pck'), pck)
    s = open(html, 'rb').read(); s = re.sub(rb'"index.pck":[0-9]+', b'"index.pck":%d' % os.path.getsize(pck), s); open(html, 'wb').write(s)
    print(f'已导出 play/curve/（录影在 {os.path.join(T, "<动作>")}，要自己从头看一遍才给用户看）')

if __name__ == '__main__': rec.utf8(); main()
