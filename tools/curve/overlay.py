"""跟用户的图叠起来比：站（idle）、坐（doze）、趴低（stretch）三个姿势，左 = 原图，中 = 游戏画面，右 = 差别（越黑越一样）。
   先用 big.py 录 idle 1 秒、doze 2 秒、stretch 3 秒，再 python3 tools/curve/overlay.py <idle夹> <doze夹> <stretch夹> <输出.png>"""
import cv2, numpy as np, sys, os
sys.stdout.reconfigure(encoding='utf-8'); H = os.path.dirname(os.path.abspath(__file__)); t = cv2.imread(H + '/../../godot/art/curve/src/ref_soft.png'); K = 2.9088; Z = 2; rows = []
L = lambda a: np.clip((a[..., 2].astype(float) - a[..., 0] - 52) / 26, 0, 1)
for d, fr, org, x0, fwd, bow, n in ((sys.argv[1], 0, (1310, 270), 1300, 1, 0, '站'), (sys.argv[2], 57, (608, 273), 465, 0, 0, '坐'), (sys.argv[3], 76, (27, 265), 14, 1, 1, '趴低')):
    a = cv2.imread(f'{d}/f{fr:08d}.png'); z = min(1170 / (1290 + 120 * bow), 2532 / 1500); cam = np.array([500 - 385 * (1 - fwd) + 45 * bow, 560])
    y0 = 255; w, h = 405, 345          # 原图里的范围
    f = lambda q: ((np.array([q[0] / Z + x0, q[1] / Z + y0]) - org) * K - [29.1, 54.5] - cam) * z + [585, 1266]
    M = cv2.getAffineTransform(np.float32([f(q) for q in ((0, 0), (800, 0), (0, 600))]), np.float32([(0, 0), (800, 0), (0, 600)]))
    m = cv2.warpAffine(a, M, (w * Z, h * Z), flags=cv2.INTER_AREA); r = cv2.resize(t[y0:y0+h, x0:x0+w], (w * Z, h * Z), interpolation=cv2.INTER_CUBIC)
    df = np.abs(m.astype(float) - r).max(2); la, lb = L(m) > .5, L(r) > .5; k = np.ones((5, 5), np.uint8)
    hit = lambda p, q: (p & (cv2.dilate(q.astype(np.uint8), k) > 0)).sum() / max(p.sum(), 1)
    print(f'{n}：线对上 {hit(la, lb)*100:.1f}%（我的线落在原图线上，容 1 像素），原图的线我有 {hit(lb, la)*100:.1f}%，平均色差 {df.mean():.2f}/255')
    rows.append(np.hstack([r, m, cv2.cvtColor(np.clip(df * 2, 0, 255).astype(np.uint8), cv2.COLOR_GRAY2BGR)]))
cv2.imwrite(sys.argv[4], np.vstack(rows))
