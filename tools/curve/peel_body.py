"""瘦、胖、小猫、老猫：照 bodies.py 描的线，把各自的原图剥成跟庭院中猫（peel.py）一样的部件，写 godot/curve_art_<名字>.gd 和 art/curve_<名字>/。
   两眼距离对齐中猫，所以脸、表情、动作全部共用；坐、趴低的描线在 poses.py。
   用法：python3 tools/curve/peel_body.py <thin|fat|kitten|old> [描线预览.jpg]，再 --import。"""
import sys, re, os, shutil, tempfile, cv2, numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from bodies import BODIES
from poses import POSES
n = sys.argv[1]; B = BODIES[n]; H = os.path.dirname(os.path.abspath(__file__)); G = H + '/../../godot/'
src = open(H + '/peel.py').read()
exec(src[:src.index('SET = {}')])                             # peel()、smooth()、sample()… 用同一份，不另写
z, ox, oy = B['at']; full = lambda q: np.array(q, float) * z + (ox, oy); J = lambda q: ' '.join('%g,%g' % tuple(p) for p in full(q))
im = cv2.imread(A + f"src/soft_{n}{'_walk' if n in ('thin', 'fat') else ''}.png").astype(np.float32); hh, ww = im.shape[:2]
x0, x1, y0, y1 = B['fur']; im = (im * (np.float32([224, 239, 253]) / np.median(im[y0:y1, x0:x1].reshape(-1, 3), 0))).clip(0, 255); fur = np.float32([224, 239, 253])
e0, e1 = np.array(B['eyes'], float); K = 193.5 / np.hypot(*(e1 - e0)); ORG = {'st': tuple((e0 + e1) / 2 - (np.array([795.9, 308.7]) + CAT) / K)}
OUTDIR = G + f'art/curve_{n}/'; os.makedirs(OUTDIR, exist_ok=True); A = tempfile.mkdtemp() + '/'

# ---- 猫的外形；五官和胡须擦掉 ----
g = cv2.GaussianBlur(im, (0, 0), 1.2); w = np.zeros((hh + 2, ww + 2), np.uint8); w[1:-1, 1:-1] = cv2.morphologyEx(((g[..., 2] - g[..., 0]) > 42).astype(np.uint8), cv2.MORPH_CLOSE, np.ones((7, 7)))
m = np.zeros((hh, ww), np.uint8); cv2.floodFill(m, w, (3, 3), 255); cat = (m == 0).astype(np.uint8); l, lb, st, _ = cv2.connectedComponentsWithStats(cat); cat = (lb == 1 + st[1:, 4].argmax()).astype(np.uint8)
bg = np.median(im[:40].reshape(-1, 3), 0)
if B.get('wipe'):                                               # 长胡须：沿着线补回底下的颜色
    k = np.zeros((hh, ww), np.uint8)
    for a, c, b in B['wipe']:
        t = np.linspace(-.02, 1.02, 60)[:, None]; a, c, b = full(a), 2 * full(c) - (full(a) + full(b)) / 2, full(b)
        cv2.polylines(k, [np.int32((1-t)**2 * a + 2*t*(1-t) * c + t**2 * b)], False, 255, 70)
    tan = (im[..., 2] - im[..., 1] < 34) & (im[..., 2] - im[..., 0] > 38); k = cv2.dilate(((k > 0) & tan).astype(np.uint8), np.ones((9, 9)))      # 胡须偏灰黄，描边偏红棕
    im = cv2.inpaint(im.astype(np.uint8), k, 9, cv2.INPAINT_TELEA).astype(np.float32)
