extends Node2D
## 铲屎样片：用庭院的一张图当背景，试「点便便 → 牌子 → 清理 → 拉近 → 铲 → 清理 → 拉回」。接进真的庭院后这个场景就不用了。
## 用自己的存档格（不会碰到真的存档）。

const LEVELS := [[0, 0, "草坪"], [2, 1, "塑料盆"], [4, 4, "猫厕所"]]
const SPOT := {0: [Vector2(-10, 400), 0.5], 1: [Vector2(24, 535), 0.27]}      # 近景放在庭院的哪里
var layer := ScoopLayer.new()
var world := Node2D.new()
var hud := Node2D.new()
var level := 0
var picked := {}
var card_t := 0.0
var clock := 0.0
var _js: JavaScriptObject

func _ready() -> void:
	RenderingServer.set_default_clear_color(Color("e6e9c0"))
	GameSave.key = "kittycatty_scoop_demo"
	GameSave.load_all()
	GameSave.d.cats = {"c1": {"name": "奶油", "body": "mid", "love": 10.0}}
	add_child(world)
	add_child(layer)
	add_child(hud)
	world.draw.connect(_draw_world)
	hud.draw.connect(_draw_hud)
	world.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	layer.done.connect(func() -> void: hud.queue_redraw())
	get_viewport().size_changed.connect(_fit)
	var e := OS.get_environment("SCOOP_LEVEL")
	if OS.get_environment("SCOOP_SEED") != "":
		seed(int(OS.get_environment("SCOOP_SEED")))
	set_level(int(e) if e != "" else 0)
	_fit()
	if OS.get_environment("SCOOP_SHOP") != "":          # 小店还没给用户看，样片里没有按钮
		var shop := ShopPanel.new()
		add_child(shop)
		shop.base = layer.base
		GameSave.d.own = {"box": 1, "litter": 1}
		shop.open()
	if OS.get_environment("SCOOP_BOT") != "":
		add_child(load("res://tools/scoop_bot.gd").new())

func set_level(i: int) -> void:
	level = i
	GameSave.d.own = {"box": LEVELS[i][0], "litter": LEVELS[i][1]}
	if OS.get_environment("SCOOP_OWN") != "":               # 量快慢用：盆,砂
		var o := OS.get_environment("SCOOP_OWN").split(",")
		GameSave.d.own = {"box": int(o[0]), "litter": int(o[1])}
	GameSave.d.poop.list = []
	var t := GameSave.now()
	for k in 6:
		GameSave.add_poop("c1", t - int((5.7 - k) * 4 * 3600) - randi_range(0, 3000))
	var l: Array = GameSave.d.poop.list            # 样片每次都看得到一样惊喜和特别的一坨
	for q: Dictionary in l:
		q.hide = ""
		q.kind = randi() % 3
	if level > 0:                                  # 盆里也有结块的尿团
		for k in [0, 4]:
			l[k].what = "pee"
	l[1].kind = 3
	l[3].hide = ["coin10", "sock", "yarn", "fish", "bell"].pick_random()
	GameSave.save()
	picked = {}

func spot() -> Array:
	return SPOT[mini(level, 1)]

func _fit() -> void:
	var v := get_viewport_rect().size
	var k := maxf(minf(v.x / 430.0, v.y / 800.0), v.y / 932.0)
	layer.base = Transform2D(0.0, Vector2(k, k), 0.0, Vector2((v.x - 430.0 * k) / 2.0, (v.y - 932.0 * k) * 0.78))
	layer.top = maxf(66.0, -layer.base.origin.y / k + 14.0)

func _process(dt: float) -> void:
	clock += dt
	card_t += dt
	layer.fit()
	world.transform = layer.view
	hud.transform = layer.base
	world.queue_redraw()
	hud.queue_redraw()

func at(q: Dictionary) -> Vector2:
	return spot()[0] + ScoopLayer.where(q) * spot()[1]

func _unhandled_input(e: InputEvent) -> void:
	if not (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT) or layer.state != "":
		return
	var p: Vector2 = layer.base.affine_inverse() * e.position
	if p.y > 846.0:
		for i in 3:
			if absf(p.x - (105 + 110 * i)) < 50.0:
				layer.play("tap")
				set_level(i)
		return
	if not picked.is_empty() and _card().grow(-4).has_point(p):
		if p.y > _card().position.y + 56.0:
			layer.play("tap")
			picked = {}
			layer.open(spot()[0], spot()[1])
		return
	var best := 46.0
	var was := picked
	picked = {}
	for q: Dictionary in GameSave.d.poop.list:
		var m := p.distance_to(at(q) + Vector2(0, -8))
		if m < best:
			best = m
			picked = q
	if not picked.is_empty() and picked != was:
		card_t = 0.0
		layer.play("tap", 1.2)

