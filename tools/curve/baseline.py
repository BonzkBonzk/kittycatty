"""猫的身材改了以后，重新量"站着 = 100%"的基准，写进 stand.json。只在故意改设计时用，不要拿来让不合格变合格。
   用法：tools/curve/shots.sh <夹> 1 390x844 idle && python3 tools/curve/baseline.py <夹>"""
import sys, json, os, numpy as np, cv2
H = os.path.dirname(os.path.abspath(__file__)); src = open(H + '/check.py').read()
P = lambda l: np.array([[float(x) for x in str(p).strip('()').split(',')] for p in l])
exec(src[src.index('def shape'):src.index('q = np.array([shape')])
f = json.loads([l for l in open(sys.argv[1] + '/log.txt', errors='ignore') if l.startswith('CHECK')][5][6:]); c = f['cat']
m = np.zeros((1100, 1900), np.uint8); O = np.array([700, 100])
for a in (np.vstack([P(c['rump']), P(c['belly']), P(c['chest'])]), P(c['back'])): cv2.fillPoly(m, [np.int32(a + O)], 1)
r = {'area': int(m.sum()), 'ground': {i: float(P(c[i])[-1][1]) for i in ('HN', 'HF', 'FN', 'FF')}}
for i in ('FN', 'FF', 'HF'): a = P(c[i]); r[i] = float(np.hypot(*(a[2] - (a[0] + a[1]) / 2)))
r['shape'] = [round(float(x), 1) for x in shape(f)]
json.dump(r, open(H + '/stand.json', 'w'), indent=1); print(r)
