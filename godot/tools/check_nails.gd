extends SceneTree
## 剪指甲的检查：真的送手指事件（摸、拖、放手），剪对、剪太近、睁眼时剪、中途离开再回来、坏掉的存档，再让机器人从头玩完。
##   godot4 --headless --path godot --fixed-fps 60 --script res://tools/check_nails.gd
## NAIL_SHOTS=资料夹（要 xvfb-run、opengl3，不能加 --headless）就顺便截图；NAIL_FILM=1 每 3 格存一张
## NAIL_BOT=乱度（0 最稳）只跑机器人，看不同手稳的人要剪多久
var KEY := "kittycatty_test_nails%d" % OS.get_process_id()
var demo: Node2D
var g: NailGame
var bad := 0
var dir := OS.get_environment("NAIL_SHOTS")
var film := OS.get_environment("NAIL_FILM") != ""
var frame := 0
var at := Vector2.ZERO
var pressing := false

func _initialize() -> void:
	OS.set_environment("NAIL_SAVE", KEY)
	RenderingServer.render_loop_enabled = false         # 平常不画，截图前才画（要配 --fixed-fps）
	seed(11)
	_go.call_deferred()

func ok(yes: bool, what: String) -> void:
	print("  ", "好 " if yes else "不合格 ", what)
	bad += int(not yes)

func wait(n: int) -> void:
	for i in n:
		await process_frame
		frame += 1
		if film and dir != "" and frame % 3 == 0:
			await shot("f%05d" % frame)

func shot(n: String) -> void:
	if dir == "":
		return
	RenderingServer.render_loop_enabled = true
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [dir, n])
	RenderingServer.render_loop_enabled = false

func open() -> void:
	if demo:
		demo.queue_free()
		await process_frame
	demo = load("res://nails/nail_demo.tscn").instantiate()
	root.add_child(demo)
	await process_frame
	g = demo.game

func touch(p: Vector2, yes: bool) -> void:
	at = p
	pressing = yes
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = yes
	e.position = p * g.unit
	e.global_position = e.position
	root.push_input(e, true)

