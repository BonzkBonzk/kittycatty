"""把头图上的旧五官（鼻子、胡须、腮红、小脏点）擦掉，换成旁边的毛色；新的脸由 godot/cat_face.gd 用代码画。
python3 -I tools/curve/clean_head.py          → godot/art/curve/c_head_blank.png、c_head_sit_blank.png、c_head_bow_blank.png，之后 Godot 要 --import
"""
import cv2, numpy as np
# 每张图：boxes = 鼻子、腮红、脏点；lines = 胡须（只到描边里面）；edge = 描边外缘 [y..], [x..]，外面的胡须尾巴切掉
HEADS = {
    "c_head_sit": {"boxes": [(585, 535, 648, 592), (300, 560, 412, 650), (780, 510, 850, 595), (362, 505, 390, 535), (475, 502, 508, 535), (565, 598, 592, 625), (775, 480, 800, 500)],
        "lines": [((240, 586), (365, 594), 30), ((275, 672), (372, 624), 28), ((818, 530), (862, 510), 26), ((818, 569), (866, 575), 26)],
        "edge": ([455, 500, 550, 600], [915, 915, 922, 916])},
    "c_head": {"boxes": [(598, 545, 658, 600), (330, 565, 440, 655), (775, 515, 850, 600)],
        "lines": [((262, 586), (376, 595), 30), ((297, 670), (388, 627), 28), ((818, 540), (876, 514), 26), ((822, 576), (880, 582), 26)],
        "edge": ([462, 485, 500, 540, 570, 600], [913, 912, 908, 912, 914, 903])},
    "c_head_bow": {"boxes": [(600, 542, 666, 600), (370, 585, 475, 675), (765, 512, 840, 595), (672, 578, 702, 602)],
        "lines": [((307, 608), (416, 613), 30), ((342, 690), (424, 646), 28), ((802, 538), (862, 512), 26), ((808, 573), (868, 574), 26)],
        "edge": ([462, 480, 500, 540, 560, 600], [882, 890, 892, 899, 899, 892])},
}

def clean(name):
    H = HEADS[name]
    im = cv2.imread(f"godot/art/curve/{name}.png", -1); h, w = im.shape[:2]
    m = np.zeros((h, w), np.uint8)
    for x0, y0, x1, y1 in H["boxes"]:
        cv2.rectangle(m, (x0, y0), (x1, y1), 255, -1)
    for a, b, t in H["lines"]:
        cv2.line(m, a, b, 255, t)
    s = 4; small = cv2.resize(im[..., :3], (w // s, h // s), interpolation=cv2.INTER_AREA); ms = (cv2.resize(m, (w // s, h // s), interpolation=cv2.INTER_AREA) > 0).astype(np.uint8)
    fill = cv2.resize(cv2.GaussianBlur(cv2.inpaint(small, ms, 9, cv2.INPAINT_TELEA), (0, 0), 3), (w, h), interpolation=cv2.INTER_CUBIC).astype(np.float32)
    fur = np.median(im[520:580, 690:770, :3].reshape(-1, 3), axis=0); side = np.clip((np.mgrid[0:h, 0:w][1] - 760) / 40, 0, 1)[..., None]; fill = fill * (1 - side) + fur * side          # 右边靠近描边，inpaint 会把棕色抹进来
    k = cv2.GaussianBlur(m, (0, 0), 4).astype(np.float32)[..., None] / 255; k = np.clip(k * 2, 0, 1)
    im[..., :3] = (im[..., :3] * (1 - k) + fill * k).round().astype(np.uint8)
    yy, xx = np.mgrid[0:h, 0:w]                     # 胡须伸出轮廓外的两小段
    edge = np.interp(yy, *H["edge"]); out = (yy > 462) & (yy < 604)
    im[..., 3] = np.where(out, im[..., 3] * np.clip(edge - xx, 0, 3) / 3, im[..., 3]).astype(np.uint8)
    # flat fur: 毛的里面抹平，擦掉的地方才不会有方块印子（离线条 14 px 以外才抹）
    lum = im[..., :3].astype(np.float32).min(axis=2)
    edge = cv2.dilate(((lum < 205) | (im[..., 3] < 250)).astype(np.uint8), np.ones((29, 29), np.uint8))
    k2 = cv2.GaussianBlur((1 - edge).astype(np.float32), (0, 0), 6)[..., None] * (1 - edge)[..., None]
    wt = cv2.GaussianBlur((1 - edge).astype(np.float32), (0, 0), 22)[..., None] + 1e-4
    soft = cv2.GaussianBlur(im[..., :3].astype(np.float32) * (1 - edge)[..., None], (0, 0), 22) / wt
    im[..., :3] = np.clip(im[..., :3] * (1 - k2) + soft * k2, 0, 255).astype(np.uint8)
    cv2.imwrite(f"godot/art/curve/{name}_blank.png", im)

for n in HEADS:
    clean(n)