func _card() -> Rect2:
	var p := at(picked)
	return Rect2(clampf(p.x - 118.0, 14.0, 180.0), p.y - 150.0, 236, 112)

func _draw_world() -> void:
	var ci := world
	ci.draw_texture_rect(ScoopKit.tex("test/yard"), Rect2(-60, 0, 550, 932), false)
	var s: float = spot()[1]
	var o: Vector2 = spot()[0]
	var b: int = LEVELS[level][0]
	if b > 0:
		if b == 4:
			ScoopKit.put(ci, "roof_b", o + Vector2(215, 452) * s, Vector2(s, s) * 1.75)
			ScoopKit.put(ci, "roof_f", o + Vector2(215, 452) * s, Vector2(s, s) * 1.75)
		_small("shade", o, s)
		_small("sand%d" % LEVELS[level][1], o, s)
		_small("box%d" % b, o, s)
	else:
		if not GameSave.d.poop.list.is_empty() or layer.state != "":
			ScoopKit.put(ci, "bald", o, Vector2(s, s), 0.0, Color(1, 1, 1, 1.0 - layer.green if layer.state != "" else 1.0))
		_small("lawn", o, s)
	var l: Array = GameSave.d.poop.list.duplicate()
	l.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return x.v < y.v)
	for q: Dictionary in l:
		var hop := absf(sin(clock * 5.0)) * 3.0 if is_same(q, picked) else 0.0
		ScoopKit.put(ci, ScoopLayer.pic(q), at(q) - Vector2(0, hop), Vector2(s, s) * (1.0 if b == 0 else 1.15))
		ScoopKit.put(ci, "mound%d" % LEVELS[level][1] if b > 0 else ["grassy", "grassy2", "grassy3"][int(ScoopLayer.where(q).x) % 3], at(q) + Vector2(0, 7 * s), Vector2(s, s))
	ScoopLayer.shadow(ci, Vector2(262, 652), Vector2(54, 9))
	ci.draw_texture_rect(ScoopKit.tex("test/cat_small"), Rect2(203, 550, 118, 102), false)

func _small(n: String, o: Vector2, s: float) -> void:
	ScoopKit.put(world, n, o, Vector2(s, s))

func _draw_hud() -> void:
	var ci := hud
	ScoopKit.put(ci, "coins", Vector2(16, layer.top))
	ScoopKit.put(ci, "coin", Vector2(40, layer.top + 22))
	ScoopKit.text(ci, str(int(round(layer.shown)) if layer.state != "" else int(GameSave.d.coins)), Vector2(62, layer.top + 22), 21)
	if layer.state != "":
		return
	if not picked.is_empty():
		var a := smoothstep(0.0, 0.14, card_t)
		var c := _card()
		var up := 10.0 * (1.0 - a)
		ScoopKit.put(ci, "card", c.position + Vector2(0, up), Vector2.ONE, 0.0, Color(1, 1, 1, a))
		ScoopKit.who(ci, picked.cat, c.position + Vector2(38, 34 + up), 19.0, a)
		ScoopKit.text(ci, GameSave.cat_name(picked.cat) + "拉的", c.position + Vector2(66, 24 + up), 18, Color(ScoopKit.INK, a))
		ScoopKit.text(ci, GameSave.when(picked.at), c.position + Vector2(66, 44 + up), 15, Color(ScoopKit.SOFT, a))
		ScoopKit.put(ci, "go", c.position + Vector2(15, 60 + up), Vector2.ONE, 0.0, Color(1, 1, 1, a))
		ScoopKit.text(ci, "清理", c.position + Vector2(118, 82 + up), 20, Color(ScoopKit.INK, a), true)
	elif not GameSave.d.poop.list.is_empty():
		ScoopKit.put(ci, "hintbar", Vector2(110, 790))
		ScoopKit.text(ci, "点一坨便便看看", Vector2(215, 809), 18, ScoopKit.INK, true)
	for i in 3:
		var p := Vector2(105 + 110 * i, 878)
		ScoopKit.put(ci, "chip_on" if i == level else "chip", p - Vector2(46, 20))
		ScoopKit.text(ci, LEVELS[i][2], p, 18, ScoopKit.INK, true)
