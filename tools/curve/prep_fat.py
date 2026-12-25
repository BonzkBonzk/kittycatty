"""胖猫走路用的图：把重画的胖猫（godot/art/curve/src/soft_fat_walk.png）拆成尾巴 / 远侧两腿 / 身体＋近侧腿＋头 → godot/art/soft_fat/*.png
   原画里两只远侧脚被身体盖住，前面那只补成完整的一只，后面那只用同一只缩小、调暗；脸擦掉，由 soft_face.gd 画。
   用法：python3 tools/curve/prep_fat.py ，再 --import，再 build_cat_fat.gd"""
import cv2, numpy as np, os
A = os.path.dirname(os.path.abspath(__file__)) + '/../../godot/art/'
im = cv2.imread(A + 'curve/src/soft_fat_walk.png').astype(np.float32); H, W = im.shape[:2]
P = lambda *q: np.array(q, np.int32)
def poly(*q, soft=0.8):
    m = np.zeros((H, W), np.uint8); cv2.fillPoly(m, [P(*q)], 255, cv2.LINE_AA); return cv2.GaussianBlur(m, (0, 0), soft).astype(np.float32) / 255
def curve(pts, step=1.0):                                   # 平滑曲线（Catmull-Rom）
    p = np.array(pts, float); p = np.vstack([2*p[0] - p[1], p, 2*p[-1] - p[-2]]); o = []
    for a, b, c, d in zip(p, p[1:], p[2:], p[3:]):
        w = np.linspace(0, 1, max(2, int(np.hypot(*(c - b)) / step)), endpoint=False)[:, None]
        o.append(.5 * (2*b + (c - a)*w + (2*a - 5*b + 4*c - d)*w**2 + (3*b - a - 3*c + d)*w**3))
    return np.vstack(o + [p[-2:-1]])