func move(p: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.position = p * g.unit
	e.global_position = e.position
	e.relative = (p - at) * g.unit
	e.button_mask = MOUSE_BUTTON_MASK_LEFT if pressing else 0
	at = p
	root.push_input(e, true)

func cat(p: Vector2) -> Vector2:
	return g._cam * p

func stroke(times: int) -> void:
	touch(cat(Vector2(1050, 900)), true)
	for i in times * 12:
		move(cat(Vector2(1206 + cos(i * 0.26) * 190.0, 920)))
		await wait(1)
	touch(at, false)
	await wait(2)

## 拿起指甲剪，拖到第 i 根离根 y 的地方
func carry(i: int, y: float, n := 24) -> void:
	if not g.held:
		touch(g.tool + Vector2(30, 0), true)
	for k in n:
		var to := cat(g._tip(i) + g._way(i) * y) - NailGame.UP
		move(at.lerp(to, 0.28))
		await wait(1)
		if not g.held:
			return

func still() -> void:           # 检查单一件事时不要它突然捣蛋
	g.act = ""
	g.pose = "hold"
	g.next = 99.0
	g.fear = 0.2

func _go() -> void:
	await open()
	if OS.get_environment("NAIL_BOT") != "":
		var all := []
		for i in 12:
			g.again()
			all.append(await bot(OS.get_environment("NAIL_BOT").to_float()))
		print("机器人 ", all)
		quit()
		return
	ok(g.left() == 4 and g.fear > 0.5, "一开始四根长指甲、有点怕")
	await wait(50)
	await shot("a_怕")
	await stroke(20)
	ok(g.fear < NailGame.CALM and g._open < 0.1, "摸到它闭上眼睛（怕 %.2f）" % g.fear)
	await shot("b_安静")
	still()
	var c := g.claws[1]
	await carry(1, c.quick + 24.0)
	ok(g.held and g.aim == 1 and absf(g.aim_at - c.quick - 24.0) < 6.0, "指甲剪跟着手指、对到第 2 根（离根 %.0f，要 %.0f）" % [g.aim_at, c.quick + 24.0])
	ok(g.finger.y - g.tool_v.y > 45.0, "刀口浮在手指上面 %.0f 点" % (g.finger.y - g.tool_v.y))
	var eyes := cat(NailGame.FACE - Vector2(226, 0)).x > 20.0 and cat(NailGame.FACE + Vector2(226, 0)).x < g.wide - 20.0
	ok(eyes, "推近时两只眼睛都看得到")
	await shot("c_对准")
	touch(at, false)
	await wait(5)
	await shot("d_剪")
	ok(c.done and g.left() == 3 and g.pose == "hold", "剪在透明那段 → 剪好一根")
	still()
	await wait(40)
	still()
	c = g.claws[2]
	await carry(2, c.len + 12.0)
	touch(at, false)
	await wait(3)
	ok(not c.done and g.pose == "hold", "剪在指甲外面 → 空剪，没事")
	still()
	await carry(2, c.goal + 8.0)
	touch(at, false)
	await wait(3)
	ok(not c.done and g.pose == "hold" and c.len < c.goal + 24.0, "只剪一点点 → 变短，还要再剪")
	still()
	await wait(30)
	still()
	var before: float = c.len
	await carry(2, c.quick * 0.5)
	touch(at, false)
	await wait(8)
	ok(g.pose == "pull" and g.huff > 0.0 and c.len == before, "剪太近 → 抽回手、奶凶，指甲没有剪到")
	await shot("e_抽手")
	await wait(30)
	await shot("f_奶凶")
	await stroke(6)
	await wait(260)
	ok(g.pose == "hold", "等一下、摸摸它 → 手又给你（%s）" % g.pose)
	await stroke(12)
	still()
	await wait(20)
	await carry(0, g.claws[0].quick + 24.0)
	g.start("peek")
	await wait(20)
	ok(g._open > 0.8, "偷看 0.33 秒后眼睛已经睁开，看得出来")
	await shot("g_偷看")
	touch(at, false)
	await wait(3)
	ok(g.pose == "pull" and not g.claws[0].done, "睁着眼睛剪 → 抽手")
	await wait(500)
	still()
	await wait(30)
	await carry(0, g.claws[0].quick + 24.0)
	g.start("flick")
	await wait(38)
	await shot("h_拨开")
	ok(not g.held, "拨开：指甲剪飞走")
	touch(at, false)
	await wait(60)
	still()
	await wait(20)
	g.start("hide")
	await wait(50)
	ok(g._tuck > 0.9, "指甲缩进去")
	await shot("i_缩")
	# 摸猫时不可以黏上指甲剪
	still()
	await wait(60)
	var stuck := 0
	for y in range(640, 2340, 60):
		for x in range(760, 1680, 60):
			if g._on_cat(cat(Vector2(x, y))):
				g._down(cat(Vector2(x, y)))
				stuck += int(g.held)
				g._let_go()
	ok(stuck == 0, "猫身上每个地方按下去都是摸，拿不到指甲剪（黏到 %d 处）" % stuck)
	await carry(0, g.claws[0].len + 90.0)
	touch(at, false)
	await wait(4)
	touch(cat(NailGame.TOES[1] - Vector2(0, 60)), true)
	ok(not g.held, "刚放手、指甲剪还在飞回去时按下去，不会又黏上")
	touch(at, false)
	still()
	await wait(60)
	touch(g._rest() + Vector2(60, 0), true)
	ok(g.held, "点指甲剪的把手拿得起来")
	for i in 30:
		move(at.lerp(cat(Vector2(1206, 1000)), 0.2))
		await wait(1)
	ok(not g.held and g.petting, "拿着指甲剪去摸脸 → 放下，变回摸摸的手")
	touch(at, false)
	still()
	await wait(60)
	touch(g._rest() + Vector2(60, 0), true)
	await wait(3)
	pressing = false
	move(at + Vector2(0, -40))
	ok(not g.held and g.snip <= 0.0, "在画面外放开再回来 → 不会一直黏着")
	# 离开、再回来
	still()
	var keep := g.claws.duplicate(true)
	touch(Vector2(30, 160), true)
	for i in 10:
		move(at + Vector2(3, 0))
		await wait(1)
	touch(at, false)
	await wait(2)
	ok(not demo.away, "从旁边滑一下不会跳出去")
	touch(Vector2(24, 160), true)
	await wait(4)
	touch(at, false)
	await wait(2)
	ok(demo.away, "点旁边离开")
	await shot("j_离开")
	touch(Vector2(200, 420), true)
	touch(at, false)
	await wait(3)
	g = demo.game
	ok(range(4).all(func(i: int) -> bool: return absf(g.claws[i].len - keep[i].len) < 0.01 and g.claws[i].done == keep[i].done), "回来接着剪，剪好的记得")
	await open()
	ok(g.claws[1].done and not g.claws[0].done, "整个关掉重开也记得")
	# 坏掉的存档
	for junk: Variant in [null, 5, "x", [1, 2, 3, 4], [{}, {}, {}, {}], [{"len": "a", "quick": 40}, {}, {}, {}], [{"len": 1e9, "quick": 40}, {}, {}, {}], [{"len": -5, "quick": -9, "goal": "z", "done": 3}]]:
		GameSave.d.erase("nail_log")
		GameSave.d.nails = junk
		g._load_claws()
		ok(g.claws.size() == 4 and g.left() == 4, "坏存档 %s → 四根新的" % str(junk).left(30))
		for l: Variant in [junk, {"": junk}, {"": {"claws": junk, "at": junk}}]:
			GameSave.d.nail_log = l
			NailGame.due("")
			g._load_claws()
			ok(g.left() == 4, "坏存档（新写法）%s" % str(l).left(40))
	# 多久剪一次、每只猫分开记
	var t1 := GameSave.now()
	GameSave.d.nail_log = {}
	ok(NailGame.due("a"), "没剪过 → 该剪")
	g.cat = "a"
	g._load_claws()
	g.claws[1].done = true
	g.keep()
	ok(NailGame.due("a"), "剪到一半 → 还是该剪")
	g._load_claws()
	ok(g.left() == 3, "剪到一半有记住")
	for w in g.claws:
		w.done = true
	g.keep()
	GameSave.load_all()
	ok(not NailGame.due("a") and NailGame.due("b"), "剪完 → 这只不用剪，另一只还要")
	GameSave.fake_now = t1 + NailGame.EVERY - 60
	ok(not NailGame.due("a"), "还没到时间")
	GameSave.fake_now = t1 + NailGame.EVERY + 60
	ok(NailGame.due("a"), "时间到了 → 又该剪")
	GameSave.fake_now = t1 - 90 * 86400
	ok(NailGame.due("a"), "手机时间往回调 → 不会永远不长")
	GameSave.fake_now = 0
	g.cat = ""
	g.again()
	var t := await bot(4.0)
	ok(t > 0.0 and g.left() == 0 and g.pose == "end", "机器人从头剪到完（%.0f 秒）" % t)
	await wait(100)
	await shot("k_剪完")
	ok(not NailGame.due(""), "玩完一次真的记下剪好的时间")
	touch(g._again_rect().get_center(), true)
	await wait(2)
	touch(at, false)
	await wait(3)
	ok(g.left() == 4 and g.pose == "hold", "再剪一次")
	ok(g._snd.has("res://art/sfx/kitten_soft.ogg"), "舒服时有软软喵一声")
	# 庭院用的 once：剪完点「好了」就离开，不会马上再剪
	var y := NailGame.new()
	y.once = true
	y.cat = "k"
	root.add_child(y)
	var out := [0]
	y.closed.connect(func() -> void: out[0] += 1)
	for w in y.claws:
		w.done = true
	y._finish()
	y._end_t = 2.0
	y._down(y._again_rect().get_center())
	y._up(y._again_rect().get_center())
	ok(out[0] == 1 and y.left() == 0 and not NailGame.due("k"), "庭院：剪完点「好了」就离开")
	y.queue_free()
	print("全部合格" if bad == 0 else "%d 项不合格" % bad)
	quit(int(bad > 0))

## 照规矩玩：先摸，闭眼才去剪，睁眼就停手。wobble = 放手时偏掉多少（原图像素）
func bot(wobble: float) -> float:
	var t0 := g.clock
	var tries := 0
	while g.left() > 0 and g.clock - t0 < 240.0:
		if g.pose != "hold":
			await wait(20)
			continue
		if g.fear > 0.3:
			await stroke(3)
			continue
		if g.act != "" or g._open > 0.3:
			await wait(12)
			continue
		var i := 0
		while g.claws[i].done:
			i += 1
		await carry(i, (g.claws[i].quick + g._goal(g.claws[i])) * 0.5 + 2.0 + randfn(0.0, wobble), 80)
		var held_t := 0
		while g.held and g.act != "" and held_t < 200:
			held_t += 1
			await wait(1)
		if g.fear > 0.46:
			touch(at + Vector2(0, 90), false)
		await wait(12)
		touch(at, false)
		await wait(14)
		tries += 1
	print("    放手 %d 次" % tries)
	return g.clock - t0 if g.left() == 0 else -1.0
