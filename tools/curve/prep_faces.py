"""把 Canva 的表情表（4x2 个头，art_masters/soft_faces_v1.png 和 _v2.png，宽 3200）拆成眼睛和嘴，对到曲线猫的脸上。
python3 -I tools/curve/prep_faces.py <表情表 v1.png> <表情表 v2.png> godot
输出 godot/art/face/*.png 和 godot/face_art.gd。每一样都以鼻子为 (0,0)，单位跟 CurveCat 一样。
"""
import sys, cv2, numpy as np
# 名字: (第几张表, 第几个头)。两张表里眼皮斜斜切下来的脸（撑着、快睡着）都像在生气，不用
FACES = {"cozy": (1, 2), "asleep": (1, 3), "dream": (0, 3), "startled": (0, 4), "yawn": (0, 5), "teary": (1, 6), "content": (1, 7)}
SHUT = [2, 2]          # 每张表里闭眼的头：用两只闭眼的位置算这张表要缩放、转多少
RES = 1.5              # 输出图 1 单位几个像素
NOSE = np.array([814.5, 342.0]); SHUT_L = np.array([687.4, 325.6]) - NOSE; SHUT_R = np.array([889.5, 300.0]) - NOSE
# 从鼻子算的框（表情表像素）：x0, y0, x1, y1
EYE_L = (-250, -115, -66, 78); EYE_R = (52, -115, 222, 72); MOUTH = (-60, 15, 60, 115); YAWN = (-105, 15, 85, 230)

sheets = [cv2.imread(p).astype(np.float32) for p in sys.argv[1:3]]; out = sys.argv[3]
assert all(p.shape[:2] == (1800, 3200) for p in sheets)

