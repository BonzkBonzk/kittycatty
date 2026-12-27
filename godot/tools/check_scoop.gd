extends SceneTree
## 铲屎的手感：花洒整个看得到、靠近才倒水、拖的时候不会退出、远的地方轻点才退出、空手靠近猫变成摸猫的手。各种手机大小都试。
## godot4 --headless --path godot --script res://tools/check_scoop.gd --fixed-fps 30
const KEY := "kittycatty_test_scoop"
const SIZES: Array[Vector2i] = [Vector2i(430, 932), Vector2i(390, 664), Vector2i(360, 800), Vector2i(320, 568), Vector2i(360, 840), Vector2i(834, 1194)]
var bad := 0
var yard: Node2D
var s: ScoopLayer

func ok(name: String, yes: bool) -> void:
	bad += int(not yes)
	print("合格  " if yes else "不合格  ", name)

func _initialize() -> void:
	OS.set_environment("YARD_SAVE", KEY)
	for x in ["", "_bak", "_bad"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://%s%s.json" % [KEY, x]))
	_go.call_deferred()

func wait(sec: float) -> void:
	for i in maxi(1, int(sec * 30)):
		await process_frame

## p = 近景的点
func press(p: Vector2, down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = down
	e.position = s.base * p
	s._input(e)

func slide(p: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.position = s.base * p
	s._input(e)

func tap(p: Vector2) -> void:
	press(p, true)
	await process_frame
	press(p, false)
	await process_frame

## 从 a 拖到 b，每一格都问一次 look
func drag(a: Vector2, b: Vector2, n: int, look := Callable()) -> void:
	for i in n + 1:
		slide(a.lerp(b, float(i) / n))
		await process_frame
		if look.is_valid():
			look.call()

## 花洒的图有没有整个在画面里
func can_in() -> bool:
	var r := Rect2(0, -62, 149, 90)                 # can.png 有画的地方
	var turn := 0.32 * (1.0 - smoothstep(0.0, 1.0, s.pour)) * signf(s.face)
	var xf := s.base * Transform2D(turn, Vector2(s._face, 1.0), 0.0, s.tool + Vector2(0, -76))
	var all := Rect2(Vector2.ZERO, yard.get_viewport_rect().size).grow(1.0)
	return all.has_point(xf * r.position) and all.has_point(xf * r.end) and all.has_point(xf * Vector2(r.position.x, r.end.y)) and all.has_point(xf * Vector2(r.end.x, r.position.y))

func open(size: Vector2i, poops: Array, left: Array, place := "lawn") -> void:
	if yard:
		yard.free()
	root.size = size
	yard = load("res://yard.tscn").instantiate()
	root.add_child(yard)
	await process_frame
	s = yard.scoop
	yard.cat.by_clock = false
	GameSave.d.own.box = 0 if place == "lawn" else 2
	GameSave.d.poop.list = poops
	GameSave.leave(place, left)
	GameSave.d.cats[yard.cat.id].care.open = ["head", "cheek", "chin"]
	yard.open_scoop(place)
	await wait(0.9)

func poop(u: float, v: float, place := "lawn") -> Dictionary:
	return {"cat": yard.cat.id if yard else "c1", "at": GameSave.now() - 900, "u": u, "v": v, "kind": 0, "hide": "", "what": "poop", "where": place}

func _water(size: Vector2i) -> void:
	await open(size, [], [[120.0, 540.0, 1.0], [330.0, 690.0, 1.0]])
	await wait(1.6)
	var name := "%dx%d" % [size.x, size.y]
	ok("%s 花洒放着的时候整个看得到" % name, s.state == "clean" and can_in())
	var side := s._sides()
	var q := {"in": true, "wet": false, "out": false}
	var look := func() -> void:
		q.in = q.in and can_in()
		q.wet = q.wet or s.pour > 0.0
		q.out = q.out or s.state != "clean"
	# 从最旁边拿起来，拖一圈，都不经过脏的地方
	var a := Vector2(side.x + 3, 830)
	press(a, true)
	await wait(0.3)
	for p: Vector2 in [Vector2(side.x + 3, 480), Vector2(side.y - 3, 480), Vector2(side.y - 3, 840), Vector2(side.x + 3, 840)]:
		await drag(a, p, 24, look)
		a = p
	press(a, false)
	await process_frame
	ok("%s 从边上拿起、拖一圈、边上放开：花洒没出画面" % name, q.in)
	ok("%s 没靠近脏的地方：一滴水也没有，也没退出" % name, not q.wet and not q.out and s.state == "clean" and s.bits.is_empty())
	await tap(a)
	ok("%s 刚拖完碰到一下：没退出" % name, s.state == "clean")
	await wait(1.0)
	OS.delay_msec(750)
	await tap(s.tool + Vector2(0, 40))
	ok("%s 点到花洒旁边：没退出" % name, s.state == "clean")
	# 靠近、移开
	var spot: Vector2 = s.stains[0].p + Vector2(0, ScoopLayer.FLOAT.can)
	press(spot + Vector2(0, 150), true)
	await wait(0.4)
	var dry := s.pour == 0.0
	await drag(spot + Vector2(0, 150), spot, 12)
	await wait(0.3)
	ok("%s 靠近才倾斜、倒水；脏的地方在手指上面看得到" % name, dry and s.pour == 1.0 and s.finger.y - s.stains[0].p.y > 40.0)
	await drag(spot, spot + Vector2(0, 160), 6)
	await wait(0.4)
	var n := s.bits.filter(func(b: Dictionary) -> bool: return b.k == "drop").size()
	ok("%s 移开就停" % name, s.pour == 0.0 and n == 0)
	press(spot + Vector2(0, 160), false)
	OS.delay_msec(750)
	await process_frame
	await tap(Vector2(215, 215 - 175))
	ok("%s 离得远的地方轻点：退出" % name, s.state == "out")

func _go() -> void:
	for z in SIZES:
		await _water(z)
	# 洗完
	await open(SIZES[0], [], [[120.0, 540.0, 1.0]])
	await wait(1.6)
	press(Vector2(120, 540 + 58), true)
	await wait(2.0)
	press(Vector2(120, 540 + 58), false)
	ok("洗得干净", s.state == "end" and GameSave.left("lawn").is_empty())
	# 摸猫
	for place in ["lawn", "box"]:
		await open(SIZES[0], [], [])
		yard.scoop.state = ""
		await open(SIZES[0], [poop(0.2, 0.6, place), poop(0.8, 0.6, place)], [], place)
		var pet: YardPet = s.pet
		var up: Vector2 = Vector2(0, YardHand.UP * yard.talk.unit) / s.base.get_scale().x
		var head := s._cat.transform * (PetAction.HEAD + Vector2(0, -90)) + up
		ok("%s 一开始是铲子" % place, s.state == "scoop" and not s.petting and s.tool_a == 1.0)
		press(Vector2(60, 860), true)
		await drag(Vector2(60, 860), head, 14)
		var most := 0.0
		for i in 90:
			slide(head + Vector2(18 * sin(i * 0.2), 0))
			await process_frame
			most = maxf(most, s._player.act.joy if s._player.act is PetAction else 0.0)
		ok("%s 空手靠近猫：变成摸猫的手，铲子不见，猫有反应（舒服 %.1f）" % [place, most], s.petting and s.tool_a == 0.0 and pet.hand.a == 1.0 and most > 0.6)
		ok("%s 照摸猫的规则算" % place, pet.part in ["head", "cheek"] and GameSave.d.cats[yard.cat.id].care.day.pet > 0.0)
		# 在边上晃
		var edge := head
		while pet.over(s.base * edge):
			edge.y -= 1.0
		var flips := 0
		var on: bool = s.petting
		for i in 90:
			slide(edge + Vector2(0, 8.0 * sin(i * 0.9)))
			await process_frame
			flips += int(s.petting != on)
			on = s.petting
		ok("%s 在猫的边上晃：没有闪来闪去（变了 %d 次）" % [place, flips], flips <= 1)
		await drag(edge, s.poops[0].p + Vector2(0, 74), 12)
		await wait(2.5)
		ok("%s 离开猫：变回铲子，猫坐好看着铲子，便便还在" % place, not s.petting and s.tool_a == 1.0 and pet.hand.a == 0.0 and s._player.act == s._watch and s.poops.size() == 2 and s.state == "scoop")
		for i in 60:
			slide(s.poops[0].p + Vector2(26 * sin(i * 0.8), 74))
			await process_frame
			if not s.held.is_empty():
				break
		var full: bool = not s.held.is_empty()
		await drag(s.finger, head, 10)
		await wait(0.6)
		ok("%s 铲子上有便便：靠近猫还是铲子" % place, full and not s.petting and s.held.size() == 1)
		press(head, false)
		await wait(0.2)
		s.held.clear()
		s.poops[0].st = "ground"
		press(head, true)
		await process_frame
		ok("%s 直接按在猫身上：马上是手" % place, s.petting)
		press(head, false)
		await wait(1.2)
		ok("%s 放手：回到铲子，没退出" % place, s.state == "scoop" and s.tool_a == 1.0 and s.tool.distance_to(s._rest()) < 10.0)
	yard.free()
	await create_timer(1.5).timeout
	print("全部合格" if bad == 0 else "不合格 %d 项" % bad)
	quit(int(bad > 0))
