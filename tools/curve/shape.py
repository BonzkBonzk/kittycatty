#!/usr/bin/env python3
"""身形检查：每一格都跟「我点过头的猫」量着比，不靠 AI 的眼睛。不合格就退出 1。

  shape.py sit  <录影或图…> [--crop x0:x1] [--out 图.png] [--paw]     坐着的动作（摸头、打瞌睡、哈气…）：头可以动，头以外的身形、脖子要跟定版坐姿一样
  shape.py like <名字> <录影或图…> [--crop …] [--out …]      会变形的动作：每一格都要像 refs/<名字>.npz 里的某一格（walk run stretch sleep_*）
  shape.py head <名字> <录影或图…> [--crop …] [--out …]      只量头：耳根位置、两耳距离、头宽、头高、鼻子位置（sit stand bow；sit 和 like walk/run/stretch 会自动一起量，睡姿没有）
  shape.py learnhead <名字> <录影或图…>                      只有我说「可以」之后才用：存一种新的头（胖、瘦、小猫、老猫…）的标准
  shape.py learn <名字> <录影…> [--crop …]                   只有我说「可以」之后才用：把这段存成标准

录影 = mp4、一个放逐帧 PNG 的文件夹、或单张图。并排的对比片用 --crop 只留猫那一边。
呼吸、重心移动、一点弹性会放行；上限 = 我说可以的打瞌睡、走路、跑步实际量到的 + 一点余地。
量不出来的：美不美、可不可爱、表情对不对。那些照 skill cat-animation-review 盲看，要附 --out 那张图（左边是定版）。"""
import sys, os, glob, json, argparse, cv2, numpy as np
REFS = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'refs')
FPS = 10
# ---- 坐姿：坐标 = refs/sit.png 的像素 ----
HEAD = np.array([[318, 300], [345, 280], [400, 262], [490, 262], [545, 285], [590, 400], [575, 468], [530, 500], [420, 505], [340, 488], [265, 440], [262, 340]])     # 头的轮廓（不含耳朵，耳朵会动）
HEAD_ALL = np.array([[250, 220], [590, 220], [600, 400], [590, 480], [530, 510], [420, 515], [335, 505], [255, 455], [245, 340]], float)
HC, BC, SHOULDER = (425., 385.), (300., 640.), np.array([400., 570.])
HEAD_W = 320.                     # 头宽，下面的距离都用它换算成 %
BODY_X = 128                      # 左边是尾巴，尾巴可以摇，不量
#            名字            下限  上限   定版打瞌睡量到
SIT = {'neck': ('脖子长度 %', 68, 106),      # 71–105；被退回的摸头 111
       'back': ('头往后缩 %', -99, 6),       # 2；被退回的怕生 17（胸口会凸出来）
       'fwd':  ('头往前伸 %', -99, 11),      # 8；被退回的摸头 13–16
       'bulge': ('身体凸出去 %', 0, 4.0),    # 3.0
       'dent': ('身体凹进去 %', 0, 7.0),     # 6.2
       'area': ('身体面积 %', 95, 105)}      # 98–101
LIKE = 9.0                        # 跟定版最像的那一格差多少 %（自己跟自己：3 以下；撑出来的胖猫 15）
DIFF = 2                          # 连续几格不合格才算（一格可能是量错）

def lines(im, th=50):             # 描边是棕色：红比蓝多很多（背景 21–32、身体 33）
    a = im.astype(np.int16); return ((a[..., 2] - a[..., 0]) > th).astype(np.uint8)
def finger(im):                   # 录影里画的蓝色手指圆点：不是猫，那块不量
    a = im.astype(np.int16); b = ((a[..., 0] - a[..., 2]) > 8).astype(np.uint8)
    return cv2.dilate(b, np.ones((5, 5), np.uint8)) if b.sum() > 150 else b * 0
