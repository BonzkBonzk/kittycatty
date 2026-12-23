"""高清录影（手机真实清晰度 1170x2532；shots.py 只有 390 宽，看不到线条细节）：python3 tools/curve/big.py <输出文件夹> <整数秒> <动作>
   在临时副本里改尺寸，不动工程。画面固定用 1170x2532 画，窗口只开 390x844，所以屏幕比 2532 矮也录得到。"""
import os, re, shutil, sys, tempfile, rec

def big(out, secs, action):
    t = tempfile.mkdtemp()
    try:
        p = os.path.join(t, 'godot'); shutil.copytree(os.path.join(rec.ROOT, 'godot'), p); f = os.path.join(p, 'project.godot')
        s = open(f, encoding='utf-8').read()
        s, n = re.subn(r'window/size/viewport_width=390\nwindow/size/viewport_height=844\n', 'window/size/viewport_width=1170\nwindow/size/viewport_height=2532\n'
            'window/size/window_width_override=390\nwindow/size/window_height_override=844\nwindow/stretch/mode="viewport"\n', s)
        if n != 1: sys.exit('project.godot 的窗口尺寸不是 390x844，big.py 要跟着改')
        open(f, 'w', encoding='utf-8', newline='\n').write(s)
        return rec.record(out, int(secs) * rec.FPS, (1170, 2532), action, project=p, limit=110)
    finally: shutil.rmtree(t, ignore_errors=True)

if __name__ == '__main__':
    rec.utf8()
    if len(sys.argv) < 4: sys.exit(__doc__)
    rec.finish(sys.argv[1], big(*sys.argv[1:4]))
