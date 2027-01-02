"""把坐着的猫贴到趴着的图上（由 skin.sh 叫）：skin.py <趴着的图> <坐着的截图> <记录> <cat_eat.gd> <输出>
趴着的图上每一点，用 cat_eat.gd 的 _bent 算出换图那一刻它在坐着的猫的哪里，把那里的颜色拿过来。只有藏在头后面的肩膀保留原来的图。"""
import sys, re, json, numpy as np, cv2
old, shot, log, gd, out = sys.argv[1:]
g = open(gd).read(); num = lambda t: [float(x) for x in re.findall(r'-?\d+\.?\d*', t)]
val = lambda n: num(re.search(r'const ' + n + r'\b[^=]*:?=\s*(.*)', g)[1].split('#')[0].replace('Vector2', ''))
EDGE, MID, TAIL, TS = np.array(val('EDGE')), np.array(val('MID')), np.array(val('TAIL')), np.array(val('TAIL_SIT'))
R = num(re.search(r'"eat_body": Rect2\(([^)]*)', g)[1])
sh = np.array(json.loads(re.search(r'SKIN (.*)', open(log, errors='ignore').read())[1]))
a = cv2.imread(old, -1).astype(np.float32); s = cv2.imread(shot, -1).astype(np.float32); h, w = a.shape[:2]
ss = lambda lo, hi, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - lo) / (hi - lo), 0, 1))
def bent(x, y):
    vx, vy = x - MID[0], y - MID[1]; r = np.hypot(vx, vy); t = np.mod(np.arctan2(vy, vx) - np.pi / 2, 2 * np.pi)
    k = np.interp(t, sh[:, 0], sh[:, 1]); e = np.interp(t / (2 * np.pi) * len(EDGE), np.arange(len(EDGE) + 1), np.append(EDGE, EDGE[0]))
    m = 1 + (k - 1) * ss(.35, 1, r / e); qx, qy = MID[0] + vx * m, MID[1] + vy * m
    return qx, qy + (y - qy) * ss(740, 800, y) * ss(60, 160, x), t
X, Y = np.meshgrid(R[0] + (np.arange(w) + .5) / w * R[2], R[1] + (np.arange(h) + .5) / h * R[3])
qx, qy, turn = bent(X, Y); rx, ry, _ = bent(np.array([TAIL[0]]), np.array([TAIL[1]])); tail = ss(4, 34, TAIL[0] - X)
qx += (X + rx - TAIL[0] + TS[0] - qx) * tail; qy += (Y + ry - TAIL[1] + TS[1] - qy) * tail
s = cv2.morphologyEx(s, cv2.MORPH_CLOSE, np.ones((5, 5)))            # 两只脚中间的小缝补起来（透明底的截图，颜色本来就乘过透明度）
new = cv2.remap(s, ((qx - 60) * 1.5 + s.shape[1] / 2 - .5).astype(np.float32), ((qy - 560) * 1.5 + s.shape[0] / 2 - .5).astype(np.float32), cv2.INTER_CUBIC, borderValue=0)
a[..., :3] *= a[..., 3:] / 255
nape, chin = np.pi - .02, sh[np.argmax(sh[:, 0] > 4), 0]
keep = (ss(nape - .22, nape - .02, turn) * (1 - ss(chin + .02, chin + .12, turn)) * ss(150, 200, np.hypot(X - MID[0], Y - MID[1])))[..., None]          # 头后面那一块
o = new * (1 - keep) + a * keep; al = np.clip(o[..., 3:], 0, 255); o[..., :3] = o[..., :3] / np.maximum(al / 255, 1e-3)
cv2.imwrite(out, np.dstack([np.clip(o[..., :3], 0, 255), al]).astype(np.uint8))
# 低头以后下巴和盆中间只看得到胸口这一小块，深色的胸毛会像一根棍子撑在那里：另外画一块没有那几笔的，头低下去时盖上来（cat_eat.gd 的 eat_chest）
q = cv2.imread(out, -1); P = np.array([(398, 400), (470, 300), (540, 240), (620, 165), (660, 50), (692, 50), (688, 170), (650, 275), (590, 350), (548, 425), (505, 500), (440, 530), (428, 490)]) / 2.2 + (850, 380)
m = np.zeros(q.shape[:2], np.uint8); cv2.fillPoly(m, [np.int32(P)], 255)
c = np.full_like(q[..., :3], 0); c[:] = np.median(q[455:495, 1040:1075, :3].reshape(-1, 3), 0)          # 旁边胸口的淡影子色
cv2.imwrite(out.replace('eat_body', 'eat_chest'), np.dstack([c, cv2.GaussianBlur(m, (0, 0), 3)]))
