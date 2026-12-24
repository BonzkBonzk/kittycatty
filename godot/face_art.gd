class_name FaceArt
## 由 tools/curve/prep_faces.py 生成，不要手改。Canva 画的表情（照我的四格图）：l = 左眼、r = 右眼、m = 嘴。
## 位置从鼻子算。安心闭眼、睡着嘴微张、梦里偷笑、愣住、大哈欠、哈欠后圆圆泪眼、放松。
const FACES := {
	"cozy": {"l": [preload("res://art/face/cozy_l.png"), Rect2(-219, -108, 153, 158)], "r": [preload("res://art/face/cozy_r.png"), Rect2(1, -134, 142, 153)], "m": [preload("res://art/face/cozy_m.png"), Rect2(-43, 5, 97, 85)]},
	"asleep": {"l": [preload("res://art/face/asleep_l.png"), Rect2(-219, -108, 153, 158)], "r": [preload("res://art/face/asleep_r.png"), Rect2(1, -134, 142, 153)], "m": [preload("res://art/face/asleep_m.png"), Rect2(-43, 5, 97, 85)]},
	"dream": {"l": [preload("res://art/face/dream_l.png"), Rect2(-222, -100, 161, 168)], "r": [preload("res://art/face/dream_r.png"), Rect2(17, -121, 150, 162)], "m": [preload("res://art/face/dream_m.png"), Rect2(-47, 7, 103, 89)]},
	"startled": {"l": [preload("res://art/face/startled_l.png"), Rect2(-222, -99, 162, 167)], "r": [preload("res://art/face/startled_r.png"), Rect2(18, -121, 149, 162)], "m": [preload("res://art/face/startled_m.png"), Rect2(-47, 7, 104, 89)]},
	"yawn": {"l": [preload("res://art/face/yawn_l.png"), Rect2(-222, -99, 162, 167)], "r": [preload("res://art/face/yawn_r.png"), Rect2(18, -121, 149, 162)], "m": [preload("res://art/face/yawn_m.png"), Rect2(-83, 5, 168, 185)]},
	"teary": {"l": [preload("res://art/face/teary_l.png"), Rect2(-219, -108, 153, 158)], "r": [preload("res://art/face/teary_r.png"), Rect2(1, -134, 142, 153)], "m": [preload("res://art/face/teary_m.png"), Rect2(-43, 5, 98, 85)]},
	"content": {"l": [preload("res://art/face/content_l.png"), Rect2(-219, -109, 153, 159)], "r": [preload("res://art/face/content_r.png"), Rect2(2, -135, 142, 153)], "m": [preload("res://art/face/content_m.png"), Rect2(-43, 5, 98, 85)]},
}
## 只给没有五官的头（睡姿图）用
const NOSE := [preload("res://art/face/nose.png"), Rect2(-22, -20, 43, 35)]
const WHISKER := [preload("res://art/face/whisker.png"), Rect2(-241, -18, 99, 108)]
