extends "res://tools/check_yard_nails.gd"
## 小纸条的五件小事直接冒在庭院里：真的送手指事件。放哪里、点叹号、做完、跟纸条是同一件、猫来看／喵／跑进来都做得完、睡着和正在吃不拉它、第一次玩先不冒。
##   godot4 --headless --path godot --fixed-fps 60 --script res://tools/check_errand.gd      （ERRAND_AGE=adult 换中猫）
var AGE := "kitten" if OS.get_environment("ERRAND_AGE") == "" else OS.get_environment("ERRAND_AGE")
var only := OS.get_environment("ERRAND_ONLY")
var er: YardErrand

func fresh(ids := ["leaves", "twigs", "fence"], land := [], more := {}) -> void:
	var d := save_of(30.0, more)
	d.cats.c1.age = AGE
	d.nail_log = {"c1": {"at": GameSave.now(), "claws": []}}
	d.poop = {"list": [], "left": {}, "last": GameSave.now()}
	d.yard = {"land": land}
	if OS.get_environment("YARD_NOW") == "":
		OS.set_environment("YARD_NOW", str(int(Time.get_unix_time_from_datetime_string("2026-12-29T14:00:00")) - Time.get_time_zone_from_system().bias * 60))          # 下午两点，猫醒着
	await open(d)
	er = yard.errand
	CatRoutine.touch("c1")
	yard.cat.by_clock = false
	YardGrow._open().day.merge({"done": 0, "last": "", "jobs": ids}, true)
	for id: String in er.chores.shown():
		er.chores.hide(id)
	er._at.clear()
	er._next = 0.0
	await wait(40)

func put(x: float, y: float) -> void:
	var c: YardCat = yard.cat
	c._drop()
	c.way = []
	c.hide_in = {}
	c.position = Vector2(x, y)
	c.player.play("sit", true)
	c.plan.assign(["wait 1"])
	await wait(2)

func under(p: Vector2) -> Vector2:
	return yard.screen(p) + Vector2(0, ChoreSpot.UP * yard.talk.unit)

func drag(p: Vector2, n := 6) -> void:
	var from := at
	for i in n:
		move(from.lerp(p, (i + 1.0) / n))
		await wait(1)

## 点叹号
func bang(id: String) -> void:
	yard._look(er.mark(id).x)
	await wait(2)
	var b: Dictionary = yard.talk._buttons()
	if not b.has("bubble job " + id):
		return ok(false, id + "：冒叹号")
	await tap(b["bubble job " + id].get_center() * yard.talk.unit)
	await wait(50)

## 一直做到完。最多 n 秒
func work(id: String, n := 40.0) -> void:
	var s: ChoreSpot = er.chores.cur
	var t0: int = Engine.get_process_frames()
	var k := 0
	while s != null and is_instance_valid(s) and s.ending < 0.0 and Engine.get_process_frames() - t0 < n * 60.0:
		k += 1
		match id:
			"leaves":
				if k == 1:
					touch(under(s._pile()), true)
				var a := TAU * k / 14.0
				await drag(under(s.lawn + Vector2(cos(a) * 112.0, sin(a) * 76.0)), 5)
				await drag(under(s._pile()), 7)
			"twigs":
				var left := s.things.filter(func(q: Dictionary) -> bool: return not q.in)
				touch(yard.screen(left[0].at), true)
				await wait(1)
				await drag(under(s.lawn + Vector2(4, 40)), 14)
				await wait(12)
				touch(at, false)
				await wait(16)
			"lost_yarn":
				if s._step == 0:
					await tap(yard.screen(s.things[s._where].at + Vector2(0, -20)))
					await wait(20)
				elif s._step == 1:
					await wait(5)
				else:
					touch(yard.screen(s._ball()), true)
					await wait(1)
					for i in 30:
						var was := s._s
						s._s = maxf(0.0, was - 0.04)
						var p := s._ball()
						s._s = was
						await drag(under(p), 3)
					touch(at, false)
					await wait(2)
			"pond":
				var left := s.things.filter(func(q: Dictionary) -> bool: return q.dirt > 0.0)
				if k == 1:
					touch(under(left[0].at), true)
				await drag(under(left[0].at), 8)
				for j in 3:
					await drag(under(left[0].at + Vector2(-20, 0)), 4)
					await drag(under(left[0].at + Vector2(20, 0)), 4)
			"fence":
				if s._step == 0:
					touch(yard.screen(s._foot() + Vector2(0, -70).rotated(s._angle)), true)
					await wait(1)
					await drag(yard.screen(s._foot() + Vector2(4, -70)), 24)
					await wait(24)
					touch(at, false)
					await wait(6)
				else:
					for i in 2:
						if s._hits & (1 << i) == 0:
							await tap(yard.screen(s._nail(i)))
							await wait(20)
	touch(at, false)

