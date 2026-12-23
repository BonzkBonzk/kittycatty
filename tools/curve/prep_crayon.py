"""蜡笔画风的两张素材（程序生成，不取自任何图片）：crayon.png = 蜡笔线（横向无缝）；paper.png = 纸纹（四边无缝）。
   用法：python3 tools/curve/prep_crayon.py"""
import numpy as np, cv2, os
from scipy.ndimage import gaussian_filter as g
R = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../godot/art/curve/')
rng = np.random.default_rng(7)
def n(shape, s, wrap): x = g(rng.normal(size=shape), s, mode=wrap); return x / x.std()
W, H = 1024, 24
v = np.abs(np.arange(H) - (H - 1) / 2) / (H / 2)
edge = .80 + .07 * n((1, W), (0, 9), ['nearest', 'wrap'])[0] + .05 * n((1, W), (0, 2.5), ['nearest', 'wrap'])[0]
a = np.clip((edge[None] - v[:, None]) * H / 2 / 1.6 + .5, 0, 1)
fl = n((H, W), (.8, 6), ['nearest', 'wrap']) + .5 * n((H, W), (.7, 2), ['nearest', 'wrap'])      # 没涂到的小白点，靠边比较多
a *= 1 - .75 * np.clip((fl - 2.1 + .9 * v[:, None]) * 1.6, 0, 1)
tone = 1 + .055 * n((H, W), (2, 14), ['nearest', 'wrap'])
rgb = np.array([194, 114, 48])[None, None] * tone[..., None]
cv2.imwrite(R + 'crayon.png', cv2.cvtColor(np.clip(np.dstack([rgb, a * 255]), 0, 255).astype(np.uint8), cv2.COLOR_RGBA2BGRA))
q = .8 * n((512, 512), .8, 'wrap') + .25 * n((512, 512), 1.6, 'wrap') + .3 * n((512, 512), (.7, 4), 'wrap')
p = np.clip(251 + 2.4 * q, 0, 255)
cv2.imwrite(R + 'paper.png', np.dstack([p, p, p]).clip(0, 255).astype(np.uint8))
