"""趴着、头还抬着的过渡姿势（Canva MAHeuYcJCgY）：擦掉画好的脸（脸用代码画），算出缩到睡姿大小要的参数。
   python3 -I tools/curve/prep_loaf.py <导出 3200x1800.png> <工作文件夹>   之后照印出来的那行跑 prep_pose.py"""
import cv2, sys, numpy as np
i = cv2.imread(sys.argv[1])[:, 260:2940]; D = sys.argv[2]
s = 3200 / 600                                    # 位置是在 600 宽的小图上看的
y, x = np.mgrid[:i.shape[0], :i.shape[1]]; cx, cy = 396 * s - 260, 196 * s
m = (((x - (387 * s - 260)) / (55 * s)) ** 2 + ((y - cy) / (17 * s)) ** 2 < 1)
m |= (abs(x - 1554) < 20) & (abs(y - 1103) < 16); m |= (abs(x - 2110) < 46) & (abs(y - 1071) < 54)      # 剩下的几根胡须
m = m.astype(np.float32)
fur = np.median(i[(m > 0)], axis=0); soft = cv2.GaussianBlur(m, (0, 0), 6)[..., None]
o = np.where(m[..., None] > 0, fur, i * (1 - soft) + fur * soft).astype(np.uint8); cv2.imwrite(D + '/noface.png', o)
k = .69; W = int(i.shape[1] * k); ox, oy = (600 - 260) * k - 20, 440 * k - 20
cv2.imwrite(D + '/size.png', np.zeros((int(1060 * k) + 30, int(1930 * k) + 30, 4), np.uint8))
print(f'python3 tools/curve/prep_pose.py {D}/noface.png {D}/size.png {W} {ox:.0f} {oy:.0f} godot/art/soft/lie_down.png'); print('脸在图里', cx * k - ox, cy * k - oy)
