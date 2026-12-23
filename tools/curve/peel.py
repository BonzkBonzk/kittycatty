"""把用户定的四格图（godot/art/curve/src/ref_soft.png）里的原画取下来，三个姿势各一套：st 站（走路那格）、sit 坐（打瞌睡）、bow 趴低（伸懒腰）：
   p_*.png = 沿轮廓剥下来的一圈（毛边 + 靠边的光影），head/eye/mouth = 直接裁。同时写 godot/curve_art.gd（轮廓点、每段对应贴图的哪里）。
   用法：python3 tools/curve/peel.py"""
import numpy as np, cv2, os
from scipy.ndimage import gaussian_filter1d as g1, map_coordinates as mc
H = os.path.dirname(os.path.abspath(__file__)); A = H + '/../../godot/art/curve/'
im = cv2.imread(A + 'src/ref_soft.png').astype(np.float32); X0, Y0 = 1310, 270
im = (im + .4 * (im - cv2.GaussianBlur(im, (0, 0), 1.1))).clip(0, 255)             # 放大后线会糊，先锐化一点
CAT = np.array([29.1, 54.5]); K = 2.9088; ORG = {'st': (1310, 270), 'sit': (608, 273), 'bow': (27, 265)}      # 每格的原点：近侧后脚掌对齐站姿；K = 图 1 像素等于几个猫单位
POSE = 'st'
CX = lambda p: (np.asarray(p, float) - ORG[POSE]) * K - CAT        # 图的像素 → 猫坐标
PX = lambda c: (c + CAT) / K + ORG[POSE]
def sample(c):                                       # c = 猫坐标 (...,2)
    q = PX(c); return np.stack([mc(im[..., k], [q[..., 1], q[..., 0]], order=3, mode='nearest') for k in range(3)], -1).clip(0, 255)
line = lambda bgr: np.clip((bgr[..., 2] - bgr[..., 0] - 52) / 26, 0, 1)               # 多像描边：红减蓝（背景 20、地板 32、影子 45、描边 70–105）
T = lambda s: np.array([[float(v) for v in q.split(',')] for q in s.split()])
def smooth(p, step=2.0):
    o, u = [], []
    for i in range(len(p) - 1):
        a = p[i-1] if i else 2*p[0] - p[1]; d = p[i+2] if i + 2 < len(p) else 2*p[-1] - p[-2]; b, c = p[i], p[i+1]
        n = max(2, int(np.hypot(*(c - b)) / step)); w = (np.arange(n) / n)[:, None]
        o.append(.5 * (2*b + (c - a)*w + (2*a - 5*b + 4*c - d)*w**2 + (3*b - a - 3*c + d)*w**3)); u.append(i + w[:, 0])
    return np.vstack(o + [p[-1:]]), np.r_[np.concatenate(u), len(p) - 1]
