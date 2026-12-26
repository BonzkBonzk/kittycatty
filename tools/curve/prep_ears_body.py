"""小猫舒服时往外张的耳朵：Canva 重画的坐姿（没有脸，宽 3200）只取额头以上，脸颊和下巴留着原来的头。毛色、线色对到原来的头图。
python3 -I tools/curve/prep_ears_body.py kitten <Canva 图.png> → godot/art/curve_kitten/head_ears.png（全张）、head_ears_mid.png（半张）
大小跟 head.png 一样，所以画的时候只换图（curve_cat.gd 的 mine.ears）。之后 Godot 要 --import。"""
import sys, os, cv2, numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from poses import POSES
name = sys.argv[1]; D = os.path.dirname(os.path.abspath(__file__)) + f'/../../godot/art/curve_{name}/'
im = cv2.imread(sys.argv[2]).astype(np.float32); old = cv2.imread(D + 'head.png', -1).astype(np.float32); H, W = old.shape[:2]
CUT = {'kitten': (238, 14)}[name]            # 猫的坐标：这个高度以上用新图，过渡多宽
KH, turn, eye = POSES[name]['sit']['fit']
# 头图的一格 → 猫的坐标 → 坐姿原图：两眼中间对两眼中间
c, s = np.cos(turn) / KH, np.sin(turn) / KH; full = lambda m: np.vstack([m, [0, 0, 1]]).astype(float)
unit = full([[1 / 1.5, 0, 395], [0, 1 / 1.5, -60]]); go = full([[c, -s, eye[0] - c * 795.9 + s * 308.7], [s, c, eye[1] - s * 795.9 - c * 308.7]]) @ unit
warp = lambda M: cv2.warpAffine(im, M[:2], (W, H), flags=cv2.INTER_AREA | cv2.WARP_INVERSE_MAP, borderMode=cv2.BORDER_REPLICATE)
brown = lambda x: x[..., 2] - x[..., 0]
yy, xx = np.mgrid[0:H, 0:W].astype(np.float32); uy = yy / 1.5 - 60
a0 = old[..., 3:] / 255; bg = np.median(im[:60].reshape(-1, 3), 0); was = old[..., :3] * a0 + bg * (1 - a0)
# 再用脸颊的线对准
L = lambda x, g: cv2.GaussianBlur(cv2.GaussianBlur(np.clip(brown(x) - 35, 0, 60), (0, 0), 4) / 60, (0, 0), g)
m = ((uy > 215) & (uy < 440)).astype(np.uint8); M = np.float32([[1, 0, 0], [0, 1, 0]]); now = warp(go)
for g in (9, 3, 1): fit, M = cv2.findTransformECC(L(was, g), L(now, g), M, cv2.MOTION_AFFINE, (3, 300, 1e-7), m, 5)
print('对位', round(fit, 3), M.round(3).tolist()); new = warp(go @ full(M))
new = cv2.erode(new.astype(np.uint8), cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (3, 3))).astype(np.float32)      # 线加粗到跟原来的头一样
if len(sys.argv) > 3: cv2.imwrite(sys.argv[3], np.hstack([was * .5 + new * .5, was * .5 + now * .5]))
# 颜色
mid = (uy > 150) & (uy < 230) & (xx > 330) & (xx < 750); fur, FUR = (np.median(x[mid], 0) for x in (new, was))
ink, INK = (np.median(x[(uy > 60) & (uy < 330) & (brown(x) > 75) & (x[..., 0] > 80) & (x[..., 2] < 225)], 0) for x in (new, was)); print('毛', fur, FUR, '线', ink, INK)
line = brown(cv2.GaussianBlur(new, (0, 0), 1)) > 40; w = cv2.morphologyEx(line.astype(np.uint8), cv2.MORPH_CLOSE, np.ones((7, 7), np.uint8))
w[int((330 + 60) * 1.5):] = 1; out = np.zeros((H, W), np.uint8)
body = np.zeros((H, W), np.uint8); cv2.floodFill(body, np.pad(w, 1), (5, 5), 1); out = body
near = cv2.dilate(out, np.ones((7, 7), np.uint8)) > 0
a = np.clip((np.abs(new - bg).sum(2) - 10) / (np.abs(ink - bg).sum() * .75), 0, 1); a[~near] = 1; a[cv2.erode(out, np.ones((5, 5), np.uint8)) > 0] = 0
col = np.where(a[..., None] > .05, (new - (1 - a[..., None]) * bg) / np.maximum(a[..., None], .05), ink)
pink = (np.clip((col[..., 2] - 225) / 15, 0, 1) * np.clip((brown(col) - 45) / 25, 0, 1))[..., None]
dark = np.clip((fur - col) / (fur - ink), 0, 1.4); col = np.clip((FUR - dark * (FUR - INK)) * (1 - pink) + col * pink, 0, 255)
top = np.dstack([col * a[..., None], a * 255]); base = np.dstack([old[..., :3] * a0, old[..., 3]])
ease = lambda t: np.clip(t, 0, 1) ** 2 * (3 - 2 * np.clip(t, 0, 1)); X = xx / 1.5 + 395
LOW = {'kitten': 21}[name]                    # Canva 把头顶画高了几格：压回平常的高度，脸颊不动
def save(f, lift, inn):                        # 只动耳朵，越靠耳尖动越多（尖的还是尖的）：lift = 耳尖拉高几格，inn = 往中间几格
    left, right = np.clip((590 - X) / 140, 0, 1.15), np.clip((X - 840) / 140, 0, 1.15); tip = np.clip((215 - uy) / 130, 0, 1.2)
    dx = (left - right) * inn * tip; dy = LOW * ease((235 - uy) / 130) - lift * (left + right) * tip
    t = cv2.remap(top, (xx - dx * 1.5).astype(np.float32), (yy - dy * 1.5).astype(np.float32), cv2.INTER_LINEAR)
    b = np.clip((CUT[0] - uy) / CUT[1] + .5, 0, 1)[..., None]; p = t * b + base * (1 - b); q = np.maximum(p[..., 3:] / 255, 1e-3)
    cv2.imwrite(D + f, np.dstack([np.where(p[..., 3:] > 0, np.clip(p[..., :3] / q, 0, 255), FUR), p[..., 3]]).round().astype(np.uint8))
save('head_ears.png', 10, 14); save('head_ears_mid.png', 44, 26)
