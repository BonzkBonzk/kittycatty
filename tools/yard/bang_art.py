#!/usr/bin/env python3
"""小聊天框里的叹号：下面那一点是猫掌。python3 tools/yard/bang_art.py → godot/art/yard/bang.png（2.5 倍，原点 = 左上角）"""
import os
from PIL import Image, ImageDraw, ImageFilter
S = 16                                              # 先画大再缩小
W, H = 28, 48                                       # 点
LINE, FILL, LIGHT = (176, 96, 80, 255), (232, 128, 112, 255), (246, 168, 150, 255)

def shape(d, grow, col):
    def dot(x, y, a, b):
        d.ellipse([(x - a - grow) * S, (y - b - grow) * S, (x + a + grow) * S, (y + b + grow) * S], fill=col)
    for i in range(61):                             # 上宽下窄的一竖，两头圆
        t = i / 60
        dot(14 + .5 * (1 - t), 7.2 + 17.3 * t, 5.0 - 2.1 * t, 5.0 - 2.1 * t)
    dot(14, 41, 5.0, 3.9)                           # 猫掌
    for x, y in ((6.6, 36.8), (11.2, 33.4), (16.8, 33.4), (21.4, 36.8)):
        dot(x, y, 1.75, 2.1)

im = Image.new('RGBA', (W * S, H * S), (0, 0, 0, 0))
d = ImageDraw.Draw(im)
shape(d, 1.1, LINE)
shape(d, 0, FILL)
hi = Image.new('RGBA', im.size, (0, 0, 0, 0))
ImageDraw.Draw(hi).ellipse([11.2 * S, 4.2 * S, 14.2 * S, 12.5 * S], fill=LIGHT)
im.alpha_composite(hi.filter(ImageFilter.GaussianBlur(S * .6)))
out = os.path.join(os.path.dirname(__file__), '../../godot/art/yard/bang.png')
im.resize((int(W * 2.5), int(H * 2.5)), Image.LANCZOS).save(out)
