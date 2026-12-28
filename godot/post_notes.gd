class_name PostNotes
extends Node2D
## 打开的小纸条：镜头推到树干前面，整个背景就是树皮，上面夹着今天的几件小事。规则全部问 YardGrow，这里只管画。
## 手指点哪里也在这里算；去做那件事是 post/chores.gd。

## 每件事的那句说明（GAME_STORY_AND_RULES.md 第二部分第 3 章）
const SAY := {
	"leaves": "扫成一堆，先别让猫看到", "twigs": "免得扎到小脚", "lost_yarn": "滚到哪里去了呢？",
	"pond": "这样鱼才看得到外面", "fence": "被风吹歪了一片"}
const NOTE := Vector2(382, 186)
const TILT: Array[float] = [-0.018, 0.014, -0.01]
var wide := 430.0
var tall := 932.0
var jobs := []                    # [{id, name}]

var a := 0.0                      # 出来多少
var down := ""                    # 手指按着哪个："x"、"go0"…
var dim := Color.WHITE            # 晚上：树皮和纸条跟着暗一点

func _fit() -> Array:             # [每张隔多远, 纸条多大]
	var room := (tall - 160.0 - 30.0) / 3.0                       # 矮的手机纸条小一点，三张都放得下
	return [minf(room, 244.0), minf(1.0, (room - 34.0) / NOTE.y)]

func _at(i: int) -> Transform2D:
	var f := _fit()
	return Transform2D(TILT[i], Vector2.ONE * f[1], 0.0, Vector2(wide / 2.0 + [-3, 3, -1][i], 178.0 + f[0] * i))

func buttons() -> Dictionary:
	if a < 0.9:
		return {}
	var out := {"x": Rect2(wide - 55.0, 93, 42, 42)}
	for i in jobs.size():
		out["go%d" % i] = _at(i) * Rect2(28, 108, 126, 60)
	return out

func hit(p: Vector2) -> String:
	var b := buttons()
	for id: String in b:
		if b[id].grow(4).has_point(p):
			return id
	return ""

func _draw() -> void:
	var t := PostArt.tex("bark")
	var size := t.get_size() / PostArt.PX - Vector2(4, 4)
	var ease_ := 1.0 - pow(1.0 - a, 3.0)
	var k := maxf(wide / size.x, tall / size.y) * lerpf(0.8, 1.02, ease_)
	modulate = Color(1, 1, 1, smoothstep(0.0, 0.55, a))
	draw_texture_rect(t, Rect2(Vector2(wide, tall) / 2.0 - t.get_size() / PostArt.PX * k / 2.0, t.get_size() / PostArt.PX * k), false, dim)
	var c := wide / 2.0
	var soft := dim.lerp(Color.WHITE, 0.45)
	PostArt.put(self, "label", Vector2(c - 24.0, 92), 1.0, 0.0, Transform2D.IDENTITY, soft)
	ScoopKit.text(self, "今天有 %d 件小事，想做再做" % jobs.size() if not jobs.is_empty() else "今天的都做完了，去陪陪猫吧", Vector2(c - 24.0, 114), 20, PostArt.INK, true)
	for i in jobs.size():
		_note(i, soft)
	draw_set_transform_matrix(Transform2D.IDENTITY)
	PostArt.cross(self, Vector2(wide - 34.0, 114))

func _note(i: int, col: Color) -> void:
	var j: Dictionary = jobs[i]
	var late := clampf(a * 1.5 - 0.25 * i, 0.0, 1.0)              # 一张一张夹上来
	var t := _at(i) * Transform2D(0.0, Vector2(0, -26.0 * (1.0 - late)))
	draw_set_transform_matrix(t)
	PostArt.put(self, "note_" + PostArt.NOTES[i], Vector2.ZERO, 1.0, 0.0, t, col)
	PostArt.put(self, "i_" + j.id, Vector2(-128, 96), 1.5, 0.0, t, col)
	ScoopKit.text(self, j.name, Vector2(-68, 50), 25)
	ScoopKit.text(self, SAY[j.id], Vector2(-68, 87), 19)
	PostArt.coins(self, GrowTable.JOB_COINS, Vector2(-44, 137), 24, t)
	var chip := ScoopKit.tex("chip")
	var big := 1.2 * (0.94 if down == "go%d" % i else 1.0)
	draw_texture_rect(chip, Rect2(Vector2(89, 138) + (ScoopKit.at("chip") - Vector2(46, 20)) * big, chip.get_size() / ScoopKit.PX * big), false, col)
	ScoopKit.text(self, "去做", Vector2(89, 138), 21, PostArt.INK, true)
	PostArt.put(self, "peg", Vector2(0, 2), 1.25, 0.0, t, col)
