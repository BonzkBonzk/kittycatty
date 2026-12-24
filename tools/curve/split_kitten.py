"""小猫站立图（art/kitten/src/kitten.png，宽 3200，奶油底）拆成走路骨架要的三张：尾巴 / 远侧两腿 / 身体＋近侧腿＋头（擦掉脸，脸用 cat_face.gd 画）。
python3 -I tools/curve/split_kitten.py   → godot/art/kitten/{tail,far,body}.png，之后 --import，再跑 build_kitten.gd
边界是照原图描边的外缘量的（原图像素）。猫坐标 = (原图 - O) * K + P，站高跟成年一样是 866，进场景才缩小。
"""
import os, cv2, numpy as np
R = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../godot/art/kitten/")
O, K, P = np.array([646, 487]), 0.515, np.array([10, 22])
ORIGIN, TEX, SIZE = np.array([60, 90]), 1.5, (1800, 1575)
TAIL = [(600, 950), (948, 950), (948, 1301), (940, 1316), (918, 1329), (900, 1343), (892, 1358), (868, 1378), (857, 1398), (853, 1415), (838, 1432), (822, 1446), (808, 1462), (780, 1480), (600, 1480)]
HF_TOP = [(1131, 1975), (1143, 1957), (1165, 1938), (1195, 1918), (1203, 1908), (1235, 1925), (1270, 1945), (1310, 1959), (1345, 1969), (1380, 1972), (1406, 1980), (1420, 1998), (1436, 2000)]
FF_TOP = [(1878, 1985), (1892, 1968), (1905, 1958), (1925, 1956), (1945, 1947), (1965, 1943), (2000, 1929), (2040, 1906), (2060, 1899), (2110, 1871), (2130, 1857), (2172, 1829), (2190, 1812), (2225, 1803), (2300, 1803)]
im = cv2.imread(R + "src/kitten.png"); h, w = im.shape[:2]
# 小猫进场景缩成 0.66，线会比成年细：先把线加粗 2 * FAT 像素，上面量的边界跟着往外移
FAT = 6
im = im.astype(np.float32); t = np.clip((im[..., 2] - im[..., 0] - 40) / 45, 0, 1)
wide = cv2.GaussianBlur(cv2.dilate(t, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (2 * FAT + 1, 2 * FAT + 1))), (0, 0), 1.5)[..., None]
core0 = cv2.GaussianBlur(cv2.erode(t, np.ones((5, 5), np.uint8)), (0, 0), 1.5)          # 原来的线中间保留笔触，两边补上旁边那段线的平均颜色
ink = (cv2.GaussianBlur(im * core0[..., None], (0, 0), 6) + .02 * im) / (cv2.GaussianBlur(core0, (0, 0), 6)[..., None] + .02)
im = im * (1 - wide) + (im * core0[..., None] + ink * (1 - core0[..., None])) * wide
TAIL = [(600, 950), (956, 950), (956, 1294), (943, 1310), (925, 1322), (903, 1336), (895, 1352)] + [(x - 4, y - 4) for x, y in TAIL[7:-1]] + TAIL[-1:]
HF_TOP = [(x, y + FAT) for x, y in HF_TOP]; FF_TOP = [(x, y + (FAT if x < 1950 else 0)) for x, y in FF_TOP]          # 胸口那段是毛，不是线，不用移
bg = np.median(im[:60].reshape(-1, 3), axis=0)
line = cv2.morphologyEx((im[..., 2] - im[..., 0] > 48).astype(np.uint8), cv2.MORPH_CLOSE, np.ones((9, 9), np.uint8))
ff = np.zeros((h + 2, w + 2), np.uint8); ff[1:-1, 1:-1] = line; m = np.zeros((h, w), np.uint8); cv2.floodFill(m, ff, (5, 5), 1)
n, lab, st, _ = cv2.connectedComponentsWithStats((m == 0).astype(np.uint8)); cat = (lab == 1 + np.argmax(st[1:, 4])).astype(np.uint8)
# 边缘混到的底色往里换成描边的颜色，不留浅边
core = cv2.erode(cat, np.ones((7, 7), np.uint8)); far_px = cv2.dilate(cat, np.ones((9, 9), np.uint8))
_, idx = cv2.distanceTransformWithLabels((1 - core).astype(np.uint8), cv2.DIST_L2, 5, labelType=cv2.DIST_LABEL_PIXEL)
ys, xs = np.where(core > 0); look = np.zeros((idx.max() + 1, 3), np.float32); look[idx[ys, xs]] = im[ys, xs]
col = np.where(core[..., None] > 0, im, look[idx]); al = cv2.GaussianBlur(cat.astype(np.float32), (0, 0), 1.6)
# 擦脸：两眼、鼻嘴、胡须、腮红
eyes = [np.array(e, float) for e in ((1865.0, 1246.0), (2314.0, 1203.0))]
g = im.sum(2) < 270; cnt, lb, s, c = cv2.connectedComponentsWithStats((g & (cat > 0)).astype(np.uint8)); o = 1 + np.argsort(s[1:, 4])[-2:]; eyes = sorted(c[o].tolist()); print("眼", eyes)
hole = np.zeros((h, w), np.uint8)
for x, y in eyes: cv2.circle(hole, (int(x), int(y)), 104, 1, -1)
for c0, r in (((2119, 1322), (85, 88)), ((1715, 1385), (78, 82)), ((1760, 1350), (90, 60)), ((2448, 1296), (62, 72)), ((2360, 1305), (60, 60))): cv2.ellipse(hole, c0, (r[0] + 12, r[1] + 10), 0, 0, 360, 1, -1)
deep = cv2.erode(cat, np.ones((75, 75), np.uint8)) > 0
keep = ((hole == 0) & deep & (im[..., 1] > 228)).astype(np.float32); small = lambda a: cv2.resize(a, None, fx=.25, fy=.25, interpolation=cv2.INTER_AREA)
kk = small(keep); f = cv2.GaussianBlur(small(col * keep[..., None]), (0, 0), 22) / (cv2.GaussianBlur(kk, (0, 0), 22)[..., None] + 1e-4)
f = cv2.resize(f, (w, h), interpolation=cv2.INTER_LINEAR); q = cv2.GaussianBlur(cv2.dilate(hole, np.ones((9, 9), np.uint8)).astype(np.float32), (0, 0), 5)[..., None]
blank = col * (1 - q) + f * q
def poly(p):
    a = np.zeros((h, w), np.uint8); cv2.fillPoly(a, [np.array(p, np.int32)], 1); return a
