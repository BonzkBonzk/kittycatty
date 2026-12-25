#!/usr/bin/env python3
"""背线在尾巴根那里是空的（尾巴竖着时毛连在一起，不画线）。尾巴垂下来，那一段就露出来，像断线。
从同一条线旁边那一段照抄，做成一小块补上：<文件夹>/p_back.png → p_back_gap.png。curve_cat.gd 在尾巴垂下时才画。
用法：back_gap.py godot/art/curve（老猫的线也有空段：godot/art/curve_old，还没接）"""
import sys, cv2, numpy as np
for d in sys.argv[1:]:
    im = cv2.imread(f'{d}/p_back.png', -1).astype(np.float32); h, w = im.shape[:2]
    im[..., :3] *= im[..., 3:] / 255                                     # 先乘上透明度，才能相加
    c = im[..., 3].sum(0); full = np.median(c[int(.1 * w):int(.6 * w)]); q = np.where(c[int(.2 * w):int(.5 * w)] < .5 * full)[0] + int(.2 * w)
    a, b = q[0] - 30, q[-1] + 30; n = b - a                              # 空的那段，两边各多 30 点，慢慢接上
    best = min((s for s in range(int(.12 * w), int(.7 * w) - n) if s + n < a or s > b), key=lambda s: np.abs(im[:, s:s + 24] - im[:, a:a + 24]).mean() + np.abs(im[:, s + n - 24:s + n] - im[:, b - 24:b]).mean() + (1e3 if c[s:s + n].min() < .7 * full else 0))
    k = np.clip(1 - cv2.blur(np.minimum(c, full)[None], (9, 1))[0, a:b] / full, 0, 1); k *= np.clip(np.minimum(np.arange(n), np.arange(n)[::-1]) / 12, 0, 1)
    o = np.zeros_like(im); o[:, a:b] = im[:, best:best + n] * k[None, :, None]
    o[..., :3] /= np.maximum(o[..., 3:], 1) / 255; cv2.imwrite(f'{d}/p_back_gap.png', np.clip(o, 0, 255).astype(np.uint8))
    print(d, f'补 {a}–{b}，照抄 {best}')