func _go() -> void:
	root.size = Vector2i(390, 844) * (1 if dir == "" else 2)
	if only == "":
		await _place()
		await _same()
		await _calm()
	for id: String in ["leaves", "twigs", "lost_yarn", "pond", "fence"]:
		for kind: String in ["", "watch", "meow", "run"]:
			if only == "" or only == id or only == id + " " + kind:
				await _try(id, kind)
	yard.queue_free()
	yard = null
	er = null
	for i in 20:                     # 最后那声还在放：等它停，不然退出时会报没收好
		OS.delay_msec(25)
		await wait(1)
	file(null)
	print("全部合格" if bad == 0 else "%d 项不合格" % bad)
	quit(int(bad > 0))

func _place() -> void:
	print("放哪里")
	for land: Array in [[], ["left1a"], YardWeeds.BLOCKS.keys()]:
		var most := 0
		var clear := true
		for i in 12:
			await fresh(["leaves", "twigs", "lost_yarn"] if i % 2 else ["pond", "fence", "leaves"], land)
			await wait(130)
			most = maxi(most, er.chores.shown().size())
			for id: String in er.chores.shown():
				if id in er.FIXED:
					continue
				var r: Rect2 = er.chores.area(id)
				clear = clear and not yard.items.any(func(it: Dictionary) -> bool: return it.data.has("block") and r.has_point(it.foot)) and not YardWeeds.closed(r.position) and not YardWeeds.closed(r.end)
			if land.is_empty():
				clear = clear and not er.chores.shown().has("pond")
		ok(most == 2 and clear, "开了 %d 块地：最多两件，都在空草地上" % land.size())
	await fresh()
	await wait(130)
	await shot("0_yard")
	var story := save_of(30.0, {"story": {"name": "豆豆"}, "teach": []})
	await open(story)
	await wait(200)
	ok(yard.errand.chores.shown().is_empty(), "第一次玩、还在字幕教：先不冒")

func _same() -> void:
	print("跟纸条是同一件")
	await fresh()
	await wait(130)
	var id: String = er.chores.shown()[0]
	var spot: ChoreSpot = er.chores.spots[id]
	yard._look(1470.0)
	await wait(2)
	await tap(yard.screen(yard.tree.position + PostArt.bits(yard.tree, 3)[1].at + Vector2(0, 10)))
	await wait(60)
	ok(er.chores.open_, "点大树上的纸条：打开")
	ok(er.marks().is_empty(), "纸条开着：叹号先收起来")
	var i: int = er.chores.notes.jobs.map(func(j: Dictionary) -> String: return j.id).find(id)
	await tap(er.chores.notes.buttons()["go%d" % i].get_center() * yard.talk.unit)
	await wait(80)
	ok(er.chores.cur == spot, "从纸条「去做」：就是庭院里那一件")
	var had := int(GameSave.d.coins)
	await work(id)
	await wait(200)
	ok(int(GameSave.d.coins) == had + GrowTable.JOB_COINS and not er.chores.shown().has(id) and not YardGrow.jobs().any(func(j: Dictionary) -> bool: return j.id == id), "做完：庭院和纸条一起消失，只给一次 %d 金币" % GrowTable.JOB_COINS)
	ok(not yard.cat.hold, "猫照旧过自己的日子")
	# 做一半离开
	await fresh(["twigs", "leaves", "fence"])
	await wait(130)
	await bang("twigs")
	yard.go_close("")
	await wait(80)
	ok(er.marks().has("twigs") and not yard.cat.hold, "做一半离开：还在那里，叹号回来")
	YardGrow._open().day.jobs = ["fence", "lost_yarn", "leaves"]
	await wait(90)
	ok(not er.chores.shown().has("twigs"), "纸条换了：庭院那件也收走")
	var look: float = yard.look_x
	touch(Vector2(300, 700), true)
	await drag(Vector2(160, 700), 8)
	touch(at, false)
	ok(absf(yard.look_x - look) > 40.0, "庭院照样滑得动")