hole = np.zeros((hh, ww), np.uint8)
for x, y, rx, ry in B['erase']: x, y = full((x, y)); cv2.ellipse(hole, (int(x), int(y)), (int(rx * z), int(ry * z)), 0, 0, 360, 255, -1)
hs = cv2.GaussianBlur(hole, (0, 0), 6).astype(np.float32) / 255; edge = cv2.erode(cat, np.ones((3, 3)), iterations=14) == 0       # 靠边的描边不擦
hs = np.where(edge & ((im[..., 2] - im[..., 0]) > 40), 0, hs * (hs > .02)); dark = cv2.dilate(((im[..., 2] - im[..., 0]) > 40).astype(np.uint8), np.ones((9, 9)))
ok = ((hs < .01) & (dark == 0) & (cat > 0)).astype(np.float32); s = lambda x: cv2.resize(x, (ww // 8, hh // 8), interpolation=cv2.INTER_AREA)
b = cv2.resize(cv2.GaussianBlur(s(im * ok[..., None]), (0, 0), 9) / (cv2.GaussianBlur(s(ok), (0, 0), 9)[..., None] + 1e-4), (ww, hh), interpolation=cv2.INTER_CUBIC)
hs = np.clip(hs * 1.6, 0, 1)[..., None]; im = im * (1 - hs) + b * hs
if B['bold']: im = cv2.erode(im.astype(np.uint8), cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (B['bold'],) * 2)).astype(np.float32); cat = cv2.dilate(cat, np.ones((3, 3)), iterations=B['bold'] // 2)
if B.get('redraw'):
    k = np.zeros((hh, ww), np.uint8); cv2.fillPoly(k, [np.int32(full(B['redraw']['area']))], 255); k = cv2.GaussianBlur(k, (0, 0), 9)[..., None] / 255.; im = im * (1 - k) + fur * k
    for pts, w0, w1, a0, a1 in B['redraw']['lines']:              # 一条连着的线，越来越细、越来越淡
        q = smooth(full(pts))[0]; k = np.zeros((hh, ww), np.float32); t = np.linspace(0, 1, len(q))
        for p, u in zip(q[::-1], t[::-1]): cv2.circle(k, tuple(int(v * 16) for v in p), int(8 * z * (w0 + (w1 - w0) * u)), float(a0 + (a1 - a0) * u), -1, cv2.LINE_8, 4)
        k = cv2.GaussianBlur(k, (0, 0), 2)[..., None]; im = im * (1 - k) + np.float32([118, 158, 212]) * k
im = im.astype(np.float32); al = cv2.GaussianBlur(cat.astype(np.float32), (0, 0), 1.0)

# ---- 轮廓一圈 ----
SET = {}; keep = im
for k, (pts, depth, kw) in B['parts'].items():
    im = cv2.morphologyEx(keep, cv2.MORPH_OPEN, np.ones((9, 9))) if k in ('ff', 'hf') else keep       # 远侧脚：趾缝旁的白边去掉
    SET[k] = peel(k, J(pts), -1, depth, **kw); shutil.copy(A + f'p_{k}.png', OUTDIR)
for k, a, b, side in B.get('tidy', []):
    q = cv2.imread(A + f'p_{k}.png', -1); kk = OUT - np.arange(q.shape[0]) / S; i0, i1 = (int(np.interp(x, range(len(SET[k][1])), SET[k][1]) * q.shape[1]) for x in (a, b))
    if side == 'out': q[kk > 6, i0:i1, 3] = 0
    else:
        w = np.linspace(0, 1, i1 - i0)[None, :, None]; j = kk < -9; q[j, i0:i1] = q[j, i0:i0+1] * (1 - w) + q[j, min(i1, q.shape[1] - 1)][:, None] * w
    cv2.imwrite(OUTDIR + f'p_{k}.png', q)
    cv2.imwrite(A + f'p_{k}.png', q)
im = keep; STAND = {k: q[0] for k, q in SET.items()}; ST = (im, K)

# ---- 坐、趴低（poses.py）：近侧后脚的位置和地面对齐站姿 ----
def ear(c, r, at):                                             # 站着的两眼中间 → 头要移多少（绕脖子转 r 以后）
    N = np.array([690, 480.]); return at - N - np.array([[np.cos(r), -np.sin(r)], [np.sin(r), np.cos(r)]]) @ (c - N)
own = {}
for POSE, Q in POSES[n].items():
    im = cv2.imread(H + f"/../../godot/art/curve/src/{Q['pic']}.jpg").astype(np.float32); x0, x1, y0, y1 = Q['fur']; im = (im * (fur / np.median(im[y0:y1, x0:x1].reshape(-1, 3), 0))).clip(0, 255)
    if Q.get('bold'): im = cv2.erode(im.astype(np.uint8), cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (Q['bold'],) * 2)).astype(np.float32)
    KH, turn, eye = Q['fit']; K = KH * Q.get('body', 1); low = lambda q: max(y for _, y in q); base = np.array([Q['parts']['back'][0][12][0], low(Q['parts']['fn'][0])], float)
    ORG[POSE] = tuple(base - (np.array([STAND['back'][12][0], STAND['fn'][:, 1].max()]) + CAT) / K)
    for k, (pts, depth, kw) in Q['parts'].items():
        SET[f'{k}_{POSE}'] = peel(k, ' '.join('%g,%g' % q for q in pts), -1, depth, **kw); shutil.copy(A + f'p_{k}_{POSE}.png', OUTDIR)
    if 'hf' in Q: HFB = CX(np.array(Q['hf'], float))
    own[POSE] = (ear(np.array([795.9, 308.7]), turn, CX((eye[0], base[1])) + (0, (eye[1] - base[1]) * KH + Q.get('drop', 0))), turn)
    if len(sys.argv) > 2:
        b = im.astype(np.uint8).copy()
        for k in Q['parts']: cv2.polylines(b, [np.int32(PX(smooth(SET[f'{k}_{POSE}'][0])[0]) * 8)], False, (255, 0, 0), 3, cv2.LINE_AA, 3)
        cv2.imwrite(sys.argv[2].replace('.jpg', f'_{POSE}.jpg'), b)
POSE = 'st'; im, K = ST
if len(sys.argv) > 2:
    b = im.astype(np.uint8).copy()
    for p in STAND.values():
        cv2.polylines(b, [np.int32(PX(smooth(p)[0]) * 8)], False, (255, 0, 0), 2, cv2.LINE_AA, 3)
        for i, q in enumerate(PX(p)): cv2.circle(b, tuple(int(v) for v in q), 6, (0, 0, 255), -1); cv2.putText(b, str(i), tuple(int(v) + 8 for v in q), 0, .8, (0, 120, 0), 2)
    cv2.imwrite(sys.argv[2], b)

# ---- 头 ----
exec(src[src.index('# ---- 头'):src.index("E = {'eye_l'")])
HR = (395, -60, 720, 640); mid = full([np.mean(B['chin'], 0) - (0, 120)]); mid = ' '.join('%g,%g' % tuple(q) for q in mid)
poly = head('st', (0, 0), HR, J(B['chin']), mid, ' '.join([mid] * 3), [], ' '.join([mid] * 3), 'head')
h = cv2.imread(A + 'c_head.png', -1); gx, gy = np.meshgrid(np.arange(h.shape[1]) / S2 + HR[0], np.arange(h.shape[0]) / S2 + HR[1]); q = PX(np.dstack([gx, gy])).astype(np.float32)
warp = lambda a: cv2.remap(a, q[..., 0], q[..., 1], cv2.INTER_LINEAR)
def area(polys, soft):
    a = np.zeros((hh, ww), np.uint8); [cv2.fillPoly(a, [np.int32(full(p))], 255) for p in polys]; return warp(cv2.GaussianBlur(a, (0, 0), soft)) / 255.
px = sample(np.dstack([gx, gy])); red = px[..., 2] - px[..., 0]; soft = cv2.GaussianBlur(np.clip((red - 38) / 34, 0, 1), (0, 0), .8); tm = area(B['tuft'], 6)      # 下巴的淡毛尖照原画深浅留着
h[..., :3] = np.where((tm > .02)[..., None], px.clip(0, 255), h[..., :3])
h[..., 3] = np.where(tm > .02, np.maximum(h[..., 3] * (1 - tm), np.maximum(soft * 255 * tm, np.where(red < 38, h[..., 3], 0))), h[..., 3]) * warp(al) * area([B['headbox']], 2)
cv2.imwrite(OUTDIR + 'head.png', h)
if 'low_cut' in B:
    x0, y0, x1, y1 = B['low_cut']; h[..., 3] = h[..., 3] * (1 - area([[(x0, y0), (x1, y0), (x1, y1), (x0, y1)]], 4)); cv2.imwrite(OUTDIR + 'head_low.png', h)

# ---- 写给 Godot ----
v = lambda p: ', '.join('Vector2(%.1f, %.1f)' % tuple(q) for q in p); new = {}
for k, (p, u, d) in SET.items():
    k = k.upper(); new[k] = f': Texture2D = preload("res://art/curve_{n}/p_{k.lower()}.png")'; new[k + '_PTS'] = f': Array[Vector2] = [{v(p)}]'; new[k + '_U'] = f': Array[float] = [{", ".join("%.4f" % q for q in u)}]'; new[k + '_IN'] = f' := {d}.0'
new['HEAD'] = f': Texture2D = preload("res://art/curve_{n}/head.png")'; new['HEAD_POLY'] = f': Array[Vector2] = [{v(poly)}]'; new['HEAD_RECT'] = ' := Rect2(%d, %d, %d, %d)' % HR
new['HEAD_GRID'] = f': Array[Vector2] = [{v([(HR[0] + HR[2] * x / 16, HR[1] + HR[3] * y / 16) for y in range(17) for x in range(17)])}]'
for q, Q in (('SIT', 'sit'), ('BOW', 'bow')):                      # 头跟站着是同一颗
    new[f'HEAD_{q}'] = new['HEAD']; new[f'HEAD_GRID_{q}'] = new['HEAD_GRID']; new[f'HEAD_POLY_{q}'] = new['HEAD_POLY']; new[f'HEAD_{q}_AT'] = ' := Vector2(%.1f, %.1f)' % tuple(own[Q][0])
if 'low_cut' in B: new['HEAD_BOW'] = new['HEAD'].replace('head.png', 'head_low.png')
new['HEAD_SIT_ROT'] = ' := %.3f' % own['sit'][1]; x5 = lambda k: SET[k][0][5]
paw = {'FN': (x5('fn_sit') - x5('fn')) * (1, 0), 'FF': (x5('ff_sit') - x5('ff')) * (1, 0), 'HF': np.array([SET['back'][0][12][0] - 23 - x5('hf')[0], 0])}      # 坐着时脚在哪（跟站着比，地面同一条线）；远侧后脚藏在身体后面
g = (x5('fn_bow') - x5('fn'))[0] / 274                             # 前脚伸出去多远（中猫 1）
new['HF_BOW_PTS'] = f': Array[Vector2] = [{v(HFB)}]'
P = SET['back'][0]; fmt = lambda x: '[' + ', '.join(f'preload("res://art/curve_{n}/{i}.png")' if isinstance(i, str) else fmt(i) for i in x) + ']' if isinstance(x, list) and x and isinstance(x[0], (str, tuple)) else 'Vector2(%.1f, %.1f)' % tuple(x) if isinstance(x, (tuple, np.ndarray)) else '{' + ', '.join(f'"{a}": {fmt(b)}' for a, b in x.items()) + '}' if isinstance(x, dict) else str(x).lower() if isinstance(x, bool) else repr(x)
body = dict(B['body'], ankle=(P[10] + P[15]) / 2, foot=round(float(SET['fn'][0][5][1]), 1), reach=round(float(g), 3), hind=round(float((HFB - SET['hf'][0])[5, 0]), 1), bow_turn=own['bow'][1], sit_paws={k: tuple(q) for k, q in paw.items()}); face = {}
if B.get('wipe'):                                               # 胡须改由 cat_face.gd 画：单位 D = 208，原点两眼中间，头的倾斜先转正
    r = .095; R2 = np.array([[np.cos(r), -np.sin(r)], [np.sin(r), np.cos(r)]]); f = lambda p: R2 @ ((full(p) - (e0 + e1) / 2) * K / 208)
    face = dict(grin=1.0, calm=1.0, whiskers=[[f(a), 2 * f(c) - (f(a) + f(b)) / 2, f(b)] for a, c, b in B['wipe']])
    fw = '[' + ', '.join('[' + ', '.join('Vector2(%.3f, %.3f)' % tuple(p) for p in w_) + ']' for w_ in face['whiskers']) + ']'
o = [f'class_name CurveArt{n.capitalize()}', 'extends RefCounted', '## 由 tools/curve/peel_body.py 生成，不要手改（描线在 tools/curve/bodies.py）。眼睛、嘴那些旧的零件借中猫的。']
BEDS = '"beds": {"paws": preload("res://soft_sleep_paws_kitten.tscn"), "flat": preload("res://soft_sleep_flat_kitten.tscn"), "side": preload("res://soft_sleep_side_kitten.tscn"), "belly": preload("res://soft_sleep_belly_kitten.tscn"), "tip": preload("res://soft_tip_kitten.tscn"), "tummy": preload("res://soft_tummy_kitten.tscn"), "lie": preload("res://soft_lie_kitten.tscn")}, '          # 小猫自己的其他姿势（build_sleep.gd）
o += ['const BODY := {' + f'"bed": "curl_{n}", "bed_scene": preload("res://soft_sleep_{n}.tscn"), ' + (BEDS if n == 'kitten' else '') + ', '.join(f'"{k}": {fmt(x)}' for k, x in body.items()) + (', "gap": preload("res://art/curve_old/p_back_gap.png")' if n == 'old' else '') + (f', "face": {{"grin": 1.0, "calm": 1.0, "whiskers": {fw}}}' if face else '') + '}']
for k in re.findall(r'^const (\w+)', open(G + 'curve_art.gd').read(), re.M): o.append(f'const {k}{new[k]}' if k in new else f'const {k} = CurveArt.{k}')
open(G + f'curve_art_{n}.gd', 'w').write('\n'.join(o) + '\n'); print(n, 'K %.3f' % K, body)
