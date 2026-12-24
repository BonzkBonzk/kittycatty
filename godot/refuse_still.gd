extends Node2D
## 静态对比图：缩开 / 哈气三种眯眼程度 / 拍手，同比例。REFUSE=输出 png。
## 同时量每一格的身体轮廓（头以外）跟平常坐姿差几个像素；身体不可以跟着头变形。
const POSES := [
	{},
	{"head_off": Vector2(-10, 12), "head_rot": -0.07, "wag": 0.12, "fluff": 1.0, "look": Vector2(18, -4), "hand": Vector2(712, 236), "breath": true, "flat": 1.0,
		"face": {"open": 0.95, "hiss": 0.72, "puff": 1.0, "brave": 0.65, "at": Vector2(4, 0), "blush": 1.0}},
	{"head_off": Vector2(-10, 12), "head_rot": -0.07, "wag": 0.12, "fluff": 1.0, "look": Vector2(18, -4), "hand": Vector2(712, 236), "breath": true, "flat": 1.0,
		"face": {"open": 1.2, "hiss": 1.05, "brave": 0.9, "at": Vector2(4, 0), "blush": 0.6}},
	{"head_off": Vector2(-10, 28), "head_rot": -0.11, "flat": 1.0, "wag": -0.16, "look": Vector2(24, -8), "hand": Vector2(650, 230),
		"face": {"open": 0.98, "worry": 0.85, "brave": 0.72, "puff": 1.0, "at": Vector2(-14, 8), "blush": 0.7}},
	{"head_off": Vector2(-6, 8), "head_rot": -0.07, "flat": 1.0, "wag": 0.14, "look": Vector2(26, 10), "swat": 1.0, "hand": Vector2(752, 520),
		"face": {"open": 0.95, "puff": 1.0, "worry": 1.0, "brave": 0.5, "at": Vector2(6, 2), "blush": 0.9}}]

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

func _puff(box: Node2D, at: Vector2) -> void:
	var n := Node2D.new()
	n.position = at
	n.draw.connect(func() -> void:
		var c := [[Vector2(-17, 4), 11.0], [Vector2(2, -5), 16.0], [Vector2(21, 3), 13.0], [Vector2(4, 9), 11.0]]
		for q in c:
			n.draw_circle(q[0], q[1] + 4.0, Color("d9ab8b"), true, -1.0, true)
		for q in c:
			n.draw_circle(q[0], q[1], Color("fffaf2"), true, -1.0, true))
	box.add_child(n)

func _hand(box: Node2D, at: Vector2) -> void:
	var h := Node2D.new()
	h.position = at
	h.draw.connect(func() -> void:
		h.draw_circle(Vector2.ZERO, 46, Color(0.45, 0.62, 0.80, 0.25), true, -1.0, true)
		h.draw_arc(Vector2.ZERO, 46, 0, TAU, 48, Color(0.36, 0.53, 0.72, 0.8), 5.0, true))
	box.add_child(h)

func _ready() -> void:
	RenderingServer.set_default_clear_color(Color("fdf5e8"))
	var rest := {}
	for i in POSES.size():
		var cat := CurveCat.new()
		var box := Node2D.new()
		box.position = Vector2(335 + i * 1180, 90)
		add_child(box)
		box.add_child(cat)
		var player := CatPlayer.new(cat)
		player.lively = 0.0
		var o := CatAction.rest("sit")
		var p: Dictionary = POSES[i].duplicate(true)
		var hand: Vector2 = p.get("hand", Vector2.INF)
		o.hold = 1.0
		o.merge(p, true)
		o.face = CatAction.rest("sit").face.merged(p.get("face", {}), true)
		player._show(o)
		var l := cat._lines()
		if rest.is_empty():
			var plain := CurveCat.new()
			box.add_child(plain)
			var q := CatPlayer.new(plain)
			q.lively = 0.0
			q._show(CatAction.rest("sit"))
			rest = plain._lines()
			plain.visible = false
		var worst := {}
		for n in l:
			for k in l[n].size():
				if (n == "back" and k == 0) or (n == "chest" and k == 4):
					continue           # 藏在头底下
				worst[n] = maxf(worst.get(n, 0.0), l[n][k].distance_to(rest[n][k]))
		print("BODY ", i, " ", worst)
		if hand != Vector2.INF:
			_hand(box, hand)
		if p.has("breath"):   # 小小一口气
			_puff(box, Vector2(668, 356))
		if p.has("swat"):     # 拍的那一下
			_mark(box, Vector2(672, 402), Vector2(716, 392), Vector2(752, 428))
			_mark(box, Vector2(694, 372), Vector2(748, 362), Vector2(790, 408))
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OS.get_environment("REFUSE"))
	get_tree().quit()
