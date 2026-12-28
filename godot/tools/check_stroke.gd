extends "res://tools/check_yard_nails.gd"
## 不推近就摸猫：从猫身上滑 = 摸，空地滑 = 看风景，点一下推近；睡着、躲着、正在吃、盆旁边、移东西、铲杂草、推近看饭盆都试。
##   godot4 --headless --path godot --fixed-fps 60 --script res://tools/check_stroke.gd      （STROKE_AGE=adult 换中猫）

var AGE := "kitten" if OS.get_environment("STROKE_AGE") == "" else OS.get_environment("STROKE_AGE")

func fresh(more := {}) -> void:
	var d := save_of(30.0, more)
	d.cats.c1.age = AGE
	d.nail_log = {"c1": {"at": GameSave.now(), "claws": []}}
	d.poop = {"list": [], "left": {}, "last": GameSave.now()}
	await open(d)
	yard.cat.by_clock = false

func cat_at() -> Vector2:
	return yard.screen(yard.cat.middle())

## 把猫放到画面中间坐好
func put(x := 1200.0, y := 640.0) -> void:
	var c: YardCat = yard.cat
	c.way = []
	c.hide_in = {}
	c.position = Vector2(x, y)
	c.player.play("sit", true)
	c.plan = ["wait 60"]
	yard._look(x)
	await wait(5)

## 从 p 开始来回滑，放不放手由你
func rub(p: Vector2, frames: int, wide := 14.0) -> void:
	touch(p, true)
	await wait(1)
	for i in frames:
		move(p + Vector2(sin((i + 1) * 0.35) * wide * yard.talk.unit, 0))
		await wait(1)