def sil(im):
    """猫的剪影：从画面边上往里灌水，碰到描边就停。描边有缺口会灌进去（面积突然变小），所以几种补法都试，用补得最少、又没有漏的那一种。"""
    b = finger(im); got = []
    for th, k in ((50, 7), (50, 13), (42, 11), (38, 11), (38, 25)):
        m = cv2.copyMakeBorder(cv2.morphologyEx(cv2.copyMakeBorder(lines(im, th) | b, k, k, k, k, cv2.BORDER_CONSTANT), cv2.MORPH_CLOSE, np.ones((k, k), np.uint8)), 1, 1, 1, 1, cv2.BORDER_CONSTANT)
        cv2.floodFill(m, None, (0, 0), 2)
        s = cv2.morphologyEx((m != 2).astype(np.uint8)[k+1:-k-1, k+1:-k-1], cv2.MORPH_OPEN, np.ones((5, 5), np.uint8))
        n, lb, st, _ = cv2.connectedComponentsWithStats(s)
        if n > 1: j = 1 + st[1:, 4].argmax(); got.append((int(st[j, 4]), lb == j))
    if not got: return None, b
    s = next(s for a, s in got if a > .9 * max(got, key=lambda g: g[0])[0]).astype(np.uint8)
    c = max(cv2.findContours(s, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE)[0], key=len)
    return (s if s.sum() > .55 * cv2.contourArea(cv2.convexHull(c)) else None), b

def load(paths, crop):
    o = []
    cut = lambda im: im if crop is None else im[:, crop[0]:crop[1]]
    for p in paths:
        if os.path.isdir(p):
            f = sorted(glob.glob(p + '/*.png')); f = f[::3] if len(f) > 60 else f       # 录影文件夹是 30 fps
            o += [(os.path.basename(x)[:-4], cut(cv2.imread(x))) for x in f]
        elif p.lower().endswith(('.mp4', '.webm', '.mov')):
            c = cv2.VideoCapture(p); step = max(1., c.get(cv2.CAP_PROP_FPS) / FPSS[0]); i, nx = 0, 0.
            while True:
                ok, im = c.read()
                if not ok: break
                if i >= nx: o.append((f'{i / c.get(cv2.CAP_PROP_FPS):.1f}秒', cut(im))); nx += step
                i += 1
        else:
            im = cv2.imread(p)
            if im is None: sys.exit('打不开：' + p)
            o.append((os.path.basename(p), cut(im)))
    if not o: sys.exit('没有画面可以量')
    y = np.where(lines(o[0][1]).any(1))[0]                       # 手机尺寸的猫太小，放大两倍再量，补缺口才不会连脚缝也补掉
    return [(n, cv2.resize(i, None, fx=2, fy=2, interpolation=cv2.INTER_CUBIC)) for n, i in o] if len(y) and np.ptp(y) < 380 else o
FPSS = [FPS]

# ---------------- sit ----------------
def poly(p):
    m = np.zeros((860, 720), np.uint8); cv2.fillPoly(m, [np.int32(p)], 1); return m
half = lambda m, f: cv2.resize(m, None, fx=.5, fy=.5, interpolation=f)
def lmap(im): return cv2.GaussianBlur(half(lines(im).astype(np.float32), cv2.INTER_AREA), (0, 0), 1.6)

