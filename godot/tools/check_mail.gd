extends SceneTree
## 每天的信的检查：真的送手指事件，把 7 天、漏掉、补签、换礼物、坏存档、每种屏幕都走一遍。
##   godot4 --headless --path godot --fixed-fps 60 --script res://tools/check_mail.gd
## MAIL_SHOTS=资料夹（要 xvfb-run、opengl3，不能加 --headless）就顺便截图
var KEY := "kittycatty_test_mail%d" % OS.get_process_id()
var yard: Node2D
var mail: YardMail
var bad := 0
var dir := OS.get_environment("MAIL_SHOTS")

func _initialize() -> void:
	OS.set_environment("YARD_SAVE", KEY)
	OS.set_environment("YARD_SEED", OS.get_environment("MAIL_SEED") if OS.has_environment("MAIL_SEED") else "3")
	RenderingServer.render_loop_enabled = false
	_go.call_deferred()

func ok(yes: bool, what: String) -> void:
	print("  ", "好 " if yes else "不合格 ", what)
	bad += int(not yes)

func path(x := "") -> String:
	return ProjectSettings.globalize_path("user://%s%s.json" % [KEY, x])

func wipe() -> void:
	for x in ["", "_bak", "_bad"]:
		DirAccess.remove_absolute(path(x))

func open(raw := "") -> void:
	if yard:
		yard.queue_free()
		await process_frame
	if raw != "":
		wipe()
		var f := FileAccess.open(path(), FileAccess.WRITE)
		f.store_string(raw)
		f.close()
	yard = load("res://post/mail_demo.tscn").instantiate()
	root.add_child(yard)
	await process_frame
	mail = yard.mail

func wait(s: float) -> void:
	for i in int(s * 60.0):
		await process_frame

func shot(n: String) -> void:
	if dir == "":
		return
	RenderingServer.render_loop_enabled = true
	for i in 3:
		await process_frame
	root.get_texture().get_image().save_png("%s/%s.png" % [dir, n])
	RenderingServer.render_loop_enabled = false

func tap(p: Vector2) -> void:
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = p
		e.global_position = p
		root.push_input(e, true)
		await process_frame

func press(b: String) -> void:
	var l := mail.letter
	await tap((l.buttons()[b].get_center() + Vector2(l.shift, 0)) * yard.talk.unit)

func box() -> void:
	var had: bool = mail.on
	await tap(yard.screen(YardMail.BOX + Vector2(0, -60)))
	if not had and not mail.on:
		ok(false, "点信箱没有打开：%s" % [[mail.state, yard.near, yard.focus, yard.look_x, yard.cat.position, yard.mover.on, yard.talk.card, mail.letter.a]])

## 信直接飞到信箱口，不用每次等
func skip() -> void:
	mail._wait = 0.0
	mail._t = maxf(mail._t, 0.93)

## 过 n 天，信飘完
func day(n: int) -> void:
	yard._go_on(n)
	await open()
	skip()
	await wait(1.6)

func coins() -> int:
	return int(GameSave.d.coins)

func saved() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(path()))

func away() -> void:
	await tap(Vector2(root.size.x / 2.0, 30.0 * yard.talk.unit))
	await wait(1.0)

