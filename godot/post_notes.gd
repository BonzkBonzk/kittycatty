class_name PostNotes
extends Node2D
## 打开的小纸条：镜头推到树干前面，整个背景就是树皮，上面夹着今天的几件小事。规则全部问 YardGrow，这里只管画。
## 还没接：手指按、去做。等静态图看过才做。

## 每件事的那句说明（GAME_STORY_AND_RULES.md 第二部分第 3 章）
const SAY := {
	"leaves": "扫成一堆，先别让猫看到", "twigs": "免得扎到小脚", "lost_yarn": "滚到哪里去了呢？",
	"pond": "这样鱼才看得到外面", "fence": "被风吹歪了一片"}
const NOTE := Vector2(382, 186)
var wide := 430.0
var tall := 932.0
var jobs := []                    # [{id, name}]

func _draw() -> void:
	var t := PostArt.tex("bark")
	var size := t.get_size() / PostArt.PX - Vector2(4, 4)
	var k := maxf(wide / size.x, tall / size.y) * 1.02
	draw_texture_rect(t, Rect2(Vector2(wide, tall) / 2.0 - t.get_size() / PostArt.PX * k / 2.0, t.get_size() / PostArt.PX * k), false)
	var c := wide / 2.0
	PostArt.put(self, "label", Vector2(c - 24.0, 92))
	ScoopKit.text(self, "今天有 %d 件小事，想做再做" % jobs.size(), Vector2(c - 24.0, 114), 20, PostArt.INK, true)
	var room := (tall - 160.0 - 30.0) / 3.0                       # 矮的手机纸条小一点，三张都放得下
	var fit := minf(1.0, (room - 34.0) / NOTE.y)
	for i in jobs.size():
		_note(i, Vector2(c, 178.0 + minf(room, 244.0) * i), fit)
	draw_set_transform_matrix(Transform2D.IDENTITY)
	PostArt.cross(self, Vector2(wide - 34.0, 114))

func _note(i: int, p: Vector2, k: float) -> void:
	var j: Dictionary = jobs[i]
	var t := Transform2D([-0.018, 0.014, -0.01][i], Vector2(k, k), 0.0, p + Vector2([-3, 3, -1][i], 0))
	draw_set_transform_matrix(t)
	PostArt.put(self, "note_" + PostArt.NOTES[i], Vector2.ZERO, 1.0, 0.0, t)
	PostArt.put(self, "i_" + j.id, Vector2(-128, 96), 1.5, 0.0, t)
	ScoopKit.text(self, j.name, Vector2(-68, 50), 25)
	ScoopKit.text(self, SAY[j.id], Vector2(-68, 87), 19)
	PostArt.coins(self, GrowTable.JOB_COINS, Vector2(-44, 137), 24, t)
	var chip := ScoopKit.tex("chip_on")
	draw_texture_rect(chip, Rect2(Vector2(34, 114) + ScoopKit.at("chip_on") * 1.2, chip.get_size() / ScoopKit.PX * 1.2), false)
	ScoopKit.text(self, "去做", Vector2(89, 138), 21, PostArt.INK, true)
	PostArt.put(self, "peg", Vector2(0, 2), 1.25, 0.0, t)
