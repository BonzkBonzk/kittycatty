class_name PostLetter
extends Node2D
## 打开的信：信纸从信封里伸出来，上面贴 7 张邮票，来一天盖一个邮戳。规则全部问 YardGrow，这里只管画。
## 还没接：慢慢飘下来、手指按、断了补签。等静态图看过才做。

const LEFT := 32.0
const TOP := 280.0
var day := {}                     # YardGrow.card()
var got := 0                      # 今天拿到几个金币

func _draw() -> void:
	PostArt.put(self, "flap", Vector2(215, TOP + 356))
	PostArt.put(self, "sheet", Vector2(215, TOP))
	ScoopKit.text(self, "第 %d 天，送你 %d 金币" % [day.cell, got], Vector2(215, TOP + 46), 25, PostArt.INK, true)
	for i in GrowTable.LOGIN.size():
		_stamp(i)
	var it: Dictionary = day.item
	var name_: String = it.name if not it.is_empty() else "%d 金币" % day.coins
	ScoopKit.text(self, "第 7 天送你：" + name_, Vector2(LEFT + 24, TOP + 326), 19)
	ScoopKit.put(self, "chip", Vector2(284, TOP + 308), Vector2(96.0 / 92.0, 36.0 / 40.0))
	ScoopKit.text(self, "换一样", Vector2(332, TOP + 326), 16, PostArt.INK, true)
	PostArt.put(self, "pocket", Vector2(215, TOP + 356))
	PostArt.cross(self, Vector2(380, TOP + 6))

func _stamp(i: int) -> void:
	var last := i == GrowTable.LOGIN.size() - 1
	var on := i < int(day.cell)
	var c := Vector2(LEFT + 19 + 38 + (i % 4) * 84.0, TOP + 128 + (i / 4) * 98.0)
	if last:
		c.x += 41.0
	PostArt.put(self, "stamp_big" if last else "stamp_on" if on else "stamp", c)
	if last:
		PostArt.put(self, "crown", c + Vector2(62, -30), 1.0, 0.3)
		ScoopKit.text(self, str(i + 1), c + Vector2(-62, -24), 15, PostArt.SOFT, true)
		if day.item.is_empty():
			PostArt.coins(self, day.coins, c, 24)
		else:
			YardShop.draw_item(self, day.item.id, Rect2(c - Vector2(50, 34), Vector2(100, 68)), 1.0)
		return
	ScoopKit.text(self, str(i + 1), c + Vector2(-22, -24), 15, PostArt.SOFT, true)
	if on:
		PostArt.put(self, "mark", c + Vector2(4, -7), 0.98, [-0.2, 0.14, -0.08, 0.22, -0.16, 0.1][i])
	PostArt.coins(self, GrowTable.LOGIN[i], c + Vector2(0, 25 if on else 4), 14 if on else 18, Transform2D.IDENTITY, PostArt.INK)
