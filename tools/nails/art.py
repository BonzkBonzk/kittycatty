#!/usr/bin/env python3
"""剪指甲的图：两张 Canva 原图（编号在 ART_IDS.md，都是 2400 宽）拆成会动的零件，存进 godot/art/nails/。
  python3 tools/nails/art.py <坐着.png> <爪子放手上.png>
背景 bg.png 是同一张庭院草地图裁的（花园背景，做庭院时画的），指甲剪由 clip.py 画。
座标都是原图的像素；游戏里（nails.gd）也用同一套座标，at.json 记每张图的左上角。"""
import json, sys
import cv2
import numpy as np
from PIL import Image
OUT = 'godot/art/nails/'; K = .75                       # 存小一点：iPhone 上推近时刚好够清楚
A, B = [np.asarray(Image.open(f).convert('RGB')).astype('f4') for f in sys.argv[1:3]]
H, W = A.shape[:2]; YY, XX = np.mgrid[:H, :W].astype('f4'); AT = {}
LINE = np.array([206, 146, 98], 'f4')

def smooth(P, closed=True):
    P = np.array(P, 'f4'); n = len(P); out = []
    for i in range(n if closed else n - 1):
        a, b, c, d = [P[(i + k) % n] if closed else P[min(max(i + k, 0), n - 1)] for k in (-1, 0, 1, 2)]
        for t in np.linspace(0, 1, 10, False): out.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    return np.array(out + ([] if closed else [P[-1]]), 'f4')

def area(P, blur=1.3, curve=True):
    m = np.zeros((H, W), 'f4'); cv2.fillPoly(m, [np.round((smooth(P) if curve else np.array(P)) * 8).astype(int)], 1, cv2.LINE_AA, 3); return cv2.GaussianBlur(m, (0, 0), blur)

def key(o):
    """去掉天蓝底，线边沾到的蓝换成线的颜色"""
    rb = o[..., 2] - o[..., 0]; n, l, st, _ = cv2.connectedComponentsWithStats((rb > 8).astype('uint8'))
    k = np.isin(l, [i for i in range(1, n) if st[i, 4] > 250]).astype('uint8'); k = cv2.dilate(k, np.ones((7, 7)))
    t = (np.clip((rb + 20) / 30, 0, 1) * (cv2.dilate(k, np.ones((9, 9))) > 0))[..., None]
    return o * (1 - t) + LINE * t, 1 - cv2.GaussianBlur(k.astype('f4'), (0, 0), 1.6)

def fill(o, m, seed):
    """洞里用四周的颜色平滑补满"""
    s = 4; im = cv2.resize(o, None, fx=1 / s, fy=1 / s, interpolation=cv2.INTER_AREA); q = cv2.resize(m, (im.shape[1], im.shape[0]), interpolation=cv2.INTER_AREA) > .01
    y, x = np.where(q); a, b, c, d = max(y.min() - 3, 0), y.max() + 4, max(x.min() - 3, 0), x.max() + 4; p = im[a:b, c:d].copy(); q = q[a:b, c:d]; p[q] = seed
    for _ in range(2500): r = cv2.blur(p, (3, 3)); p[q] = r[q]
    im[a:b, c:d] = p; big = cv2.resize(im, (W, H), interpolation=cv2.INTER_CUBIC) + np.random.default_rng(1).normal(0, 1, (H, W, 1)).astype('f4')
    w = np.maximum(np.clip(cv2.GaussianBlur(m, (0, 0), 3), 0, 1), m)[..., None]; return o * (1 - w) + big * w

def save(n, rgb, a):
    y, x = np.where(a > .004); x0, y0, x1, y1 = x.min() // 4 * 4, y.min() // 4 * 4, min((x.max() // 4 + 1) * 4, W), min((y.max() // 4 + 1) * 4, H)
    q = np.dstack([rgb * a[..., None], a * 255])[y0:y1, x0:x1]; q = cv2.resize(q, None, fx=K, fy=K, interpolation=cv2.INTER_AREA)      # 先乘透明度再缩，边才不会发黑
    q[..., :3] = np.where(q[..., 3:] > 1, q[..., :3] * 255 / np.maximum(q[..., 3:], 1), LINE)
    Image.fromarray(q.clip(0, 255).round().astype('uint8')).save(OUT + n + '.png'); AT[n] = [int(x0), int(y0), int(x1 - x0), int(y1 - y0)]; print(n, AT[n])

def stroke(o, a, P, w, col, soft=1.2, thin=0):
    m = np.zeros((H, W), 'f4'); cv2.polylines(m, [np.round(smooth(P, False) * 8).astype(int)], False, 1, w, cv2.LINE_AA, 3); m = cv2.GaussianBlur(m, (0, 0), soft)[..., None]
    return o * (1 - m) + np.array(col, 'f4') * m, np.maximum(a, m[..., 0])

fur = np.median(A[2050:2150, 1150:1230].reshape(-1, 3), 0); skin = np.median(B[2300:2400, 800:950].reshape(-1, 3), 0)
furB = np.median(B[2050:2130, 900:1100].reshape(-1, 3), 0)
A, alA = key(A); B, alB = key(B * (fur / furB)); skin = skin * fur / furB

def tint(o, base):
    """线的颜色换成庭院小猫那支（没有那么橘）：越深的地方改越多"""
    dark = np.clip((640 - o.sum(2)) / 180, 0, 1)[..., None]; return o + dark * (np.array([213, 164, 128], 'f4') - np.array(base, 'f4'))