class Sit:
    def __init__(s):
        s.ref = cv2.imread(REFS + '/sit.png'); s.L = lmap(s.ref); s.rs = sil(s.ref)[0]
        h = poly(HEAD); cv2.ellipse(h, (470, 400), (95, 75), 0, 0, 360, 0, -1)          # 五官会动，只认头的外形
        s.hm = half(h, cv2.INTER_NEAREST).astype(np.float32)
        s.bm = half(poly([[125, 560], [125, 725], [500, 725], [500, 600], [440, 560]]), cv2.INTER_NEAREST).astype(np.float32)
        s.keep = poly([[BODY_X, 860], [BODY_X, 300], [720, 300], [720, 860]])
        s.dout, s.din = cv2.distanceTransform(1 - s.rs, cv2.DIST_L2, 5), cv2.distanceTransform(s.rs, cv2.DIST_L2, 5)
    def match(s, F, m, ang, k, c, at=None):      # at = 大概在哪；只在附近找，快很多，也不会认到别的地方去
        M = cv2.getRotationMatrix2D((c[0] / 2, c[1] / 2), -ang, k); hw = int(190 * k); M[:, 2] += [hw - c[0] / 2, hw - c[1] / 2]
        T = cv2.warpAffine(s.L, M, (2 * hw, 2 * hw)); m = (cv2.warpAffine(m, M, (2 * hw, 2 * hw)) > .5).astype(np.float32)
        y, x = np.where(m); box = np.s_[y.min():y.max() + 1, x.min():x.max() + 1]; P = 60; ox = oy = 0
        G = cv2.copyMakeBorder(F, P, P, P, P, cv2.BORDER_CONSTANT)
        if at is not None:
            w = int(62 * k); ox, oy = (max(0, int(at[i] / 2 + P - hw + q - w)) for i, q in ((0, x.min()), (1, y.min()))); G = G[oy:oy + 2 * w + np.ptp(y) + 1, ox:ox + 2 * w + np.ptp(x) + 1]
        if G.shape[0] < T[box].shape[0] or G.shape[1] < T[box].shape[1]: return 0., 0, 0, ang, k      # 放得比画面还大
        r = cv2.matchTemplate(G, T[box], cv2.TM_CCORR_NORMED, mask=m[box])
        r[~np.isfinite(r) | (r > 1.001)] = 0; _, v, _, l = cv2.minMaxLoc(r)
        return v, 2 * (l[0] + ox - P + hw - x.min()), 2 * (l[1] + oy - P + hw - y.min()), ang, k
    def best(s, F, m, c, angs, ks, at=None): return max(s.match(F, m, a, k, c, at) for a in angs for k in ks)
    def scale(s, im):
        F = lmap(im); b = s.best(F, s.bm, BC, [0], np.arange(.4, 1.9, .05)); return s.best(F, s.bm, BC, [0], b[4] + np.arange(-.04, .045, .01))[4]
    def measure(s, im, k, paw=False):
        F = lmap(im); b = s.best(F, s.bm, BC, [0], [k]); at = [b[1] + (HC[0] - BC[0]) * k, b[2] + (HC[1] - BC[1]) * k]
        h = s.best(F, s.hm, HC, range(-24, 26, 6), [k], at); h = s.best(F, s.hm, HC, [h[3] + d for d in (-4, -2, 0, 2, 4)], [k], at)
        d = np.array([(h[1] - b[1]) / k - (HC[0] - BC[0]), (h[2] - b[2]) / k - (HC[1] - BC[1])])
        n = cv2.warpAffine(im, np.float32([[1/k, 0, BC[0] - b[1]/k], [0, 1/k, BC[1] - b[2]/k]]), (720, 860), borderValue=tuple(map(int, im[3, 3])), flags=cv2.INTER_AREA)
        sl, fin = sil(n)
        if sl is None or min(b[0], h[0]) < .6: return None, n
        a = np.radians(h[3]); R = np.array([[np.cos(a), -np.sin(a)], [np.sin(a), np.cos(a)]])
        K = np.ones((9, 9), np.uint8); z = s.keep * (1 - cv2.dilate(poly(HEAD_ALL) | poly((HEAD_ALL - HC) @ R.T + HC + d), K)) * (1 - cv2.dilate(fin, K))
        if paw: z[500:, 400:] = 0
        op = lambda m: cv2.morphologyEx(m, cv2.MORPH_OPEN, np.ones((5, 5), np.uint8))
        neck = np.linalg.norm(np.array(HC) + d - SHOULDER) / np.linalg.norm(np.array(HC) - SHOULDER)
        # 往前伸：低头时头自然会往前，不算；所以往前的量扣掉往下的一半
        return {'neck': neck * 100, 'back': -d[0] / HEAD_W * 100, 'fwd': (d[0] - max(0, d[1]) / 2) / HEAD_W * 100,
                'bulge': (s.dout * op(sl * (1 - s.rs) * z)).max() / HEAD_W * 100, 'dent': (s.din * op(s.rs * (1 - sl) * z)).max() / HEAD_W * 100,
                'area': (sl * z).sum() / (s.rs * z).sum() * 100}, n
    def overlay(s, n):
        sl = sil(n)[0]; v = n.copy()
        if sl is not None:
            v[(sl == 1) & (s.rs == 0)] = (v[(sl == 1) & (s.rs == 0)] * .5 + np.array([60, 60, 255]) * .5).astype(np.uint8)
            v[(sl == 0) & (s.rs == 1)] = (v[(sl == 0) & (s.rs == 1)] * .5 + np.array([255, 150, 60]) * .5).astype(np.uint8)
        return v

# ---------------- head ----------------
# 单位 = 两眼距离，坐标摆正成两眼连线是水平的，所以头歪、猫大猫小都不影响。标准 = 我说可以的录影量到的最小和最大，再放一点余地
HEADREF = REFS + '/heads.json'
#         名字                余地（两眼距离的几倍）
PARTS = {'elx': ('左耳左右位置', .15), 'ely': ('左耳上下位置', .15), 'erx': ('右耳左右位置', .15), 'ery': ('右耳上下位置', .15), 'gap': ('两耳距离', .12),
         'w': ('头宽', .07), 'cl': ('眼睛到左脸边', .12), 'cr': ('眼睛到右脸边', .14), 'top': ('眼睛到头顶', .18), 'ny': ('鼻子高低', .08), 'nx': ('鼻子左右', .06)}
