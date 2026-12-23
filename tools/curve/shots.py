"""录曲线猫（真游戏画面，逐帧 PNG）：python3 tools/curve/shots.py <输出文件夹> <秒数> <宽x高> [动作名，默认 all] [几秒后叫停]
   Windows 上 python3 换成 python。Godot 路径怎么设定看 rec.py。"""
import sys, rec

def shots(out, secs, size, action='all', stop=''):
    return rec.record(out, int(secs) * rec.FPS, tuple(map(int, size.split('x'))), action, stop, args=('--resolution', size), check=True)

if __name__ == '__main__':
    rec.utf8()
    if not 4 <= len(sys.argv) <= 6: sys.exit(__doc__)
    rec.finish(sys.argv[1], shots(*sys.argv[1:]))