tail = poly(TAIL); far = poly(HF_TOP + [(1445, 2012), (1445, 2130), (1139, 2130)]) | poly(FF_TOP + [(2310, 1803), (2310, 2200), (1868, 2200), (1868, 1995)])
soft = lambda a: cv2.GaussianBlur(a.astype(np.float32), (0, 0), 1.2)
body_a = al * (1 - soft(tail)) * (1 - soft(far | poly([(1396, 1990), (1428, 1990), (1428, 2040), (1396, 2040)]))); solid = body_a > .98
# 远侧腿：贴着肚子线的一小条换成下面的颜色，再往上延伸，藏在身体后面
fc, fa = col.copy(), al * far
for top, sl, sr in ((HF_TOP, .30, .45), (FF_TOP, .50, -.15)):          # 左右两条描边往上走的斜度：正 = 越往上越靠左
    x0, x1 = top[0][0], top[-1][0]; bx, by = [p[0] for p in top], [p[1] for p in top]
    for y in range(min(by) - 110, max(by) + 14):
        for x in range(x0 - 60, x1 + 25):
            line = np.interp(x, bx, by); s = line + 12
            if y >= s: continue
            u = np.clip((x - x0) / (x1 - x0), 0, 1); slope = sl + (sr - sl) * u; Y0 = s
            for _ in range(3): X = x + slope * (Y0 - y) if _ else x; Y0 = np.interp(X, bx, by) + 12          # 顺着描边往下找到肚子线下面那一点
            X = int(round(x + slope * (Y0 - y))); Y0 = int(round(Y0))
            if X < x0 or X >= x1 or al[Y0, X] < .5: 
                if y >= line - 3: fa[y, x] = 0
                continue
            if solid[y, x] or y >= line - 3: fc[y, x] = col[Y0, X]; fa[y, x] = al[Y0, X]