def normal(c): d = np.gradient(g1(c, 3, axis=0, mode='nearest'), axis=0); d /= np.hypot(*d.T)[:, None] + 1e-9; return np.stack([d[:, 1], -d[:, 0]], 1)
OUT, S = 16, 1.5                                     # 线外面留多少；每单位几个像素
def peel(name, pts, side, depth, hidden=(), donor=None, rim=9, toes=None, edge=(), blank=()):
    """side: 外面在法线的哪一边；hidden = 图里被挡住的段 [(从,到)]，用 donor 那一段的原画补"""
    p = CX(T(pts)); c, u = smooth(p)
    for r in (9, 5):                                 # 把描的线吸到原画的线正中间
        n = normal(c) * side; k = np.arange(-r, r + .1, .5); v = line(sample(c[:, None] + n[:, None] * k[None, :, None])) + 1e-3
        off = (v * k).sum(1) / v.sum(1); hid = np.zeros(len(u), bool)
        for a, b in hidden: hid |= (u >= a) & (u <= b)
        off[hid] = 0; c = c + n * g1(off, 5, mode='nearest')[:, None]
    p2 = np.array([c[np.abs(u - i).argmin()] for i in range(len(p))]); c, u = smooth(p2, 1 / S); n = normal(c) * side
    s = np.r_[0, np.cumsum(np.hypot(*np.diff(c, axis=0).T))]; W = int(s[-1] * S); sx = np.linspace(0, s[-1], W); ux = np.interp(sx, s, u)
    cc = np.stack([np.interp(sx, s, c[:, k]) for k in (0, 1)], 1); nn = np.stack([np.interp(sx, s, n[:, k]) for k in (0, 1)], 1)
    k = OUT - np.arange(int((OUT + depth) * S)) / S
    b = sample(cc[None] + nn[None] * k[:, None, None]); L = line(b)
    a = np.maximum.accumulate(L * np.clip((rim - k[:, None]) / 3 + 1, 0, 1), 0); a = np.where(k[:, None] < -3, 1.0, a)      # 从外往里，碰到线之后才算猫
    inner = np.clip((-k[:, None] - 9) / (depth - 12), 0, 1); a = (a * (1 - inner**1.3)).clip(0, 1)
    bad = (L > .12) & (k[:, None] < -13)               # 里面混进来的别的线（脸、腿）去掉；脚趾留着
    if toes: bad[:, (ux >= toes[0]) & (ux <= toes[1])] = False
    b = cv2.inpaint(b.astype(np.uint8), cv2.dilate(bad.astype(np.uint8), np.ones((9, 9))), 7, cv2.INPAINT_TELEA).astype(np.float64)
    col = np.where((k[:, None] > -3)[..., None] & (a < .97)[..., None], np.minimum(b, (118, 158, 212)), b)      # 线外的半透明边用线的颜色，不带进背景
    t = np.dstack([col, a * 255])
    for h0, h1 in hidden:
        i = np.where((ux >= h0) & (ux <= h1))[0]; d = np.where((ux >= donor[0]) & (ux <= donor[1]))[0]
        tri = np.abs((np.arange(len(i)) + len(d)) % (2 * len(d)) - len(d)).clip(0, len(d) - 1); t[:, i] = t[:, d[tri]]
        for e in (i[0], i[-1]):                      # 接缝糊开
            lo, hi = max(e - 10, 0), min(e + 10, W - 1); w = np.linspace(0, 1, hi - lo)[None, :, None]; t[:, lo:hi] = t[:, lo:lo+1] * (1 - w) + t[:, hi:hi+1] * w
    for h0, h1, d0, d1 in edge:                       # 线贴着别的腿、沾到了：只换边上那条线，里面的光影留着
        i = np.where((ux >= h0) & (ux <= h1))[0]; d = np.where((ux >= d0) & (ux <= d1))[0]
        tri = np.abs((np.arange(len(i)) + len(d)) % (2 * len(d)) - len(d)).clip(0, len(d) - 1)
        rk = np.clip((k + 10) / 3, 0, 1)[:, None, None]; w = np.clip(np.arange(len(i)) / 24, 0, 1)[None, :, None]
        base = t[:, i].copy(); q = np.argmin(np.abs(k + 18)); base[k > -18, :, :3] = base[q:q+1, :, :3]
        t[:, i] = t[:, i] * (1 - w) + (base * (1 - rk) + t[:, d[tri]] * rk) * w
    for h0, h1 in blank:                              # 图里这一段本来就没有线
        w = np.clip(np.minimum(ux - h0, h1 - ux) / .25, 0, 1)
        if h0 <= 0: w = np.clip((h1 - ux) / .25, 0, 1)
        if h1 >= len(p) - 1: w = np.clip((ux - h0) / .25, 0, 1)
        t[..., 3] *= 1 - w[None, :]
    if POSE != 'st': name = f'{name}_{POSE}'
    cv2.imwrite(A + f'p_{name}.png', t.clip(0, 255).astype(np.uint8))
    return p2, [float(np.interp(i, ux, np.arange(W)) / W) for i in range(len(p))], depth
