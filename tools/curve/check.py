"""曲线猫自动检查：读 shots.sh 录下的真游戏画面和数据，任何一项不合格就退出 1（publish.sh 会停，不导出）。
   用法：python3 tools/curve/check.py <录影文件夹>
   量：体型有没有忽大忽小、腿有没有被拉长、踩地的脚有没有滑、线头有没有露出来、有没有跳帧、有没有出画面、引擎报错。
   量不出来的（像不像真猫、可不可爱）仍然要自己从头看一遍。"""
import sys, json, glob, os, numpy as np, cv2
D = sys.argv[1]; bad = []
log = open(D + '/log.txt', errors='ignore').read().splitlines()
fr = [json.loads(l[6:]) for l in log if l.startswith('CHECK ')]
# 画面上是谁：cat = 平常那只；run = 跑步那只；pic = 睡觉的图（后两种身体不是同一套线，身形由 shape.py like 量，这里不量）
BY = np.array([f.get('by', 'cat') for f in fr]); ALLF = fr; fr = [f for f, b in zip(fr, BY) if b == 'cat']
P = lambda l: np.array([[float(x) for x in str(p).strip('()').split(',')] for p in l])
def say(ok, name, info):
    print(('合格  ' if ok else '不合格') + '  ' + name + '：' + info)
    if not ok: bad.append(name)
errs = [l for l in log if 'ERROR' in l and 'MSAA' not in l and 'V-Sync' not in l]
say(not errs, '引擎报错', f'{len(errs)} 条 {errs[:1] or ""}')
O = np.array([1700, 1500])      # 画布够大：翻跟斗坐起来时整只转 110 度，也不会画到外面少算
def poly(*q):
    m = np.zeros((3200, 3600), np.uint8)
    for a in q: cv2.fillPoly(m, [np.int32(a + O)], 1)
    return m
area = np.array([poly(np.vstack([P(f['cat']['rump']), P(f['cat']['belly']), P(f['cat']['chest'])]), P(f['cat']['back'])).sum() for f in fr], float)
STAND = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'stand' + ('_' + os.environ['CAT_BODY'] if os.environ.get('CAT_BODY') else '') + '.json'))); area /= STAND['area']; t = np.array([f['t'] for f in fr])
PO = np.array([[1.] * 6] + STAND['pose']); MID = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'stand.json')))['pose'][0]
# 别的身形：坐着的图本来就比站着小（小猫小很多），下限照它自己坐姿跟中猫坐姿的比例放；中猫的比例是 1，上下限不变
EASE = np.minimum(1, np.array(STAND['pose'][0]) / MID); LONG = STAND.get('long', {}); TUCK = STAND.get('tuck', 0)
top_ = lambda i, lim: max(lim, PO[:, i].max() * 1.03); low_ = lambda i, lim: min(lim, PO[:, i].min() * .97)      # 上下限 = 原本的，或用户图里坐 / 趴低本身的样子再放 3%
# 打瞌睡另外算：我看过说可以的那版，睡着时肩和背会软下来，体型本来就小一点（79%）
dz = np.array([f['act'] == 'doze' for f in fr])
# 躺下、起来那一两秒：身体本来就要趴低，跟坐、站的上下限不是同一回事（下限是暂定的，用户说可以才算定）
lie = np.array([f['act'].startswith('sleep_') for f in fr]); LIE_LOW = .60
seen = np.array([f.get('seen', True) for f in fr])      # 吃饭时换成趴着的图，骨架那只没画出来，不量它的身形
for n, a, lo in (('体型', area[~dz & ~lie & seen], low_(0, .82)), ('体型（躺下、起来，暂定）', area[lie & seen], LIE_LOW), ('体型（打瞌睡）', area[dz & seen], .78 * EASE[0])):
    if len(a): say(a.min() > lo and a.max() < top_(0, 1.08), n, f'站着算 100%，整段在 {a.min()*100:.0f}%–{a.max()*100:.0f}%（要在 {lo*100:.0f}–{top_(0, 1.08)*100:.0f}）')
