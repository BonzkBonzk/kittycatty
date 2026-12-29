extends SceneTree
## 开头故事演完是「先暂时养着」：还没取名，庭院里写「小猫」，围栏上没有名牌；取了名字就有名牌。以前取过名字的存档照旧。
## godot4 --headless --path godot --script res://tools/check_foster.gd        （PIC=资料夹 又有画面的话，顺便拍「躲猫猫中」）
const KEY := "kittycatty_test_foster"
var bad := 0

func ok(name: String, yes: bool) -> void:
	bad += int(not yes)
	print("合格  " if yes else "不合格  ", name)

func _initialize() -> void:
	OS.set_environment("YARD_SAVE", KEY)
	if OS.get_environment("PIC") != "":          # 拍照用中午
		OS.set_environment("YARD_NOW", str(int(Time.get_unix_time_from_system() / 86400) * 86400 + 5 * 3600))
	_go.call_deferred()

func _yard(save: Dictionary) -> Node2D:
	for x in ["", "_bak", "_bad"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://%s%s.json" % [KEY, x]))
	if not save.is_empty():
		FileAccess.open("user://%s.json" % KEY, FileAccess.WRITE).store_string(JSON.stringify(save))
	var y: Node2D = load("res://yard.tscn").instantiate()
	root.add_child(y)
	for i in 5:
		await process_frame
	return y

func _plates(y: Node2D) -> int:
	return y.items.filter(func(it: Dictionary) -> bool: return it.kind == "plate").size()

func _go() -> void:
	var y: Node2D = await _yard({"coins": 50, "own": {"box": 0, "litter": 0, "bath": 1}, "story": {"name": "", "foster": 1}, "yard": {"moved": {"chest#1": [1602, 446]}}})
	ok("故事演完：叫「小猫」，没有名牌", GameSave.cat_name("c1") == "小猫" and not GameSave.named("c1") and _plates(y) == 0)
	ok("故事演完：50 金币、小猫、木箱在搬过去的地方", int(GameSave.d.coins) == 50 and GameSave.d.cats.c1.age == "kitten" and y.items.any(func(it: Dictionary) -> bool: return it.get("name", "") == "chest#1" and it.foot.distance_to(Vector2(1602, 446)) < 2.0))
	GameSave.save()
	GameSave.load_all()
	ok("存了再打开，还是没有名字", str(GameSave.d.cats.c1.name) == "" and GameSave.cat_name("c1") == "小猫")
	if OS.get_environment("PIC") != "":
		y.look_x = 1250.0
		y.cat.hide_at = "bush"
		CatRoutine.hide("c1")
		for i in 600:
			await process_frame
			if y.cat.playing() and i > 60:
				break
		root.get_texture().get_image().save_png(OS.get_environment("PIC") + "/hide.png")
	y.queue_free()
	await process_frame
	y = await _yard({"coins": 9, "story": {"name": "豆豆"}, "own": {"box": 0, "litter": 0}})
	ok("以前取过名字的：照旧叫豆豆，有名牌", GameSave.cat_name("c1") == "豆豆" and _plates(y) == 1)
	y.queue_free()
	await process_frame
	y = await _yard({})
	ok("没演过故事的新存档：照旧", GameSave.cat_name("c1") == "奶油" and _plates(y) == 1)
	y.queue_free()
	OS.delay_msec(800)
	await create_timer(0.3).timeout
	print("全部合格" if bad == 0 else "%d 项不合格" % bad)
	quit(int(bad > 0))