SET = {}
SET['st'] = {
 'back': peel('back', '1488,392 1460,388 1437.5,387.5 1412.5,394.5 1390,408.75 1363.75,433.75 1350,456.25 1345,482.5 1347.5,515 1342.5,535 1344.5,552.5 1352.5,571.25 1381.25,585.5 1396.25,581.25 1403.75,568.75 1400.5,552.5 1403.75,543.75 1415,535 1421.25,525 1424.5,510', -1, 62, [(3.9, 5.3)], (5.5, 7.6), 13, (10.5, 14.5), [(14.15, 19, 7.4, 9.6)], [(4.5, 5.05)]),
 'belly': peel('belly', '1415,527 1437.5,536.25 1457.5,542 1482.5,544.5 1505,546.25 1527.5,545.5 1551.25,541.25 1580,530.5 1606.25,517.5', -1, 90, [(2.7, 6.1)], (.5, 2.2), 8),
 'chest': peel('chest', '1606.25,517.5 1622.5,497.5 1632.5,477.5 1635,460 1629,441', -1, 90, rim=13, edge=[(3.0, 4, 1, 2.9)]),
 'fn': peel('fn', '1480,521.25 1482.5,537.5 1486.25,552.5 1493.75,570 1507.5,587.5 1531.25,595 1547.5,588.75 1555,577.5 1552,567.5 1547.5,555 1551.25,540 1557.5,518.75', -1, 48, rim=7, toes=(3.5, 7.5), edge=[(7.4, 10.4, 1.7, 3.4)]),
 'ff': peel('ff', '1545,520 1545.5,540 1548.75,555 1556.25,571.25 1568.75,585 1587.5,589.5 1601.25,585.5 1608.75,573.75 1606.25,565 1600,557.5 1601.25,540 1607.5,517.5', -1, 48, [(0, 2.0)], (2.1, 3.6), 7, (3.5, 7.5)),
 'hf': peel('hf', '1404.5,520 1404,537.5 1406.25,555 1412.5,566.25 1423.75,573.75 1438.75,576.25 1452.5,573.75 1461.25,563.75 1457.5,553.75 1456.25,548.75 1460,542.5 1463.75,520', -1, 48, [(0, 2.6), (8.6, 11)], (2.7, 3.6), 7, (3.5, 7.5)),
 'tail': peel('tail', '1381.25,413.75 1368.75,408.75 1365.5,398.75 1372.5,389.5 1387.5,385 1397.5,370 1386.25,353.75 1366.25,348 1337.5,358.75 1321.25,383.75 1325,420 1356.25,441.25', -1, 58, rim=8),
}
POSE = 'sit'
SET['sit'] = {
 'back': peel('back', '656,402 622,407 600,420 582,436 566,457 555,487 551,512 554,535 563,557 580,574 610,582 645,586 679,588 695,583 699,573 690,558 689,540 686,516 673,498 650,487', -1, 110, rim=11, toes=(11.5, 14.5)),
 'belly': peel('belly', '670,558 690,571 702,575 715,575 729,566 739,548 744,534 762,523 779,508', -1, 90, [(0, 6.2)], (6.4, 7.9), 8, blank=[(0, 6.1)]),
 'chest': peel('chest', '779,508 790,490 798,470 802,457 794,437', -1, 90, rim=11),
 'fn': peel('fn', '708,500 707,530 704,556 703,578 712,586 728,589 742,586 749,577 747,567 742,555 742,533 747,510', -1, 48, rim=7, toes=(4.2, 7.3), blank=[(0, 3.1)]),
 'ff': peel('ff', '748,505 746,530 745,550 746,568 751,578 762,580.5 774,576 781,566 778,558 774,549 775,530 780,508', -1, 48, [(0, 4.1)], (9.3, 10.5), 7, (4.2, 7.5)),
 'tail': peel('tail', '562,532 540,536 528,527 526,515 526,502 508,493 489,501 479,525 485,548 502,566 527,572 567,560', -1, 58, rim=8),
}
POSE = 'bow'
HF_BOW = np.array(SET['st']['hf'][0]) + (-59, 1)      # 几乎全被挡住：站姿那条腿整条往后挪
SET['bow'] = {
 'back': peel('back', '213,438 190,413 172,393 148,379 118,372 90,374 62,392 44,418 38,455 46,490 53,528 68,567 98,580 117,576 124,564 117,551 116,541 123,528 126,517 125,505', -1, 62, [(4.7, 6.0)], (2, 4), 11, (11.7, 14.4), blank=[(4.6, 6.0)]),
 'belly': peel('belly', '112,537 135,553 160,565 190,574 220,579 250,583 270,585 290,587 310,588', -1, 90, rim=8),
 'chest': peel('chest', '310,588 330,572 329,560 326,547 326,524', -1, 90, rim=8, blank=[(0, 4)]),
 'fn': peel('fn', '250,583 275,586 298,587 315,588 327,589 338.5,589 355,583 362,570 357,559 345,554 328,552 308,548', -1, 48, rim=7, toes=(3.6, 7.4)),
 'ff': peel('ff', '300,578 322,580 342,581 363,581 380,584 394.6,584 405,579 411,567 405,553 393,547 367,544 338,536', -1, 48, [(0, 3.1)], (3.2, 4.4), 7, (4.2, 7.5)),
 'tail': peel('tail', '103,378 86,362 80,343 85,325 103,313 113,297 103,278 83,272 52,284 28,318 32,358 66,392', -1, 58, rim=8),
}
# ---- 头：直接裁 ----
cc = lambda o: np.array(o, float)
S2 = 1.5
KE = lambda n: cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (n, n))
SITX = (-390.5, -49.6, .14); SAT = cc(SITX[:2]); STURN = SITX[2]; NK = cc((690, 480))
ROT = lambda a: np.array([[np.cos(a), -np.sin(a)], [np.sin(a), np.cos(a)]])
local = lambda q, at, turn=0.: (q - at - NK) @ ROT(turn) + NK            # 这格的坐标 → 头自己的坐标（转正）
world = lambda q, at, turn=0.: (q - NK) @ ROT(turn).T + NK + at
def head(pose, at, rect, chin, mid, whisk, erase, nose, name, turn=0.):
    """at = 头在这格里的位置（猫坐标，减掉它就是头自己的坐标）；chin = 下巴没有线，在这里合上、淡进身体"""
    global POSE; POSE = pose; hx, hy, hw, hh = rect; at = cc(at)
    gx, gy = np.meshgrid(np.arange(int(hw*S2)) / S2 + hx, np.arange(int(hh*S2)) / S2 + hy); b = sample(world(np.dstack([gx, gy]), at, turn))
    L = line(b); I = lambda t: np.int32((local(CX(T(t)), at, turn) - (hx, hy)) * S2)
    bar = ((L > .3) * 255).astype(np.uint8); cv2.polylines(bar, [I(chin)], False, 255, 3)
    lab = cv2.connectedComponents((bar == 0).astype(np.uint8), connectivity=4)[1]; cx, cy = I(mid)[0]
    core = (lab == lab[cy, cx]).astype(np.uint8)                                                             # 线围起来的里面
    core = cv2.morphologyEx(cv2.copyMakeBorder(core, 40, 40, 40, 40, cv2.BORDER_CONSTANT), cv2.MORPH_CLOSE, KE(31))[40:-40, 40:-40]
    cs = cv2.findContours(core.copy(), cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE)[0]; big = max(cs, key=cv2.contourArea); core[:] = 0; cv2.drawContours(core, [big], -1, 1, -1)      # 耳朵里的粉色也算
    near = cv2.dilate(core, KE(43)); cv2.fillPoly(near, [I(whisk)], 1)
    cl = np.full(gx.shape, 255, np.uint8); cv2.polylines(cl, [I(chin)], False, 0, 1); far = cv2.distanceTransform(cl, cv2.DIST_L2, 5) / S2
    if pose == 'bow': q = I('298,543.5 324,543.5 324,556 298,556'); cv2.fillPoly(near, [q], 0)      # 手的线，不是头的
    a = np.maximum(core * np.clip(far / 26, 0, 1), L * near); m = core * 255
    nl, lb, st_, _ = cv2.connectedComponentsWithStats((a > .08).astype(np.uint8), connectivity=8)
    for q in range(1, nl):
        if not (cv2.dilate(core, KE(9))[lb == q]).any(): a[lb == q] = 0               # 零星的点
    a = cv2.GaussianBlur(a.astype(np.float32), (0, 0), .7); era = np.zeros_like(m)
    for x, y, rx, ry in erase: x, y = local(CX((x, y)), at, turn); cv2.ellipse(era, (int((x-hx)*S2), int((y-hy)*S2)), (int((rx*K+4)*S2), int((ry*K+4)*S2)), 0, 0, 360, 255, -1)
    ns = cv2.fillPoly(np.zeros_like(m), [I(nose)], 255); w = cv2.GaussianBlur(np.where(ns > 0, 0, cv2.dilate(era, KE(17))), (0, 0), 5)[..., None] / 255.; b = b * (1 - w) + np.array([224, 240, 253]) * w
    rgb = np.where(((m == 0) & (a < .9))[..., None], np.minimum(b, (118, 158, 212)), b); cv2.imwrite(A + f'c_{name}.png', np.dstack([rgb, a * 255]).clip(0, 255).astype(np.uint8))
    return cv2.approxPolyDP(big, 3, True)[:, 0] / S2 + (hx, hy)