func _go() -> void:
	if dir == "":
		root.size = Vector2i(390, 844)
	wipe()
	print("第一封信")
	await open()
	ok(mail.state == "fall" and not mail.on, "一打开就有信在飘，没有自己跳出来")
	await wait(0.7)
	ok(mail._wait > 0.0 and mail._wind.t > 0.5 and yard.tree.skew > 0.002, "信还没到，风先来：大树往右歪")
	await wait(2.9)
	ok(mail.state == "fall", "还在飘")
	await shot("1_fall")
	await wait(6.6)
	ok(mail.state == "in" and "点一下信箱" in mail._words.words, "飘进信箱，才有叹号；第一次有一句字幕")
	await shot("2_in")
	ok(mail._wind.push() == 0.0 and absf(yard.tree.skew) < 0.012, "信进了信箱，风停了")
	await wait(4.5)
	ok(mail._wind.t < 0.0 and not mail._wind.visible and yard.tree.skew == 0.0 and mail._wind._bent.is_empty(), "风收干净：树站直，叶子不见")
	await box()
	ok(mail.on and coins() == 105 and int(saved().coins) == 105, "点信箱马上打开，5 金币当场存好")
	await wait(0.3)
	await shot("3_rising")
	await wait(0.4)
	ok(int(yard.talk.shown) == 100 and mail.letter.stamping(), "邮戳还没盖下去，左上角的数字先不动")
	await wait(1.2)
	ok(int(yard.talk.shown) == 105 and mail.letter.cell == 1, "盖好了，数字才变")
	await shot("4_day1")
	await tap(Vector2(195, 500) * yard.get_viewport_rect().size.x / 390.0)
	ok(mail.on, "点在信纸上不会关")
	await away()
	ok(not mail.on and yard.near == 0.0 and mail.state == "" and not mail.letter.visible, "点旁边：关上，镜头回来，没有叹号了")
	await box()
	await wait(1.2)
	ok(mail.on and coins() == 105 and "已经收下" in mail.letter.words()[1], "同一天再点：看得到，不会再给")
	await press("x")
	await wait(1.0)
	await open()
	await wait(10.4)
	ok(mail.state == "" and coins() == 105, "重新打开：同一天不会再飘")

	print("手快的时候")
	await day(1)
	await box()
	await tap(Vector2(195, 20))
	await tap(yard.screen(YardMail.BOX + Vector2(0, -60)))
	await wait(1.5)
	ok(coins() == 115 and YardGrow.card().cell == 2, "刚打开就乱点：只签一次")
	if mail.on:
		await press("x")
	await wait(1.0)
	yard._go_on(1)
	await open()
	await wait(2.6)
	await tap(mail._letter_at() * yard.talk.unit)
	ok(mail.on and YardGrow.card().cell == 3, "还在飘就点信：也打开")
	ok(mail._wind.t < 0.0, "信拿走了，风也停")
	await wait(1.6)
	await press("x")
	ok(coins() == 130, "第 3 天 15")
	await wait(1.0)

	print("换礼物")
	await day(1)
	await box()
	await wait(1.8)
	ok(mail.letter.buttons().has("swap"), "有「换一样」")
	await shot("5_day4")
	var spot: Vector2 = (mail.letter.buttons().swap.get_center() + Vector2(mail.letter.shift, 0)) * yard.talk.unit
	for i in 6:
		await tap(spot)
	ok(mail.letter.warn and YardGrow.card().cell == 4, "同一个地方连点 6 下：只跳出红色警告，没有换")
	await wait(0.6)
	for i in 3:
		await tap(spot)
	ok(mail.letter.warn and YardGrow.card().cell == 4, "过一阵子再点原来的地方：也不会换")
	await tap(Vector2(195, 20))
	ok(mail.on and mail.letter.warn, "点警告框外面：不会关掉信")
	await shot("6_swap")
	await press("keep")
	ok(YardGrow.card().cell == 4 and not mail.letter.warn, "不换：什么都没变")
	await press("swap")
	await wait(0.6)
	var was: String = YardGrow.card().item.id
	await press("change")
	ok(YardGrow.card().item.id != was and YardGrow.card().cell == 1 and coins() == 150, "换了：礼物不同，从第 1 天算，没有多给金币")
	ok(not mail.letter.buttons().has("swap"), "一天只能换一次")
	await press("x")
	await wait(1.0)

	print("集满")
	for i in 5:
		await day(1)
		await box()
		await wait(1.5)
		await press("x")
		await wait(1.0)
	var gift: Dictionary = YardGrow.card().item
	var had := coins()
	await day(1)
	await box()
	await wait(2.0)
	ok(mail.letter.page == "full" and mail.letter.cell == 7 and YardGrow.has(gift.id) and coins() == had, "第 7 天：礼物是 %s" % gift.name)
	ok(mail.letter.week.days == 7 and mail.letter.week.login == 100, "小总结：7 天，信给了 %d" % mail.letter.week.login)
	await shot("7_full")
	await press("take")
	await wait(2.0)
	ok(yard.goods.placed.has(gift.id) and yard.on_screen(yard.goods.placed[gift.id].foot, 0.0), "收下：摆在庭院里，镜头看得到")
	await shot("8_gift")
	await day(1)
	await box()
	await wait(1.5)
	ok(YardGrow.card().cell == 1, "第 8 天：新的一张")
	await press("x")
	await wait(1.0)

	print("漏了")
	GameSave.d.coins = 300
	await day(2)
	await box()
	await wait(1.4)
	ok(mail.letter.page == "ask" and coins() == 300 and YardGrow.card().cell == 1, "漏一天：先问，还没扣")
	await shot("9_ask")
	await away()
	ok(mail.state == "in" and coins() == 300, "没选就关掉：信还在箱里")
	await box()
	await wait(1.2)
	var go: Vector2 = (mail.letter.buttons().mend.get_center() + Vector2(mail.letter.shift, 0)) * yard.talk.unit
	await tap(go)
	await tap(go)
	await wait(1.6)
	ok(coins() == 300 - 80 + 15 and YardGrow.card().cell == 3, "补上：扣 80，只扣一次，今天是第 3 天")
	await press("x")
	await wait(1.0)
	GameSave.d.coins = 20
	await day(2)
	await box()
	await wait(1.4)
	ok(mail.letter.page == "ask" and not mail.letter.buttons().has("mend") and mail.letter.buttons().has("again"), "钱不够：没有「补上」，写还差多少")
	await shot("10_poor")
	was = YardGrow.card().item.id
	var says := "换一样" in mail.letter.words()[1]
	await press("again")
	await wait(1.6)
	ok(coins() == 25 and YardGrow.card().cell == 1 and (YardGrow.card().item.id != was) == says, "重新开始：第 1 天，礼物有没有换跟写的一样")
	await press("x")
	await wait(1.0)
	await day(9)
	await box()
	await wait(1.5)
	ok(mail.letter.page == "day" and YardGrow.card().cell == 1, "很久没来：直接新的一张，不问")
	await press("x")
	await wait(1.0)
	GameSave.d.grow.login.n = 6
	GameSave.d.coins = 500
	gift = YardGrow.card().item
	await day(2)
	await box()
	await wait(1.4)
	ok("马上送你" in mail.letter.words()[1], "补上就集满：讲明")
	await press("mend")
	await wait(1.5)
	ok(mail.letter.page == "full" and YardGrow.has(gift.id) and mail.letter.week.days == 6, "补到满：先给礼物，写真的来了 6 天")
	await press("take")
	await wait(1.4)
	ok(mail.on and mail.letter.page == "day" and mail.letter.cell == 1 and coins() == 500 - 80 + 5, "再给今天的第 1 格")
	await press("x")
	await wait(2.0)
	ok(yard.goods.placed.has(gift.id), "礼物摆好了")

	print("开着过半夜、调时间")
	yard.set_process(true)
	GameSave.d.mail_test += 1
	await wait(1.5)
	ok(mail.state == "fall", "开着过了半夜：新的信飘下来")
	GameSave.d.mail_test -= 2
	GameSave.save()
	await open()
	await wait(10.4)
	ok(mail.state == "", "时间调回去：没有多一封")

	print("坏存档")
	for raw: String in ['{"v":1,"mail_test":0,"coins":80,"cats":{"c1":{"name":"奶油"}}}', '{"v":1,"mail_test":0,"coins":50,"grow":{"login":{"date":"zzz","n":99,"prize":7,"mends":-4}}}', '{"v":1,"coins":7', '{"v":1,"mail_test":0,"teach":3,"grow":5}']:
		await open(raw)
		skip()
		await wait(1.6)
		await box()
		await wait(1.6)
		ok(mail.on and mail.letter.page == "day" and mail.letter.cell == 1, "打得开、拿得到第 1 天：" + raw.left(46))
		await press("x")
		await wait(0.5)

	print("屏幕")
	if dir == "":
		wipe()
		await open()
		for v: Vector2i in [Vector2i(320, 568), Vector2i(375, 667), Vector2i(390, 664), Vector2i(430, 932), Vector2i(820, 1180), Vector2i(1280, 720)]:
			root.size = v
			await wait(0.2)
			if mail.state == "fall":
				await wait(10.0)
			yard._look(1470.0)
			await box()
			await wait(1.4)
			var l := mail.letter
			var all := mail.on
			for p in ["day", "ask", "warn", "full"]:
				l.page = "day" if p == "warn" else p
				l.warn = p == "warn"
				l.can_swap = true
				l.ask = {"missed": 2, "price": 200, "can": true, "now": false}
				for r: Rect2 in l.buttons().values():
					all = all and Rect2(0, 0, yard.talk.wide, yard.talk.tall).encloses(Rect2(r.position + Vector2(l.shift, 0), r.size)) and r.size.y * yard.talk.unit >= 26.0
			ok(all and l.top + PostLetter.TALL <= yard.talk.tall, "%dx%d：信箱点得到，按钮都在画面里" % [v.x, v.y])
			l.page = "day"
			l.warn = false
			await press("x")
			await wait(1.0)
	wipe()
	print("全部合格" if bad == 0 else "%d 项不合格" % bad)
	quit(int(bad > 0))