# 总面积会骗人（变长 + 变细 = 面积不变）：背的长度、三处身体粗细要分开量
def shape(f):
    b, u = P(f['cat']['rump']), np.vstack([P(f['cat']['belly']), P(f['cat']['chest'])]); top = b[:int(len(b) * .55)]
    return np.array([np.hypot(*np.diff(top, axis=0).T).sum()] + [np.hypot(*(u - top[int(len(top) * k)]).T).min() for k in (.15, .4, .65)])
q = np.array([shape(f) for f in fr if f.get('seen', True)]) / STAND['shape']; ts = t[seen]; lie = lie[seen]
for i, n in enumerate(('背长', '肩膀粗细', '身体中段粗细', '屁股粗细')):
    if n == '肩膀粗细' and lie.any(): say(q[lie, i].min() > LIE_LOW, '肩膀粗细（躺下、起来，暂定）', f'最细 {q[lie, i].min()*100:.0f}%（下限 {LIE_LOW*100:.0f}）')
    if n == '肩膀粗细' and not (~lie).any(): continue
    w_ = q if n != '肩膀粗细' else np.where(lie[:, None], 1, q); q_, q = q, w_
    k = np.abs(q[:, i] - 1).argmax(); lo = min(low_(i + 1, .85), .85 * EASE[i + 1])
    say(q[:, i].min() > lo and q[:, i].max() < top_(i + 1, 1.15), n, f'{q[:, i].min()*100:.0f}%–{q[:, i].max()*100:.0f}%（最离谱在 t={ts[k]:.2f}，要在 {lo*100:.0f}–{top_(i + 1, 1.15)*100:.0f}）'); q = q_
rc = [max(f['reach'].values(), default=1) for f in fr if f.get('reach')]
if rc: say(max(rc) < top_(5, 1.15), '前腿被拉长', f'肩到脚最长 {max(rc)*100:.0f}%（上限 {top_(5, 1.15)*100:.0f}）')
LIM = 1.32
for id, n in (('FN', '近侧前腿'), ('FF', '远侧前腿'), ('HF', '远侧后腿')):
    q = [P(f['cat'][id]) for f in fr]; L = np.array([np.hypot(*(a[2] - (a[0] + a[1]) / 2)) for a in q]); L /= STAND[id]; k = L.argmax()
    lim = max(LIM, LONG.get(id, 0) * (1.25 if id == 'FF' else 1.05)); say(L.max() < lim, n + '长度', f'最长 {L.max()*100:.0f}%（t={t[k]:.2f}，上限 {lim*100:.0f}）')
for id in ('HN', 'HF', 'FN', 'FF'):
    paw = np.array([P(f['cat'][id])[-1] for f in fr]); fl = np.array([f['floor'] for f in fr])
    ground = STAND['ground'][id]; w = paw[:, 0] + fl; worst = 0; start = None
    for i in range(len(w)):                         # 连续踩地的一段里，脚相对地面移动了多少
        down = paw[i, 1] > ground - 0.6 or (i and abs(paw[i, 1] - paw[i-1, 1]) < .25 and abs(w[i] - w[i-1]) < .25)
        if i and t[i] - t[i-1] > .1: start = None      # 中间换成跑步那只了，从这里重新量
        if not down: start = None; continue
        if start is None: start = w[i]
        worst = max(worst, abs(w[i] - start))
    say(worst < 9, id + ' 脚滑', f'踩地时最多移动 {worst:.1f}（上限 9，等于手机上约 3 像素）')
# 跑步那只的脚：踩着地的时候也不能滑
RUN = [f for f in ALLF if f.get('feet')]
for id in ('HN', 'HF', 'FN', 'FF') if RUN else ():
    worst = 0; start = None; was = None
    for f in RUN:
        x, y = f['feet'][id]; w = x + f['floor']
        if y > .6 or (was is not None and f['t'] - was > .1): start = None
        was = f['t']
        if y > .6: continue
        if start is None: start = w
        worst = max(worst, abs(w - start))
    say(worst < 9, id + ' 脚滑（跑步）', f'踩地时最多移动 {worst:.1f}（上限 9）')