E = {'eye_l': (1560.5, 398, 10, 12.25), 'eye_r': (1626.75, 391.75, 9, 11.75), 'mouth': (1600, 413.75, 8, 3.5)}
HR = (395, -40, 680, 610); poly = head('st', (0, 0), HR, '1485,423 1488.75,430 1498.75,442.5 1510,450.5 1522.5,455.5 1550,459.25 1580,461 1607.5,458 1623.75,453.75 1635,448', '1585,370', '1642.5,387.5 1675,380 1675,420 1642.5,420', E.values(), '1595,402 1605.5,402 1605.5,409 1595,409', 'head')
polys = head('sit', SAT, HR, '645,414 652,418 662,425 675,435 690,441 715,447 745,449 770,449 788,447 799,444', '750,350', '814,384 845,380 845,418 814,414', [(728.5, 386, 14, 5), (798, 388, 12.5, 5), (767.5, 403.5, 8, 3.5)], '762,391 773,391 773,399 762,399', 'head_sit', STURN)
BR = HR; BAT = CX((0, 0)) * 0; POSE = 'bow'; BAT = CX((296, 501)) - (814.5, 342)
polyb = head('bow', BAT, BR, '198,533 206,542 222,549 250,552 285,551 312,546 337,538', '275,460', '345,474 368,474 368,508 345,508', [(262, 498, 13, 11), (322, 484, 12, 11), (297, 517, 16, 14)], '288,496 305,496 305,503 288,503', 'head_bow')
# 两张头的对位点（站 → 趴低），头变过去时耳朵、毛尖、胡须都对着走
MA = [(1509,299), (1619,289), (1548,319), (1586,314), (1491,358), (1641,342), (1478,368), (1474,385), (1473,405), (1481,424), (1500,438), (1513,446), (1560,460), (1632,450), (1660,425), (1669,388), (1669,411), (1600,406), (1541,411), (1541,420), (1658,367)]
MB = [(214,406), (308,395), (251,429), (281,421), (199,463), (332,439), (187,476), (184,490), (183,509), (194,527), (207,537), (222,545), (290,549), (338,536), (352,524), (364,480), (364,503), (296,501), (245,510), (247,519), (350,465)]
MC = [(697,281), (805,286), (731,308), (768,306), (668,335), (822,341), (656,342), (646,354), (638,378), (641,397), (660,418), (676,430), (720,447), (795,447), (830,422), (843,388), (840,412), (768,396), (707,394), (707,404), (837,367)]
from scipy.interpolate import RBFInterpolator
GN = 16; gxy = np.array([[HR[0] + HR[2] * x / GN, HR[1] + HR[3] * y / GN] for y in range(GN + 1) for x in range(GN + 1)])
def grid(m, pose, at, turn=0.):
    global POSE; POSE = 'st'; a_ = CX(MA); POSE = pose
    return RBFInterpolator(a_, local(CX(m), at, turn), smoothing=20, kernel='thin_plate_spline')(gxy)
