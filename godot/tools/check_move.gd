extends SceneTree
## 小铲子移东西：真的用手指点铲子、拖、放；放不下会回去；关掉重开还在；坏掉的存档不会坏；猫搬完还吃得到饭。
## godot4 --headless --path godot --script res://tools/check_move.gd --fixed-fps 30
const KEY := "kittycatty_test_move"
var bad := 0
var yard: Node2D

func ok(name: String, yes: bool) -> void:
	bad += int(not yes)
	print("合格  " if yes else "不合格  ", name)

func _initialize() -> void:
	OS.set_environment("YARD_SAVE", KEY)
	for x in ["", "_bak", "_bad"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://%s%s.json" % [KEY, x]))
	_go.call_deferred()

func open() -> void:
	if yard:
		yard.free()
	root.size = Vector2i(430, 932)
	yard = load("res://yard.tscn").instantiate()
	root.add_child(yard)
	await process_frame
	await process_frame

func item(n: String) -> Dictionary:
	for it: Dictionary in yard.items:
		if it.get("name", "") == n:
			return it
	return {}

func screen(p: Vector2) -> Vector2:
	return yard.world.position + p * yard.world.scale.x

func press(p: Vector2, down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = down
	e.position = p
	yard._unhandled_input(e)

func slide(p: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.position = p
	yard._unhandled_input(e)

func wait(s: float) -> void:
	for i in int(s * 30):
		await process_frame

func tap(p: Vector2) -> void:
	press(p, true)
	await process_frame
	press(p, false)
	await process_frame

func on_trowel() -> void:
	yard._look(yard.tree.beside().x)
	await tap(screen(yard.items.filter(func(it: Dictionary) -> bool: return it.kind == "trowel")[0].foot + Vector2(0, -20)))

## 东西浮在手指上面：脚底要落在画面的 p，手指该在哪里
func under(p: Vector2) -> Vector2:
	var y := p.y
	for i in 60:
		y = lerpf(y, p.y + yard.mover.above(y), 0.5)
	return Vector2(p.x, y)

var clear := true                # 拖的东西都没被手指盖住

## 拖一样东西到 to；回传放手后在哪里
func drag(n: String, to: Vector2) -> Vector2:
	var it := item(n)
	yard._look((it.foot.x + to.x) / 2.0)
	await process_frame
	var hold: Vector2 = it.foot + Vector2(0, -8)
	press(screen(hold), true)
	var end := under(screen(to))
	for k in 6:
		slide(screen(hold).lerp(end, (k + 1) / 6.0))
		await process_frame
	await wait(0.3)
	if to.y > 500.0:
		clear = clear and end.y - screen(it.foot).y > 40.0 * yard.talk.unit
	press(end, false)
	await wait(0.6)
	return it.foot

func _go() -> void:
	await open()
	var m: YardMove = yard.mover
	yard.cat.by_clock = false
	yard.cat.position = Vector2(2300, 640)
	ok("一开始就能用，不等等级", YardGrow._open().lv == 1 and not m.on)
	var names: Array = yard.items.filter(m.can).map(func(it: Dictionary) -> String: return it.name)
	ok("能搬 %d 样；树、围栏、池塘、木台、芦苇、铲子不能搬" % names.size(), names.size() > 20 and not names.any(func(n: String) -> bool: return n.get_slice("#", 0) in YardMove.STAY or n.begins_with("back")))
	ok("名字没有重复", names.all(func(n: String) -> bool: return names.count(n) == 1))
	await on_trowel()
	ok("点一下铲子就开始", m.on)
	var b: Dictionary = yard.talk._buttons()
	ok("只有「完成」「全部放回」两个按钮", b.keys().size() == 2)
	var was: Vector2 = item("chest#1").foot
	var got := await drag("chest#1", was + Vector2(150, 60))
	ok("木箱拖到旁边 %s → %s" % [was, got], got.distance_to(was + Vector2(150, 60)) < 3.0)
	got = await drag("food", Vector2(1640, 660))
	ok("饭盆搬得动", got.distance_to(Vector2(1640, 660)) < 3.0 and yard.food.spot == got)
	was = item("chest#1").foot
	got = await drag("chest#1", Vector2(1640, 662))
	ok("压在饭盆上：自己回去", got.distance_to(was) < 0.1)
	got = await drag("chest#1", Vector2(1480, 350))
	ok("放在大树后面：自己回去", got.distance_to(was) < 0.1)
	was = item("tuft1#2").foot
	got = await drag("tuft1#2", was + Vector2(-80, 30))
	ok("小草搬得动", got.distance_to(was + Vector2(-80, 30)) < 3.0)
	var pond: Vector2 = yard.items.filter(func(it: Dictionary) -> bool: return it.kind == "pond")[0].foot
	var bush := item("bush1#1")
	was = bush.foot
	got = await drag("bush1#1", pond)
	ok("放在池塘里：自己回去", got.distance_to(was) < 0.1)
	ok("拖着的时候东西浮在手指上面", clear)
	was = item("chest#1").foot
	yard._look(was.x)
	await process_frame
	press(screen(was + Vector2(0, -8)), true)
	await wait(0.4)
	press(screen(was + Vector2(2, -8)), false)
	await wait(0.4)
	ok("按住没拖就放开：东西没动", item("chest#1").foot == was)
	got = await drag("chest#1", Vector2(was.x, 900))
	ok("最下面也放得到", got.distance_to(Vector2(was.x, 900)) < 3.0)
	await drag("chest#1", was)
	# 空的草地：滑的是风景
	yard._look(2300.0)
	await process_frame
	var x: float = yard.look_x
	press(Vector2(300, 400), true)
	var e := InputEventMouseMotion.new()
	e.position = Vector2(240, 400)
	e.relative = Vector2(-60, 0)
	yard._unhandled_input(e)
	await process_frame
	press(Vector2(240, 400), false)
	ok("按空的地方还是滑风景", yard.look_x != x and m.held.is_empty())
	# 拖到边边
	yard.speed = 0.0
	was = item("bush4#1").foot
	yard._look(was.x)
	await process_frame
	x = yard.look_x
	press(screen(was + Vector2(0, -60)), true)
	slide(Vector2(yard.get_viewport_rect().size.x - 3, screen(was).y))
	await wait(1.0)
	ok("拖到画面边，庭院跟着滑（%.0f 点）" % (yard.look_x - x), yard.look_x - x > 150.0)
	press(Vector2(yard.get_viewport_rect().size.x - 3, screen(was).y), false)
	await wait(0.6)
	ok("搬的时候猫坐着不乱走", yard.cat.player.now == "sit" and yard.cat.hold)
	await tap(b.move_done.get_center() * yard.talk.unit)
	ok("按「完成」就结束", not m.on and not yard.cat.hold)
	var all := {}
	for n: String in names:
		all[n] = item(n).foot
	GameSave.save()
	await open()
	ok("关掉重开，每一样都在放的地方", names.all(func(n: String) -> bool: return item(n).foot.distance_to(all[n]) < 0.2))
	# 搬过的盆还吃得到
	var cat: YardCat = yard.cat
	cat.by_clock = false
	var g := YardGrow._open()
	g.bowl = GameSave.now() - 90000
	g.meal_day = ""
	yard.food.refresh()
	yard.food.fill(CatBowl.price())
	cat.feed(0.5)
	var t := 0.0
	while t < 90.0 and cat.player.now != "eat":
		cat.live(1.0 / 30.0)
		yard.food.live(1.0 / 30.0, cat)
		t += 1.0 / 30.0
	ok("猫走去新位置吃（%.0f 秒）" % t, cat.player.now == "eat")
	yard.mover.start()
	ok("正在吃的时候不能搬", not yard.mover.on)
	while cat.busy_eating() and t < 300.0:
		cat.live(1.0 / 30.0)
		yard.food.live(1.0 / 30.0, cat)
		t += 1.0 / 30.0
	# 全部放回：跳提示框，按「放回」才算
	await on_trowel()
	all.food = item("food").foot               # 重开后的位置（存档只留一位小数）
	var spot: Vector2 = yard.talk._buttons().move_reset.get_center() * yard.talk.unit
	for i in 4:
		await tap(spot)
	ok("连按四下「全部放回原位」：只跳出提示框，东西没动", yard.mover.ask and item("food").foot == all.food)
	press(screen(item("food").foot + Vector2(0, -8)), true)
	ok("提示框开着，拖不到后面的东西", yard.mover.held.is_empty())
	press(Vector2(5, 5), false)
	await tap(yard.talk._buttons().ask_no.get_center() * yard.talk.unit)
	ok("按「不用了」：框收起来，东西没动", not yard.mover.ask and yard.mover.on and item("food").foot == all.food)
	await tap(spot)
	await tap(yard.talk._buttons().ask_yes.get_center() * yard.talk.unit)
	ok("按「放回」才全部回原位", yard.items.filter(yard.mover.can).all(func(it: Dictionary) -> bool: return it.foot.distance_to(it.home) < 0.01) and GameSave.d.yard.moved.is_empty())
	await on_trowel()
	ok("再点一次铲子也能结束", not yard.mover.on)
	# 坏掉的和旧的存档
	for q: Variant in [null, 5, {"food": "x", "chest#1": [1], "bush1#1": [NAN, 3], "litter": [9e9, 2], "gone#9": [500, 500], "tuft1#1": [null, {}]}]:
		if q == null:
			GameSave.d.yard.erase("moved")
		else:
			GameSave.d.yard.moved = q
		await open()
		if q != null:
			GameSave.d.yard.moved = q
		ok("存档是 %s：东西都在原位" % str(q).left(24), yard.items.filter(yard.mover.can).all(func(it: Dictionary) -> bool: return yard.mover.spot(it.name, it.home) == it.home))
	yard.free()
	await create_timer(1.5).timeout
	print("全部合格" if bad == 0 else "不合格 %d 项" % bad)
	quit(int(bad > 0))