func _go() -> void:
	root.size = Vector2i(390, 844) * (1 if dir == "" else 2)
	await fresh()
	var c: YardCat = yard.cat
	await put()
	var x: float = yard.look_x
	var was := love()
	await rub(cat_at(), 150)
	ok(yard.look_x == x and yard.near == 0.0 and yard.goal == 0.0, "从猫身上滑：画面没有动、没有推近")
	ok(c.petting() and c.player.act is PetAction and c.player.act.joy > 0.6, "它坐着给你摸，舒服")
	ok(yard.pet.hand.visible and love() > was, "小手看得到，好感有加")
	await shot("1_far")
	touch(at, false)
	await wait(60)
	ok(c.petting() and not yard.pet.hand.visible, "放开：小手收起来，它还等你一下")
	await wait(60 * 4)
	ok(not c.petting() and not yard.stroke.far(), "一会儿就去做自己的事")
	# 滑回来接着摸，再点一下就推近
	await put()
	await rub(cat_at(), 80)
	touch(at, false)
	await wait(20)
	await tap(cat_at())
	await wait(60)
	ok(yard.focus == "cat" and yard.near >= 1.0 and c.petting(), "摸完马上点一下：推近，还坐着")
	await wait(60 * 4)
	ok(yard.focus == "cat" and c.petting(), "推近后不会自己走掉")
	await tap(Vector2(20, 700))
	await wait(80)
	ok(yard.near == 0.0, "点旁边退出")
	# 空地
	await put()
	var p: Vector2 = cat_at() + Vector2(0, 170) * yard.talk.unit
	touch(p, true)
	for i in 12:
		move(p - Vector2(8 * i, 0))
		await wait(1)
	ok(absf(yard.look_x - 1200.0) > 40.0 and not c.petting() and not yard.stroke.on, "从空地滑：看风景")
	touch(at, false)
	await wait(90)
	# 走着
	await put()
	c.player.play("stand_up", true)
	c.plan = ["stroll", "wait 60"]
	for i in 400:
		await wait(1)
		if c.player.walking() and yard.sees(c.position.x, -80.0):
			break
	await rub(cat_at(), 240)
	ok(c.petting(), "走着也停下来给摸（%s）" % c.player.now)
	touch(at, false)
	await wait(200)
	# 睡着
	await put()
	c.player.play(c._bed("sleep_curl"), true)
	c.player.t = 8.0
	c.plan = ["wait 60"]
	await wait(5)
	p = cat_at()
	await rub(p, 25)
	touch(at, false)
	await wait(120)
	ok(c.player.act is LieAction, "睡着：滑过去一下，没有吵醒")
	await rub(cat_at(), 60 * 9)
	ok(c.petting(), "一直摸，它醒来坐好（%s）" % c.player.now)
	touch(at, false)
	await wait(240)
	# 躲着
	await put()
	var bush: Dictionary = yard.items.filter(func(it: Dictionary) -> bool: return it.kind.begins_with("bush") and it.data.has("hide") and YardCat.ROOM.has_point(it.foot))[0]
	c.hide_in = bush
	c.position = bush.foot + Vector2(0, -20)
	yard._look(bush.foot.x)
	await wait(5)
	x = yard.look_x
	p = cat_at()
	touch(p, true)
	for i in 12:
		move(p + Vector2(8 * i, 0))
		await wait(1)
	ok(not yard.stroke.on and yard.look_x != x and not yard.pet.hand.visible, "躲着：照样是看风景，没有露馅")
	touch(at, false)
	await wait(60)
	c.hide_in = {}
	# 正在吃
	await fresh()
	c = yard.cat
	await put(yard.food.spot.x + 120.0, yard.food.spot.y + 40.0)
	yard.open_bowl()
	await wait(60)
	yard.talk._fill(false)
	for i in 60 * 30:
		await wait(1)
		if c.player.now == "eat":
			break
	ok(c.player.now == "eat", "加了猫粮，它来吃")
	await rub(cat_at(), 60)
	ok(c.player.now == "eat" and yard.pet.hand.visible, "推近看着，正在吃时摸：小手在，它照吃")
	await shot("2_eat")
	touch(at, false)
	await wait(60)
	ok(yard.near == 1.0 and yard.food.eating, "没有退出，也没有打断")
	yard.go_close("")
	for i in 60 * 60:
		await wait(1)
		if not c.busy_eating():
			break
	ok(not yard.food.waiting(), "吃完了")
	# 盆旁边：从盆开始滑还是看风景
	await wait(120)
	yard._look(yard.food.spot.x)
	await put(yard.food.spot.x + 170.0, yard.food.spot.y + 60.0)
	yard._look(yard.food.spot.x)
	x = yard.look_x
	p = yard.screen(yard.food.spot + Vector2(-10, -8))
	touch(p, true)
	for i in 12:
		move(p + Vector2(8 * i, 0))
		await wait(1)
	ok(yard.look_x != x and not yard.stroke.on, "从饭盆开始滑：看风景")
	touch(at, false)
	await wait(90)
	# 移东西
	await fresh()
	c = yard.cat
	yard.mover.start()
	await wait(60)
	await put()
	await rub(cat_at(), 120)
	ok(c.petting() and yard.mover.held.is_empty() and yard.mover.on, "移东西时也能摸，没有拿起东西")
	touch(at, false)
	await wait(10)
	var it: Dictionary = yard.items.filter(func(q: Dictionary) -> bool: return yard.mover.can(q) and YardCat.ROOM.has_point(q.foot) and absf(q.foot.x - 1200.0) > 150.0)[0]
	yard._look(it.foot.x)
	p = yard.screen(it.foot + Vector2(0, -12))
	touch(p, true)
	move(p + Vector2(20, 0))
	await wait(3)
	ok(not yard.mover.held.is_empty() and not yard.stroke.on, "摸完马上拖得动东西")
	touch(at, false)
	await wait(30)
	yard.mover.stop()
	# 铲杂草
	await fresh({"grow": {"lv": 20}, "coins": 900, "yard": {"land": [], "moved": {}}})
	c = yard.cat
	yard.weeds.ask = "left1a"
	yard.weeds._buy()
	await wait(120)
	c.position = Vector2(YardCat.ROOM.position.x + 60.0, 640)
	c.player.play("sit", true)
	c.plan = ["wait 60"]
	yard._look(c.position.x)
	yard.weeds._pan = NAN
	yard.weeds.tool = Vector2(YardCat.ROOM.position.x - 60.0, 480)
	await wait(5)
	var tool: Vector2 = yard.weeds.tool
	await rub(cat_at(), 120)
	ok(c.petting() and yard.weeds.on == "left1a" and yard.weeds.tool.distance_to(tool) < 60.0, "铲杂草时也能摸，铲子没有跟过来")
	await shot("3_weeds")
	touch(at, false)
	await wait(200)
	ok(yard.weeds.on == "left1a", "摸完还在铲")
	_end()