gb = grid(MB, 'bow', BAT); gs = grid(MC, 'sit', SAT, STURN)
spr = {}
def sprite(name, pose, at, x, y, rx, ry, kind, turn=0.0):          # turn = 头在这格里转了多少，转回来
    global POSE; POSE = pose; w, h = rx * K + 4.4, ry * K + 4.4; Z = 3; NK = cc((690, 480))
    c, s_ = np.cos(turn), np.sin(turn); inv = np.array([[c, s_], [-s_, c]]); ct = (CX((x, y)) - at - NK) @ inv.T + NK
    ex, ey = np.meshgrid(np.arange(-w, w, 1/Z), np.arange(-h, h, 1/Z)); q = np.dstack([ex + ct[0], ey + ct[1]]) - NK
    e = sample(q @ inv + NK + at)
    if kind == 'mouth': al = np.clip((235 - e[..., 2]) / 45, 0, 1); al = np.maximum(al, np.clip((e[..., 2] - e[..., 0] - 42) / 30, 0, 1))
    elif kind == 'smile': al = np.clip((222 - e[..., 1]) / 30, 0, 1); al[(ey < -33) & (np.abs(ex) < 17)] = 0      # 不要鼻子，上唇的 ω 要留
    elif kind == 'lash': al = np.clip((215 - e[..., 1]) / 110, 0, 1); e[:] = (54, 74, 98)
    else: al = np.clip((205 - e[..., 1]) / 90, 0, 1); al[(ex/w)**2 + (ey/h)**2 < .55] = 1
    cv2.imwrite(A + f'c_{name}.png', np.dstack([e, al * 255]).clip(0, 255).astype(np.uint8)); spr[name] = [ct[0], ct[1], w, h]
