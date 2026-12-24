extends Node2D
## 静态图：还没信任你的部位被硬摸时的抗拒。REFUSE=输出 png。只摆姿势，还不是动作。
const POSES := [
	{"head_off": Vector2(-72, 78), "head_rot": -0.12, "chest_y": 44.0, "hip_y": 12.0, "flat": 1.0, "wag": -0.16, "look": Vector2(24, -8), "lean": -0.05,
		"face": {"open": 1.12, "worry": 1.0, "at": Vector2(-22, 14), "blush": 0.35}},
	{"head_off": Vector2(-68, 46), "head_rot": -0.11, "chest_y": 32.0, "hip_y": 8.0, "flat": 1.0, "wag": 0.12, "look": Vector2(16, -4), "lean": -0.045,
		"face": {"open": 0.86, "hiss": 1.0, "at": Vector2(4, 0), "blush": 0.5}},
	{"head_off": Vector2(-44, 26), "head_rot": -0.13, "chest_y": 10.0, "flat": 0.95, "wag": 0.14, "look": Vector2(24, 8), "lean": -0.05, "swat": 2.05,
		"face": {"open": 1.0, "worry": 1.0, "at": Vector2(6, 8), "blush": 0.55}}]

func _mark(box: Node2D, a: Vector2, b: Vector2, c: Vector2) -> void:
	var l := Line2D.new()
	for k in 13:
		var u := k / 12.0
		l.add_point(a.lerp(b, u).lerp(b.lerp(c, u), u))
	l.width = 7.0
	l.default_color = Color("d39a78")
	l.antialiased = true
	l.begin_cap_mode = Line2D.LINE_CAP_ROUND
	l.end_cap_mode = Line2D.LINE_CAP_ROUND
	box.add_child(l)

func _hand(box: Node2D, at: Vector2) -> void:
	var h := Node2D.new()
	h.position = at
	h.draw.connect(func() -> void:
		h.draw_circle(Vector2.ZERO, 46, Color(0.45, 0.62, 0.80, 0.25), true, -1.0, true)
		h.draw_arc(Vector2.ZERO, 46, 0, TAU, 48, Color(0.36, 0.53, 0.72, 0.8), 5.0, true))
	box.add_child(h)

func _ready() -> void:
	RenderingServer.set_default_clear_color(Color("fdf5e8"))
	for i in POSES.size():
		var cat := CurveCat.new()
		var box := Node2D.new()
		box.position = Vector2(400 + i * 1080, 90)
		add_child(box)
		box.add_child(cat)
		var player := CatPlayer.new(cat)
		player.lively = 0.0
		var o := CatAction.rest("sit")
		var p: Dictionary = POSES[i].duplicate(true)
		o.face.merge(p.face, true)
		p.erase("face")
		o.merge(p, true)
		player._show(o)
		cat.transform = Transform2D(Vector2(1, 0), Vector2(-p.lean, 1), Vector2(p.lean * 862.0, 0))
		_hand(box, [Vector2(690, 250), Vector2(690, 330), Vector2(705, 330)][i])
		if i == 1:             # 哈出来的气
			_mark(box, Vector2(572, 408), Vector2(604, 406), Vector2(630, 392))
			_mark(box, Vector2(566, 440), Vector2(600, 448), Vector2(632, 444))
		if i == 2:             # 拍的那一下
			_mark(box, Vector2(600, 632), Vector2(640, 624), Vector2(668, 594))
			_mark(box, Vector2(620, 664), Vector2(672, 654), Vector2(704, 614))
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OS.get_environment("REFUSE"))
	get_tree().quit()