# 延伸段跟原来的腿之间会漏一排透明点：补上
full = cv2.morphologyEx(fa, cv2.MORPH_CLOSE, np.ones((9, 9), np.uint8)); gap = ((full - fa) > .02).astype(np.uint8)
fc = np.where(gap[..., None] > 0, cv2.inpaint(np.clip(fc, 0, 255).astype(np.uint8), gap, 5, cv2.INPAINT_TELEA), fc).astype(np.float32); fa = full
# 隔壁那条腿的线留下的碎点不要
n, lb, s, _ = cv2.connectedComponentsWithStats((fa > .02).astype(np.uint8)); fa = fa * (s[lb, 4] > 5000)
# 远侧前脚压暗一点，跟远侧后脚、跟成年一致（BGR）
fc[:, 1800:] *= np.array([.92, .938, .968], np.float32)
# 胸口的毛边下面透出一条亮线：身体贴着这条边的颜色跟着压暗
xx = np.arange(1960, 2300); ey = np.interp(xx, [p[0] for p in FF_TOP], [p[1] for p in FF_TOP]); near = np.clip(1 - (ey - np.arange(h)[:, None]) / 26, 0, 1)[..., None] * np.clip((xx - 1960) / 60, 0, 1)[None, :, None]
blank[:, 1960:2300] *= 1 - near * (1 - np.array([.90, .925, .96], np.float32))
# 尾巴根往身体里多画一截
root = poly([(822, 1446), (952, 1300), (1040, 1370), (900, 1530)]) & (al > .98); root = cv2.dilate(root, np.ones((19, 19), np.uint8)) * (body_a > .5) | (root & solid); root[:1320] = 0
tc = col.copy(); tc[(root > 0) & (cv2.dilate(tail, np.ones((13, 13), np.uint8)) == 0)] = np.median(col[1150:1300, 740:860].reshape(-1, 3), axis=0); grow = cv2.dilate(tail, np.ones((15, 15), np.uint8)); grow[:, 956:] = 0
ta = np.maximum(al * grow, root)
# 尾巴两边的线往身体里接着画，尾巴摆起来时线不会断，也不会冒刺
st = np.zeros((h, w), np.float32); cv2.line(st, (932, 1294), (985, 1350), 1, 30, cv2.LINE_AA); cv2.line(st, (806, 1444), (880, 1486), 1, 32, cv2.LINE_AA); st = cv2.GaussianBlur(st, (0, 0), 1.5) * (body_a > .5) * (tail == 0)
tc = tc * (1 - st[..., None]) + im[1285:1305, 925:940].reshape(-1, 3).mean(0) * st[..., None]; ta = np.maximum(ta, st)
k = K * TEX; d = (P - O * K + ORIGIN) * TEX; M = np.float32([[k, 0, d[0]], [0, k, d[1]]])
for name, c, a in (("body", blank, body_a), ("far", fc, fa), ("tail", tc, ta)):
    p = cv2.GaussianBlur(np.dstack([c * a[..., None], a * 255]).astype(np.float32), (0, 0), .35 / k); p = cv2.warpAffine(p, M, SIZE, flags=cv2.INTER_LINEAR)
    cv2.imwrite(R + name + ".png", np.dstack([np.clip(p[..., :3] / np.maximum(p[..., 3:] / 255, 1e-3), 0, 255), p[..., 3]]).astype(np.uint8))
for t in (HF_TOP + FF_TOP): print(tuple(((np.array(t) - O) * K + P).round().astype(int)), end=" ")
print("\n眼（猫坐标）", [((np.array(e) - O) * K + P).round(1).tolist() for e in eyes])