for n, q in E.items(): sprite(n, 'st', 0, *q, 'mouth' if n == 'mouth' else 'eye')
sprite('shut_l', 'sit', cc(SITX[:2]), 727.5, 387, 14, 5, 'lash', SITX[2]); sprite('shut_r', 'sit', cc(SITX[:2]), 797.5, 388, 12.5, 5, 'lash', SITX[2])
sprite('mouth_sit', 'sit', SAT, 767.5, 403.5, 8, 3.5, 'mouth', SITX[2]); sprite('smile', 'bow', BAT, 297, 515.5, 14.5, 14, 'smile'); sprite('tight_l', 'bow', BAT, 262, 498, 11, 9.5, 'lash'); sprite('tight_r', 'bow', BAT, 322, 483, 11, 9.5, 'lash')
# 大哈欠的嘴：用户另给的图（ref_yawn.png），下半被手挡住 → 照形状补完整，颜色取原图
Y = cv2.imread(A + 'src/ref_yawn.png').astype(np.float64); Q = 4
ym = np.array([(1376,678), (1398,690), (1411,718), (1414,752), (1406,800), (1392,842), (1373,880), (1346,908), (1314,915), (1286,902), (1269,874), (1266,832), (1276,788), (1294,744), (1320,706), (1350,682)], float)
p = np.vstack([ym, ym[:1]]); o = []
for i in range(len(ym)):
    a_, b_, c_, d_ = ym[i-1], ym[i], ym[(i+1) % len(ym)], ym[(i+2) % len(ym)]; w = (np.arange(16) / 16)[:, None]
    o.append(.5 * (2*b_ + (c_-a_)*w + (2*a_-5*b_+4*c_-d_)*w**2 + (3*b_-a_-3*c_+d_)*w**3))
yp = np.vstack(o); YB = (1235, 640, 1445, 935); sh = ((YB[3]-YB[1])*Q, (YB[2]-YB[0])*Q); ip = np.int32((yp - YB[:2]) * Q)
ink, fil, tg, nl = (np.zeros(sh, np.uint8) for _ in range(4)); cv2.fillPoly(fil, [ip], 255); cv2.polylines(ink, [ip], True, 255, 8*Q, cv2.LINE_AA); cv2.line(ink, ((1376-YB[0])*Q, (656-YB[1])*Q), ((1376-YB[0])*Q, (680-YB[1])*Q), 255, 8*Q, cv2.LINE_AA)
cv2.ellipse(tg, ((1308-YB[0])*Q, (858-YB[1])*Q), (60*Q, 66*Q), 0, 0, 360, 255, -1, cv2.LINE_AA); tg = np.minimum(tg, fil)
c = np.full(sh + (3,), (116., 120., 226.)); f = tg[..., None] / 255.; c = c * (1-f) + np.array([160, 166, 247.]) * f; f = ink[..., None] / 255.; c = c * (1-f) + np.array([84, 122, 184.]) * f
al = np.maximum(fil, ink); c = cv2.GaussianBlur(c, (0, 0), 3); yo = cv2.resize(np.dstack([c, al]), None, fx=.5, fy=.5, interpolation=cv2.INTER_AREA); cv2.imwrite(A + 'c_yawn.png', yo.clip(0, 255).astype(np.uint8))
YZ = .62; yw, yh = (YB[2]-YB[0]) * YZ, (YB[3]-YB[1]) * YZ; YR = (814.5 - (1376-YB[0]) * YZ, 352 - (656-YB[1]) * YZ, yw, yh)
# ---- 写给 Godot ----
v = lambda p: ', '.join('Vector2(%.1f, %.1f)' % tuple(q) for q in p); o = ['class_name CurveArt', 'extends RefCounted', '## 由 tools/curve/peel.py 生成，不要手改：用户那张图里取下来的原画。', '## PTS = 图里走路猫的轮廓点（猫坐标）；U = 每个轮廓点在贴图上的位置；IN = 往里多深', f'const OUT := {OUT}.0']
for ps, R in SET.items():
    for n, (p, u, d) in R.items():
        N = n.upper() + ('' if ps == 'st' else '_' + ps.upper()); fn = n + ('' if ps == 'st' else '_' + ps)
        o += [f'const {N}: Texture2D = preload("res://art/curve/p_{fn}.png")', f'const {N}_PTS: Array[Vector2] = [{v(p)}]', f'const {N}_U: Array[float] = [{", ".join("%.4f" % q for q in u)}]']
        if 1: o += [f'const {N}_IN := {d}.0']
