"""身上一块块泥的形状（白色 + 透明度，颜色在 curve_cat.gd 上）：边是糊的、不圆，每块不一样。重跑结果一样。
   python3 tools/art/mud.py  ->  godot/art/mud/mud0.png … mud2.png"""
import cv2, numpy as np
S = 192; rng = np.random.default_rng(7)
Y, X = np.mgrid[0:S, 0:S].astype(np.float32); X = (X - S / 2) / (S / 2) * 1.5; Y = (Y - S / 2) / (S / 2) * 1.5
def noise(s): return cv2.resize(rng.random((S // s + 2, S // s + 2)).astype(np.float32), (S, S), interpolation=cv2.INTER_CUBIC)
for i in range(3):
    d = np.sqrt(X * X + Y * Y) + (cv2.GaussianBlur(noise(38), (0, 0), 5) - .5) * .75
    m = np.clip((1.10 - d) / .42, 0, 1) * (.80 + .20 * noise(7)); m *= np.clip((1.5 - np.maximum(abs(X), abs(Y))) / .08, 0, 1)
    cv2.imwrite(f'godot/art/mud/mud{i}.png', np.dstack([np.full((S, S, 3), 255, np.uint8), (m * 255).clip(0, 255).astype(np.uint8)]))
