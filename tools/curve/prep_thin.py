"""瘦猫走路用的图：把定案的瘦猫（godot/art/curve/src/soft_thin_walk.png）拆成尾巴 / 远侧两腿 / 身体＋近侧腿＋头 → godot/art/soft_thin/*.png
   四只脚原画都看得见；远侧两腿往上接长，藏在肚子和近侧腿后面，摆动时不露洞；脸擦掉，由 soft_face.gd 画。
   用法：python3 tools/curve/prep_thin.py ，再 --import，再 build_cat_thin.gd"""
import cv2, numpy as np, os
A = os.path.dirname(os.path.abspath(__file__)) + '/../../godot/art/'
im = cv2.imread(A + 'curve/src/soft_thin_walk.png').astype(np.float32); H, W = im.shape[:2]
yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
def poly(*q, soft=0.8):
    m = np.zeros((H, W), np.uint8); cv2.fillPoly(m, [np.array(q, np.int32)], 255, cv2.LINE_AA); return cv2.GaussianBlur(m, (0, 0), soft).astype(np.float32) / 255
def curve(pts, step=1.0):                                   # 平滑曲线（Catmull-Rom）
    p = np.array(pts, float); p = np.vstack([2*p[0] - p[1], p, 2*p[-1] - p[-2]]); o = []
    for a, b, c, d in zip(p, p[1:], p[2:], p[3:]):
        w = np.linspace(0, 1, max(2, int(np.hypot(*(c - b)) / step)), endpoint=False)[:, None]
        o.append(.5 * (2*b + (c - a)*w + (2*a - 5*b + 4*c - d)*w**2 + (3*b - a - 3*c + d)*w**3))
    return np.vstack(o + [p[-2:-1]])
def bleed(a, core, k=9):                                    # 里面的颜色往外推几个像素
    a = a.copy(); c = core.astype(np.float32)
    for _ in range(k):
        d = cv2.blur(c, (3, 3)); e = cv2.blur(a * c[..., None], (3, 3)) / (d[..., None] + 1e-6); new = (c == 0) & (d > 0); a[new] = e[new]; c[new] = 1
    return a

# --- 去背景：从角落灌进去，碰到描边停；毛色跟中等猫一样
g = cv2.GaussianBlur(im, (0, 0), 1.2); line = ((g[..., 2] - g[..., 0]) > 42).astype(np.uint8)
line = cv2.morphologyEx(line, cv2.MORPH_CLOSE, np.ones((7, 7), np.uint8))
w = np.zeros((H + 2, W + 2), np.uint8); w[1:-1, 1:-1] = line; m = np.zeros((H, W), np.uint8)
for s in ((3, 3), (597, 1420), (1235, 1330)): cv2.floodFill(m, w, s, 255)      # 脚和脚中间的空隙也是背景
n, l, st, _ = cv2.connectedComponentsWithStats((m == 0).astype(np.uint8)); cat = (l == 1 + st[1:, 4].argmax()).astype(np.uint8)
alpha = cv2.GaussianBlur(cat.astype(np.float32), (0, 0), 1.0)
im = im * (np.array([224, 239, 253], np.float32) / np.median(im[900:1100, 700:1000].reshape(-1, 3), 0))
core = cv2.erode(cat, np.ones((5, 5), np.uint8)); im = bleed(im, core)