o += ['const HEAD: Texture2D = preload("res://art/curve/c_head.png")', 'const HEAD_BOW: Texture2D = preload("res://art/curve/c_head_bow.png")', 'const HEAD_RECT := Rect2(%d, %d, %d, %d)' % HR, f'const GRID := {GN}', f'const HEAD_GRID: Array[Vector2] = [{v(gxy)}]', f'const HEAD_SIT: Texture2D = preload("res://art/curve/c_head_sit.png")', f'const HEAD_GRID_SIT: Array[Vector2] = [{v(gs)}]', f'const HEAD_POLY_SIT: Array[Vector2] = [{v(polys)}]', f'const HEAD_GRID_BOW: Array[Vector2] = [{v(gb)}]', f'const HEAD_POLY: Array[Vector2] = [{v(poly)}]', f'const HEAD_POLY_BOW: Array[Vector2] = [{v(polyb)}]']
o += [f'const HF_BOW_PTS: Array[Vector2] = [{v(HF_BOW)}]']
o += ['## 头在坐着、趴低时的位置（移动、转多少）', 'const HEAD_SIT_AT := Vector2(%.1f, %.1f)' % SITX[:2], 'const HEAD_SIT_ROT := %.3f' % SITX[2], 'const HEAD_BOW_AT := Vector2(%.1f, %.1f)' % tuple(BAT)]
for n, (x, y, w, h) in spr.items(): o += [f'const {n.upper()}: Texture2D = preload("res://art/curve/c_{n}.png")', f'const {n.upper()}_AT := Vector2({x:.1f}, {y:.1f})', f'const {n.upper()}_R := Vector2({w:.1f}, {h:.1f})']
o += ['const YAWN: Texture2D = preload("res://art/curve/c_yawn.png")', 'const YAWN_RECT := Rect2(%.1f, %.1f, %.1f, %.1f)' % YR]
open(H + '/../../godot/curve_art.gd', 'w', encoding='utf-8', newline='\n').write('\n'.join(o) + '\n')
# 给自己看的预览
bg = lambda t: (t[..., :3] * (t[..., 3:] / 255.) + np.array([200, 200, 160]) * (1 - t[..., 3:] / 255.)).astype(np.uint8)
import sys
if len(sys.argv) > 1:
    for ps, R in SET.items():
        rows = [bg(cv2.imread(A + f'p_{n}{"" if ps == "st" else "_" + ps}.png', -1)) for n in R]; W = max(r.shape[1] for r in rows)
        cv2.imwrite(sys.argv[1].replace('.png', f'_{ps}.png'), np.vstack([np.pad(r, ((4, 4), (0, W - r.shape[1]), (0, 0))) for r in rows]))
    q = [bg(cv2.imread(A + f'c_{n}.png', -1)) for n in ('head', 'head_bow', 'head_sit', 'yawn', 'shut_l', 'shut_r', 'tight_l', 'tight_r')]; hh = max(r.shape[0] for r in q)
    cv2.imwrite(sys.argv[1].replace('.png', '_head.png'), np.hstack([np.pad(r, ((0, hh - r.shape[0]), (0, 6), (0, 0))) for r in q]))