# 胸口被拉出一条直线（用户 12-27 看出来的：小猫伸头吃，远的前脚收起来，胸口到近的前脚变成直直一条、跟胸口折一个角）。
# 只量看得到的那段（远的前脚挡住的不算）：接近胸口那段是直的（超过 50），而且跟胸口的线折超过 28 度，就算一格；动作里一闪而过的不算，加起来超过 12 格（0.4 秒）不合格
def pulled(f):
    l, c = f['cat'].get('under'), P(f['cat']['chest'][:1])[0]
    if not l or len(l) < 3: return False
    l = P(l); cut = np.where(np.hypot(*np.diff(l, axis=0).T) > 30)[0] + 1
    l = min(np.split(l, cut), key=lambda r: np.hypot(*(r - c).T).min()); k = np.hypot(*(l - c).T).argmin()
    if np.hypot(*(l[k] - c)) > 12: return False
    def flat(q):
        d = q[-1] - q[0]; n = np.hypot(*d); v = q - q[0]
        return n > 50 and np.abs(v[:, 0] * d[1] - v[:, 1] * d[0]).max() / n < 2.5
    if not any(flat(l[i:j + 1]) for j in range(k, max(k - 7, 1), -1) for i in range(j - 1)): return False
    s = np.r_[0, np.cumsum(np.hypot(*np.diff(l, axis=0).T))]; at = lambda v: np.array([np.interp(v, s, l[:, i]) for i in (0, 1)])
    turn = lambda a, b: abs(np.degrees(np.arctan2(a[0] * b[1] - a[1] * b[0], a @ b)))
    return max((turn(at(v) - at(v - 24), at(v + 24) - at(v)) for v in np.arange(max(24, s[k] - 16), min(s[-1] - 24, s[k] + 16), 4)), default=0) > 28
pu = [f for f in fr if f.get('seen', True) and pulled(f)]
acts = {}
for f in pu: acts.setdefault(f['act'], []).append(f['t'])
w = max(acts, key=lambda a: len(acts[a]), default=None)
say(len(acts.get(w, [])) <= 12, '胸口被拉出直线', f'最多 {len(acts[w])} 格（{w}，t={acts[w][0]:.2f} 开始，上限 12）' if w else '没有')
gap = 0; gapb = 0
for f in fr:
    for k in ('nape', 'chin'):
        gap += cv2.pointPolygonTest(np.float32(P(f['cat']['head'])), tuple(map(float, P([f['cat'][k]])[0])), True) < -TUCK
    b = P(f['cat']['belly'])[0]; gapb += cv2.pointPolygonTest(np.float32(P(f['cat']['back'])), tuple(map(float, b)), True) < -4
