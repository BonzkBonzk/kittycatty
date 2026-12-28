extends SceneTree
## 信和小纸条的静态图：开真的庭院，把新东西放上去截图。只给我们看样子用，不碰真的存档。
## POST_OUT=/tmp/post YARD_NOW=<白天的时间> xvfb-run godot4 --path godot --script res://tools/post_demo.gd --resolution 860x1864 --fixed-fps 60
const BOX := Vector2(1660, 306)            # 信箱的脚：大树右后，靠围栏，在大树和小店中间。左边有栅栏门和名牌，放左边会盖住名牌
var yard: Node2D
var top: Node2D
var things := []

func _initialize() -> void:
	OS.set_environment("YARD_SAVE", "kittycatty_test_post")
	for x in ["", "_bak"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://kittycatty_test_post%s.json" % x))
	yard = load("res://yard.tscn").instantiate()
	root.add_child(yard)
	_go.call_deferred()

func _go() -> void:
	seed(4)
	var g := YardGrow._open()
	GameSave.d.coins = 139
	GameSave.d.poop.list = []
	yard.talk.shown = 139.0
	g.bowl = GameSave.now()
	yard.cat.plan = ["wait 99", "wait 99"] as Array[String]
	yard.talk.refresh()
	var only := OS.get_environment("POST_ONLY")
	for q in [["1_letter_falls", 12], ["2_letter_in", 12], ["3_letter_open", 12], ["4_notes_tree", 12], ["5_notes_open", 12], ["6_sweep", 12], ["7_notes_small", 3], ["8_notes_old", 50], ["9_box", 12]]:
		if only == "" or q[0] in only.split(","):
			await _shot(q[0], q[1])
	quit()

func _put(node: Node, to: Node) -> void:
	to.add_child(node)
	things.append(node)

func _shot(what: String, lv: int) -> void:
	for t: Node in things:
		t.free()
	things.clear()
	YardGrow._open().lv = lv
	yard.tree.level = 0
	yard.tree.refresh()
	yard.keep_off()
	yard.talk.toast_t = 99.0
	yard.go_close("")
	yard.near = 0.0
	yard._look(1470.0)
	var letter_in := what != "1_letter_falls"
	var kinds: Dictionary = yard._json("res://art/items/kinds.json")
	things.append(yard._sprite("mailbox_s", kinds.mailbox.at_s, BOX, false, 0.0, yard.shadows, "res://art/items/"))
	var pic := "mail_" + OS.get_environment("POST_BOX") + ("_in" if letter_in and what != "3_letter_open" else "")
	var at := PostArt.at(pic)
	things.append(yard._sprite(pic, [at.x, at.y], BOX, false, 0.0, yard.stand, PostArt.DIR))
	var bits := Node2D.new()
	_put(bits, yard.tree)
	bits.draw.connect(func() -> void:
		for b: Dictionary in PostArt.bits(yard.tree, 3):
			PostArt.put(bits, b.pic, b.at, b.k))
	var over := Node2D.new()
	_put(over, yard.talk)
	match what:
		"1_letter_falls":
			over.draw.connect(_falling.bind(over))
		"2_letter_in":
			over.draw.connect(func() -> void:
				var p: Vector2 = yard.screen(BOX + Vector2(-16, -112)) / yard.talk.unit
				var t := ScoopKit.tex("say")
				over.draw_set_transform(p, 0.0, Vector2(-0.6, 0.6))
				over.draw_texture_rect(t, Rect2(ScoopKit.at("say"), t.get_size() / ScoopKit.PX), false)
				over.draw_set_transform(Vector2.ZERO)
				ScoopKit.text(over, "！", p + YardTalk.BUBBLE_MID * Vector2(-0.6, 0.6), 25, Color("e0826f"), true))
		"3_letter_open":
			yard.go_close("shop", BOX + Vector2(0, 78), 2.0)
			yard.near = 1.0
			var p := PostLetter.new()
			p.day = {"cell": 3, "item": YardGrow.item("lamp"), "coins": 0}
			p.got = GrowTable.LOGIN[2]
			_put(p, yard.talk)
		"5_notes_open":
			yard.go_close("shop", yard.tree.position + Vector2(0, 60), 1.9)
			yard.near = 1.0
			bits.visible = false
			var p := PostNotes.new()
			p.jobs = [{"id": "leaves", "name": "扫一扫落叶"}, {"id": "lost_yarn", "name": "找回猫弄丢的毛线球"}, {"id": "twigs", "name": "捡一捡小树枝"}]
			p.wide = yard.talk.wide
			p.tall = yard.talk.tall
			_put(p, yard.talk)
			p.show_behind_parent = true            # 金币和名字留在最上面
		"9_box":
			yard.go_close("shop", BOX + Vector2(0, -30), 1.75)
			yard.near = 1.0
		"6_sweep":
			_sweep()
	yard._frame()
	RenderingServer.render_loop_enabled = false            # 等的时候不画，快很多；要配 --fixed-fps 60
	for i in 20:
		await process_frame
	RenderingServer.render_loop_enabled = true
	for i in 3:
		await process_frame
	root.get_texture().get_image().save_png("%s/%s.png" % [OS.get_environment("POST_OUT"), what])

## 信飘下来：左右荡着，后面一点点淡淡的路线
func _falling(n: Node2D) -> void:
	var path := PackedVector2Array()
	for i in 61:
		var t := i / 60.0
		path.append(Vector2(24.0 + 92.0 * t + sin(t * 10.0) * 26.0, 78.0 + 74.0 * t + cos(t * 10.0) * 7.0))
	for i in range(0, 54, 4):
		n.draw_line(path[i], path[i + 2], Color(0.66, 0.45, 0.31, 0.1 + 0.55 * i / 54.0), 2.2, true)
	PostArt.put(n, "letter", path[60], 1.0, -0.24)

## 扫落叶：扫把跟着手指，叶子被推成一堆
func _sweep() -> void:
	var mid := Vector2(1560, 690)
	yard.go_close("sweep", mid, 2.0)
	yard.near = 1.0
	var n := Node2D.new()
	n.position = Vector2(0, 0)
	_put(n, yard.ground)
	n.draw.connect(func() -> void:
		var r := RandomNumberGenerator.new()
		r.seed = 11
		n.draw_set_transform(mid + Vector2(-46, 14), 0.0, Vector2(1.0, 0.3))
		n.draw_circle(Vector2.ZERO, 44, Color(0.62, 0.55, 0.32, 0.25))
		n.draw_set_transform(Vector2.ZERO)
		for i in 26:                                        # 扫好的那一堆：下面宽、上面窄
			var up := i / 26.0
			PostArt.put(n, "leaf_" + "abc"[r.randi() % 3], mid + Vector2(-46 + r.randf_range(-34, 34) * (1.0 - up), 12 - up * 26.0 + r.randf_range(-2, 2)), 0.8, r.randf_range(0, TAU))
		for q in [[62, -78, 1.1], [84, 18, 0.2], [30, 74, 2.2], [-80, -86, 3.6], [6, -96, 5.0], [88, 88, 4.1], [-64, 98, 0.8], [22, 20, 0.3], [38, 34, 1.9], [30, 4, 2.9]]:
			PostArt.put(n, "leaf_" + "abc"[r.randi() % 3], mid + Vector2(q[0], q[1]), 0.8, q[2]))
	var b := Node2D.new()
	_put(b, yard.stand)
	b.position = mid + Vector2(2, 30)
	b.draw.connect(func() -> void: PostArt.put(b, "broom", Vector2.ZERO, 0.75, 0.28))
	yard.talk.say("扫成一堆，先别让猫看到")