func _calm() -> void:
	print("不硬拉它过来")
	for what: String in ["睡着", "正在吃", "躲猫猫"]:
		await fresh(["leaves", "fence", "twigs"])
		await wait(130)
		var c: YardCat = yard.cat
		await put(1420, 640)
		match what:
			"睡着":
				c.player.play("lie_down" if not c.player.can("sleep_curl") else "sleep_curl", true)
			"正在吃":
				c.feed(1.0)
			"躲猫猫":
				c.hide_in = yard.tree.item
		await wait(3)
		var now := c.player.act
		er.visit.want = "run"
		await bang("leaves")
		await wait(200)
		ok(er.visit.state == "" and er.visit.want == "run" and (what != "睡着" or c.player.act == now) and (what != "正在吃" or c.busy_eating()), what + "：不过来")
	var got := {}
	var twice := 0
	var had := "x"
	await fresh()
	await put(1420, 640)
	for i in 300:
		er.visit.begin("leaves", Rect2(1600, 520, 240, 170))
		got[er.visit.kind] = got.get(er.visit.kind, 0) + 1
		twice += int(er.visit.kind != "" and er.visit.kind == had)
		had = er.visit.kind
		er.visit.end()
	ok(twice == 0 and got.size() == 4 and got[""] > 90, "随机：不会每次来，也不连着同一种 %s" % got)

func _try(id: String, kind: String) -> void:
	await fresh([id] + ["leaves", "twigs", "fence"].filter(func(x: String) -> bool: return x != id).slice(0, 2), ["left1a"])
	await wait(130)
	var c: YardCat = yard.cat
	if not er.chores.shown().has(id):
		return ok(false, id + "：没有摆出来")
	var eye: Vector2 = er.chores.spots[id].eye()[0]
	await put(1420, 640)
	seed(hash(id + kind + OS.get_environment("ERRAND_SEED")))
	er.visit.want = kind
	if kind == "":
		er.visit.last = "run"
	var had := int(GameSave.d.coins)
	if id == "fence":
		ok(er.chores.spots.fence._cut.has("picket") and er.chores.spots.fence._angle < -0.3, "栅栏看得出歪了一片")
	await bang(id)
	if er.chores.cur == null or er.chores.cur.job != id:
		return ok(false, id + "：点叹号没有开始")
	if kind == "":
		er.visit.kind = ""
	await shot("%s_%s_0" % [id, kind])
	var came := kind == ""
	var mewed := false
	var in_ := false
	var stuck := 0
	if kind != "":
		var goal: Rect2 = er.chores.area(id)
		for i in 60 * 24:
			await wait(1)
			in_ = in_ or goal.grow(6).has_point(c.position)
			mewed = mewed or c.player.act is MeowAction
			if i % 50 == 0 and i < 700:
				await shot("%s_%s_%02d" % [id, kind, 1 + i / 50])
			if kind == "run" and er.visit.state in ["out", "stay"] and not goal.has_point(c.position):
				came = true
				break
			if kind != "run" and er.visit.state == "stay" and c.plan.is_empty() and c.player.now == "sit" and c.player.queue.is_empty() and (kind != "meow" or mewed):
				came = true
				break
			stuck = i
	var s: Vector2 = yard.screen(c.position)
	if kind != "":
		ok(came and (Rect2(Vector2.ZERO, yard.get_viewport_rect().size).has_point(s) or kind == "run" and not er.chores.area(id).has_point(c.position)) and mewed == (kind == "meow") and (kind != "run" or in_), "%s，%s：%.1f 秒坐好%s" % [id, {"watch": "坐着看", "meow": "来喵一声", "run": "跑进来，再跑出去"}[kind], stuck / 60.0, "，踩进去过" if in_ else ""])
	await work(id)
	ok(er.chores.cur == null or er.chores.cur.ending >= 0.0, "  做得完")
	await shot("%s_%s_z" % [id, kind])
	await wait(260)
	ok(int(GameSave.d.coins) == had + GrowTable.JOB_COINS and yard.near == 0.0 and not c.hold and c.player.watch == null, "  +%d，镜头回来，猫自由了" % GrowTable.JOB_COINS)
