extends SceneTree
## 躲猫猫：树的每个大小、每一处草丛都躲得好、点得到；找到只给经验、一天有上限；没找到会自己走出来；躲着时喂它、铲屎都不会卡住。
## godot4 --headless --path godot --script res://tools/check_hide.gd --fixed-fps 30
var KEY := "kittycatty_test_hide" + OS.get_environment("YARD_AGE")          # YARD_AGE=adult 查中猫，没写就是小猫
const D := 1.0 / 30.0
var bad := 0
var yard: Node2D
var cat: YardCat

func ok(name: String, yes: bool) -> void:
	bad += int(not yes)
	print("合格  " if yes else "不合格  ", name)

func _initialize() -> void:
	OS.set_environment("YARD_SAVE", KEY)
	for x in ["", "_bak", "_bad"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://%s%s.json" % [KEY, x]))
	_go.call_deferred()

func run(most: float, until: Callable) -> float:
	var t := 0.0
	while t < most and not until.call():
		GameSave.fake_now = int(clock)
		cat.live(D)
		yard.touch.live(D)
		clock += D
		t += D
	return t
var clock := 0.0

func hide(where: String) -> bool:
	cat.finding = false
	cat.hide_at = where
	CatRoutine.hide(cat.id)
	run(60.0, func() -> bool: return cat.hiding())
	return cat.hiding() and cat.hide_in.kind.begins_with(where)

func _go() -> void:
	yard = load("res://yard.tscn").instantiate()
	root.add_child(yard)
	await process_frame
	yard.set_process(false)
	cat = yard.cat
	if OS.get_environment("YARD_AGE") != "":
		GameSave.d.cats.c1.age = OS.get_environment("YARD_AGE")
		yard.dress()
	print("小猫" if cat.kitten else "中猫")
	cat.rng.seed = 7
	seed(7)
	var bushes: Array = yard.items.filter(func(it: Dictionary) -> bool: return it.kind.begins_with("bush") and not YardWeeds.closed(it.foot) and it.data.has("hide") and not it.data.get("no_hide", false))
	clock = GameSave.now() - posmod(GameSave.now() + 8 * 3600, 86400) + 9 * 3600          # 早上 9 点
	GameSave.fake_now = int(clock)
	for lv in [1, 5, 10, 20, 50]:
		YardGrow._open().lv = lv
		yard.tree.refresh()
		yard.keep_off()
		for where: String in ["tree", "bush"]:
			var fails := 0
			var slow := 0.0
			var stirred := false
			for n in 8:
				var to: Dictionary = yard.tree.item if where == "tree" else bushes.pick_random()
				for i in 500:                                       # 从附近随便一个地方出发
					cat.position = to.foot + Vector2(cat.rng.randf_range(-600, 600), cat.rng.randf_range(-300, 300))
					if YardCat.ROOM.has_point(cat.position) and cat._free(cat.position) and not cat._covered(cat.position):
						break
				cat.way = []
				var from := clock
				fails += int(not hide(where))
				slow = maxf(slow, clock - from)
				run(4.0, func() -> bool: return false)
				stirred = stirred or not yard.touch._on.is_empty() or cat.hid > 0.0
				yard._found()
				var t := run(60.0, func() -> bool: return not cat.finding)
				if t >= 59.9 or not cat.hide_in.is_empty():
					fails += 1
			ok("%d 级，躲%s 8 次：都躲好、找得到、会走出来（最久走 %.0f 秒）" % [lv, "树后面" if where == "tree" else "草丛", slow], fails == 0 and stirred)

	# 玩家要看得出它在玩
	cat.finding = false
	cat.way = []
	yard._hide_news()
	cat.hide_at = "tree"
	CatRoutine.hide(cat.id)
	run(20.0, func() -> bool: return cat.playing())
	yard._hide_news()
	ok("跑去躲的时候说一句，挂着「躲猫猫中」", yard.talk.toast.contains("躲猫猫") and yard.talk._buttons().has("hiding"))
	run(60.0, func() -> bool: return cat.hiding())
	ok("躲好以后牌子还在", yard.talk._buttons().has("hiding"))
	yard._found()
	yard._hide_news()
	ok("找到了牌子就拿掉，不会说「自己走出来」", not yard.talk._buttons().has("hiding") and not yard._lost)
	run(60.0, func() -> bool: return not cat.finding)

	var g := YardGrow._open()
	g.day.play = {}
	g.day.play_xp = 0
	g.lv = 20
	g.xp = 0
	var had: int = GameSave.d.coins
	hide("tree")
	yard._found()
	ok("找到：给 %d 经验，没有金币" % GrowTable.PLAY.hide[0], YardGrow._open().xp == GrowTable.PLAY.hide[0] and GameSave.d.coins == had)
	run(40.0, func() -> bool: return not cat.finding)
	hide("bush")
	yard._found()
	ok("同一天再找到：还是有反应，经验少一点", YardGrow._open().xp == GrowTable.PLAY.hide[0] + GrowTable.PLAY.hide[1] and cat.finding)
	clock += 86400
	GameSave.fake_now = int(clock)
	YardGrow.open()
	ok("过了一天又可以", YardGrow.played("hide").xp == GrowTable.PLAY.hide[0])

	run(40.0, func() -> bool: return not cat.finding)
	hide("tree")
	yard._hide_news()
	var out := run(150.0, func() -> bool: return cat.hide_in.is_empty())
	yard.talk.toast_t = 9.0
	yard._hide_news()
	ok("没找到：说它自己走出来了", yard.talk.toast.contains("自己走出来"))
	ok("没找到：%.0f 秒后自己走出来，经验没有变" % out, out < 120.0 and YardGrow.plays("hide") == 1)

	hide("bush")
	yard._found()
	cat.feed(0.5)
	run(120.0, func() -> bool: return not cat.busy_eating())
	ok("找到时刚好叫它吃饭：不会卡住", not cat.finding and not cat.busy_eating())
	hide("tree")
	yard._found()
	yard.focus = "cat"
	cat.come_pet()
	var sat := run(60.0, func() -> bool: return cat.petting())
	ok("找到时马上摸它：走出来坐好给摸（%.0f 秒）" % sat, cat.petting() and not cat.finding)
	cat.end_pet()
	yard.queue_free()
	OS.delay_msec(1500)                          # 等声音放完，不然会说有东西没清掉
	await create_timer(0.5).timeout
	print("全部合格" if bad == 0 else "%d 项不合格" % bad)
	quit(int(bad > 0))
