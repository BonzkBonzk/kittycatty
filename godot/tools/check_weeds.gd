extends SceneTree
## 铲杂草的检查：真的送手指事件，从点杂草、付钱、拖着铲、中途离开再回来，到庭院变大。
##   godot4 --headless --path godot --fixed-fps 60 --script res://tools/check_weeds.gd
## WEED_SHOTS=资料夹（要 xvfb-run、opengl3）就顺便截图：不能加 --headless
var KEY := "kittycatty_test_weeds%d" % OS.get_process_id()          # 同时跑几个也不会抢同一份存档
var yard: Node2D
var weeds: YardWeeds
var bad := 0
var dir := OS.get_environment("WEED_SHOTS")
var frames := 0
var at := Vector2.ZERO

func _initialize() -> void:
	OS.set_environment("YARD_SAVE", KEY)
	OS.set_environment("YARD_SEED", "3")
	for k in ["", "_bak", "_bad"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://%s%s.json" % [KEY, k]))
	RenderingServer.render_loop_enabled = false
	_go.call_deferred()

func ok(yes: bool, what: String) -> void:
	print("  ", "好 " if yes else "不合格 ", what)
	bad += int(not yes)

func open() -> void:
	if yard:
		yard.queue_free()
		await process_frame
	yard = load("res://weeds/weed_demo.tscn").instantiate()
	root.add_child(yard)
	await process_frame
	weeds = yard.weeds

## 付钱前两边的绳子、牌子都要在画面里，字和价钱看得到
func sides(id: String) -> void:
	var x: Array = YardWeeds.BLOCKS[id].x
	var v: Vector2 = yard.get_viewport_rect().size
	var l: float = yard.screen(Vector2(x[0], 0)).x
	var r: float = yard.screen(Vector2(x[1], 0)).x
	ok(l >= -4.0 and r <= v.x + 4.0 and weeds._rect().position.x > 0.0 and weeds._rect().end.x < v.x, "%s 两边都看得到（%.0f 到 %.0f，画面宽 %.0f）" % [id, l, r, v.x])
	ok(yard.screen(Vector2(0, yard.size.y + YardWeeds.DEEP)).y >= v.y and yard.screen(Vector2(0, -300)).y <= 0.0, "%s 退后没有看到草地外面" % id)

func wait(n: int) -> void:
	for i in n:
		await process_frame

func shot(n: String) -> void:
	if dir != "":
		RenderingServer.render_loop_enabled = true          # 平常不画，截图前才画（要配 --fixed-fps）
		for i in 3:
			await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%s.png" % [dir, n])
		RenderingServer.render_loop_enabled = false

func touch(p: Vector2, yes: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = yes
	e.position = p
	e.global_position = p
	at = p
	yard.get_viewport().push_input(e, true)

func move(p: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.position = p
	e.global_position = p
	e.relative = p - at
	e.button_mask = MOUSE_BUTTON_MASK_LEFT
	at = p
	yard.get_viewport().push_input(e, true)

func tap(p: Vector2) -> void:
	touch(p, true)
	await wait(1)
	touch(p, false)
	await wait(3)

## 手指照人的速度滑过去，铲尖对准 w
func dig(id: String, most: int, name_ := "") -> int:
	var n := 0
	var t := 0
	touch(yard.screen(weeds.tool) + Vector2(0, YardWeeds.UP * yard.talk.unit), true)
	while weeds.on == id and weeds.ending < 0.0 and n < most and t < 60 * 90:
		var best := {}
		for w: Dictionary in weeds.clumps[id]:
			if w.state != "gone" and (best.is_empty() or w.at.distance_to(weeds.tool) < best.at.distance_to(weeds.tool)):
				best = w
		if best.is_empty():
			break
		var before := weeds.left_in(id)
		while best.state != "gone" and t < 60 * 90 and n + before - weeds.left_in(id) < most:
			var u: float = yard.talk.unit
			var s: Vector2 = yard.screen(best.at + Vector2(22, -26) * (1.0 if best.state == "in" else 2.2) * (1.0 if fmod(t, 50) < 25 else -1.0)) + Vector2(0, YardWeeds.UP * u)
			var v: Vector2 = yard.get_viewport_rect().size
			s = s.clamp(Vector2(4, 4), v - Vector2(4, 4))
			move(at + (s - at).limit_length(15.0 * u))
			t += 1
			await process_frame
			if name_ != "" and t % 12 == 0:
				await shot("%s_%03d" % [name_, t / 12])
		n += before - weeds.left_in(id)
	frames += t
	return n

func _go() -> void:
	if dir == "":
		await process_frame
		root.size = Vector2i(390, 844)         # headless 一开始是 64x64，要等一格才改得动
		await process_frame
	await open()
	ok(yard.get_viewport_rect().size.x > 300.0, "画面是手机大小 %s" % yard.get_viewport_rect().size)
	await wait(30)
	print("一开始")
	ok(YardWeeds.left() == 1050.0 and YardWeeds.right() == 1890.0, "只开放中间")
	yard._look(-999.0)
	var half: float = yard.get_viewport_rect().size.x / yard.zoom / 2.0
	ok(absf(yard.look_x - half - 780.0) < 1.0, "镜头最左只到杂草边 %.0f" % (yard.look_x - half))
	ok(YardCat.ROOM.position.x >= 1050.0 and YardCat.ROOM.end.x <= 1890.0, "猫只在开放的地方走")
	await shot("a_weeds")
	var coins := int(GameSave.d.coins)
	var spot: Vector2 = yard.screen(Vector2(960, 480))
	await tap(spot)
	ok(weeds.ask == "left1a", "点杂草开牌子")
	await wait(50)
	sides("left1a")
	await shot("b_card")
	await tap(yard.screen(Vector2(700, 860)))
	await wait(50)
	ok(absf(yard.world.scale.x - yard.zoom) < 0.001, "镜头回到原来的远近")
	ok(weeds.ask == "" and weeds.on == "" and int(GameSave.d.coins) == coins, "点旁边关掉，不扣钱")
	GameSave.d.coins = 10
	await tap(spot)
	await wait(50)
	await tap(weeds._rect().get_center())
	ok(weeds.on == "" and int(GameSave.d.coins) == 10, "钱不够不扣、不开始")
	await shot("c_poor")
	GameSave.d.coins = coins
	await tap(weeds._rect().get_center())
	ok(weeds.on == "left1a" and int(GameSave.d.coins) == coins - 100, "付 100 开始铲")
	await wait(60)
	# 拖着铲子推向左边、停在离边 70 点的地方：镜头自己往左走，看得到这一块的左边就停
	var size: Vector2 = yard.get_viewport_rect().size
	var low: float = YardWeeds.UP * yard.talk.unit
	touch(size * Vector2(0.5, 0.2) + Vector2(0, low), true)
	for i in 20:
		move(size * Vector2(0.5 - 0.016 * i, 0.2) + Vector2(0, low))
		await process_frame
	var x0: float = yard.look_x
	await wait(240)
	var seen: float = weeds._to(Vector2.ZERO).x
	ok(yard.look_x < x0 - 100.0 and absf(seen - (YardWeeds.BLOCKS.left1a.x[0] - 80.0)) < 40.0, "铲子推向左边，镜头跟着走到这一块的左边（%d → %d）" % [x0, yard.look_x])
	touch(at, false)
	await wait(50)
	await shot("d_start")
	var all: int = weeds.clumps.left1a.size()
	print("铲：共 %d 丛" % all)
	var n: int = await dig("left1a", 6, "dig" if dir != "" else "")
	ok(n >= 6, "拖着铲得起来 %d 丛" % n)
	touch(at, false)
	await wait(50)
	var had: int = YardWeeds.started().left1a.size()
	ok(had == n, "每一丛都存起来")
	var wide: float = yard.get_viewport_rect().size.x          # 点离铲子远的那一边，点到铲子不算离开
	await tap(Vector2(wide * (0.85 if yard.screen(weeds.tool).x < wide * 0.5 else 0.15), yard.screen(Vector2(0, 240)).y))
	ok(weeds.on == "", "短短点旁边就离开")
	ok(not YardWeeds.has("left1a"), "还没铲完不算开放")
	GameSave.save()
	await open()
	await wait(20)
	ok(weeds.left_in("left1a") == all - had, "重新打开，铲过的不会长回来（剩 %d）" % weeds.left_in("left1a"))
	coins = int(GameSave.d.coins)
	yard._look(-999.0)
	await wait(5)
	await tap(yard.screen(Vector2(1000, 400)))
	ok(weeds.on == "left1a" and int(GameSave.d.coins) == coins, "接着铲，不用再付钱")
	await wait(50)
	var half_way := false
	while weeds.left_in("left1a") > 0 and frames < 60 * 85:
		await dig("left1a", 9)
		if not half_way:
			half_way = true
			await shot("e_half")
		elif weeds.left_in("left1a") <= 4 and weeds.left_in("left1a") > 0:
			await shot("f_few")
		touch(at, false)
		await wait(4)
	ok(weeds.left_in("left1a") == 0, "全部铲得完，手指在动的时间共 %.0f 秒" % (frames / 60.0))
	for i in 14:
		await wait(15)
		if dir != "" and i % 2 == 0:
			await shot("g_end%d" % i)
	ok(weeds.on == "" and YardWeeds.has("left1a") and not YardWeeds.started().has("left1a"), "开放了")
	ok(YardWeeds.left() == 356.0 and YardCat.ROOM.position.x < 460.0, "庭院变大，猫也走得过去")
	yard._look(-999.0)
	ok(absf(yard.look_x - half - 86.0) < 1.0, "镜头看得更左 %.0f" % (yard.look_x - half))
	yard.cat._go(Vector2(860, 640))
	ok(not yard.cat.way.is_empty(), "猫找得到路去池塘边")
	yard.cat.way = []
	print("等级不够、坏掉的存档")
	coins = 9999
	GameSave.d.coins = coins
	await tap(yard.screen(Vector2(200, 420)))
	await wait(50)
	ok(weeds.ask == "left2a", "等级不够也看得到多大、多少钱")
	await shot("g_z_early")
	await tap(weeds._rect().get_center())
	ok(weeds.on == "" and int(GameSave.d.coins) == coins, "等级不够打不开，不扣钱")
	GameSave.d.yard = {"land": "坏掉", "weeds": [1, 2]}
	GameSave.save()
	await open()
	await wait(5)
	ok(YardWeeds.left() == 1050.0, "资料坏掉当作还没开，不会卡死")
	for n_ in range(1, 8):
		var land: Array = yard.ORDER.slice(0, n_)
		yard._fresh(land)
		await open()
		await wait(5)
		var id: String = yard.ORDER[n_]
		var box: Array = YardWeeds.BLOCKS[id].x
		yard._look((box[0] + box[1]) / 2.0)
		await wait(5)
		await tap(yard.screen(Vector2(box[0] + 90.0 if box[0] > 1470.0 else box[1] - 90.0, YardWeeds.BLOCKS[id].y[0] + 60.0)))
		ok(weeds.ask == id, "%s 开牌子" % id)
		await wait(50)
		sides(id)
		await shot("h_%s_card" % id)
		await tap(weeds._rect().get_center())
		await wait(60)
		await shot("h_%s_start" % id)
		frames = 0
		while weeds.left_in(id) > 0 and frames < 60 * 85:
			await dig(id, 9)
			touch(at, false)
			await wait(4)
		await wait(100)
		await shot("h_%s_gift" % id)
		await wait(110)
		ok(YardWeeds.has(id), "%s 铲得完，开放了" % id)
		await shot("h_%s_open" % id)
	yard._fresh(["left1a", "right1a", "right2a"])
	await open()
	await wait(5)
	ok(YardWeeds.right() == 2940.0 and weeds.clumps.size() == 5 and YardWeeds.closed(Vector2(2500, 800)) and not YardWeeds.closed(Vector2(2500, 500)), "右边上半开了，下半还不能放东西")
	YardWeeds.open_all()
	GameSave.save()
	await open()
	await wait(5)
	yard._look(9999.0)
	half = yard.get_viewport_rect().size.x / yard.zoom / 2.0
	ok(weeds.clumps.is_empty() and absf(yard.look_x - (yard.size.x - yard.rest - half)) < 1.0, "全部开放跟以前一样长（到 %.0f，画面 %s，近 %.2f）" % [yard.look_x + half, yard.get_viewport_rect().size, yard.zoom])
	print("全部合格" if bad == 0 else "%d 样不合格" % bad)
	for k in ["", "_bak", "_bad"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://%s%s.json" % [KEY, k]))
	quit(bad)
