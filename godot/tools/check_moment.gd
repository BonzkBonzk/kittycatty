extends "res://tools/check_yard_nails.gd"
## 庭院自己发生的小事件（yard_moment.gd）和庭院里的信：三种都从头演到完、随时可以打断、一天最多两次、没有奖励；信第二天才来、跟别的东西不打架。
##   godot4 --headless --path godot --fixed-fps 60 --script res://tools/check_moment.gd     （MOMENT_AGE=adult 换中猫；MOMENT_ONLY=leaf 只看一种）
## MOMENT_SHOTS=资料夹（xvfb-run、opengl3，不能加 --headless）每 0.4 秒拍一张；YARD_NOW 选几点
var AGE := "adult" if OS.get_environment("MOMENT_AGE") == "adult" else "kitten"
var only := OS.get_environment("MOMENT_ONLY")
var m: YardMoment
var c: YardCat
var hour := 14

func clock(day: int) -> void:
	var own := OS.get_environment("YARD_NOW")
	GameSave.fake_now = (own.to_int() if own != "" else int(Time.get_unix_time_from_datetime_string("2026-12-29T%02d:00:00" % hour)) - Time.get_time_zone_from_system().bias * 60) + day * 86400
	OS.set_environment("YARD_NOW", str(GameSave.fake_now) if own == "" else own)

func fresh(more := {}) -> void:
	var d := save_of(30.0, more)
	d.cats.c1.age = AGE
	d.nail_log = {"c1": {"at": GameSave.now(), "claws": []}}
	d.poop = {"list": [], "left": {}, "last": GameSave.now()}
	d.grow = {"lv": 3, "login": {"date": YardGrow._today(), "n": 1}}
	d.merge(more, true)
	await open(d)
	m = yard.moment
	c = yard.cat
	CatRoutine.touch("c1")
	GameSave.d.cats.c1.nap.woke = 0          # 时钟是停住的，不然一直是刚睡醒的样子
	c.by_clock = false
	YardGrow._open().day.merge({"done": 9, "jobs": []}, true)
	m._next = 9999.0
	await wait(30)

func put(x: float, y: float) -> void:
	c._drop()
	c.way = []
	c.hide_in = {}
	c.position = Vector2(x, y)
	c.face = 1.0
	c.scale = Vector2.ONE
	c.player.play("sit", true)
	c.plan.assign(["wait 1"])
	yard._look(x + 60.0)
	await wait(3)

func money() -> String:
	var g := YardGrow._open()
	return "%s %s %s" % [GameSave.d.coins, g.lv, g.xp]

func _go() -> void:
	dir = OS.get_environment("MOMENT_SHOTS")
	root.size = Vector2i(390, 844) * (1 if dir == "" else 2)
	clock(0)
	for k: String in YardMoment.KINDS:
		if only == "" or only == k:
			await _play(k)
	if only == "" and dir == "":
		await _breaks()
		await _often()
		await _mail()
	yard.queue_free()
	yard = null
	m = null
	c = null
	for i in 20:
		OS.delay_msec(25)
		await wait(1)
	file(null)
	print("全部合格" if bad == 0 else "%d 项不合格" % bad)
	quit(int(bad > 0))

## 从头到完：猫有没有真的跟上、东西有没有穿过它、完了有没有还给庭院
func _play(k: String) -> void:
	await fresh()
	seed(hash(k + OS.get_environment("MOMENT_SEED")))
	await put(1330, 740)
	var had := money()
	var from := c.position
	ok(m.call_out(k), k + "：旁边够空，开始")
	var steps := []
	var jump := 0.0
	var was := Vector2.INF
	var end := Vector2.INF
	var fast := []
	var x := c.position.x
	var ahead := INF
	var n := 0
	while m.now != "" and n < 60 * 60:
		if dir != "" and n % 24 == 0:
			await shot("%s_%03d" % [k, n / 24])
		await wait(1)
		n += 1
		if steps.is_empty() or steps[-1] != m.step and m.step != "":
			steps.append(m.step)
		if m.now == k and m._a > 0.0:
			if was != Vector2.INF:
				jump = maxf(jump, (m._at - Vector2(0, m._up)).distance_to(was))
			was = m._at - Vector2(0, m._up)
		else:
			was = Vector2.INF
		if c.player.walking() and c.player.act.amp >= 1.0 and c.trot > 0.0:
			fast.append(absf(c.position.x - x) * 60.0)
		x = c.position.x
		if k != "leaf" and m.step in ["chase", "sit", "look"]:
			ahead = minf(ahead, (m._at.x - c.position.x) * m._dir)
		if m.step in ["look", "sit"]:
			end = c.position
		if m.step == "wear" and m.t > 4.0 and m._wear > 12.0:          # 戴着走一段，不去睡、不去躲
			m._wear = 12.0
			c.plan.assign(["up", "stroll", "seat", "wait 60"])
	print("    ", steps, "  %.1f 秒" % (n / 60.0))
	ok(steps == {"leaf": ["fall", "wear", "sit", "slip", "mew", "off"], "wind": ["blow", "chase", "look", "gone", "mew"], "yarn": ["roll", "chase", "sit", "off"]}[k], "  每一步都演到")
	ok(jump < 22.0, "  东西没有跳来跳去（一格最多 %.1f 点）" % jump)
	if k != "leaf":
		fast.sort()
		var mid: float = fast[fast.size() / 2]
		ok(absf(mid - YardMoment.PACE[c.kitten]) < 4.0, "  猫一秒走 %.0f 点，跟 PACE 一样" % mid)
		ok(end.distance_to(m._to) < 14.0 and absf(end.x - from.x) > 90.0, "  真的追过去了 %.0f 点" % absf(end.x - from.x))
		ok(ahead > 20.0, "  东西一直在它前面（最近 %.0f 点）" % ahead)
	if k == "yarn":
		ok(m.pushes >= 1, "  碰了球 %d 下" % m.pushes)
	ok(not c.hold and c.trot == 0.0 and c.player.watch == null, "  猫还给庭院")
	ok(money() == had, "  没有金币、经验")

