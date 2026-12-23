"""把 Canva 的睡姿图（宽 3200、奶油底、没有脸）去背景，缩到旧睡姿图的大小和位置，毛色、线色、线粗对到曲线猫（四格图）。
python3 -I tools/curve/prep_pose.py <原图.png> <旧图.png> <W> <x> <y> <输出.png> [even]
even：原图的线有的地方偏橘、偏浅时用（趴平睡），把每一段线拉到同一个颜色。
W、x、y：给 Canva 的参考图是把旧图放在宽 W 的画布上，左上角在 (x, y)；所以骨骼的位置（build_sleep.gd）不用改。
"""
import sys, cv2, numpy as np
FUR = np.array([224, 240, 253], float)         # 曲线猫身体的颜色（BGR），从录影量的
INK = np.array([112, 151, 200], float)         # 曲线猫描边最深的颜色
WIDE = 2020.0                                  # 描边的份量：从外往里 16 格的深浅加起来（粗细 x 深浅）
im = cv2.imread(sys.argv[1]); h0, w0 = cv2.imread(sys.argv[2], -1).shape[:2]; W, ox, oy = map(float, sys.argv[3:6])
h, w = im.shape[:2]
bg = np.median(np.concatenate([im[:60].reshape(-1, 3), im[-60:].reshape(-1, 3)]), axis=0)
soft = cv2.GaussianBlur(im, (0, 0), 2)
ff = np.zeros((h + 2, w + 2), np.uint8)
line = (soft[..., 2].astype(int) - soft[..., 0] > 45).astype(np.uint8)          # 描边；纸和毛都没这么棕
ff[1:-1, 1:-1] = cv2.morphologyEx(line, cv2.MORPH_CLOSE, np.ones((9, 9), np.uint8))          # 线上的小缺口补起来，才不会漏进身体
m = np.zeros((h, w), np.uint8); cv2.floodFill(m, ff, (5, 5), 1)
out = m > 0
cnt, lab, st, _ = cv2.connectedComponentsWithStats((~out).astype(np.uint8)); out = lab != 1 + np.argmax(st[1:, 4])          # 只留猫
near = cv2.dilate(out.astype(np.uint8), np.ones((13, 13), np.uint8)) > 0
f = im.astype(np.float32)
ink = np.median(f[line > 0], axis=0)
a = np.clip((np.abs(f - bg).sum(2) - 10) / (np.abs(ink - bg).sum() * 0.75), 0, 1)
a[~near] = 1; a[cv2.erode(out.astype(np.uint8), np.ones((9, 9), np.uint8)) > 0] = 0
col = np.where(a[..., None] > 0.05, (f - (1 - a[..., None]) * bg) / np.maximum(a[..., None], 0.05), ink)
inside = cv2.erode((~out).astype(np.uint8), np.ones((61, 61), np.uint8)) > 0
fur = np.median(f[inside & (np.abs(f - bg).sum(2) < 60)], axis=0); print("毛", fur, "底", bg, "线", ink)
col = np.clip(col * (FUR / fur), 0, 255)
k = W / w; M = np.float32([[k, 0, -ox], [0, k, -oy]])
P = np.dstack([col * a[..., None], a * 255]).astype(np.float32)
P = cv2.GaussianBlur(P, (0, 0), 0.35 / k)
P = cv2.warpAffine(P, M, (w0, h0), flags=cv2.INTER_LINEAR)
al = np.maximum(P[..., 3:] / 255, 1e-3)
C, A = np.clip(P[..., :3] / al, 0, 255), P[..., 3] / 255
Z = 0.624                                      # 游戏里一格图大约几个录影像素；在这个大小量，才能跟录影比
def rim():
    s = cv2.resize(np.dstack([C * A[..., None] + np.array([232, 245, 253]) * (1 - A[..., None]), A]).astype(np.float32), None, fx=Z, fy=Z, interpolation=cv2.INTER_AREA)
    dt = cv2.distanceTransform((np.pad(s[..., 3], 1) > 0.02).astype(np.uint8), cv2.DIST_L2, 5)[1:-1, 1:-1]
    q = s[(dt > 0) & (dt < 14)][:, :3]; t = q.sum(1)
    return np.median(q[t < np.percentile(t, 25)], axis=0), sum((FUR.sum() - s[(dt > k) & (dt <= k + 1)][:, :3].sum(1).mean()) for k in range(16))
def even(C):
    d = np.clip(FUR - C, 0, 255); w = ((d[..., 1] > 40) & (d[..., 0] > d[..., 1] * 1.05) & (A > 0.6)).astype(np.float32) * d[..., 1]          # 越深越算数；粉红耳朵不算（蓝比绿少扣）
    soft = lambda x: cv2.GaussianBlur(x.astype(np.float32), (0, 0), 22)
    here = np.dstack([soft(d[..., c] * w) for c in range(3)]) / (soft(w)[..., None] + 1e-3)
    want = np.array([np.average(d[..., c], weights=w) for c in range(3)])
    gain = np.where(soft(w)[..., None] > 0.5, np.clip(want / np.maximum(here, 1), 0.6, 1.8), 1)
    line = np.clip((d[..., 1:2] - 18) / 22, 0, 1)
    return np.clip(FUR - (FUR - C) * (1 + line * (gain - 1)), 0, 255)
if "even" in sys.argv[7:]: C = even(C)
for _ in range(3):                             # 先调线粗，再调线色
    ink, heavy = rim()
    grow = np.clip(WIDE / heavy * (FUR - ink).sum() / (FUR - INK).sum(), 0.7, 1.5)
    dark = cv2.erode(C.astype(np.float32), np.ones((3, 3))) if grow > 1 else cv2.dilate(C.astype(np.float32), np.ones((3, 3)))
    C = C + (dark - C) * min(abs(grow - 1) * 1.6, 1)
    ink, _ = rim(); line = np.clip((FUR[2] - C[..., 2:] - 2) / 15, 0, 1)          # 耳朵的粉红不跟着变深
    C = np.clip(FUR - (FUR - C) * (1 + line * ((FUR - INK) / (FUR - ink) - 1)), 0, 255)
print("线色 %s，份量 %.0f（要 %s、%.0f）" % (rim()[0].round(), rim()[1], INK, WIDE))
cv2.imwrite(sys.argv[6], np.dstack([C, P[..., 3]]).astype(np.uint8))
