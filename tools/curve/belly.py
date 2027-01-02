#!/usr/bin/env python3
"""肚子线检查：走路时肚子那条线只能跟身体整条上下动，不能被腿扯歪（我 2026-12-25 圈出来的）。超过上限就退出 1。
  belly.py <逐格图的文件夹> <x0:x1:y0:y1> [更多框…] [--max 4]     框 = 两条腿中间那段肚子线（避开腿），图的像素
量法：每一格找框里描边的高度，减掉整条的上下和身体的轻微倾斜，剩下的就是线变形了多少。"""
import sys, glob, cv2, numpy as np
a = sys.argv[1:]; lim = float(a.pop(a.index('--max') + 1)) if '--max' in a else 4.0
if '--max' in a: a.remove('--max')
fs = sorted(glob.glob(a[0] + '/*.png') + glob.glob(a[0] + '/*.jpg')); bad = False
for b in a[1:]:
    x0, x1, y0, y1 = map(int, b.split(':')); ys = []
    for f in fs:
        c = cv2.GaussianBlur(cv2.imread(f), (0, 0), 2)[y0:y1, x0:x1].astype(np.float32); r = np.clip(c[..., 2] - c[..., 0] - 45, 0, None)
        p = r.argmax(0); w = np.abs(np.arange(y1 - y0)[:, None] - p[None]) < 9; r = r * w
        ys.append(np.where(r.sum(0) > 20, (r * np.arange(y1 - y0)[:, None]).sum(0) / (r.sum(0) + 1e-6), np.nan))
    ys = np.array(ys); d = ys - np.nanmedian(ys, 0); x = np.arange(x1 - x0); e = []
    for row in d:
        k = ~np.isnan(row); row = row[k] - np.nanmedian(row); e.append(np.percentile(np.abs(row), 90) if k.sum() > 20 else 99)
    m = max(e); bad |= m > lim; print(('合格  ' if m <= lim else '不合格'), b, f'肚子线最多歪 {m:.1f} px（上限 {lim:g}）')
sys.exit(bad)
