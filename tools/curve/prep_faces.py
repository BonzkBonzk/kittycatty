"""把 Canva 的表情表（4x2 个头，art_masters/soft_faces_v1.png，宽 3200）拆成眼睛和嘴，对到曲线猫的脸上。
python3 -I tools/curve/prep_faces.py <表情表.png> godot
输出 godot/art/face/*.png 和 godot/face_art.gd。每一样都以鼻子为 (0,0)，单位跟 CurveCat 一样。
"""
import sys, cv2, numpy as np
NAMES = ["tired", "drowsy", "asleep", "dream", "startled", "yawn", "teary", "content"]
SCALE = 0.797          # 表情表 1 像素 = 猫的几个单位（两只闭眼的距离对齐）
TURN = -5.5            # 表情表的脸比猫的头少歪这么多度
RES = 1.5              # 输出图 1 单位几个像素
NOSE = np.array([814.5, 342.0]); SHUT_L = np.array([687.4, 325.6]) - NOSE; SHUT_R = np.array([889.5, 300.0]) - NOSE
# 从鼻子算的框（表情表像素）：x0, y0, x1, y1
EYE_L = (-250, -115, -66, 78); EYE_R = (52, -115, 222, 72); MOUTH = (-60, 15, 60, 115); YAWN = (-105, 15, 85, 230)

im = cv2.imread(sys.argv[1]); out = sys.argv[2]
assert im.shape[:2] == (1800, 3200)
f = im.astype(np.float32)
c, s = np.cos(np.radians(TURN)) * SCALE, np.sin(np.radians(TURN)) * SCALE
R = np.array([[c, -s], [s, c]])

def nose(k):
    x, y = (k % 4) * 800, 180 + (k // 4) * 760          # 每个头的格子
    q = f[y + 400:y + 620, x + 300:x + 620]
    b, g, r = q[..., 0], q[..., 1], q[..., 2]
    m = ((r - g > 32) & (r > 225) & (g > 165)).astype(np.uint8)          # 粉红、很亮：只有鼻子（和舌头）
    n, lab, st, ce = cv2.connectedComponentsWithStats(m)
    best = min((i for i in range(1, n) if st[i, 4] > 120), key=lambda i: st[i, 1])          # 最上面的一块
    ys, xs = np.nonzero((lab == best) & (np.arange(m.shape[0])[:, None] < st[best, 1] + 24))          # 只算鼻子，不算连着的嘴线
    return np.array([x + 300 + xs.mean(), y + 400 + ys.mean()])

def cut(at, box, eye):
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

def save(name, pic, off, shift):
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

at = [nose(k) for k in range(8)]
print([tuple(np.round(a).astype(int)) for a in at])
def mid(k, box):          # 闭眼线的中心
    p, off = cut(at[k], box, True); ys, xs = np.nonzero(p[..., 3] > 120)
    return R @ (np.array([(xs.min() + xs.max()) / 2, (ys.min() + ys.max()) / 2]) + off)
dl, dr = SHUT_L - mid(2, EYE_L), SHUT_R - mid(2, EYE_R)
print("eye shift", dl, dr)
lines = []
for k, n in enumerate(NAMES):
    row = []
    for part, box, sh in (("l", EYE_L, dl), ("r", EYE_R, dr), ("m", YAWN if n == "yawn" else MOUTH, np.zeros(2))):
        p, off = cut(at[k], box, part != "m")
        lo, sz = save(f"{n}_{part}", p, off, sh)
        row.append(f'"{part}": [preload("res://art/face/{n}_{part}.png"), Rect2({lo[0]:.0f}, {lo[1]:.0f}, {sz[0]:.0f}, {sz[1]:.0f})]')
    lines.append(f'\t"{n}": {{{", ".join(row)}}},')
open(f"{out}/face_art.gd", "w").write("""class_name FaceArt
## 由 tools/curve/prep_faces.py 生成，不要手改。Canva 画的表情（照我的四格图）：l = 左眼、r = 右眼、m = 嘴。
## 位置从鼻子算。撑着、快睡着、睡着嘴微张、梦里偷笑、愣住、大哈欠、哈欠后泪眼、放松。
const FACES := {
""" + "\n".join(lines) + "\n}\n")