# ---- 身体：举起来的爪子补成胸口；眼睛、嘴补成毛，眼睛另外存
hole = area([(850, 1655), (900, 1612), (1140, 1610), (1200, 1800), (1180, 1970), (1120, 2050), (880, 2050), (828, 1980), (822, 1810), (835, 1715)], 1, False)
body = fill(A, (hole > .5).astype('f4'), fur)
# 脸整张擦掉（眼、鼻、嘴、胡须、腮红），游戏里用 CatFace 画，跟庭院小猫同一张
blank = area([(800, 1200), (1000, 1150), (1206, 1140), (1420, 1150), (1625, 1200), (1650, 1330), (1610, 1470), (1420, 1500), (1206, 1510), (1000, 1500), (810, 1470), (770, 1330)], 1); body = fill(body, blank, fur)
# 左肩的轮廓由前脚那一层来画，身体这里留空，才不会有两条线
cut = area([(600, 1590), (838, 1590), (862, 1625), (840, 1700), (826, 1780), (826, 1880), (790, 1905), (690, 1905)], 5, False)
save('body', tint(body, (222, 166, 119)), alA * (1 - cut))

# ---- 伸出来的前脚：擦掉原图的小指甲，补上被拇指盖住的地方
arm = B.copy()
for x, y in ((803, 2202), (905, 2238), (1029, 2238), (1130, 2202)):
    x0, x1, y0, y1 = x - 21, x + 21, y - 37, y + 38; t = np.linspace(0, 1, x1 - x0)[None, :, None]; L = arm[y0:y1, x0 - 3:x0].mean(1, keepdims=True); R = arm[y0:y1, x1:x1 + 3].mean(1, keepdims=True); arm[y0:y1, x0:x1] = L * (1 - t) + R * t
thumb = area([(640, 1945), (700, 1935), (760, 1923), (820, 1904), (868, 1885), (892, 1892), (905, 1925), (901, 1962), (881, 2002), (846, 2037), (800, 2062), (750, 2078), (700, 2085), (660, 2075), (630, 2010)])
near = np.median(arm[1890:2060, 925:1040].reshape(-1, 3), 0); under = cv2.dilate(thumb, np.ones((23, 23))); under = np.maximum(under, cv2.GaussianBlur(under, (0, 0), 9) * (XX > 780)); arm = arm * (1 - under[..., None]) + (near + np.random.default_rng(2).normal(0, 1, (H, W, 1))) * under[..., None]
arm, _ = stroke(arm, thumb, [(770, 1830), (766, 1890), (758, 1950), (750, 2010), (746, 2090)], 17, [213, 150, 100])
P = [(835, 1585), (1000, 1600), (1062, 1652), (1100, 1690), (1124, 1730), (1146, 1800), (1163, 1870), (1177, 1950), (1193, 2020), (1203, 2090), (1201, 2135), (1186, 2178), (1155, 2212), (1118, 2226), (1096, 2232), (1068, 2252), (1030, 2262), (995, 2257), (968, 2246), (940, 2260), (900, 2264), (866, 2254), (838, 2227), (806, 2225), (772, 2205), (746, 2165), (735, 2110), (736, 2060), (744, 1980), (752, 1900), (742, 1830), (744, 1770), (762, 1700), (790, 1640)]
top = np.clip((YY - 1625) / 60, 0, 1); left = np.clip((900 - XX) / 60, 0, 1) * (YY > 1600)
m = area(P) * np.maximum(top, left); keyed = np.where((XX < 790) & (YY < 1922) | (XX < 835) & (YY < 1660), alB, 1)
save('arm', tint(arm, (217, 156, 107)), m * keyed)

# ---- 玩家的手：掌心补满爪子盖住的地方
hand = B.copy(); paw = cv2.dilate(area(P), np.ones((27, 27))); palm = area([(690, 2085), (800, 2078), (950, 2045), (1080, 2005), (1175, 1960), (1230, 2110), (1210, 2230), (1000, 2300), (800, 2290), (720, 2200)], 1)
hand = fill(hand, ((np.maximum(paw, 0) > .02) & (YY > 1950)).astype('f4'), skin); P2 = [(0, 2548), (100, 2440), (230, 2362), (290, 2262), (340, 2203), (400, 2184), (418, 2180), (450, 2080), (500, 1995), (600, 1945), (740, 1932), (820, 1904), (868, 1885), (892, 1892), (905, 1925), (901, 1962), (881, 2002), (846, 2037), (800, 2062), (880, 2060), (1000, 2030), (1090, 1992), (1160, 1962), (1180, 1951), (1200, 1962), (1207, 1974), (1250, 1974), (1277, 1997), (1277, 2022), (1294, 2045), (1296, 2085), (1264, 2128), (1275, 2155), (1262, 2200), (1200, 2272), (1100, 2356), (1000, 2430), (900, 2482), (775, 2510), (778, 2530), (760, 2590), (660, 2700), (660, 2760), (630, 2870), (530, 3000), (0, 3000)]
near = area(P2, 1.3, False)
ha = near * np.where((XX < 1090) & ((YY > 2290) | (XX < 700)), alB, 1)
hand, ha = stroke(hand, ha, [(760, 2074), (800, 2064), (880, 2061), (1000, 2030), (1090, 1992), (1170, 1956)], 10, [222, 164, 118])
save('hand', hand, ha)
th = thumb * np.clip((XX - 640) / 60, 0, 1); save('thumb', B, th)

json.dump(AT, open(OUT + 'at.json', 'w'))