func _breaks() -> void:
	print("演到一半")
	for k: String in YardMoment.KINDS:
		for after: int in [60, 200, 330]:
			await fresh()
			await put(1330, 740)
			m.call_out(k)
			await wait(after)
			yard.open_pet()
			await wait(60 * 9)
			ok(m.now == "" and c.petting() and not c.hold and c.trot == 0.0, "%s 第 %.1f 秒点猫：让开，照旧能摸" % [k, after / 60.0])
	await fresh()
	await put(1330, 740)
	m.call_out("wind")
	await wait(200)
	c.feed(1.0)
	await wait(30)
	ok(m.step in ["off", ""] and not c.hold and c.busy_eating(), "叫它吃饭：去吃")
	await fresh()
	await put(1330, 740)
	m.call_out("yarn")
	await wait(150)
	yard.mover.start()
	await wait(10)
	ok(c.hold and m.step == "off", "搬东西：猫照旧坐着等")
	yard.mover.stop()
	await wait(5)
	ok(not c.hold, "搬完：猫自由")

func _often() -> void:
	print("多常发生")
	await fresh()
	var got := []
	for i in 40:
		await put(1330, 740)
		m._next = 0.0
		m._look = 0.0
		await wait(4)
		if m.now != "":
			got.append(m.now)
			m.halt()
	ok(got.size() == YardMoment.MOST and got[0] != got[1], "一天最多 %d 次，不同种：%s" % [YardMoment.MOST, got])
	await wait(5)
	c.player.play("sleep_curl", true)
	GameSave.d.moment = {}
	m._next = 0.0
	await wait(130)
	ok(m.now == "", "睡着：不发生")
	await fresh({"moment": 5, "story": {"name": ""}, "teach": []})
	await put(1330, 740)
	m._next = 0.0
	await wait(130)
	ok(m.now == "", "第一次玩、还在字幕教：不发生；坏的存档也打得开")

func _mail() -> void:
	print("庭院里的信")
	await fresh({"story": {"name": "豆豆"}, "teach": [], "grow": {"lv": 1, "bowl": GameSave.now()}})
	await wait(60 * 8)
	ok(yard.mail.state == "", "第一天：没有信")
	yard.teach.learned("cat")
	yard.teach.learned("slide")
	await wait(120)
	ok(yard.mail.state == "", "今天才学完：也还没有")
	yard._look(YardMail.BOX.x)
	await tap(yard.screen(YardMail.BOX + Vector2(0, -60)))
	ok(not yard.mail.on and "明天" in yard.talk.toast, "点空信箱：" + yard.talk.toast)
	clock(1)
	await wait(120)
	ok(yard.mail.state == "fall", "第二天：第一封信飘进来")
	m._next = 0.0
	await put(1330, 740)
	await wait(120)
	ok(m.now == "", "信在飘：小事件等一下")
	await wait(60 * 8)
	ok(yard.mail.state == "in" and "信" in yard.talk.toast, "进信箱：" + yard.talk.toast)
	m.halt()
	yard._look(YardMail.BOX.x)
	await wait(2)
	await tap(yard.screen(YardMail.BOX + Vector2(0, -60)))
	await wait(100)
	var had := int(GameSave.d.coins)
	ok(yard.mail.on and had == 77 + 5, "打开：第 1 天 5 金币")
	touch(Vector2(300, 200), true)
	await wait(2)
	move(Vector2(120, 200))
	touch(at, false)
	ok(yard.mail.on, "信开着：滑动不会动到庭院")
	await press_mail("x")
	ok(not yard.mail.on and yard.near == 0.0 and yard.mail.state == "", "关上：镜头回来")
	clock(2)
	await wait(90)
	ok(yard.mail.state == "fall", "隔天又一封")
	yard.nails.open()
	await wait(30)
	var t: float = yard.mail._t
	await wait(60)
	ok(yard.mail._t == t and yard.mail._hidden(), "剪指甲：信停住，不画在上面")
	yard.nails.shut()
	yard.mail.refresh()
	ok(yard.mail.state == "fall" and not yard.mail.on, "测试面板换存档：信重新来")
	clock(0)

func press_mail(b: String) -> void:
	var l: PostLetter = yard.mail.letter
	await tap((l.buttons()[b].get_center() + Vector2(l.shift, 0)) * yard.talk.unit)
	await wait(70)