say(gap == 0, '后颈、下巴线头', f'{gap} 帧露出来'); say(gapb == 0, '肚子线头', f'{gapb} 帧露出来')
im = [cv2.imread(p).astype(np.int16) for p in sorted(glob.glob(D + '/f*.png'))]
d = np.array([np.abs(b - a).mean() for a, b in zip(im, im[1:])])
# 吃饭（用户看出来的两个毛病）：1. 换成趴着的图那一格，胸口的线不能往前冲；2. 盆在的时候，远的前脚要藏在近的后面，不能只露一条边夹在猫和盆中间
if any(f.get('bowl') for f in fr):
    z = min(im[0].shape[1] / 1480, im[0].shape[0] / 1500); Y = lambda y: int((y - 560) * z + im[0].shape[0] / 2)
    def chest(i):                                   # 下巴和猫粮中间那一段，最右边的线在哪
        m = (i[Y(589):Y(603)][..., 2] - i[Y(589):Y(603)][..., 0]) > 50; return np.median([np.where(q)[0].max() for q in m if q.any()]) / z
    j = [abs(chest(im[q]) - chest(im[q - 1])) for k in range(2, min(len(fr), len(im)) - 1) if fr[k].get('seen') != fr[k - 1].get('seen') for q in (k - 1, k)]      # 录影比数据慢一格
    say(max(j, default=0) < 40, '换图时胸口的线', f'最多跳 {max(j, default=0):.0f}（上限 40）')
    right = lambda f, id: P(f['cat'][id])[-1, 0]
    e = max([right(f, 'FF') - right(f, 'FN') for f in fr if f.get('seen') and f.get('bowl', 0) > .5], default=0)
    say(e < 12, '猫和盆中间', f'远的前脚最多露出 {e:.0f}（上限 12）')
    # 逐格看出来的毛病：身体已经趴下、头还远远在前面，脖子像被拉长。坐着到趴着，头要一直走在同一条路上（身体也照这条路变），后脑到背的线也不能比那时候该有的长
    # 单位 = 猫的坐标，从坐好时算起；头走完整条路 = 往前 205、往下 254，从屁股到头长 135
    at = []                                         # 鼻子上一格在哪（舌头、耳朵也是粉红的，挑离上一格最近的）
    def neck(i):
        b, g, r = i[..., 0], i[..., 1], i[..., 2]; m = ((abs(r - 243) < 14) & (abs(g - 172) < 16) & (abs(b - 160) < 18)).astype(np.uint8); m[:, :180] = 0
        n, _, s, c = cv2.connectedComponentsWithStats(m, 8); k = [j for j in range(1, n) if 15 < s[j, 4] < 90 and 6 <= s[j, 2] <= 14 and s[j, 3] <= 9]      # 鼻子
        if not k: return None
        x, y = c[min(k, key=lambda j: np.hypot(*(c[j] - at[-1]))) if at else max(k, key=lambda j: s[j, 4])]; at.append(np.array([x, y]))
        ln = (r - b)[int(im[0].shape[0] / 2 + 40 * z):int(im[0].shape[0] / 2 + 80 * z)] > 62          # 尾巴上面那几行，身体最左的线
        return x / z, y / z, x / z - np.median([np.argmax(q[int(50 * z):]) for q in ln]) / z - 50
    gone = [k for k, f in enumerate(fr) if not f.get('seen', True)]      # 趴着的那一段，前后多量 8 格（坐好舔嘴不量：舌头会被当成鼻子）
    if gone:      # 小猫坐着吃，没有换成趴着的图，没有这条路可以量（shape.py 也还没有它的标准，靠看）
        N = {k: neck(im[k]) for k in range(max(gone[0] - 8, 0), min(gone[-1] + 8, len(im)))}; N = {k: v for k, v in N.items() if v}
        x0, y0, b0 = N[min(N)]; far = {}; lng = {}
        for k, (x, y, b) in N.items():
            u = (y - y0) / 254
            if u < .97: far[k] = x - x0 - 205 * max(u, 0); lng[k] = b - b0 - 135 * max(u, 0)
        k = max(far, key=lambda k: abs(far[k])); say(abs(far[k]) < 25, '头离身体', f'最多离开 {far[k]:.0f}（第 {k} 帧，上限 25）')
        k = max(lng, key=lng.get); say(lng[k] < 30, '屁股到头被拉长', f'最多长出 {lng[k]:.0f}（第 {k} 帧，上限 30）')
    else: print('没量过  头离身体、屁股到头被拉长：这只坐着吃，没有换成趴着的图')
# 屁股外框线（用户看出来的毛病：累累走时尾巴垂下来，尾巴根那段空的线露出来）：沿着背到脚跟一点一点看，没被尾巴、头盖住的地方都要有线
INK_ = 165 if os.environ.get('CAT_BODY') else 142      # 多深才算有线；小猫的线在手机大小本来就细、淡一点
def broken(f, i):
    z, cx, cy = f['cam']; ox, oy, s = f['at']; r = P(f['cat']['rump']); tail = np.float32(P(f['cat']['tail']))
    hx, hy, ha = f['cat'].get('head_at', (0, 0, 0)); c, s_ = np.cos(ha), np.sin(ha); head = np.float32(P(f['cat']['head']) @ np.array([[c, s_], [-s_, c]]) + (hx, hy))
    r = r[int(len(r) * .12):]; run = worst = 0
    for a, b in zip(r, r[1:]):
        x, y = int((b[0] * s + ox - cx) * z + i.shape[1] / 2), int((b[1] * s + oy - cy) * z + i.shape[0] / 2); w = max(2, round(9 * z))
        hid = cv2.pointPolygonTest(tail, tuple(map(float, b)), True) > -10 or cv2.pointPolygonTest(head, tuple(map(float, b)), True) > -4
        v = i[max(y - w, 0):y + w + 1, max(x - w, 0):x + w + 1, 0]
        run = 0 if hid or v.size == 0 or v.min() < INK_ else run + np.hypot(*(b - a)); worst = max(worst, run)
    return worst
