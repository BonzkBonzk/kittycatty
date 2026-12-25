class_name ShopItems
extends RefCounted
## 小店卖的东西和数值，要调平衡只改这里（来源：stage2-economy）。love 只在程式里用，不能写在画面上。

const BOX := [
	{"name": "草坪", "price": 0, "coins": 5, "love": 0.0, "say": ""},
	{"name": "旧纸箱", "price": 60, "coins": 8, "love": 0.1, "say": "便便不会再到处都是了"},
	{"name": "塑料盆", "price": 300, "coins": 12, "love": 0.2, "say": "圆圆的边，猫比较喜欢"},
	{"name": "木边大盆", "price": 700, "coins": 17, "love": 0.3, "say": "宽宽的，猫可以转身"},
	{"name": "猫厕所", "price": 1100, "coins": 24, "love": 0.4, "say": "有屋顶，猫最喜欢躲进去"},
]
## carry = 一铲装几坨；dig = 要划多远（点）；mess = 铲完留下多少脏印（0 到 1，越少越快抹平）
const LITTER := [
	{"name": "碎报纸", "price": 0, "carry": 1, "dig": 66.0, "mess": 1.0, "say": ""},
	{"name": "普通砂", "price": 160, "carry": 1, "dig": 50.0, "mess": 0.75, "say": "比较好铲"},
	{"name": "豆腐砂", "price": 500, "carry": 2, "dig": 44.0, "mess": 0.55, "say": "一铲可以装两坨"},
	{"name": "香香砂", "price": 900, "carry": 2, "dig": 36.0, "mess": 0.35, "say": "香香的，很快就抹平"},
	{"name": "云朵砂", "price": 1300, "carry": 3, "dig": 26.0, "mess": 0.2, "say": "一铲可以装三坨，几乎不留印"},
]
const LIST := {"box": BOX, "litter": LITTER}
