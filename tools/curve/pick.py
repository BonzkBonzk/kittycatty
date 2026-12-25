"""挑出睡稳的那几格给 shape.py 量。三种睡姿在游戏里左右翻过来用（猫才会一直朝同一边），定版是原本那边，所以先翻回去。
   python3 tools/curve/pick.py <录影文件夹> <第几格> <到第几格> <放哪里> <动作名>"""
import sys, glob, cv2
D, a, b, out, name = sys.argv[1:]
for p in sorted(glob.glob(D + '/f*.png'))[int(a):int(b)]:
    im = cv2.imread(p)
    cv2.imwrite(out + '/' + p.split('/')[-1], im[:, ::-1] if name in ('sleep_flat', 'sleep_side', 'sleep_belly') else im)