def nose(f, k):
    x, y = (k % 4) * 800, 180 + (k // 4) * 760
    q = f[y + 400:y + 620, x + 300:x + 560]
    b, g, r = q[..., 0], q[..., 1], q[..., 2]
    m = ((r - g > 32) & (r > 225) & (g > 165)).astype(np.uint8)          # 粉红、很亮：只有鼻子（和舌头）
    n, lab, st, ce = cv2.connectedComponentsWithStats(m)
    best = min((i for i in range(1, n) if st[i, 4] > 120), key=lambda i: st[i, 1])          # 最上面的一块
    ys, xs = np.nonzero((lab == best) & (np.arange(m.shape[0])[:, None] < st[best, 1] + 24))          # 只算鼻子，不算连着的嘴线
    return np.array([x + 300 + xs.mean(), y + 400 + ys.mean()])

def cut(f, at, box, eye):
    x0, y0, x1, y1 = [int(round(v)) for v in (at[0] + box[0], at[1] + box[1], at[0] + box[2], at[1] + box[3])]
    q = f[y0:y1, x0:x1]
    fur = np.median(np.concatenate([q[:4].reshape(-1, 3), q[-4:].reshape(-1, 3)]), axis=0)
    d = np.abs(q - fur).max(axis=2)
    a = np.clip((d - 9) / 40, 0, 1)
    if eye:                                             # 眼睛里的高光也是眼睛，不能透明
        solid = (d > 60).astype(np.uint8)
        cs, _ = cv2.findContours(solid, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE)
        full = np.zeros_like(solid); cv2.drawContours(full, cs, -1, 1, -1)
        a = np.maximum(a, cv2.GaussianBlur(cv2.erode(full, np.ones((3, 3))).astype(np.float32), (0, 0), 0.8))
        dark = cv2.dilate((q.mean(axis=2) < 165).astype(np.uint8), np.ones((13, 13))) > 0          # 深棕的线和眼珠
        blue = cv2.dilate((q[..., 0] > q[..., 2] + 2).astype(np.uint8), np.ones((7, 7))) > 0      # 眼泪
        cs, _ = cv2.findContours(blue.astype(np.uint8), cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE)
        drop = np.zeros_like(solid); cv2.drawContours(drop, cs, -1, 1, -1)
        a = np.maximum(a, 0.85 * cv2.GaussianBlur(cv2.erode(drop, np.ones((9, 9))).astype(np.float32), (0, 0), 1.0))
        brow = (np.arange(y0, y1) - at[1] < -72)[:, None]
        a[~(dark | blue | brow)] = 0                    # 腮红和胡须不要（头的图里已经有）
        cnt, lab, st, _ = cv2.connectedComponentsWithStats((a > 0.05).astype(np.uint8))
        for i in range(1, cnt):                         # 哈欠嘴的边角、胡须的小碎片
            m = lab == i
            if (m[-1].any()) or not ((q.mean(axis=2) < 130) & m).sum() > 60 and not (blue & m).any() and not (brow & m).any():
                a[m] = 0
    a = a * np.clip(np.minimum.reduce([*np.meshgrid(np.minimum(np.arange(x1 - x0), np.arange(x1 - x0)[::-1]), np.minimum(np.arange(y1 - y0), np.arange(y1 - y0)[::-1]))]) / 4.0, 0, 1)
    col = np.where(a[..., None] > 0.02, (q - (1 - a[..., None]) * fur) / np.maximum(a[..., None], 0.02), q)
    return np.dstack([np.clip(col, 0, 255), a * 255]), np.array([x0, y0]) - at

def save(name, pic, off, shift, R):
    h, w = pic.shape[:2]
    cor = np.array([[0, 0], [w, 0], [0, h], [w, h]], float) + off
    p = cor @ R.T + shift
    lo, hi = np.floor(p.min(0)), np.ceil(p.max(0))
    M = np.zeros((2, 3)); M[:, :2] = R * RES; M[:, 2] = (R @ off + shift - lo) * RES
    size = tuple(int(v) for v in (hi - lo) * RES)
    al = pic[..., 3:] / 255.0
    pre = cv2.warpAffine(np.dstack([pic[..., :3] * al, pic[..., 3]]).astype(np.float32), M, size, flags=cv2.INTER_AREA)
    a = np.maximum(pre[..., 3:] / 255.0, 1e-3)
    cv2.imwrite(f"{out}/art/face/{name}.png", np.dstack([np.clip(pre[..., :3] / a, 0, 255), pre[..., 3]]).astype(np.uint8))
    return lo, hi - lo

def fit(f, k):             # 这张表 → 猫的脸：两只闭眼线对到猫原本的闭眼位置
    at, m = nose(f, k), []
    for box in (EYE_L, EYE_R):
        p, off = cut(f, at, box, True); ys, xs = np.nonzero(p[..., 3] > 120)
        m.append(np.array([(xs.min() + xs.max()) / 2, (ys.min() + ys.max()) / 2]) + off)
    a, b = complex(*(m[1] - m[0])), complex(*(SHUT_R - SHUT_L)); z = b / a
    R = np.array([[z.real, -z.imag], [z.imag, z.real]])
    print("scale %.3f turn %.1f" % (abs(z), np.degrees(np.angle(z))))
    return R, SHUT_L - R @ m[0], SHUT_R - R @ m[1]


fits = [fit(f, k) for f, k in zip(sheets, SHUT)]
lines = []
for n, (i, k) in FACES.items():
    f = sheets[i]; R, dl, dr = fits[i]; at = nose(f, k); row = []
    for part, box, sh in (("l", EYE_L, dl), ("r", EYE_R, dr), ("m", YAWN if n == "yawn" else MOUTH, np.zeros(2))):
        p, off = cut(f, at, box, part != "m")
        lo, sz = save(f"{n}_{part}", p, off, sh, R)
        row.append(f'"{part}": [preload("res://art/face/{n}_{part}.png"), Rect2({lo[0]:.0f}, {lo[1]:.0f}, {sz[0]:.0f}, {sz[1]:.0f})]')
    lines.append(f'\t"{n}": {{{", ".join(row)}}},')
# 睡姿的头没有五官，另外需要鼻子和左边的胡须。右边的胡须叠在轮廓线上，拆不干净，用左边的翻过来；腮红由程序画
parts = []
for n, i, k, box in (("NOSE", 1, 2, (-26, -24, 26, 16)), ("WHISKER", 0, 4, (-300, -40, -188, 84))):
    R, at = fits[i][0], nose(sheets[i], k); p, off = cut(sheets[i], at, box, False)
    if n == "WHISKER":          # 只留两条线：腮红很淡，头的轮廓碰到框的边
        p[..., 3] = np.clip((p[..., 3] - 90) * 1.55, 0, 255)
        c, l_, s_, _ = cv2.connectedComponentsWithStats((p[..., 3] > 25).astype(np.uint8))
        for q in range(1, c):
            if s_[q, 4] < 300 or s_[q, 0] < 6: p[..., 3][l_ == q] = 0
    lo, sz = save(n.lower(), p, off, np.zeros(2), R)
    parts.append(f'const {n} := [preload("res://art/face/{n.lower()}.png"), Rect2({lo[0]:.0f}, {lo[1]:.0f}, {sz[0]:.0f}, {sz[1]:.0f})]')
open(f"{out}/face_art.gd", "w").write("""class_name FaceArt
## 由 tools/curve/prep_faces.py 生成，不要手改。Canva 画的表情（照我的四格图）：l = 左眼、r = 右眼、m = 嘴。
## 位置从鼻子算。安心闭眼、睡着嘴微张、梦里偷笑、愣住、大哈欠、哈欠后圆圆泪眼、放松。
const FACES := {
""" + "\n".join(lines) + "\n}\n## 只给没有五官的头（睡姿图）用\n" + "\n".join(parts) + "\n")
