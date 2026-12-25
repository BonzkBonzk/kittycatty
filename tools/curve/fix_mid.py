"""修中等猫 godot/art/soft/body.png 两处：尾巴根断掉的背线、右脸颊像被切平的毛边（用瘦猫同一个位置的毛边补，头是同一种）。
   用法：python3 tools/curve/fix_mid.py 输出.png [原图.png] 。原图不给就用游戏里的那张（只能修一次）。render_soft_layers.gd 重跑后要再修。"""
import cv2, numpy as np, sys, os
sys.argv, out, src = sys.argv[:1], sys.argv[1], (sys.argv[2:] or [None])[0]
here = os.path.dirname(os.path.abspath(__file__)); exec(open(here + '/prep_thin.py').read().split('# --- 尾巴')[0].replace('__file__', 'here + "/x"'))
t = cv2.imread(A + 'soft_thin/body.png', -1).astype(np.float32); t[..., 3] /= 255          # 脸已经擦掉的瘦猫
b = cv2.imread(src or A + 'soft/body.png', -1).astype(np.float32); h, w = b.shape[:2]; c, a = b[..., :3].copy(), b[..., 3] / 255
Yh, Xh = np.mgrid[0:h, 0:w].astype(np.float32)
# 右脸颊：瘦猫往左 135 px 就对上；越往下越往外挪一点，接回中等猫的线
bend = np.interp(np.arange(h), [0, 600, 740, h], [0, 0, 15, 15]).astype(np.float32)[:, None]
p = cv2.remap(t, Xh + 135 - bend, Yh, cv2.INTER_CUBIC, borderValue=(0, 0, 0, 0))
m = np.zeros((h, w), np.uint8); cv2.fillPoly(m, [np.array([(1500, 425), (1640, 425), (1640, 742), (1490, 742), (1520, 690), (1535, 600), (1510, 500)], np.int32)], 255)
k = cv2.GaussianBlur(m, (0, 0), 4).astype(np.float32) / 255
na = a * (1 - k) + np.clip(p[..., 3], 0, 1) * k; c = (c * (a * (1 - k))[..., None] + p[..., :3] * (np.clip(p[..., 3], 0, 1) * k)[..., None]) / (na[..., None] + 1e-6); a = na
# 尾巴根的背线
c = np.where(a[..., None] > .5, c, bleed(c, a > .5, 25))                  # 透明的地方是黑色，先换成旁边描边的颜色
H, W = h, w; xx, yy = Xh, Yh
stroke(c, a, [(256, 794), (274, 772), (296, 744), (320, 717), (344, 695), (368, 676)], (12, 12))
cv2.imwrite(out, np.dstack([c, a * 255]).clip(0, 255).astype(np.uint8))

# 尾巴根往身体底下多画一截，边缘才不会露出黑线（输出到同一个文件夹的 tail.png）
u = cv2.imread(A + 'soft/tail.png', -1).astype(np.float32); ta = u[..., 3] / 255; tc = np.where(ta[..., None] > .97, u[..., :3], bleed(u[..., :3], ta > .97, 16))
box = np.zeros((h, w), np.uint8); box[640:800, 240:400] = 1
ta = np.maximum(ta, cv2.dilate((ta > .97).astype(np.uint8), np.ones((3, 3), np.uint8), iterations=12) * (a > .5) * box)
cv2.imwrite(os.path.join(os.path.dirname(out), 'tail.png'), np.dstack([tc, ta * 255]).clip(0, 255).astype(np.uint8))

# 远侧两腿调亮一点，跟瘦、胖的一样深（描边不动）
f = cv2.imread(A + 'soft/far.png', -1).astype(np.float32); lum = np.clip((f[..., 2] - f[..., 0] - 62) / 20, 0, 1)[..., None]
f[..., :3] += (np.array([224, 239, 253]) - f[..., :3]) * .42 * (1 - lum); cv2.imwrite(os.path.join(os.path.dirname(out), 'far.png'), f.clip(0, 255).astype(np.uint8))