ALSO = {'walk': ['stand'], 'run': ['stand'], 'stretch': ['stand', 'sit', 'bow']}         # 动作用哪几种头；没写的就用同名
def head(im):
    """找眼（深色两块）、鼻和耳朵里面（粉红），量它们的位置。找不到就回 None。"""
    s, _ = sil(im)
    if s is None: return None
    a = im.astype(np.int16); b, g, r = a[..., 0], a[..., 1], a[..., 2]; H = np.ptp(np.where(s.any(1))[0])
    def blobs(m, lo):
        n, _, st, ct = cv2.connectedComponentsWithStats(m.astype(np.uint8)); return [(ct[i], st[i, 4]) for i in range(1, n) if st[i, 4] >= lo * H * H]
    eyes = [c for c, _ in blobs((r < 150) & (b < 110) & (s > 0), 1.2e-4)]
    pink = blobs(cv2.morphologyEx(((r > 225) & (r - g > 32) & (abs(b - g) < 22) & (s > 0)).astype(np.uint8), cv2.MORPH_OPEN, np.ones((3, 3), np.uint8)), 2e-4)
    for l in sorted(eyes, key=lambda c: c[1]):
        for q in eyes:
            d = q - l; u = np.hypot(*d)
            if not .12 * H < d[0] < .4 * H or abs(d[1]) > .6 * d[0]: continue
            e, m = d / u, (l + q) / 2; n = np.array([-e[1], e[0]]); P = [((c - m) @ e / u, (c - m) @ n / u, z / u / u) for c, z in pink]
            nose = [p for p in P if abs(p[0]) < .35 and .03 < p[1] < .45 and p[2] < .05]; ear = [p for p in P if p[1] < -.15 and p[2] > .02]
            L, R = [p for p in ear if p[0] < -.4], [p for p in ear if p[0] > .1]
            if not (nose and L and R): continue
            nose, L, R = min(nose, key=lambda p: p[1]), max(L, key=lambda p: p[2]), max(R, key=lambda p: p[2]); k = 60 / u; A = np.array([e * k, n * k])
            M = np.float32(np.hstack([A, (180 - A @ m)[:, None]])); w = lambda x: cv2.warpAffine(x * 255, M, (360, 360), flags=cv2.INTER_AREA) > 127; body, ln = w(s), w(lines(im))
            le, ri = [], []
            for y in range(144, 168):                                        # 眼睛上面一点的几行：左边找第一条毛边的线（身体可能接在后面），右边找轮廓
                x = np.where(ln[y, :108])[0]; z = np.where(~body[y, 180:])[0]
                le.append(180 - x[-1] if len(x) else np.nan); ri.append(z[0] if len(z) else np.nan)
            if np.isnan(le).all() or np.isnan(ri).all(): return None
            cl, cr = np.nanmedian(le) / 60, np.nanmedian(ri) / 60
            return {'elx': L[0], 'ely': L[1], 'erx': R[0], 'ery': R[1], 'gap': R[0] - L[0], 'w': cl + cr, 'cl': cl, 'cr': cr, 'top': (180 - np.where(body[:, 180])[0].min()) / 60, 'ny': nose[1], 'nx': nose[0], 'u': u}
    return None
