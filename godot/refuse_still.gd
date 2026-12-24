extends Node2D
## 静态对比图：平常坐姿 / 被摸 / 缩开 / 哈气 / 拍手，同比例。REFUSE=输出 png。
## 同时量每一格的身体轮廓（头以外）跟平常坐姿差几个像素；身体不可以跟着头变形。
const POSES := [
	{},
	{"pet": true},
	{"head_off": Vector2(-18, 28), "head_rot": -0.13, "flat": 1.0, "wag": -0.16, "look": Vector2(24, -8),
		"face": {"open": 1.12, "worry": 1.0, "at": Vector2(-18, 12), "blush": 0.35}},
	{"head_off": Vector2(-14, 14), "head_rot": -0.11, "flat": 1.0, "wag": 0.12, "look": Vector2(16, -4),
		"face": {"open": 0.86, "hiss": 1.0, "at": Vector2(4, 0), "blush": 0.5}},
	{"head_off": Vector2(-14, 10), "head_rot": -0.12, "flat": 0.95, "wag": 0.14, "look": Vector2(24, 4), "swat": 2.05,
		"face": {"open": 0.84, "worry": 0.8, "at": Vector2(6, 4), "blush": 0.5}}]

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
	var rest := {}
	for i in POSES.size():
		var cat := CurveCat.new()
		var box := Node2D.new()
		box.position = Vector2(390 + i * 1000, 90)
		add_child(box)
		box.add_child(cat)
		var player := CatPlayer.new(cat)
		player.lively = 0.0
		var o := CatAction.rest("sit")
		var p: Dictionary = POSES[i].duplicate(true)
		var hand: Vector2 = [Vector2.INF, Vector2(520, 70), Vector2(650, 230), Vector2(690, 330), Vector2(705, 330)][i]
		if p.has("pet"):         # 真的动作算出来的那一格，不是另外摆的
			var act := PetAction.new()
			act.start()
			act.finger = hand
			act.seen = true
			act.down = true
			for k in 90:
				o = CatAction.rest("sit")
				act.apply(o, k / 30.0, 1.0 / 30.0)
		else:
			o.hold = 1.0
			o.face.merge(p.get("face", {}), true)
			p.erase("face")
			o.merge(p, true)
		player._show(o)
		var l := cat._lines()
		if i == 0:
			rest = l
		var worst := {}
		for n in l:
			for k in l[n].size():
				if (n == "back" and k == 0) or (n == "chest" and k == 4):
					continue           # 藏在头底下
				worst[n] = maxf(worst.get(n, 0.0), l[n][k].distance_to(rest[n][k]))
		print("BODY ", i, " ", worst)
		if hand != Vector2.INF:
			_hand(box, hand)
		if i == 3:             # 哈出来的气
			_mark(box, Vector2(606, 420), Vector2(638, 418), Vector2(664, 404))
			_mark(box, Vector2(598, 452), Vector2(632, 460), Vector2(664, 456))
		if i == 4:             # 拍的那一下
			_mark(box, Vector2(610, 632), Vector2(650, 624), Vector2(678, 594))
			_mark(box, Vector2(630, 664), Vector2(682, 654), Vector2(714, 614))
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OS.get_environment("REFUSE"))
	get_tree().quit()
