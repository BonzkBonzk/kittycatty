extends SceneTree
## 庭院里的剪指甲：真的送手指事件。指甲长了才冒小框、还不熟只会走开、点旁边退出、剪一半记得、剪完不再冒、中猫和旧存档。
##   godot4 --headless --path godot --fixed-fps 60 --script res://tools/check_yard_nails.gd
## NAIL_SHOTS=资料夹（要 xvfb-run、opengl3，不能加 --headless）就顺便截图；YARD_NOW 可以选几点
var KEY := "kittycatty_test_ynails%d" % OS.get_process_id()
var yard: Node2D
var bad := 0
var dir := OS.get_environment("NAIL_SHOTS")
var at := Vector2.ZERO

func _initialize() -> void:
	OS.set_environment("YARD_SAVE", KEY)
	OS.set_environment("YARD_SEED", "3")
	RenderingServer.render_loop_enabled = false
	seed(5)
	_go.call_deferred()

func ok(yes: bool, what: String) -> void:
	print("  ", "好 " if yes else "不合格 ", what)
	bad += int(not yes)

func wait(n: int) -> void:
	for i in n:
		await process_frame

func shot(n: String) -> void:
	if dir == "":
		return
	RenderingServer.render_loop_enabled = true
	for i in 3:
		await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [dir, n])
	RenderingServer.render_loop_enabled = false

func file(d: Variant) -> void:
	for k in ["", "_bak", "_bad"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://%s%s.json" % [KEY, k]))
	if d != null:
		var f := FileAccess.open("user://%s.json" % KEY, FileAccess.WRITE)
		f.store_string(JSON.stringify(d))

func open(d: Variant = null, keep := false) -> void:
	if yard:
		yard.queue_free()
		await wait(2)
	if not keep:
		file(d)
	yard = load("res://yard.tscn").instantiate()
	root.add_child(yard)
	await wait(5)

func save_of(love: float, more := {}) -> Dictionary:
	var c := {"name": "豆豆", "age": "kitten", "body": "mid", "love": love}
	var d := {"v": 1, "coins": 77, "own": {"box": 0, "litter": 0}, "cats": {"c1": c}, "grow": {"lv": 3}}
	d.merge(more, true)
	return d

func touch(p: Vector2, yes: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = yes
	e.position = p
	e.global_position = p
	at = p
	root.push_input(e, true)

func move(p: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.position = p
	e.global_position = p
	e.relative = p - at
	e.button_mask = MOUSE_BUTTON_MASK_LEFT
	at = p
	root.push_input(e, true)

func tap(p: Vector2) -> void:
	touch(p, true)
	await wait(2)
	touch(p, false)
	await wait(2)

## 点猫，等镜头推近、它坐好
func near() -> void:
	yard._look(yard.cat.position.x)
	await tap(yard.screen(yard.cat.middle()))
	if yard.focus != "cat":                               # 刚好躲着或被挡住
		yard.open_pet()
	for i in 60 * 30:
		await wait(1)
		if yard.near >= 1.0 and yard.pet.petting():
			break
	await wait(60 * 5)

func icon() -> bool:
	return yard.talk._buttons().has("bubble nails")

func press_icon() -> void:
	await tap((yard.talk._buttons()["bubble nails"] as Rect2).get_center() * yard.talk.unit)
	await wait(50)

func love() -> float:
	return GameSave.d.cats.c1.love

func _go() -> void:
	root.size = Vector2i(390, 844) * (1 if dir == "" else 2)
	# 还不熟
	await open(save_of(10.0))
	ok(not icon(), "没推近时没有小框")
	await near()
	ok(icon(), "指甲长了，推近后冒小框")
	await shot("1_icon")
	var was := love()
	await press_icon()
	ok(not yard.nails.on and not icon() and yard.cat.player.now != "pet", "还不熟：没有打开，它走开（%s）" % yard.cat.player.now)
	ok(yard.talk.toast_t > 3.5 and is_equal_approx(love(), was), "没有写字解释，好感没有扣")
	await shot("2_no")
	await wait(60 * 12)
	ok(yard.pet.petting() and not icon(), "它坐回来，这次不再问")
	# 熟了
	await open(save_of(60.0))
	await near()
	was = love()
	await press_icon()
	var g: NailGame = yard.nails.game
	ok(g != null and yard.nails.on, "熟了：点小框就打开")
	if g == null:
		return _end()
	ok(g.once and g.cat == "c1" and g.left() == 4, "是这只猫，四根都长")
	await shot("3_open")
	var cam: float = yard.near
	var x: float = yard.look_x
	touch(g._cam * Vector2(1050, 900) * g.unit, true)
	for i in 12 * 60:
		move(g._cam * Vector2(1206 + cos(i * 0.26) * 190.0, 920) * g.unit)
		await wait(1)
	touch(at, false)
	await wait(20)
	ok(yard.near == cam and yard.look_x == x and is_equal_approx(love(), was) and not yard.pet.down, "在里面摸，庭院没有跟着动")
	await _one(g)
	ok(g.left() == 3, "剪好一根")
	await shot("4_one")
	await tap(Vector2(12, 420) * g.unit)
	await wait(60)
	ok(not yard.nails.on and yard.nails.game == null and yard.focus == "cat", "点旁边退出，回到猫旁边")
	ok(is_equal_approx(ScoopKit.fine, maxf(yard.talk.unit, 1.0)), "字的精细度换回来")
	await wait(60)
	await shot("5_back")
	ok(icon(), "剪一半，小框还在")
	await open(null, true)
	await near()
	await press_icon()
	g = yard.nails.game
	ok(g != null and g.left() == 3, "关掉重开，接着剪剩下三根")
	for i in 3:
		await _one(g)
	ok(g.pose == "end" and not NailGame.due("c1"), "四根剪完，存好了")
	await wait(90)
	await shot("6_end")
	await tap(g._again_rect().get_center() * g.unit)
	await wait(60)
	ok(not yard.nails.on, "点「好了」就关")
	await wait(120)
	ok(yard.focus == "cat" and not icon(), "刚剪完，不冒小框")
	ok(int(GameSave.d.coins) == 77 and is_equal_approx(love(), was), "不给金币，好感没有变")
	await shot("7_done")
	GameSave.d.nail_log.c1.at -= NailGame.EVERY + 5
	await wait(60)
	ok(icon(), "过了 %d 天又长了" % (NailGame.EVERY / 86400))
	# 中猫没有图
	var d := save_of(60.0)
	d.cats.c1.age = "adult"
	await open(d)
	await near()
	ok(yard.focus == "cat" and not icon(), "中猫不冒小框")
	_end()

func _end() -> void:
	file(null)
	print("全部合格" if bad == 0 else "%d 项不合格" % bad)
	quit(int(bad > 0))

## 剪一根：等它闭眼，对准，放手
func _one(g: NailGame) -> void:
	var before := g.left()
	for n in 90:
		if g.left() < before:
			return
		g.fear = 0.1
		g.act = ""
		g.next = 9.0
		if g.pose != "hold":
			await wait(30)
			continue
		await wait(20)
		var i := 0
		while g.claws[i].done:
			i += 1
		touch((g.tool + Vector2(52, 0)) * g.unit, true)
		for k in 60:
			g.act = ""
			g.next = 9.0
			g.fear = 0.1
			move((g._cam * (g._tip(i) + g._way(i) * (g.claws[i].quick + 14.0)) - NailGame.UP) * g.unit)
			await wait(1)
		touch(at, false)
		await wait(20)
