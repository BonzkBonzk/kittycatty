"""从 Canva 重画的坐姿（没有脸，导出宽 3200）只取要换的部分，毛色、线色对到曲线猫；身体照旧由曲线画。
python3 -I tools/curve/prep_react.py paw  <Canva 图.png> <平常坐姿.png>   → godot/art/curve/paw_up.png（举起的前脚）、paw_lift.png（没有肉垫，抬起来的路上用）
python3 -I tools/curve/prep_react.py ears <Canva 图.png> <平常坐姿.png> c_head_ears.png 14 26   → godot/art/curve/c_head_ears.png（耳朵往外张的头；14 26 = 耳根、耳尖各往中间挪几格）
同一行换成 c_head_ears_mid.png 14 44 24 = 直立和张开中间的那一格（24 = 耳尖高几格）
平常坐姿 = 给 Canva 的参考图：1600 x 1200，猫的原点在 (560, 200)，没有脸。之后 Godot 要 --import。
"""
import sys, cv2, numpy as np
what, im, ref = sys.argv[1], cv2.imread(sys.argv[2]).astype(np.float32), cv2.imread(sys.argv[3]).astype(np.float32)
ART = "godot/art/curve/"
h, w = im.shape[:2]
brown = lambda x: x[..., 2] - x[..., 0]
big = cv2.resize(ref, (w, h), interpolation=cv2.INTER_CUBIC)

# 颜色：两张图身体上的毛、描边，中位数对中位数
low = np.zeros((h, w), bool); low[900:, :1900] = True
bg = np.median(im[:60].reshape(-1, 3), axis=0)
fur, FUR = (np.median(x[1150:1500, 1250:1700].reshape(-1, 3), axis=0) for x in (im, big))
ink, INK = (np.median(x[low & (brown(x) > 70)], axis=0) for x in (im, big))
print("毛", fur, "->", FUR, " 线", ink, "->", INK)

# 外形：从外面淹过来，剩下的就是猫
line = brown(cv2.GaussianBlur(im, (0, 0), 2)) > 45
shut = cv2.morphologyEx(line.astype(np.uint8), cv2.MORPH_CLOSE, np.ones((9, 9), np.uint8))
out = np.zeros((h, w), np.uint8); cv2.floodFill(out, np.pad(shut, 1), (5, 5), 1)
near = cv2.dilate(out, np.ones((13, 13), np.uint8)) > 0
a = np.clip((np.abs(im - bg).sum(2) - 10) / (np.abs(ink - bg).sum() * 0.75), 0, 1)
a[~near] = 1; a[cv2.erode(out, np.ones((9, 9), np.uint8)) > 0] = 0
col = np.where(a[..., None] > 0.05, (im - (1 - a[..., None]) * bg) / np.maximum(a[..., None], 0.05), ink)
pink = (np.clip((col[..., 2] - 225) / 15, 0, 1) * np.clip((brown(col) - 45) / 25, 0, 1))[..., None]      # 肉垫、耳朵里面保留自己的颜色
dark = np.clip((fur - col) / (fur - ink), 0, 1.4)
col = np.clip((FUR - dark * (FUR - INK)) * (1 - pink) + col * pink, 0, 255)

def poly(pts, soft, less=None):
    m = np.zeros((h, w), np.uint8); cv2.fillPoly(m, [np.array(pts)], 255)
    if less: cv2.fillPoly(m, [np.array(less)], 0)
    return cv2.GaussianBlur(m, (0, 0), soft).astype(np.float32) / 255
def save(name, pre):                           # pre = 颜色已经乘过透明度
    al = np.maximum(pre[..., 3:] / 255, 1e-3)
    cv2.imwrite(ART + name, np.dstack([np.where(pre[..., 3:] > 0, np.clip(pre[..., :3] / al, 0, 255), FUR), pre[..., 3]]).round().astype(np.uint8))

if what == "paw":
    X, Y, W, H = 1960, 1160, 620, 580
    # 左边接身体：在胸口线里面淡掉，两边都是毛色；第二块 = 下巴的线，不要
    a = a * poly([[2178, 1354], [2130, 1385], [2085, 1440], [2045, 1520], [2005, 1640], [2030, 1700], [2100, 1760], [2620, 1760], [2620, 1190], [2380, 1190], [2220, 1290]], 7,
        [[2215, 1270], [2215, 1325], [2300, 1270], [2350, 1235], [2350, 1160], [2215, 1160]])
    # 肩膀：手臂上缘伸进身体里的那一截线拿掉，手臂的毛直接接到胸口，不会像一颗椭圆贴上去；腋下只留一点点
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32); xx -= X; yy -= Y
    up = np.clip((250 - xx) / 50, 0, 1) * np.clip((400 - yy) / 40, 0, 1)
    pit = 0.6 * np.clip((100 - xx) / 20, 0, 1) * np.clip((500 - yy) / 25, 0, 1)
    k = np.maximum(up, pit)[..., None]
    col = col * (1 - k) + FUR * k
    a = a * (1 - up * np.clip((300 - (xx * 0.62 + yy)) / 60 + 0.9, 0, 1))
    save("paw_up.png", np.dstack([col * a[..., None], a * 255])[Y:Y + H, X:X + W])
    # 刚抬起来时看不到肉垫：同一张图，肉垫换成毛
    pad = cv2.dilate(((col[..., 2] - col[..., 0] > 48) & (col[..., 1] < 205) & (col[..., 2] > 235)).astype(np.uint8), np.ones((15, 15), np.uint8)).astype(np.float32)
    pad *= (xx > 340) & (xx < 530) & (yy > 125) & (yy < 325)
    pad = cv2.GaussianBlur(pad, (0, 0), 4)[..., None]
    save("paw_lift.png", np.dstack([(col * (1 - pad) + FUR * pad) * a[..., None], a * 255])[Y:Y + H, X:X + W])
    print("curve_cat.gd 的 PAW_UP_AT =", (X / 2 - 560, Y / 2 - 200, W / 2, H / 2))
