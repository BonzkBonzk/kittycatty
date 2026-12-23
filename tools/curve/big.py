"""高清录影（手机真实清晰度 1170x2532；shots.py 只有 390 宽，看不到线条细节）：python3 tools/curve/big.py <输出文件夹> <整数秒> <动作>
   在临时副本里改尺寸，不动工程。画面固定用 1170x2532 画，窗口只开 390x844，所以屏幕比 2532 矮也录得到。"""
import sys, rec

def big(out, secs, action):
    p = rec.copy_project({'window/size/viewport_width': 1170, 'window/size/viewport_height': 2532, 'window/size/window_width_override': 390,
        'window/size/window_height_override': 844, 'window/stretch/mode': '"viewport"', **(rec.QUIET if rec.WIN else {})})
    return rec.record(out, int(secs) * rec.FPS, (1170, 2532), action, project=p, limit=110)

if __name__ == '__main__':
    rec.utf8()
    if len(sys.argv) < 4: sys.exit(__doc__)
    rec.finish(sys.argv[1], big(*sys.argv[1:4]))
