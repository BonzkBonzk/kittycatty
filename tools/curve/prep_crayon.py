"""软蜡笔线素材 godot/art/curve/crayon.png（程序生成，横向无缝）。颜色由 curve_cat.gd 上（上面浅、贴地深），这里只管笔触的深浅和毛边。
   用法：python3 tools/curve/prep_crayon.py"""
import numpy as np, cv2, os
from scipy.ndimage import gaussian_filter as g
R = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../godot/art/curve/')
rng = np.random.default_rng(5)
def n(shape, s): x = g(rng.normal(size=shape), s, mode=['nearest', 'wrap']); return x / x.std()
W, H = 1024, 40                          # 2 像素 = 1 个猫单位
y = np.arange(H) - (H - 1) / 2
mid = 1.1 * n((1, W), (0, 22))[0]; half = 13.2 + 1.5 * n((1, W), (0, 26))[0] + .8 * n((1, W), (0, 5))[0]
a = np.clip((half[None] - np.abs(y[:, None] - mid[None])) / 2.6 + .5, 0, 1)
tone = 1 + .035 * n((H, W), (3, 16)) + .02 * n((H, W), (1, 5))
v = np.clip(tone * 244, 0, 255)
cv2.imwrite(R + 'crayon.png', np.dstack([v, v, v, a * 255]).astype(np.uint8))
