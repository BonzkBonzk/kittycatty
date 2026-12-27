class_name ShopItems
extends RefCounted
## 猫砂和盆用起来怎样，要调只改这里。名字、价钱、什么时候开放、一坨几个金币都在 grow_table.gd，不要在这里再写一份。
## BOX_LOVE 只在程式里用，不能写在画面上。

## 每天第一次清理完，猫多喜欢你一点：照猫砂盆 0 到 4 级
const BOX_LOVE: Array[float] = [0.0, 0.1, 0.2, 0.3, 0.4]
const BOX_SAY: Array[String] = ["", "便便不会再到处都是了", "圆圆的边，猫比较喜欢", "宽宽的，猫可以转身", "滑滑的边，两只小耳朵，猫最喜欢"]
## 猫砂 = 清理更快。carry = 一铲装几坨；dig = 一坨要划多远（点）；spots = 几成的便便会留脏印；mess = 每个脏印要抹多久（0 到 1）
## 改完跑 tools/scoop/timing.sh：每升一级都要比上一级快
const LITTER := [
	{"name": "碎报纸", "carry": 1, "dig": 120.0, "spots": 1.0, "mess": 1.0},
	{"name": "普通砂", "carry": 1, "dig": 85.0, "spots": 1.0, "mess": 0.75},
	{"name": "豆腐砂", "carry": 2, "dig": 70.0, "spots": 0.66, "mess": 0.55},
	{"name": "香香砂", "carry": 2, "dig": 45.0, "spots": 0.5, "mess": 0.35},
	{"name": "云朵砂", "carry": 3, "dig": 28.0, "spots": 0.16, "mess": 0.2},
]
