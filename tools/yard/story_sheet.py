"""把 godot/tools/story_kib.gd 拍的一格一格拼成故事用的图：python3 tools/yard/story_sheet.py <资料夹>  → play/yard-test/story/cat/dkib0.webp …（一张 6x5 格）"""
import sys, glob
import numpy as np
from PIL import Image
fs = sorted(glob.glob(sys.argv[1] + '/*.png'))
for p in range(0, len(fs), 30):
    part = fs[p:p + 30]
    w, h = Image.open(part[0]).size
    sheet = Image.new('RGBA', (w * 6, h * -(-len(part) // 6)))
    for i, f in enumerate(part):
        a = np.asarray(Image.open(f).convert('RGBA')).astype(float)
        k = a[..., 3:] / 255                      # 透明底拍出来的颜色乘过透明度，除回去边才不会发黑
        a[..., :3] = np.where(k > 0, a[..., :3] / np.maximum(k, 1e-3), 0).clip(0, 255)
        sheet.paste(Image.fromarray(a.round().astype('uint8')), (i % 6 * w, i // 6 * h))
    sheet.save(f'play/yard-test/story/cat/dkib{p // 30}.webp', quality=86, method=6)
