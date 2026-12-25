"""躺下、翻身中间的两张过渡姿势（Canva）：擦掉画好的脸（脸用代码画），再缩到睡姿的大小、对好毛色和线色。
   python3 -I tools/curve/prep_mid.py down|roll <Canva 导出 3200x1800.png> <工作文件夹>   在仓库根目录跑，直接写进 godot/art/soft/
   位置都是在 600 宽的小图上看的。"""
import cv2, subprocess, sys, numpy as np
A = {   # 脸的中间、擦掉的椭圆 [中心, 半长, 半宽, 歪几度]、另外要擦的小块、缩放、猫的范围（左上右下）、输出
    'down': dict(face=(396, 196), wipe=(387, 196, 55, 17, 0), extra=[(340, 206.8, 3.8, 3), (444.4, 200.8, 8.6, 10.1)], k=.69, box=(112.5, 82.5, 474.4, 281.2), out='lie_down'),      # MAHeuYcJCgY
    'roll': dict(face=(376, 187), wipe=(379, 188, 47, 18, 62), extra=[(350, 154.5, 3, 4), (391.7, 231, 2, 5)], k=.92, box=(125, 100, 476, 247), out='lie_roll')}[sys.argv[1]]                                                  # MAHeu3NikFU
i = cv2.imread(sys.argv[2])[:, 260:2940]; D = sys.argv[3]; s = 3200 / 600
y, x = np.mgrid[:i.shape[0], :i.shape[1]]; x = (x + 260) / s; y = y / s
cx, cy, a, b, r = A['wipe']; r = np.radians(r); u, v = (x - cx) * np.cos(r) + (y - cy) * np.sin(r), (y - cy) * np.cos(r) - (x - cx) * np.sin(r)
m = (u / a) ** 2 + (v / b) ** 2 < 1
for ex, ey, ew, eh in A['extra']: m |= (abs(x - ex) < ew) & (abs(y - ey) < eh)          # 剩下的几根胡须
m = m.astype(np.float32); fur = np.median(i[m > 0], axis=0); soft = cv2.GaussianBlur(m, (0, 0), 6)[..., None]
cv2.imwrite(D + '/noface.png', np.where(m[..., None] > 0, fur, i * (1 - soft) + fur * soft).astype(np.uint8))
k = A['k']; q = lambda px, py: ((px * s - 260) * k - ox, py * s * k - oy); ox = oy = 0; ox, oy = [round(t - 20) for t in q(*A['box'][:2])]
w, h = [int(t) + 20 for t in q(*A['box'][2:])]
cv2.imwrite(D + '/size.png', np.zeros((h, w, 4), np.uint8))
subprocess.run(['python3', '-I', 'tools/curve/prep_pose.py', D + '/noface.png', D + '/size.png', str(int(i.shape[1] * k)), str(ox), str(oy), f'godot/art/soft/{A["out"]}.png'], check=True)
print('脸在图里', q(*A['face']), '大小', w, h)
