"""曲线猫的两张素材，都从定版走路猫 godot/art/cat.png 取：
   rope.png = 从后腿描边"揭"下来的一段麻绳（横向可无缝重复）；head.png = 整个头（无五官）。
   用法：python3 tools/curve/prep_art.py   （需要 numpy、opencv）"""
import numpy as np, cv2, os
R = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../godot/art/')
cat = cv2.cvtColor(cv2.imread(R + 'cat.png', -1), cv2.COLOR_BGRA2RGBA).astype(float)
HW = 15
rows = []
for y in range(608, 812):
    r = cat[y]; dark = ((r[:, 1] < 200) & (r[:, 3] > 120)).astype(float); dark[:55] = 0; dark[125:] = 0
    c = (dark * np.arange(len(dark))).sum() / dark.sum()
    xs = c + np.arange(-HW, HW + 1); x0 = np.floor(xs).astype(int); f = (xs - x0)[:, None]
    rows.append(r[x0] * (1 - f) + r[x0 + 1] * f)
st = np.array(rows); a = np.clip((205 - st[..., 1]) / 45, 0, 1) * np.clip((st[..., 3] - 60) / 140, 0, 1)
n = 24; L = len(st) - n; w = np.linspace(0, 1, n)[:, None]
st[:n] = st[:n] * w[..., None] + st[L:L + n] * (1 - w[..., None]); a[:n] = a[:n] * w + a[L:L + n] * (1 - w)
st, a = st[:L, :, :3], a[:L]
# 绳子颜色调到跟头的描边一样
head = cat[:470, 470:]; m = (head[..., 1] < 170) & (head[..., 3] > 240) & (head[..., 0] - head[..., 2] > 70)
want = head[m][:, :3].mean(0); have = (st * a[..., None]).sum((0, 1)) / a.sum()
print('rope mean', have.round(), '-> head outline', want.round())
st = np.clip(st * (want / have), 0, 255)
solid = a > .6                                   # 边缘像素用实心颜色，不留白边
k = cv2.GaussianBlur(solid.astype(float), (0, 0), 2) + 1e-6
sm = np.dstack([cv2.GaussianBlur(st[..., i] * solid, (0, 0), 2) / k for i in range(3)])
st = np.where(solid[..., None], st, sm)
rope = np.dstack([st, a * 255]).transpose(1, 0, 2)
rope = np.pad(rope, ((1, 0), (0, 0), (0, 0)), mode='edge')     # 32 高
rope = cv2.resize(rope, (192, 32), interpolation=cv2.INTER_AREA)
cv2.imwrite(R + 'curve/rope.png', cv2.cvtColor(np.clip(rope, 0, 255).astype(np.uint8), cv2.COLOR_RGBA2BGRA))
# 原图描边外面有一圈白边，会盖住接过来的背线：从透明处往里吃掉浅色像素，碰到描边就停
al = cat[..., 3].copy(); out_ = (al < 60).astype(np.uint8)
light = (cat[..., 1] > 165) & (cat[..., 2] > 95)
for _ in range(12):
    out_ = out_ | (cv2.dilate(out_, np.ones((3, 3), np.uint8)) & light.astype(np.uint8))
cat[..., 3] = np.where(out_ > 0, 0, al)
hm = np.zeros(cat.shape[:2], np.uint8)
cv2.fillPoly(hm, [np.int32([(505, 0), (1010, 0), (1010, 470), (912, 468), (845, 506), (800, 522), (700, 532), (640, 514),
    (560, 498), (505, 470), (465, 420), (448, 352), (470, 333), (462, 285), (465, 230), (505, 212)])], 255)
hm = cv2.GaussianBlur(hm, (0, 0), 1.5) / 255 * cat[..., 3]
out = np.dstack([cat[..., :3], hm])[0:560, 430:1010]            # 左上角 = (430, 0)
cv2.imwrite(R + 'curve/head.png', cv2.cvtColor(out.astype(np.uint8), cv2.COLOR_RGBA2BGRA))
fill = cat[(cat[..., 3] > 250) & (cat[..., 1] > 225)][:, :3]
print('fill colour', np.median(fill, 0))