else:
    # Canva 画的头稍微移了位：用脸颊和下巴的线对回平常的头
    L = lambda x: cv2.GaussianBlur(np.clip(brown(x) - 35, 0, 60), (0, 0), 4) / 60
    A, R = L(cv2.resize(im, (1600, 1200), interpolation=cv2.INTER_AREA)), L(ref)
    m = np.zeros(R.shape, np.uint8); m[430:690, 540:1230] = 1
    M = np.float32([[1, 0, -20], [0, 1, 0]])
    for s in (9, 3, 1):
        fit, M = cv2.findTransformECC(cv2.GaussianBlur(R, (0, 0), s), cv2.GaussianBlur(A, (0, 0), s), M, cv2.MOTION_AFFINE, (3, 300, 1e-7), m, 5)
    print("对位", round(fit, 3), M.round(3).tolist())
    # 头图的一格 → 猫的坐标（CurveArt.HEAD_RECT、HEAD_SIT_AT、HEAD_SIT_ROT、curve_cat.gd 的 NECK）→ 参考图 → Canva 图
    old = cv2.imread(ART + "c_head_sit_blank.png", -1).astype(np.float32)
    full = lambda m: np.vstack([m, [0, 0, 1]]).astype(float)
    c, s = np.cos(0.140), np.sin(0.140); nx, ny = 690, 480
    side = 105                                  # 往两边的耳朵比平常的头宽，左边多留 105 格（= 70），右边 75 格（= 50）
    old = cv2.copyMakeBorder(old, 0, 0, side, 75, cv2.BORDER_CONSTANT)
    tex = full([[1 / 1.5, 0, 395 - side / 1.5], [0, 1 / 1.5, -40]])
    head = full([[c, -s, nx - 390.5 - c * nx + s * ny], [s, c, ny - 49.6 - s * nx - c * ny]])
    go = full([[1, 0, 560], [0, 1, 200]]) @ head @ tex
    T = np.diag([2, 2, 1.0]) @ full(M) @ go
    size = (old.shape[1], old.shape[0])
    new = cv2.warpAffine(np.dstack([col * a[..., None], a * 255]).astype(np.float32), T[:2], size, flags=cv2.INTER_AREA | cv2.WARP_INVERSE_MAP)
    yy, xx = np.mgrid[0:size[1], 0:size[0]].astype(np.float32)
    if len(sys.argv) > 5:                       # Canva 把两只耳朵画开了一点：整块往中间挪回平常的距离，头顶的毛收窄，脸颊不动
        X, Y = (go[i, 0] * xx + go[i, 1] * yy + go[i, 2] for i in (0, 1))
        ease = lambda t: np.clip(t, 0, 1) ** 2 * (3 - 2 * np.clip(t, 0, 1))
        mid = 1 - 2 * ease((X - 880) / 150)
        near = float(sys.argv[5]) * mid * ease((400 - Y) / 110)
        near += float(sys.argv[6]) * mid * np.clip((350 - Y) / 130, 0, 1.2) if len(sys.argv) > 6 else 0      # 越高挪越多：外侧那条边往里斜，不会直直接到脸颊
        lift = float(sys.argv[7]) * np.clip((330 - Y) / 110, 0, 1.2) * np.abs(mid) if len(sys.argv) > 7 else 0      # 拉高一点 = 耳朵还没压下来的中间那格
        new = cv2.remap(new, (xx - near * 1.5).astype(np.float32), (yy + lift * 1.5).astype(np.float32), cv2.INTER_LINEAR)
    y = go[1, 0] * xx + go[1, 1] * yy + go[1, 2]          # 在参考图上的高度：耳朵下面、脸颊的线重叠的地方换回旧图
    k = np.clip((470 - y) / 14 + 0.5, 0, 1)[..., None]
    was = np.dstack([old[..., :3] * old[..., 3:] / 255, old[..., 3]])
    save(sys.argv[4], new * k + was * (1 - k))
    print("curve_cat.gd 的 EARS_AT =", (395 - side / 1.5, -40, size[0] / 1.5, size[1] / 1.5))
