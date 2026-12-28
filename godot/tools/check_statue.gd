extends SceneTree
## 木头猫的检查：真的送手指事件，四种个性都从头玩到尾；半路放手、摸、画面外放手、切走 App、按钮、庭院用的 home 模式、坏掉的存档。
##   godot4 --headless --path godot --fixed-fps 60 --script res://tools/check_statue.gd
## STATUE_FILM=资料夹（要 xvfb-run、opengl3，不能加 --headless）：只玩 STATUE_ROUND 那一局，每 3 格存一张；STATUE_PART=night 等换光
var KEY := "kittycatty_test_statue%d" % OS.get_process_id()
var demo: Node2D
var g: StatueGame
var bad := 0
var film := OS.get_environment("STATUE_FILM")
var frame := 0
var most := 0
var still := true              # 看着它的时候有没有自己换地方

func _initialize() -> void:
	OS.set_environment("STATUE_SAVE", KEY)
	RenderingServer.render_loop_enabled = false
	seed(5)
	_go.call_deferred()

func ok(yes: bool, what: String) -> void:
	print("  ", "好 " if yes else "不合格 ", what)
	bad += int(not yes)

func wait(s: float) -> void:
	for i in int(round(s * 60.0)):
		var was: Dictionary = g._here
		var look := g.state == "open" and g.hands < 0.01
		await process_frame
		frame += 1
		most = maxi(most, g.hearts.filter(func(h: Dictionary) -> bool: return h.t > 0.0).size())
		if look and g.state == "open" and g._here != was:
			still = false
		if film != "" and frame % 3 == 0:
			RenderingServer.render_loop_enabled = true
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_jpg("%s/f%05d.jpg" % [film, frame], 0.9)
			RenderingServer.render_loop_enabled = false

func px(p: Vector2) -> Vector2:
	return g.view.position + p * g.unit