def do_head(names, fr, out=None):
    ref = json.load(open(HEADREF)); no = [n for n in names if n not in ref]
    if no: return say(False, '头', f'没有「{no[0]}」的头部标准（有：{" ".join(ref)}）。新体型要等我说可以才 learnhead，之前只能写「头没量过」')
    F = [head(im) for _, im in fr]; ok = [i for i, f in enumerate(F) if f]
    good = say(len(fr) - len(ok) <= len(fr) * .1, '认得出头', f'{len(fr) - len(ok)}/{len(fr)} 格找不到眼、鼻、耳朵')
    if not ok: return False
    def over(f, n): return {k: max(ref[n][k][0] - PARTS[k][1] - f[k], f[k] - ref[n][k][1] - PARTS[k][1]) for k in PARTS}
    V = []; N_ = []
    for i in ok: n = min(names, key=lambda n: max(v / PARTS[k][1] for k, v in over(F[i], n).items())); N_.append(n); V.append(over(F[i], n))
    worst = []
    for k, (name, tol) in PARTS.items():
        v = np.array([x[k] for x in V]); j = int(v.argmax()); bad = v > 0; f = F[ok[j]]; lo, hi = ref[N_[j]][k]
        if runs(bad): good = say(False, name, f'量到 {f[k]:.2f}，要在 {lo - tol:.2f} 到 {hi + tol:.2f}（单位：两眼距离），{bad.sum()}/{len(v)} 格超过，最离谱 {fr[ok[j]][0]}'); worst.append(ok[j])
    if good: say(True, '头', f'耳朵、头宽、头高、五官位置都在标准内（{"、".join(sorted(set(N_)))}）')
    if out:
        H = REFS + f'/head_{names[0]}.png'; sheet(out, cv2.imread(H if os.path.exists(H) else REFS + '/sit.png'), [fr[i][1] for i in (list(dict.fromkeys(worst)) or ok[::max(1, len(ok) // 3)])[:4]])
    return good

def runs(bad):                    # 有没有连着 DIFF 格不合格（图只有一两张时，一格就算）
    need = DIFF if len(bad) >= 5 else 1; c = m = 0
    for b in bad: c = c + 1 if b else 0; m = max(m, c)
    return m >= need
def say(ok, name, info): print(('合格  ' if ok else '不合格') + '  ' + name + '：' + info); return ok
def sheet(out, ref, items):       # 定版 | 最离谱的几格。红 = 多出来，蓝 = 少掉
    H = 420; fit = lambda i: cv2.resize(i, (int(i.shape[1] * H / i.shape[0]), H), interpolation=cv2.INTER_AREA)
    os.makedirs(os.path.dirname(os.path.abspath(out)), exist_ok=True); cv2.imwrite(out, np.hstack([fit(ref), np.full((H, 8, 3), 60, np.uint8)] + [fit(i) for i in items])); print('对照图（最左 = 定版）：' + out)

def do_sit(fr, out, paw=False):
    S = Sit(); ks = [S.scale(im) for _, im in fr[::max(1, len(fr) // 4)]]; k = float(np.median(ks))
    R = [S.measure(im, k, paw) for _, im in fr]; ok = [i for i, r in enumerate(R) if r[0]]; ng = len(fr) - len(ok)
    good = say(ng <= len(fr) * .1, '认得出坐着的猫', f'{ng}/{len(fr)} 格对不上定版的头或身体' + ('（不是坐姿就改用 like）' if ng else ''))
    worst = {}
    for q, (name, lo, hi) in SIT.items():
        v = np.array([R[i][0][q] for i in ok])
        if not len(v): break
        over = np.maximum(v - hi, lo - v); j = int(over.argmax()); bad = over > 0
        if not say(not runs(bad), name, f'{v.min():.0f} 到 {v.max():.0f}（要在 {"" if lo == -99 else f"{lo:g} 到 "}{hi:g} 以内），{bad.sum()}/{len(v)} 格超过' + (f'，最离谱 {fr[ok[j]][0]}' if bad.any() else '')): good = False; worst[ok[j]] = 1
    good = do_head(['sit'], fr) and good
    if out: sheet(out, S.ref, [S.overlay(R[i][1])[150:760] for i in (list(worst) or ok[::max(1, len(ok) // 4)])[:5]] if ok else [im for _, im in fr[:3]])
    return good

# ---------------- like ----------------
N = 160
def norm(s):
    y, x = np.where(s); k = 60 / np.sqrt(len(x)); return cv2.warpAffine(s * 255, np.float32([[k, 0, N/2 - k * x.mean()], [0, k, N/2 - k * y.mean()]]), (N, N), flags=cv2.INTER_AREA)
def do_like(name, fr, out):
    f = f'{REFS}/{name}.npz'
    if not os.path.exists(f): sys.exit(f'没有「{name}」的标准。有的：' + ' '.join(sorted(os.path.basename(p)[:-4] for p in glob.glob(REFS + '/*.npz'))) + '\n新姿势没有标准 = 不能说「自动检查合格」，要盲看 + 跟定版并排。我说可以之后再 learn。')
    L = np.unpackbits(np.load(f)['s'], axis=-1).astype(np.float32); v = []; ref = []
    for _, im in fr:
        s = sil(im)[0]
        if s is None: v.append(np.nan); ref.append(0); continue
        q = (norm(s) > 127).astype(np.float32); i = int(np.abs(L - q).sum((1, 2)).argmin()); ref.append(i)
        v.append(min(np.abs(np.roll(q, (a, b), (0, 1)) - L[i]).sum() for a in range(-2, 3) for b in range(-2, 3)) / 36.)
    v = np.array(v); ng = int(np.isnan(v).sum()); w = np.nan_to_num(v)
    good = say(ng <= len(v) * .1, '找得到猫的轮廓', f'{ng}/{len(v)} 格找不到'); bad = w > LIKE; j = int(w.argmax())
    good &= say(not runs(bad), f'每一格都像定版「{name}」', f'中位 {np.median(w):.1f}%，最大 {w.max():.1f}%（上限 {LIKE:g}），{bad.sum()}/{len(v)} 格超过' + (f'，最离谱 {fr[j][0]}' if bad.any() else ''))
    hs = ALSO.get(name, [name])
    if all(n in json.load(open(HEADREF)) for n in hs): good = do_head(hs, fr) and good
    else: print('没量  头：没有这种头的标准，耳朵和五官要放大跟定版并排看')
    if out:
        top = sorted(range(len(v)), key=lambda i: -w[i])[:1] if len(v) < 5 else [int(x) for x in np.argsort(-w)[[0, len(v) // 10, len(v) // 4]]]
        g = lambda m: cv2.cvtColor(cv2.resize((255 - m * 90).astype(np.uint8), (420, 420)), cv2.COLOR_GRAY2BGR); it = []
        for i in top:
            s = sil(fr[i][1])[0]
            if s is None: it.append(fr[i][1]); continue
            q = norm(s) > 127; r = L[ref[i]] > 0; m = np.full((N, N, 3), 255, np.uint8); m[q & r] = 215; m[q & ~r] = (90, 90, 255); m[r & ~q] = (255, 150, 60); it += [fr[i][1], m]
        sheet(out, g(L[ref[top[0]]]), it)
    return good

if __name__ == '__main__':
    a = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter); a.add_argument('mode', choices=['sit', 'like', 'head', 'learn', 'learnhead']); a.add_argument('paths', nargs='+'); a.add_argument('--crop'); a.add_argument('--out'); a.add_argument('--paw', action='store_true', help='sit：会举前爪的动作，胸口以下的前腿不量')
    o = a.parse_args(); crop = tuple(map(int, o.crop.split(':'))) if o.crop else None; P = o.paths
    if o.mode == 'sit': ok = do_sit(load(P, crop), o.out, o.paw)
    else:
        if len(P) < 2: sys.exit('要写标准的名字，再写录影')
        FPSS[0] = 30 if P[0] == 'run' and o.mode == 'learn' else FPS          # 跑很快，标准要存密一点
        fr = load(P[1:], crop)
        if o.mode == 'learnhead':
            F = [f for f in (head(im) for _, im in fr) if f]; ref = json.load(open(HEADREF)) if os.path.exists(HEADREF) else {}
            if not F: sys.exit('找不到眼、鼻、耳朵，没有存')
            ref[P[0]] = {k: [round(float(np.percentile([f[k] for f in F], q)), 3) for q in (2, 98)] for k in PARTS}
            json.dump(ref, open(HEADREF, 'w'), indent=1); print(f'存了头部标准「{P[0]}」（{len(F)}/{len(fr)} 格）'); sys.exit()
        if o.mode == 'learn':
            s = [x for x in (sil(im)[0] for _, im in fr) if x is not None]; u = []
            for q in (norm(x) > 127 for x in s):                              # 几乎一样的格不重复存
                if not u or min(np.abs(q ^ r).sum() for r in u) > 54: u.append(q)
            np.savez_compressed(f'{REFS}/{P[0]}.npz', s=np.packbits(np.array(u), axis=-1)); print(f'存了 {len(u)} 格 → refs/{P[0]}.npz（{len(fr) - len(s)} 格找不到轮廓）'); sys.exit()
        ok = do_like(P[0], fr, o.out) if o.mode == 'like' else do_head([P[0]], fr, o.out)
    print('身形检查合格（只代表身形没变，不代表好看）' if ok else '身形检查不合格：不要交'); sys.exit(not ok)
