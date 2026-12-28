extends SceneTree
## 字幕教：看完故事的新存档才教；照顺序一次一句；做到了就不见、重开也不再教；以前的存档不教。
## godot4 --headless --path godot --script res://tools/check_teach.gd --fixed-fps 30
const KEY := "kittycatty_test_teach"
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
	await wait(6.0)

func wait(s: float) -> void:
	for i in int(s * 30.0):
		await process_frame

func _go() -> void:
	await open({"coins": 50, "own": {"box": 0, "litter": 0, "bath": 1}, "story": {"name": "豆豆"}})
	var l: YardTalk = yard.talk
	ok("名字照故事取的，是小猫", GameSave.cat_name(yard.cat.id) == "豆豆" and yard.cat.kitten)
	ok("先教滑动", l._lesson == "左右滑，看看庭院" and l._lesson_a == 1.0)
	yard._look(yard.look_x - 200.0)
	await wait(1.0)
	ok("滑过了就教铲屎：" + l._lesson, l._lesson.contains("点一下铲起来") and l._lesson_a == 1.0)
	ok("还没停 2.5 秒，不亮", yard.teach._light.modulate.a < 0.05)
	await wait(4.0)
	ok("停着没动，便便那里淡淡亮", yard.teach._light.modulate.a > 0.3 and yard.teach._light.position.distance_to(yard.litter.first("lawn")) < 1.0)
	await open({})
	ok("关掉重开：滑动不再教", yard.teach.now == "scoop")
	yard.open_scoop("lawn")
	await wait(2.0)
	ok("开始铲就不挡着", yard.teach.now == "" and yard.talk._lesson_a == 0.0)
	yard.scoop.state = ""
	await wait(1.0)
	ok("再来教点猫：" + yard.talk._lesson, yard.talk._lesson.contains("豆豆"))
	yard.open_pet()
	var t := 0.0
	while yard.teach.now != "pet" and t < 40.0:
		await wait(0.5)
		t += 0.5
	await wait(1.0)
	ok("推近了教摸头（等 %.0f 秒坐好）" % t, yard.talk._lesson == "轻轻摸摸它的头")
	yard.pet.set_process(false)
	for i in 60:
		yard.pet.down = true
		yard.pet.part = "head"
		yard.teach._process(1.0 / 30.0)
	yard.pet.down = false
	await wait(1.0)
	ok("摸过就全部教完", yard.teach.now == "" and YardTeach.done().size() == 4)
	await open({"coins": 50, "own": {"box": 0, "litter": 0}, "cats": {"c1": {"name": "奶油", "body": "mid", "love": 20}}})
	ok("以前的存档不教，猫还是中猫", yard.teach.now == "" and yard.talk._lesson == "" and not yard.cat.kitten)
	print("全部合格" if bad == 0 else "%d 项不合格" % bad)
	quit(int(bad > 0))