func finger(p: Vector2, yes: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = yes
	e.position = px(p)
	e.global_position = e.position
	root.push_input(e, true)

func move(p: Vector2, held := true) -> void:
	var e := InputEventMouseMotion.new()
	e.position = px(p)
	e.global_position = e.position
	e.button_mask = MOUSE_BUTTON_MASK_LEFT if held else 0
	root.push_input(e, true)

func open() -> void:
	if demo:
		demo.queue_free()
		await process_frame
	demo = load("res://statue/statue_demo.tscn").instantiate()
	root.add_child(demo)
	await process_frame
	g = demo.game

const GRASS := Vector2(30, 700)            # 空地，不在猫身上
func body() -> Vector2:
	return g._here.at + Vector2(60.0 * g._here.f, -265.0) * g._here.s

func cover(s: float) -> void:
	finger(GRASS, true)
	await wait(s)
	finger(GRASS, false)

func play(hold := 1.0, look := 1.6) -> float:
	var from := frame
	await wait(1.6)
	var n := 0
	while g.state != "end" and n < 30:
		await cover(hold)
		await wait(look)
		n += 1
	ok(g.state == "end", "%s：遮 %d 次就到面前" % [g.mood_name, n])
	while g.t < 5.9:
		await wait(0.1)
	return (frame - from) / 60.0

func _go() -> void:
	await open()
	if film != "":
		if OS.get_environment("STATUE_PART") != "":
			demo.put(OS.get_environment("STATUE_PART"))
		g.round_ = OS.get_environment("STATUE_ROUND").to_int()
		g.start()
		await play()
		await wait(4.0)
		quit()
		return
	print("四种个性")
	for i in 4:
		ok(g.round_ == i, "第 %d 局：%s" % [i, g.mood_name])
		still = true
		most = 0
		var got := []
		g.finished.connect(func(m: String) -> void: got.append(m), CONNECT_ONE_SHOT)
		var s: float = await play()
		ok(still, "看着它的时候不会自己靠近")
		ok(s > 15.0 and s < 40.0, "一局 %.0f 秒" % s)
		ok(most <= 3, "画面上最多 %d 颗爱心" % most)
		ok(got == [g.mood_name], "结尾交出个性一次")
		var b: Rect2 = g.buttons().again
		finger(b.get_center(), true)
		await wait(0.1)
		finger(b.get_center(), false)
		await wait(0.1)
	ok(g.mood_name == "好奇的小猫", "第五局又从头轮")

	print("半路放手、摸、遮")
	await open()
	await wait(0.6)
	await cover(0.42)
	await wait(0.3)
	ok(g.act.kind == "skid" and g.state == "open", "跑到一半放手：大步定住")
	var was := g.stop
	finger(body(), true)
	await wait(0.05)
	finger(body(), false)
	await wait(0.2)
	ok(g.state == "open" and g.glad > 0.0 and g.act.glad > 0.3, "点一下猫 = 摸，眯眼")
	finger(body(), true)
	for i in 60:
		move(body() + Vector2(sin(i * 0.3) * 20.0, 0))
		await wait(1.0 / 60.0)
	ok(g.state == "open" and g.stop == was, "在猫身上滑 = 摸，不会遮眼")
	finger(body(), false)
	await wait(1.2)
	ok(g.act.glad < 0.05, "手拿开就变回木头")
	finger(body(), true)
	await wait(0.5)
	ok(g.state == "cover", "按在猫身上不动 = 遮眼")
	move(GRASS, false)
	await wait(0.6)
	ok(g.state == "open", "在画面外放手：手会打开")
	finger(GRASS, true)
	await wait(0.6)
	g.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	await wait(0.6)
	ok(g.state == "open" and not g.down, "切去别的 App：手会打开")
	finger(GRASS, false)
	await wait(0.4)
	finger(GRASS, true)
	await wait(0.05)
	finger(GRASS, false)
	await wait(0.8)
	ok(g.state == "open", "点一下空地：遮一下就打开")
	for i in 40:
		finger(GRASS, i % 2 == 0)
		await wait(0.05)
	finger(GRASS, false)
	await wait(1.0)
	ok(g.state in ["open", "end"] and not g.down, "一直乱点不会卡住")
	await open()
	await wait(0.6)
	await cover(20.0)
	await wait(1.0)
	ok(g.stop == 2 and g.state == "open", "一直按着最多近两站，不会自己跑完")

	print("不见了那一站、结尾的摸")
	await open()
	g.round_ = 2
	g.start()
	await wait(0.6)
	while not g.gone and g.stop < 3:
		await cover(1.4)
		await wait(0.6)
	ok(g.gone and not g.holder.visible and not g.on_cat(body()), "胆小的小猫会不见，摸不到")
	await wait(1.4)
	ok(g._next_hint == "咦，不见了？", "有一句字幕")
	while g.state != "end":
		await cover(1.4)
		await wait(0.6)
	while g.t < 9.0:
		await wait(0.1)
	finger(Vector2(195, g.top + g.tall * 0.42), true)
	most = 0
	for i in 600:
		move(Vector2(195 + 70.0 * sin(i * 0.2), g.top + g.tall * 0.42))
		await wait(1.0 / 60.0)
	ok(g.act.glad > 0.9, "坐在手上可以一直摸")
	ok(most in [1, 2], "一直摸，同时最多 %d 颗爱心" % most)
	finger(Vector2(195, 400), false)

	print("庭院用的 home 模式")
	demo.queue_free()
	demo = null
	await process_frame
	g = StatueGame.new()
	g.home = true
	root.add_child(g)
	var shut := [0]
	g.closed.connect(func() -> void: shut[0] += 1)
	await wait(0.5)
	finger(g.buttons().leave.get_center(), true)
	finger(g.buttons().leave.get_center(), false)
	await wait(0.1)
	ok(shut[0] == 1 and g.state == "open", "「离开」只发出 closed，不会顺便遮眼")
	await play()
	ok(g.buttons().has("done") and g.buttons().has("again"), "结尾有「好了」和「再玩一次」")
	for b: Rect2 in g.buttons().values():
		ok(b.position.x >= 8 and b.end.x <= 382 and b.end.y <= g.top + g.tall, "按钮在画面里")
	finger(g.buttons().done.get_center(), true)
	finger(g.buttons().done.get_center(), false)
	ok(shut[0] == 2, "「好了」发出 closed")
	g.queue_free()
	await process_frame

	print("光、存档、字幕")
	await open()
	for id: String in demo.LOOK:
		var a: Dictionary = demo.LOOK[id]
		var b: Dictionary = YardSky.LOOK[id]
		ok(a.keys().all(func(k: String) -> bool: return a[k] == b[k]), "%s的颜色跟庭院一样" % demo.NAME[id])
	for i in 5:
		var p := Vector2(43, 27) * g.unit + Vector2(g.view.position.x, 0)
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = true
		e.position = p
		root.push_input(e, true)
		await wait(0.1)
	ok(g.state == "open", "按换光的按钮不会遮眼")
	for s: String in ["按住画面，用手遮住眼睛", "放手，看它跑到哪里了", "它在等你放手", "咦，不见了？", "摸摸它", "这一局是好奇的小猫", "这一局是爱玩的小猫", "这一局是胆小的小猫", "这一局是爱睡的小猫"]:
		var l := Subtitle.lines(s, 374.0 - Subtitle.SIZE * 3.7)
		var fine := l.size() == 1
		for c in s:
			fine = fine and (Subtitle.font().has_char(c.unicode_at(0)) or Subtitle.font().fallbacks[0].has_char(c.unicode_at(0)))
		ok(fine, "一行放得下：" + s)
	print("全部合格" if bad == 0 else "%d 项不合格" % bad)
	quit(int(bad > 0))
