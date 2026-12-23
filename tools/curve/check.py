"""曲线猫自动检查：读 shots.sh 录下的真游戏画面和数据，任何一项不合格就退出 1（publish.sh 会停，不导出）。
   用法：python3 tools/curve/check.py <录影文件夹>
   量：体型有没有忽大忽小、腿有没有被拉长、踩地的脚有没有滑、线头有没有露出来、有没有跳帧、有没有出画面、引擎报错。
   量不出来的（像不像真猫、可不可爱）仍然要自己从头看一遍。"""
import sys, json, glob, os, numpy as np, cv2
D = sys.argv[1]; bad = []
log = open(D + '/log.txt', errors='ignore').read().splitlines()
fr = [json.loads(l[6:]) for l in log if l.startswith('CHECK ')]
P = lambda l: np.array([[float(x) for x in str(p).strip('()').split(',')] for p in l])
def say(ok, name, info):
    print(('合格  ' if ok else '不合格') + '  ' + name + '：' + info)
    if not ok: bad.append(name)
errs = [l for l in log if 'ERROR' in l and 'MSAA' not in l and 'V-Sync' not in l]
say(not errs, '引擎报错', f'{len(errs)} 条 {errs[:1] or ""}')
O = np.array([700, 100])
def poly(*q):
    m = np.zeros((1100, 1900), np.uint8)
    for a in q: cv2.fillPoly(m, [np.int32(a + O)], 1)
    return m
area = np.array([poly(np.vstack([P(f['cat']['rump']), P(f['cat']['belly']), P(f['cat']['chest'])]), P(f['cat']['back'])).sum() for f in fr], float)
STAND = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'stand.json'))); area /= STAND['area']; t = np.array([f['t'] for f in fr])
PO = np.array([[1.] * 6] + STAND['pose']); top_ = lambda i, lim: max(lim, PO[:, i].max() * 1.03); low_ = lambda i, lim: min(lim, PO[:, i].min() * .97)      # 上下限 = 原本的，或用户图里坐 / 趴低本身的样子再放 3%
say(area.min() > low_(0, .82) and area.max() < top_(0, 1.08), '体型', f'站着算 100%，整段在 {area.min()*100:.0f}%–{area.max()*100:.0f}%（要在 {low_(0, .82)*100:.0f}–{top_(0, 1.08)*100:.0f}）')
# 总面积会骗人（变长 + 变细 = 面积不变）：背的长度、三处身体粗细要分开量
def shape(f):
    b, u = P(f['cat']['rump']), np.vstack([P(f['cat']['belly']), P(f['cat']['chest'])]); top = b[:int(len(b) * .55)]
    return np.array([np.hypot(*np.diff(top, axis=0).T).sum()] + [np.hypot(*(u - top[int(len(top) * k)]).T).min() for k in (.15, .4, .65)])
q = np.array([shape(f) for f in fr]) / STAND['shape']
for i, n in enumerate(('背长', '肩膀粗细', '身体中段粗细', '屁股粗细')):
    k = np.abs(q[:, i] - 1).argmax()
    say(q[:, i].min() > low_(i + 1, .85) and q[:, i].max() < top_(i + 1, 1.15), n, f'{q[:, i].min()*100:.0f}%–{q[:, i].max()*100:.0f}%（最离谱在 t={t[k]:.2f}，要在 {low_(i + 1, .85)*100:.0f}–{top_(i + 1, 1.15)*100:.0f}）')
rc = [max(f['reach'].values(), default=1) for f in fr if f.get('reach')]
if rc: say(max(rc) < top_(5, 1.15), '前腿被拉长', f'肩到脚最长 {max(rc)*100:.0f}%（上限 {top_(5, 1.15)*100:.0f}）')
LIM = 1.32
for id, n in (('FN', '近侧前腿'), ('FF', '远侧前腿'), ('HF', '远侧后腿')):
    q = [P(f['cat'][id]) for f in fr]; L = np.array([np.hypot(*(a[2] - (a[0] + a[1]) / 2)) for a in q]); L /= STAND[id]; k = L.argmax()
    say(L.max() < LIM, n + '长度', f'最长 {L.max()*100:.0f}%（t={t[k]:.2f}，上限 {LIM*100:.0f}）')
for id in ('HN', 'HF', 'FN', 'FF'):
    paw = np.array([P(f['cat'][id])[-1] for f in fr]); fl = np.array([f['floor'] for f in fr])
    ground = STAND['ground'][id]; w = paw[:, 0] + fl; worst = 0; start = None
    for i in range(len(w)):                         # 连续踩地的一段里，脚相对地面移动了多少
        down = paw[i, 1] > ground - 0.6 or (i and abs(paw[i, 1] - paw[i-1, 1]) < .25 and abs(w[i] - w[i-1]) < .25)
        if not down: start = None; continue
        if start is None: start = w[i]
        worst = max(worst, abs(w[i] - start))
    say(worst < 9, id + ' 脚滑', f'踩地时最多移动 {worst:.1f}（上限 9，等于手机上约 3 像素）')
gap = 0; gapb = 0
for f in fr:
    for k in ('nape', 'chin'):
        gap += cv2.pointPolygonTest(np.float32(P(f['cat']['head'])), tuple(map(float, P([f['cat'][k]])[0])), True) < 0
    b = P(f['cat']['belly'])[0]; gapb += cv2.pointPolygonTest(np.float32(P(f['cat']['back'])), tuple(map(float, b)), True) < -4
say(gap == 0, '后颈、下巴线头', f'{gap} 帧露出来'); say(gapb == 0, '肚子线头', f'{gapb} 帧露出来')
im = [cv2.imread(p).astype(np.int16) for p in sorted(glob.glob(D + '/f*.png'))]
d = np.array([np.abs(b - a).mean() for a, b in zip(im, im[1:])])
sp = [i for i in range(1, len(d) - 1) if d[i] > 1.7 * max(d[i-1], d[i+1]) + .6]
say(not sp, '跳帧', f'{sp or "没有"}')
line = lambda i: (i[..., 2] - i[..., 0] > 62).any(0)     # 描边颜色所在的列（背景和地板 R-B 只有 21–32）
m = min(min(np.argmax(c), np.argmax(c[::-1])) for c in map(line, im)); say(m >= 6, '出画面', f'离屏幕边最近 {m} 像素（至少 6）')
print('全部合格' if not bad else '不合格：' + '、'.join(bad)); sys.exit(bool(bad))
