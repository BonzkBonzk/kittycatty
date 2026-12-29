extends SceneTree
## 右上角每只猫在做什么（yard_status.gd）、摸猫的爱心、大便大小、花洒不乱翻、晚上不会自己亮的东西。
##   godot4 --headless --path godot --fixed-fps 60 --script res://tools/check_status.gd
var yard: Node2D
var bad := 0

func ok(what: String, yes: bool) -> void:
	print("%s %s" % ["合格  " if yes else "不合格  ", what])
	bad += int(not yes)

func wait(n: int) -> void:
	for i in n:
		await process_frame

func says() -> String:
	return yard.talk.status.line(yard.cat.id)[0]

func _initialize() -> void:
	OS.set_environment("YARD_SAVE", "kittycatty_test_status")
	OS.set_environment("YARD_SEED", "2")
	for k in ["", "_bak", "_bad"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://kittycatty_test_status%s.json" % k))
	_go.call_deferred()

func _go() -> void:
	await process_frame
	root.size = Vector2i(390, 844)
	CatRoutine.fake_zone = 480
	GameSave.fake_now = 1798300800 + 18 * 3600          # 傍晚
	yard = load("res://yard.tscn").instantiate()
	root.add_child(yard)
	await wait(60)
	var cat: YardCat = yard.cat
	ok("一打开就有一句：%s" % says(), says() != "")
	# 每一件会做的事都写得出来，也不会露出好感
	var none: Array = CatRoutine.T.ACTS.filter(func(a: Dictionary) -> bool: return a.ready and not YardStatus.DOING.has(a.id) and not a.id in ["look", "back_off"]).map(func(a: Dictionary) -> String: return a.id)
	ok("作息里的事都有字 %s" % [none], none.is_empty())
	ok("怕生躲起来跟玩躲猫猫写一样的", YardStatus.DOING.peek == YardStatus.DOING.seek)
	CatRoutine.hide(cat.id)
	await wait(200)
	ok("躲猫猫：%s" % says(), says() == "躲猫猫中" and yard.talk._buttons().has("hiding") and not yard.talk._buttons().has("cat"))
	cat.found()
	for i in 3000:
		await process_frame
		if not cat.finding:
			break
	ok("找到之后不再写躲猫猫", says() != "躲猫猫中")
	# 睡觉
	GameSave.fake_now = 1798300800 + 86400 + 2 * 3600
	cat.by_clock = true
	yard._tick = 100.0
	for i in 60 * 60:
		await process_frame
		if i % 10 == 0:
			GameSave.fake_now += 1
		if cat.player.act is LieAction:
			break
	await wait(130)
	ok("半夜躺着：%s" % says(), cat.player.act is LieAction and says() == "睡觉中")
	# 点名字去看它
	yard._look(yard._ends().x if cat.position.x > yard.look_x - 1.0 else yard._ends().y)
	yard.go_see()
	await wait(90)
	ok("点了镜头去看它", yard.sees(cat.position.x, -40.0))
	# 半夜的盆
	ok("饭盆、猫砂盆晚上跟庭院一样暗", yard.food.modulate == Color.WHITE and yard.litter.modulate == Color.WHITE)
	# 大便大小
	GameSave.d.poop.list = []
	GameSave.d.cats[cat.id].age = "kitten"
	GameSave.add_poop(cat.id, GameSave.now())
	GameSave.d.cats[cat.id].age = "adult"
	GameSave.add_poop(cat.id, GameSave.now())
	var l: Array = GameSave.d.poop.list
	ok("小猫的大便比大猫小", ScoopLayer.big(l[0]) < 0.75 * ScoopLayer.big(l[1]))
	GameSave._clean_up()
	ok("重新读存档，旧的那一坨大小不变", GameSave.d.poop.list[0].small and not GameSave.d.poop.list[1].small)
	GameSave.d.cats[cat.id].age = "kitten"
	# 花洒：在两块脏的中间来回，不会一直翻
	var s: ScoopLayer = yard.scoop
	GameSave.d.poop.list = []
	GameSave.leave("lawn", [[120.0, 600.0, 1.0], [330.0, 640.0, 1.0]])
	yard.open_scoop("lawn")
	await wait(200)
	ok("开始浇水", s.state == "clean")
	var turns := 0
	var was := s.face
	s.finger = Vector2(215, 520)
	s.down = true
	for i in 360:
		s.finger = Vector2(215 + 85 * sin(i * 0.12), 500)
		await process_frame
		turns += int(s.face != was)
		was = s.face
	ok("中间来回 7 趟，花洒翻了 %d 次" % turns, turns <= 1)
	s.down = false
	print("全部合格" if bad == 0 else "%d 项不合格" % bad)
	quit(int(bad > 0))