def fill_smooth(a, hole, sig):                              # 洞里用周围的毛色慢慢接过去（描边不算）
    w = ((hole < .01) & (cv2.dilate(((a[..., 2] - a[..., 0]) > 40).astype(np.uint8), np.ones((9, 9))) == 0) & (core > 0)).astype(np.float32); f = 8; s = lambda x: cv2.resize(x, (W // f, H // f), interpolation=cv2.INTER_AREA)
    n = cv2.GaussianBlur(s(a * w[..., None]), (0, 0), sig / f); d = cv2.GaussianBlur(s(w), (0, 0), sig / f)
    b = cv2.resize(n / (d[..., None] + 1e-4), (W, H), interpolation=cv2.INTER_CUBIC); return a * (1 - hole[..., None]) + b * hole[..., None]

# --- 去背景：从角落灌进去，碰到描边停；边上半透明的像素换成描边的颜色，不带背景色
g = cv2.GaussianBlur(im, (0, 0), 1.2); line = ((g[..., 2] - g[..., 0]) > 42).astype(np.uint8)
line = cv2.morphologyEx(line, cv2.MORPH_CLOSE, np.ones((7, 7), np.uint8))
w = np.zeros((H + 2, W + 2), np.uint8); w[1:-1, 1:-1] = line; m = np.zeros((H, W), np.uint8); cv2.floodFill(m, w, (3, 3), 255)
n, l, st, _ = cv2.connectedComponentsWithStats((m == 0).astype(np.uint8)); cat = (l == 1 + st[1:, 4].argmax()).astype(np.uint8)
alpha = cv2.GaussianBlur(cat.astype(np.float32), (0, 0), 1.0)
bg = np.median(im[:40].reshape(-1, 3), 0); fur = np.median(im[900:1100, 700:1000].reshape(-1, 3), 0)
im = im * (np.array([224, 239, 253], np.float32) / fur)     # 毛色跟中等猫一样
core = cv2.erode(cat, np.ones((5, 5), np.uint8))
def bleed(a, core, k=9):                                    # 里面的颜色往外推几个像素
    a = a.copy(); c = core.astype(np.float32)
    for _ in range(k):
        d = cv2.blur(c, (3, 3)); e = cv2.blur(a * c[..., None], (3, 3)) / (d[..., None] + 1e-6); new = (c == 0) & (d > 0); a[new] = e[new]; c[new] = 1
    return a
im = bleed(im, core)

# --- 尾巴：身体背线外面的部分；根部往身体里多画一截，藏在身体后面
BACK = [(240, 830), (283, 748), (300, 700), (309, 690), (330, 655), (350, 628), (372, 604), (393, 583), (402, 572), (452, 532), (485, 505), (500, 440)]
side = poly((0, 0), (0, 830), *BACK, (500, 0)); thick = cv2.morphologyEx(((alpha * side) > .5).astype(np.uint8), cv2.MORPH_OPEN, np.ones((11, 11), np.uint8))
side *= cv2.dilate(thick, np.ones((7, 7), np.uint8)); tail_a = alpha * side; body_a = alpha * (1 - side); tail = im.copy()      # 背线边上剩的细条留给身体
root = poly((384, 574), (430, 600), (400, 690), (345, 712), (300, 684))
t_fur = np.median(im[585:615, 330:345].reshape(-1, 3), 0); ln = np.median(im[(line > 0) & (side > .9) & (cat > 0)].reshape(-1, 3), 0)
keep = side[..., None]; tail = tail * keep + t_fur * (1 - keep); tail_a = np.maximum(np.where(root > .5, 1, tail_a), root)
for a, b in (((386, 578), (425, 600)), ((290, 684), (345, 706))):
    s = np.zeros((H, W), np.uint8); cv2.line(s, a, b, 255, 14, cv2.LINE_AA); s = s.astype(np.float32) / 255 * (1 - side); tail = tail * (1 - s[..., None]) + ln * s[..., None]; tail_a = np.maximum(tail_a, s)
yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
sol = side * alpha > .97; near = cv2.dilate(sol.astype(np.uint8), np.ones((3, 3), np.uint8), iterations=8) * (body_a > .02) * (cv2.erode(alpha, np.ones((7, 7))) > .9) * (xx < 460) * (yy > 540) > 0          # 接缝底下垫尾巴自己的颜色，摆动时不露白线
tail[near & ~sol] = bleed(tail, sol, 10)[near & ~sol]; tail_a[near] = 1

# --- 前面远侧那只脚：左边的线、上半截补齐
x0, x1, top = 1296, 1535, 1190; leg = im.copy(); la = np.zeros((H, W), np.float32)
inner = np.median(im[1385:1400, 1345:1395].reshape(-1, 3), 0); shade = inner * np.array([.86, .90, .95])
yy, xx = np.mgrid[0:H, 0:W].astype(np.float32); JOIN = 1404
mix = np.clip((1400 - yy) / 70, 0, 1)[..., None]; low = np.clip((yy - 1360) / 25, 0, 1)[..., None]
leg = leg * low + (inner * (1 - mix) + shade * mix) * (1 - low)
strip = im[1340:JOIN, 1488:1530]; sa = alpha[1340:JOIN, 1488:1530]        # 右边直的那段描边，往上接长；镜像后当左边的描边
def edge(img, dst, col, y0, y1, flip):
    for y in range(y0, y1):
        k = (y - 1340) % (2 * len(strip) - 2); k = min(k, 2 * len(strip) - 2 - k); s, a = strip[k], sa[k]
        if flip: s, a = s[::-1], a[::-1]
        red = np.clip((s[:, 2] - s[:, 0] - 58) / 18, 0, 1)[:, None]; seg = slice(col, col + 42)
        img[y, seg] = img[y, seg] * (1 - red) + s * red; dst[y, seg] = a
la[top:JOIN, x0 + 41:1488] = 1; la[JOIN:1480] = (alpha * poly((1306, 1300), (1306, 1407), (1330, 1480), (1560, 1480), (1560, 1300)))[JOIN:1480]
im_r = leg.copy(); edge(leg, la, x0 - 1, top, JOIN, True); edge(leg, la, 1488, top, JOIN, False)
b = np.clip((JOIN + 6 - yy) / 12, 0, 1)[..., None]; r = ((xx < 1345))[..., None]; b = b * r + (1 - low) * (1 - r)
legL = leg * b + np.where(low > 0, im, leg) * (1 - b); leg = np.where(yy[..., None] < JOIN - 6, leg, legL)
SH = np.float32([[1, 0, -45], [0, 1, 0]])                  # 往后挪一点：脚往前踏时上角不会从肚子外面露出来
far = cv2.warpAffine(leg, SH, (W, H), borderMode=cv2.BORDER_REPLICATE); fa = cv2.warpAffine(la, SH, (W, H))
# 后面远侧那只：同一只缩小一点、暗一点
k = .95; cx, cy = 1412, 1453; tx, ty = 815, 1436; M = np.float32([[k, 0, tx - k * cx], [0, k, ty - k * cy]])
l2 = cv2.warpAffine(leg, M, (W, H), flags=cv2.INTER_AREA, borderMode=cv2.BORDER_REPLICATE) * np.array([.93, .955, .98]); a2 = cv2.warpAffine(la, M, (W, H), flags=cv2.INTER_AREA)
u = a2[..., None] > 0; far = np.where(u, l2, far * np.array([.97, .98, .99])); fa = np.maximum(fa, a2)

lum = np.clip((far[..., 2] - far[..., 0] - 62) / 20, 0, 1)[..., None]; far = far + (np.array([224, 239, 253]) - far) * .45 * (1 - lum)       # 远侧脚不要太深，描边不动

# --- 身体：肚子线下面的远侧脚拿掉；胸前那段原画没有线，用肚子的毛边线补上
body = im.copy()
hole = poly((694, 1349), (725, 1345), (757, 1329), (800, 1363), (850, 1379), (880, 1390), (905, 1398), (905, 1445), (684, 1445), (684, 1428), (695, 1400)); body_a = body_a * (1 - hole)
S = curve([(770, 1326), (800, 1346), (850, 1370), (900, 1386), (950, 1391), (1000, 1391), (1035, 1387)]); D = curve([(1288, 1344), (1330, 1340), (1380, 1324), (1430, 1304), (1480, 1286), (1522, 1266), (1556, 1241)])
cut = poly(*[tuple(q) for q in D[(D[:, 0] > 1303) & (D[:, 0] < 1535)] + [0, 9]], (1600, 1300), (1600, 1500), (1303, 1500), (1303, 1350)); body_a = body_a * (1 - cut)
wipe = poly((1306, 1300), (1330, 1296), (1390, 1285), (1440, 1275), (1500, 1255), (1520, 1262), (1535, 1290), (1500, 1330), (1306, 1375), soft=6); body = fill_smooth(body, np.clip(wipe, 0, 1), 40)
nrm = lambda c: np.stack([-np.gradient(cv2.GaussianBlur(c[:, 1:].astype(np.float32), (1, 41), 0)[:, 0]), np.gradient(cv2.GaussianBlur(c[:, :1].astype(np.float32), (1, 41), 0)[:, 0])], 1)
unit = lambda v: v / (np.hypot(*v.T)[:, None] + 1e-9); nS, nD = unit(nrm(S)), unit(nrm(D)); src = im.astype(np.float32)
d2 = ((xx[1200:1400, 1270:1570, None] - D[None, None, :, 0])**2 + (yy[1200:1400, 1270:1570, None] - D[None, None, :, 1])**2); i = d2.argmin(2)
off = (xx[1200:1400, 1270:1570] - D[i, 0]) * nD[i, 0] + (yy[1200:1400, 1270:1570] - D[i, 1]) * nD[i, 1]; dist = np.sqrt(d2.min(2))
j = ((1 - i / (len(D) - 1)) * (len(S) - 1)).astype(int); u = cv2.GaussianBlur(j.astype(np.float32), (0, 0), 1.5); ip = lambda A2, k: np.interp(u, np.arange(len(A2)), A2[:, k]); q = np.stack([ip(S, k) + ip(nS, k) * np.clip(off, -40, 14) for k in (0, 1)], -1)               # off > 0 = 肚子外面；倒着取，毛尖朝同一边
px = cv2.remap(src, q[..., 0].astype(np.float32), q[..., 1].astype(np.float32), cv2.INTER_CUBIC)
red = np.clip((px[..., 2] - px[..., 0] - 56) / 20, 0, 1) * np.clip(7.5 - off, 0, 1) * (off > -24) * (np.sqrt(np.clip(dist**2 - off**2, 0, None)) < 3) * np.clip((i - 4) / 20, 0, 1) * np.clip((len(D) - 2 - i) / 10, 0, 1)
R = (slice(1200, 1400), slice(1270, 1570)); body[R] = body[R] * (1 - red[..., None]) + px * red[..., None]
body_a[R] = np.where((off > 3) & (xx[R] > 1304) & (i < len(D) - 14), red, np.maximum(body_a[R], red))
# --- 脸擦掉
hole = np.zeros((H, W), np.uint8)
for c, r in (((1283, 600), (62, 68)), ((1587, 565), (56, 66)), ((1452, 640), (52, 56)), ((1235, 665), (95, 62)), ((1650, 610), (72, 58))): cv2.ellipse(hole, c, r, 0, 0, 360, 255, -1)
body = fill_smooth(body, cv2.GaussianBlur(hole, (0, 0), 5).astype(np.float32) / 255 * (cv2.dilate(hole, np.ones((9, 9))) > 0), 60)
os.makedirs(A + 'soft_fat', exist_ok=True)
for n, c, a in (('tail', tail, tail_a), ('far', far, fa), ('body', body, body_a)): cv2.imwrite(A + f'soft_fat/{n}.png', np.dstack([c, a * 255]).clip(0, 255).astype(np.uint8))