# --- 一段干净的描边（前面远侧脚右边那条）拉直，拿来接长别的线
Y = np.arange(1195, 1330); red = (im[..., 2] - im[..., 0]) * (alpha > .5); cc = []
for y in Y: r = np.clip(red[y, 1395:1440] - 60, 0, None); cc.append(1395 + (r * np.arange(45)).sum() / r.sum())
cc = cv2.GaussianBlur(np.float32(cc)[:, None], (1, 21), 0)[:, 0]
rope = cv2.remap(im, (cc[:, None] + np.arange(-14, 15)[None]).astype(np.float32), np.repeat(Y[:, None], 29, 1).astype(np.float32), cv2.INTER_CUBIC)
rope_a = cv2.remap(alpha, (cc[:, None] + np.arange(-14, 15)[None]).astype(np.float32), np.repeat(Y[:, None], 29, 1).astype(np.float32), cv2.INTER_LINEAR)
def stroke(img, al, pts, fade=(0, 0)):                      # 沿着 pts 画同样的描边；fade = 头尾淡入淡出多长
    C = curve(pts); d2 = np.full((H, W), 1e9, np.float32); x0, y0 = (C.min(0) - 20).astype(int); x1, y1 = (C.max(0) + 20).astype(int); R = (slice(y0, y1), slice(x0, x1))
    D = (xx[R][..., None] - C[:, 0])**2 + (yy[R][..., None] - C[:, 1])**2; i = D.argmin(2); T = np.gradient(C, axis=0); T /= np.hypot(*T.T)[:, None]
    ox, oy = xx[R] - C[i, 0], yy[R] - C[i, 1]; off = -ox * T[i, 1] + oy * T[i, 0]; along = np.abs(ox * T[i, 0] + oy * T[i, 1])
    k = i % (2 * len(rope) - 2); k = np.minimum(k, 2 * len(rope) - 2 - k)
    px = cv2.remap(rope, np.clip(off + 14, 0, 28).astype(np.float32), k.astype(np.float32), cv2.INTER_LINEAR)
    a = np.clip((px[..., 2] - px[..., 0] - 50) / 22, 0, 1) * cv2.remap(rope_a, np.clip(off + 14, 0, 28).astype(np.float32), k.astype(np.float32), cv2.INTER_LINEAR) * (np.abs(off) < 13) * (along < 2)
    if fade[0]: a = a * np.clip(i / fade[0], 0, 1)
    if fade[1]: a = a * np.clip((len(C) - 1 - i) / fade[1], 0, 1)
    img[R] = img[R] * (1 - a[..., None]) + px * a[..., None]; al[R] = np.maximum(al[R], a)

# --- 尾巴：身体背线外面的部分；根部往身体里多画一截。原画背线在尾巴根断了一小段，用同样的描边接上
BACK = [(395, 905), (407, 872), (424, 843), (443, 815), (458, 793), (473, 768), (486, 748), (520, 716), (560, 670)]
side = poly((0, 0), (0, 905), *[tuple(q) for q in curve(BACK)], (560, 0)); body = im.copy()
thick = cv2.morphologyEx(((alpha * side) > .5).astype(np.uint8), cv2.MORPH_OPEN, np.ones((13, 13), np.uint8)); side *= cv2.dilate(thick, np.ones((7, 7), np.uint8))
tail_a = alpha * side; body_a = alpha * (1 - side); tail = im.copy()
root = poly((400, 850), (470, 752), (540, 790), (470, 880)); fur = np.median(im[760:800, 390:420].reshape(-1, 3), 0)
tail = tail * side[..., None] + fur * (1 - side[..., None]); tail_a = np.maximum(tail_a, root)
stroke(tail, tail_a, [(455, 748), (490, 757), (535, 780)], (12, 0)); stroke(tail, tail_a, [(385, 851), (420, 857), (470, 874)], (12, 0))
sol = side * alpha > .97; near = cv2.dilate(sol.astype(np.uint8), np.ones((3, 3), np.uint8), iterations=8) * (body_a > .02) * (cv2.erode(alpha, np.ones((7, 7))) > .9) * (xx < 520) * (yy > 700) > 0          # 接缝底下垫尾巴自己的颜色，摆动时不露白线
tail[near & ~sol] = bleed(tail, sol, 10)[near & ~sol]; tail_a[near] = 1
stroke(body, body_a, [(416, 868), (433, 843), (450, 818), (466, 792), (482, 767), (500, 745)], (14, 14))

