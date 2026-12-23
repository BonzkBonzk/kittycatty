class_name FaceArt
## 由 tools/curve/prep_faces.py 生成，不要手改。Canva 画的表情（照我的四格图）：l = 左眼、r = 右眼、m = 嘴。
## 位置从鼻子算。撑着、快睡着、睡着嘴微张、梦里偷笑、愣住、大哈欠、哈欠后泪眼、放松。
const FACES := {
	"tired": {"l": [preload("res://art/face/tired_l.png"), Rect2(-222, -100, 162, 169)], "r": [preload("res://art/face/tired_r.png"), Rect2(17, -121, 151, 162)], "m": [preload("res://art/face/tired_m.png"), Rect2(-47, 7, 104, 89)]},
	"drowsy": {"l": [preload("res://art/face/drowsy_l.png"), Rect2(-221, -100, 161, 168)], "r": [preload("res://art/face/drowsy_r.png"), Rect2(18, -121, 150, 162)], "m": [preload("res://art/face/drowsy_m.png"), Rect2(-47, 7, 104, 89)]},
	"asleep": {"l": [preload("res://art/face/asleep_l.png"), Rect2(-222, -100, 162, 169)], "r": [preload("res://art/face/asleep_r.png"), Rect2(17, -121, 150, 162)], "m": [preload("res://art/face/asleep_m.png"), Rect2(-47, 7, 104, 89)]},
	"dream": {"l": [preload("res://art/face/dream_l.png"), Rect2(-222, -100, 162, 168)], "r": [preload("res://art/face/dream_r.png"), Rect2(17, -122, 150, 163)], "m": [preload("res://art/face/dream_m.png"), Rect2(-47, 7, 103, 89)]},
	"startled": {"l": [preload("res://art/face/startled_l.png"), Rect2(-222, -100, 162, 169)], "r": [preload("res://art/face/startled_r.png"), Rect2(17, -121, 151, 162)], "m": [preload("res://art/face/startled_m.png"), Rect2(-47, 7, 104, 89)]},
	"yawn": {"l": [preload("res://art/face/yawn_l.png"), Rect2(-222, -100, 162, 169)], "r": [preload("res://art/face/yawn_r.png"), Rect2(17, -121, 150, 162)], "m": [preload("res://art/face/yawn_m.png"), Rect2(-83, 5, 168, 186)]},
	"teary": {"l": [preload("res://art/face/teary_l.png"), Rect2(-222, -100, 162, 169)], "r": [preload("res://art/face/teary_r.png"), Rect2(17, -121, 150, 162)], "m": [preload("res://art/face/teary_m.png"), Rect2(-47, 7, 104, 89)]},
	"content": {"l": [preload("res://art/face/content_l.png"), Rect2(-222, -99, 162, 168)], "r": [preload("res://art/face/content_r.png"), Rect2(17, -121, 150, 162)], "m": [preload("res://art/face/content_m.png"), Rect2(-47, 7, 104, 89)]},
}
