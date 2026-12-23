"""把 Canva 的睡姿图（宽 3200、奶油底、没有脸）去背景，缩到旧睡姿图的大小和位置，毛色对到曲线猫。
python3 -I tools/curve/prep_pose.py <原图.png> <旧图.png> <W> <x> <y> <输出.png>
W、x、y：给 Canva 的参考图是把旧图放在宽 W 的画布上，左上角在 (x, y)；所以骨骼的位置（build_sleep.gd）不用改。
"""
import sys, cv2, numpy as np
FUR = np.array([226, 240, 253], float)         # 曲线猫身体的颜色（BGR）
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
cv2.imwrite(sys.argv[6], np.dstack([np.clip(P[..., :3] / al, 0, 255), P[..., 3]]).astype(np.uint8))