# --- 远侧两腿
def far_leg(region, inside, left, right, pick):
    img = im.copy(); a = alpha * poly(*region); top = poly(*inside, soft=1.0)
    own = a * np.where(yy < region[0][1] + 140, np.clip(cv2.GaussianBlur(cv2.erode((a > .5).astype(np.float32), np.ones((25, 25))), (0, 0), 7) * 1.0, 0, 1), 1)
    red_ = np.clip((im[..., 2] - im[..., 0] - 58) / 15, 0, 1); own = np.maximum(own, a * red_ * (poly(*region, soft=2) > .97))[..., None]
    shade = np.median(im[pick[1]:pick[1] + 12, pick[0] - 20:pick[0] + 20].reshape(-1, 3), 0)
    img = img * own + shade * (1 - own); a = np.maximum(a, top)
    for s in (left, right): stroke(img, a, s, (0, 10))
    return img, a
HR = [(724, 1174), (736, 1173), (758, 1191), (786, 1204), (812, 1212), (840, 1222), (840, 1450), (597, 1450), (597, 1310), (600, 1296), (615, 1283), (624, 1278), (650, 1257), (667, 1249), (690, 1225), (700, 1211), (712, 1193), (720, 1174)]
FR = [(1236, 1235), (1258, 1232), (1278, 1224), (1296, 1226), (1316, 1220), (1336, 1218), (1362, 1209), (1380, 1200), (1392, 1194), (1404, 1187), (1418, 1180), (1428, 1172), (1440, 1168), (1446, 1160), (1480, 1170), (1480, 1480), (1263, 1480), (1264, 1420), (1259, 1396), (1250, 1382), (1240, 1368), (1233, 1350), (1229, 1330), (1226, 1300), (1225, 1255)]
h, ha = far_leg(HR, [(612, 1300), (596, 1240), (600, 1130), (850, 1130), (835, 1212), (780, 1255), (700, 1290)], [(622, 1312), (614, 1284), (604, 1240), (600, 1170), (602, 1135)], [(778, 1262), (800, 1240), (826, 1214), (842, 1180), (848, 1140)], (750, 1205))
f, fa = far_leg(FR, [(1232, 1262), (1214, 1200), (1210, 1100), (1440, 1100), (1432, 1180), (1330, 1250)], [(1244, 1278), (1230, 1245), (1216, 1200), (1211, 1150), (1212, 1105)], [(1424, 1200), (1430, 1166), (1436, 1130), (1440, 1100)], (1320, 1236))
mid = 1027; far = np.where(xx[..., None] < mid, h * np.array([.965, .975, .985]), f * np.array([.985, .99, .995])); far_a = np.where(xx < mid, ha, fa)
body_a = body_a * (1 - poly(*HR)) * (1 - poly(*FR))

# --- 脸擦掉
hole = np.zeros((H, W), np.uint8)
for c, r in (((1281, 600), (62, 68)), ((1587, 565), (56, 66)), ((1454, 640), (52, 56)), ((1215, 665), (82, 56)), ((1655, 610), (55, 58))): cv2.ellipse(hole, c, r, 0, 0, 360, 255, -1)
hs = cv2.GaussianBlur(hole, (0, 0), 5).astype(np.float32) / 255 * (cv2.dilate(hole, np.ones((9, 9))) > 0)
ok = ((hs < .01) & (cv2.dilate(((body[..., 2] - body[..., 0]) > 40).astype(np.uint8), np.ones((9, 9))) == 0) & (core > 0)).astype(np.float32); s = lambda x: cv2.resize(x, (W // 8, H // 8), interpolation=cv2.INTER_AREA)
b = cv2.resize(cv2.GaussianBlur(s(body * ok[..., None]), (0, 0), 7.5) / (cv2.GaussianBlur(s(ok), (0, 0), 7.5)[..., None] + 1e-4), (W, H), interpolation=cv2.INTER_CUBIC)
edge = np.clip(((im[..., 2] - im[..., 0]) - 50) / 15, 0, 1) * (xx > np.where((yy > 555) & (yy < 660), 1698, 1672)); hs = hs * (1 - edge); body = body * (1 - hs[..., None]) + b * hs[..., None]
os.makedirs(A + 'soft_thin', exist_ok=True)
for n, c, a in (('tail', tail, tail_a), ('far', far, far_a), ('body', body, body_a)): cv2.imwrite(A + f'soft_thin/{n}.png', np.dstack([c, a * 255]).clip(0, 255).astype(np.uint8))
