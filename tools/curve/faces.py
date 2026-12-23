"""把录影里每一帧的脸放大排成一张图，给用户看之前要从头看到尾。
   用法：python3 tools/curve/big.py <夹> <秒> <动作> && python3 tools/curve/faces.py <夹> <输出.png> [每几帧取一张，默认 3]"""
import sys, glob, cv2, numpy as np
D, O = sys.argv[1:3]; step = int(sys.argv[3]) if len(sys.argv) > 3 else 3; r = []
for k, p in list(enumerate(sorted(glob.glob(D + '/f*.png'))))[::step]:
    im = cv2.imread(p); d = im.astype(int).sum(2) < 330; d[:600] = d[1700:] = False; ys, xs = np.where(d)      # 深棕色 = 眼睛
    if len(xs) < 20: continue
    x, y = max(200, (xs.min() + xs.max()) // 2), int(np.median(ys)); c = cv2.resize(cv2.copyMakeBorder(im, 0, 0, 0, 200, cv2.BORDER_REPLICATE)[y-150:y+150, x-200:x+200], (320, 240))
    cv2.putText(c, str(k), (5, 20), 0, .6, (0, 0, 200), 2); r.append(c)
r += [np.zeros((240, 320, 3), np.uint8)] * (-len(r) % 6)
cv2.imwrite(O, np.vstack([np.hstack(r[i:i+6]) for i in range(0, len(r), 6)]))
