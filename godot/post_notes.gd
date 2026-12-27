class_name PostNotes
extends Node2D
## 打开的小纸条：一条绳子，夹着今天的几件小事。规则全部问 YardGrow，这里只管画。
## 还没接：手指按、去做。等静态图看过才做。

## 每件事的那句说明（GAME_STORY_AND_RULES.md 第二部分第 3 章）
const SAY := {
	"leaves": "扫成一堆，先别让猫看到", "twigs": "免得扎到小脚", "lost_yarn": "滚到哪里去了呢？",
	"pond": "这样鱼才看得到外面", "fence": "被风吹歪了一片"}
const STEP := 142.0
var top := 256.0
var jobs := []                    # [{id, name}]

func _draw() -> void:
	var n := jobs.size()
	for q in [[4.0, "a8734f"], [2.0, "dcb08a"]]:
		draw_line(Vector2(215, 0), Vector2(215, top + STEP * (n - 1) + 10), Color(q[1]), q[0], true)
	PostArt.put(self, "label", Vector2(215, top - 96))
	ScoopKit.text(self, "今天有 %d 件小事，想做再做" % n, Vector2(215, top - 74), 19, PostArt.INK, true)
	for i in n:
		_note(i)
	draw_set_transform_matrix(Transform2D.IDENTITY)
	PostArt.cross(self, Vector2(394, top - 74))

func _note(i: int) -> void:
	var j: Dictionary = jobs[i]
	var t := Transform2D([-0.022, 0.018, -0.014][i], Vector2([213, 218, 214][i], top + STEP * i))
	draw_set_transform_matrix(t)
	PostArt.put(self, "note_" + PostArt.NOTES[i], Vector2.ZERO, 1.0, 0.0, t)
	PostArt.put(self, "i_" + j.id, Vector2(-120, 62), 1.12, 0.0, t)
	ScoopKit.text(self, j.name, Vector2(-70, 32), 20)
	ScoopKit.text(self, SAY[j.id], Vector2(-70, 57), 15, PostArt.SOFT)
	PostArt.coins(self, GrowTable.JOB_COINS, Vector2(-52, 88), 18, t)
	var chip := ScoopKit.tex("chip_on")
	draw_texture_rect(chip, Rect2(Vector2(62, 75) + ScoopKit.at("chip_on") * 0.9, chip.get_size() / ScoopKit.PX * 0.9), false)
	ScoopKit.text(self, "去做", Vector2(103, 93), 17, PostArt.INK, true)
	PostArt.put(self, "peg", Vector2(0, 2), 1.0, 0.0, t)
