extends SceneTree
## 字幕教：看完故事的新存档才教；照顺序一次一句；做到了就不见、重开也不再教；以前的存档不教。
## godot4 --headless --path godot --script res://tools/check_teach.gd --fixed-fps 30
var KEY := "kittycatty_test_teach%d" % OS.get_process_id()          # 同时跑几个也不会抢同一份存档
var bad := 0
var yard: Node2D

func ok(name: String, yes: bool) -> void:
	bad += int(not yes)
	print("合格  " if yes else "不合格  ", name)

func _initialize() -> void:
	OS.set_environment("YARD_SAVE", KEY)
	_go.call_deferred()

func open(save: Dictionary) -> void:
	if yard:
		yard.queue_free()
		await process_frame
	if not save.is_empty():
		for x in ["", "_bak", "_bad"]:
			DirAccess.remove_absolute(ProjectSettings.globalize_path("user://%s%s.json" % [KEY, x]))
		GameSave.key = KEY
		GameSave._write(KEY, JSON.stringify(save))
	GameSave.d = {}
	yard = load("res://yard.tscn").instantiate()
	root.add_child(yard)
	yard.cat.hold = true                                 # 它有时自己跑去躲猫猫，那时本来就不教；另外有一项专门查躲猫猫
	await wait(6.0)

func wait(s: float) -> void:
	for i in int(s * 30.0):
		await process_frame

func press(p: Vector2, down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = down
	e.position = p
	yard._unhandled_input(e)

func move(p: Vector2, by: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.position = p
	e.relative = by
	yard._unhandled_input(e)

func tap(p: Vector2) -> void:
	press(p, true)
	await process_frame
	press(p, false)
	await process_frame

func _go() -> void:
	root.size = Vector2i(430, 932)
	await open({"coins": 50, "own": {"box": 0, "litter": 0, "bath": 1}, "story": {"name": "豆豆"}})
	var l: YardTalk = yard.talk
	ok("名字照故事取的，是小猫", GameSave.cat_name(yard.cat.id) == "豆豆" and yard.cat.kitten)
	ok("先教滑动", l._lesson == "左右滑，看看庭院" and l._lesson_a == 1.0)
	ok("刚安顿好，草坪是干净的", GameSave.d.poop.list.is_empty())
	# 从饭盆的小框开始滑，庭院照样动，也不会打开饭盆
	yard._look(yard.food.spot.x - 60.0)
	await wait(0.2)
	var b: Rect2 = l._buttons()["bubble food"]
	var from := b.get_center() * l.unit
	var was: float = yard.look_x
	press(from, true)
	for i in 12:
		move(from - Vector2(8.0 * i, 0), Vector2(-8, 0))
		await process_frame
	press(from - Vector2(88, 0), false)
	await wait(1.0)
	ok("从小框滑，庭院动了 %d 点，没有打开饭盆" % absf(yard.look_x - was), absf(yard.look_x - was) > 60.0 and yard.goal == 0.0)
	# 猫坐在盆旁边：点猫是摸猫，点盆是开盆
	var cat: YardCat = yard.cat
	cat.by_clock = false
	for left: float in [-1.0, 1.0]:
		cat.player.play("sit", true)
		cat.plan.assign(["wait 60"])
		cat.way = []
		cat.wait = 60.0
		cat.position = cat._bowl_seat(-left) + Vector2(4.0 * left, 1)
		cat.face = -left
		cat.scale = Vector2(cat.face, 1)
		yard._look(yard.food.spot.x)
		await wait(0.2)
		var where := "左边" if left < 0.0 else "右边"
		await tap(yard.screen(cat.position + Vector2(34.0 * left, -14)))
		ok("猫坐在盆%s，点猫 = 摸猫（%s）" % [where, yard.focus], yard.focus == "cat")
		yard.go_close("")
		cat.way = []
		await wait(1.2)
		await tap(yard.screen(yard.food.spot + Vector2(-6.0 * left, -12)))
		ok("点盆 = 开盆（%s）" % yard.focus, yard.focus == "food")
		yard.go_close("")
		await wait(1.2)
	YardTeach.done().erase("cat")
	GameSave.save()
	await wait(0.5)
	ok("滑过了，草坪干净就先教点猫：" + yard.talk._lesson, yard.teach.now == "cat")
	cat.hide_in = yard.tree.item
	await wait(0.5)
	ok("躲猫猫时不教，也不照亮", yard.teach.now == "" and l.lesson == "")
	cat.hide_in = {}
	await open({})
	ok("关掉重开：滑动不再教", yard.teach.now == "cat")
	l = yard.talk
	ok("还没停 2.5 秒，不亮", yard.teach._light.modulate.a < 0.05 or yard.teach._t > 2.5)
	yard.open_pet()
	var t := 0.0
	while yard.teach.now != "pet" and t < 40.0:
		await wait(0.5)
		t += 0.5
	await wait(1.0)
	ok("推近了教摸头（等 %.0f 秒坐好）" % t, yard.talk._lesson == "轻轻摸摸它的头")
	# 第一次手指偏一点：摸到背也当作头，不会躲开
	var at: Vector2 = yard.cat.body.get_global_transform() * Vector2(330, 560) + Vector2(0, YardHand.UP * l.unit)
	yard.pet.press(at)
	for i in 60:
		yard.pet.move(at + Vector2(10.0 * sin(i * 0.3), 0))
		await process_frame
	ok("第一次摸偏一点，猫不躲", yard.cat.player.now == "pet" and not "back_off" in yard.cat.player.queue and YardTeach.done().has("pet"))
	yard.pet.release()
	yard.go_close("")
	GameSave.fake_now = GameSave.now() + 400
	yard._tick = 100.0
	await wait(6.0)
	ok("过几分钟有第一坨，才教铲屎：" + yard.talk._lesson, GameSave.count("lawn") == 1 and yard.teach.now == "scoop" and yard.talk._lesson.contains("点一下铲起来"))
	await wait(4.0)
	ok("停着没动，便便那里淡淡亮", yard.teach._light.modulate.a > 0.3 and yard.teach._light.position.distance_to(yard.litter.first("lawn")) < 1.0)
	yard.open_scoop("lawn")
	await wait(2.0)
	ok("开始铲就不挡着", yard.teach.now == "" and yard.talk._lesson_a == 0.0)
	yard.scoop.state = ""
	await wait(1.0)
	ok("全部教完", yard.teach.now == "" and YardTeach.done().size() == 4)
	GameSave.fake_now = 0
	await open({"coins": 50, "own": {"box": 0, "litter": 0}, "cats": {"c1": {"name": "奶油", "body": "mid", "love": 20}}})
	ok("以前的存档不教，猫还是中猫", yard.teach.now == "" and yard.talk._lesson == "" and not yard.cat.kitten)
	print("全部合格" if bad == 0 else "%d 项不合格" % bad)
	quit(int(bad > 0))