br = [(broken(f, im[k - 1]), k - 1) for k, f in enumerate(ALLF) if 0 < k <= len(im) and f.get('by', 'cat') == 'cat' and f.get('seen', True) and 'cam' in f and 'tail' in f['cat']]
m_ = max(br, default=(0, 0)); say(m_[0] < 12, '屁股外框线', f'最长断 {m_[0]:.0f}（第 {m_[1]} 格，上限 12）')
# 下巴到胸口（用户看出来两次的毛病：老猫头低下来，下巴的线跟胸口的线接不上）：从背景往猫身上走，碰到毛之前一定要先碰到线
def bare(f, i):
    z, cx, cy = f['cam']; ox, oy, s = f['at']; hx, hy, ha = f['cat']['head_at']; q = P([f['cat']['chin']])[0]; c, s_ = np.cos(ha), np.sin(ha)
    x = int(((q[0] * c - q[1] * s_ + hx) * s + ox - cx) * z + i.shape[1] / 2); y = int(((q[0] * s_ + q[1] * c + hy) * s + oy - cy) * z + i.shape[0] / 2); r = int(110 * z * s)
    j = i[max(y - r, 0):y + r, max(x - r, 0):x + r].astype(np.uint8); g = cv2.resize(j, None, fx=3, fy=3, interpolation=cv2.INTER_LINEAR).astype(np.int16)
    air = (np.abs(g - i[20, 5]).max(2) <= 3).astype(np.uint8); n, lb, st_, _ = cv2.connectedComponentsWithStats(air, 4)      # 背景：跟画面角落同一个颜色、连到右边的那一片
    e = lb[:, -3:][air[:, -3:] > 0]
    if e.size == 0: return 0
    air = (lb == np.bincount(e).argmax()).astype(np.uint8); edge = (cv2.dilate(air, np.ones((3, 3), np.uint8)) > 0) & (air == 0); edge[:2] = edge[-2:] = False; edge[:, :2] = edge[:, -2:] = False
    ink = cv2.dilate((g[..., 0] < INK_ + 15).astype(np.uint8), np.ones((19, 19), np.uint8))      # 3 像素（手机）以内有线就算有
    n, _, st_, _ = cv2.connectedComponentsWithStats((edge & (ink == 0)).astype(np.uint8), 8)
    return max([max(q[2], q[3]) / 3 / z for q in st_[1:]], default=0)
bj = [(bare(f, im[k - 1]), k - 1) for k, f in enumerate(ALLF) if 0 < k <= len(im) and f.get('by', 'cat') == 'cat' and f.get('seen', True) and 'cam' in f and 'head_at' in f['cat']]
m_ = max(bj, default=(0, 0)); say(m_[0] < 9, '下巴到胸口的线', f'最长断 {m_[0]:.0f}（第 {m_[1]} 格，上限 9）')
sp = [i for i in range(1, len(d) - 1) if d[i] > 1.7 * max(d[i-1], d[i+1]) + .6]
say(not sp, '跳帧', f'{sp or "没有"}')
# 眼睛：闭着的眼（一条线）要跟两只眼的连线同方向，两只眼不能各歪各的；也不能一闭一开地乱闪
def eyes(i):
    m = (i.sum(2) < 400).astype(np.uint8); n, lb, st_, ct = cv2.connectedComponentsWithStats(m, 8)
    k = [j for j in range(1, n) if st_[j, 4] >= 12 and st_[j, 2] >= 8]; k = sorted(sorted(k, key=lambda j: -st_[j, 4])[:3], key=lambda j: ct[j][0]); k = [k[0], k[-1]] if len(k) > 1 else k      # 中间那块是松开的嘴，不是眼
    if len(k) < 2: return None
    base = np.degrees(np.arctan2(*(ct[k[1]] - ct[k[0]])[::-1])); o = []
    for j in k:
        y, x = np.where(lb == j); o.append(np.degrees(np.arctan(np.polyfit(x, y, 1)[0])) - base if st_[j, 2] > 2.2 * st_[j, 3] or (st_[j, 2] > 1.4 * st_[j, 3] and st_[j, 4] < .62 * st_[j, 2] * st_[j, 3]) else None)
    return o
