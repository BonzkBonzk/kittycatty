extends SceneTree
## 摸猫的小手：只在摸到猫时出现、放开淡掉、指尖在手指上面、猫不喜欢时停住、摸的时候没有特效。
## godot4 --headless --path godot --script res://tools/check_hand.gd --fixed-fps 30
var KEY := "kittycatty_test_hand" + OS.get_environment("YARD_AGE")
var bad := 0
var yard: Node2D
var pet: YardPet

func ok(name: String, yes: bool) -> void:
	bad += int(not yes)
	print("合格  " if yes else "不合格  ", name)

func _initialize() -> void:
	OS.set_environment("YARD_SAVE", KEY)
	for x in ["", "_bak", "_bad"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://%s%s.json" % [KEY, x]))
	_go.call_deferred()

## 指尖要落在猫图的 q，手指该在萤幕哪里
func at(q: Vector2) -> Vector2:
	return yard.cat.body.get_global_transform() * q + Vector2(0, YardHand.UP * yard.talk.unit)

func stroke(q: Vector2, wide: float, frames: int) -> void:
	for i in frames:
		pet.move(at(q + Vector2(wide * sin(i * 0.15), 0)))
		await process_frame

func _go() -> void:
	root.size = Vector2i(430, 932)
	yard = load("res://yard.tscn").instantiate()
	root.add_child(yard)
	await process_frame
	if OS.get_environment("YARD_AGE") != "":            # adult = 中猫，没写就是小猫
		GameSave.d.cats.c1.age = OS.get_environment("YARD_AGE")
		yard.dress()
	await process_frame
	pet = yard.pet
	yard.cat.by_clock = false
	yard.open_pet()
	for i in 1800:
		await process_frame
		if yard.cat.petting() and yard.near >= 1.0:
			break
	ok("没按下去没有小手", not pet.hand.visible)
	GameSave.d.cats[yard.cat.id].care.open = ["head"]
	var head := PetAction.HEAD + Vector2(0, -120)
	pet.press(at(head))
	await stroke(head, 80, 60)
	ok("摸到头：小手出来了", pet.part == "head" and pet.hand.a == 1.0)
	ok("指尖露在手指上面 %.0f 点" % ((pet.finger.y - pet.hand.position.y) / yard.talk.unit), pet.finger.y - pet.hand.position.y > 20.0 * yard.talk.unit)
	await stroke(head, 80, 120)
	ok("摸得舒服会冒爱心，不会太多（%d 颗）" % pet._hearts.size(), pet._hearts.size() in [1, 2, 3])
	pet.move(Vector2(20, 60))
	for i in 30:
		await process_frame
	ok("滑到猫外面：小手不见", not pet.hand.visible)
	pet.release()
	pet.press(at(Vector2(-60, 560)))
	var away: String = "back_off" if yard.cat.kitten else "refuse"          # 小猫没有奶凶，站起来往后退
	for i in 10:                                       # 先等上一个动作收完
		if yard.cat.player.now != away and not away in yard.cat.player.queue:
			await stroke(Vector2(-60, 560), 40, 15)
	await stroke(Vector2(-60, 560), 20, 8)
	for i in 150:
		if yard.cat.player.now != away:
			await process_frame
	ok("不给摸的地方：猫躲开", yard.cat.player.now == away)
	var was: Vector2 = pet.hand.position
	await stroke(Vector2(0, 600), 60, 6)
	ok("小手停住，不跟着手指", pet.hand.position.is_equal_approx(was))
	pet.release()
	for i in 30:
		await process_frame
	ok("放开就淡掉", not pet.hand.visible)
	yard.free()
	await create_timer(1.5).timeout
	print("全部合格" if bad == 0 else "不合格 %d 项" % bad)
	quit(int(bad > 0))