big = 2 if os.environ.get('CAT_BODY') == 'kitten' and any(f.get('bowl') for f in ALLF) else 1      # 小猫吃饭时镜头远，眼睛不到 8 像素宽会找不到、把嘴当成眼；放大了再找，标准不变
ey = [eyes(i if big == 1 else cv2.resize(i, None, fx=big, fy=big, interpolation=cv2.INTER_CUBIC)) for i in im]
# 新脸（cat_face.gd）：睁多大、嘴张多大由动作直接写出来，不用猜。半闭眼不是一条线、张开的嘴会被当成眼，所以只在眼睛真的闭着、嘴没张大时量角度
BYI = list(BY) + [BY[-1]] * (len(im) - len(BY)); pic = [b == 'pic' for b in BYI[1:] + BYI[-1:]]; fr = ALLF      # 从这里起每一帧画面对一行数据；「现在是不是睡姿的图」在数据里晚一格，所以往前挪一格
fc = [f['cat'].get('face') or {} for f in fr]; fc += [fc[-1]] * (len(ey) - len(fc))
line_ = [not pic[k] and (not c or (c['open'] < .05 and c['gape'] < .02)) for k, c in enumerate(fc)]
wr = [(max(abs(a) for a in e if a is not None), k) for k, e in enumerate(ey) if line_[k] and e and any(a is not None for a in e)]
w_ = max(wr, default=(0, 0)); say(w_[0] < 13, '闭眼的角度', f'跟脸的方向最多差 {w_[0]:.0f}°（第 {w_[1]} 帧，上限 13）')
no = [k for k, e in enumerate(ey) if e is None and not pic[k]]; say(not no, '两只眼都在', f'{len(no)} 帧找不到 {no[:5] or ""}（睡觉的图不算，靠看）')
# 画好的表情用名字判断：泪眼的下边是平的，只看形状会一帧算开、一帧算闭；peek = 只睁一只
SHUT = {'asleep', 'dream', 'content', 'yawn', 'cozy'}; nm = [f['cat'].get('eyes', '') for f in fr]; nm += [''] * (len(ey) - len(nm))
sh = [c['open'] < .15 if c else (n in SHUT) if n else bool(e and all(a is not None for a in e)) for n, e, c in zip(nm, ey, fc)]; ch = [i for i in range(1, len(sh)) if sh[i] != sh[i-1]]
fl = [a for a, b in zip(ch, ch[1:]) if not sh[a] and b - a < 6]; say(not fl, '眼睛乱闪', f'{fl or "没有"}（闭 → 开不到 0.2 秒又闭）')
# 脸不会一下子换成另一张：眼睛、嘴每一帧最多变多少（惊醒最快，约 0.5）
for k_, lim in (('open', .7), ('slack', .7), ('gape', .35)):
    v = np.array([c[k_] for c in fc if c]); s_ = np.abs(np.diff(v)).max() if len(v) > 1 else 0
    say(s_ < lim, '表情突然变 ' + k_, f'一帧最多变 {s_:.2f}（上限 {lim}）')
line = lambda i: (i[..., 2] - i[..., 0] > 62).any(0)     # 描边颜色所在的列（背景和地板 R-B 只有 21–32）
m = min(min(np.argmax(c), np.argmax(c[::-1])) for c in map(line, im)); say(m >= 6, '出画面', f'离屏幕边最近 {m} 像素（至少 6）')
print('全部合格' if not bad else '不合格：' + '、'.join(bad)); sys.exit(bool(bad))
