extends SceneTree
## 木头猫的检查：机器人用四种玩法各玩很多局（量难度），再真的送手指事件：抓到、停住、踏步、退一步、小意外、摸完才结束、画面外放手、切走 App、按钮、庭院用的 home 模式。
##   godot4 --headless --path godot --fixed-fps 60 --script res://tools/check_statue.gd      STATUE_BOT=400 每种玩 400 局（预设 30）；STATUE_ONLY=bot、play、end 只跑一段（publish.sh 三段一起跑）
## STATUE_FILM=资料夹（要 xvfb-run、opengl3，不能加 --headless）：玩一局，每 3 格存一张；STATUE_SUR=小意外的名字 指定抽到哪个；STATUE_PART=night 等换光
var KEY := "kittycatty_test_statue%d" % OS.get_process_id()
var demo: Node2D
var g: StatueGame
var bad := 0
var only := OS.get_environment("STATUE_ONLY")
var film := OS.get_environment("STATUE_FILM")
var frame := 0
var most := 0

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
		await process_frame
		frame += 1
		most = maxi(most, g.hearts.filter(func(h: Dictionary) -> bool: return h.t > 0.0).size())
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

## 从头玩到坐在手上、摸完。hold = 每次遮几秒
func play(hold := 1.0, look := 1.0) -> void:
	await wait(1.0)
	var n := 0
	while g.state != "end" and n < 90:
		if not g.busy:
			await cover(hold)
			n += 1
		await wait(look)
	ok(g.state == "end", "%s、%s：遮 %d 次，抓到 %d 次，到面前了" % [g.mood_name, g.sur, n, g.caught])

func pet(s: float) -> void:
	var p := Vector2(195, g.top + g.tall * 0.42)
	finger(p, true)
	for i in int(s * 60.0):
		move(p + Vector2(70.0 * sin(i * 0.2), 0))
		await wait(1.0 / 60.0)
	finger(p, false)

func until(what: Callable, most_ := 12.0) -> bool:
	for i in int(most_ * 60.0):
		if what.call():
			return true
		await wait(1.0 / 60.0)
	return false

## 不送手指，直接快转很多局。normal 平常人、good 反应快、tap 一直乱点、hold 一直按着
func bots(how: String, n: int) -> Dictionary:
	var out := {"secs": [], "caught": 0, "seen": 0, "odd": 0, "sur": {}, "same": 0}
	const D := 1.0 / 60.0
	for r in n:
		var secs := 0.0
		var heard := -1.0
		var hold := 0.0
		var quick := 0.0
		var look := randf()
		var seen := false
		while not (g.state == "end" and g.t > 5.6) and secs < 400.0:
			secs += D
			if g.state == "open":
				seen = seen or g.sur_on and not g.busy
				if not g.down and not g.busy and g.t > {"tap": 0.32, "good": 1.0}.get(how, 1.5) * (0.7 + look * 0.4):
					g.down = true
					g.shut()
					heard = -1.0
					look = randf()
					hold = 0.02 if how == "tap" else 99.0 if how == "hold" else randf_range(0.9, 2.5)
					quick = 0.26 if how == "good" else randf_range(0.33, 0.58)
			elif g.state == "cover" and g.down:
				if how == "hold" and g._waited or how == "tap" and g.t > hold or how in ["normal", "good"] and (heard >= 0.0 and secs - heard > quick or g.t > hold + 1.4):
					g._release()
			var ran: bool = g.state == "cover" and not g._run.is_empty() and g._run.k < 1.0
			var held: bool = ran and g._run.held and g._run.hold > 0.0
			var was := g.caught
			var hid := g.state == "cover"
			var here := g._here
			var foot: int = int(g._run.get("foot", 0)) + int(g._fake.get("foot", 0))
			g.step(D)
			if heard < 0.0 and int(g._run.get("foot", 0)) + int(g._fake.get("foot", 0)) > foot:
				heard = secs
			if hid and g.state == "open" and ran and not held and g._run.is_empty() and g._here.at != StatueGame.SPOT[g.spot].at:          # 手打开时在动，却没算
				out.odd += 1
			if hid and g.state == "open" and not ran and g.caught != was and g._run.k > 0.1:                  # 没在动，却算抓到
				out.odd += 1
			if not hid and g.state == "open" and not g.busy and g._here != here and g.spot != g.way[g.stop]:
				out.odd += 1
		out.secs.append(secs)
		out.caught += g.caught
		out.seen += int(seen)
		out.sur[g.sur] = out.sur.get(g.sur, 0) + 1
		var last := g.sur
		var mood := g.mood_name
		g.again()
		out.same += int(last == g.sur or mood == g.mood_name)
	out.secs.sort()
	return out

func _go() -> void:
	await open()
	if film != "":
		if OS.get_environment("STATUE_PART") != "":
			demo.put(OS.get_environment("STATUE_PART"))
		g.round_ = 1
		if OS.get_environment("STATUE_SUR") != "":
			g.want = {"sur": OS.get_environment("STATUE_SUR")}
		g.start()
		await play(1.3, 0.8)
		await until(func() -> bool: return g.t > 8.4)
		await pet(2.4)
		await wait(2.5)
		quit()
		return
	if only in ["", "bot"]:
		_bot()
	if only in ["", "play"]:
		await _play_()
		await _rest()
	if only in ["", "end"]:
		await _end_()
	print("全部合格" if bad == 0 else "%d 项不合格" % bad)
	quit(int(bad > 0))

func _bot() -> void:
	print("机器人")
	g.set_process(false)
	var many := maxi(4, OS.get_environment("STATUE_BOT").to_int() if OS.get_environment("STATUE_BOT") != "" else 30)
	for how: String in ["normal", "good", "tap", "hold"]:
		var r := bots(how, many)
		var avg: float = r.caught / float(many)
		print("  %s：最短 %.0f 秒，中间 %.0f，最长 %.0f；平均抓到 %.1f 次；看到小意外 %d/%d" % [how, r.secs[0], r.secs[many / 2], r.secs[-1], avg, r.seen, many])
		ok(r.odd == 0, "%s：手打开时在动才算抓到，没有例外" % how)
		ok(r.same == 0, "%s：个性、小意外不连着两局一样" % how)
		ok(r.secs[-1] < 180.0 and r.secs[many / 2] > 25.0 and r.secs[many / 2] < 80.0, "%s：一局不会太短，也不会没完没了" % how)
		if how == "normal":
			ok(avg > 0.4 and avg < 2.2, "平常玩：一局抓到一两次")


func _play_() -> void:
	print("抓到、退一步")
	await open()
	await wait(0.5)
	finger(GRASS, true)
	await until(func() -> bool: return not g._run.is_empty() and g._run.k > 0.3 and g._run.k < 0.6 and not (g._run.at < 1.0 and g._run.k > g._run.at - 0.1), 9.0)
	var was := g.stop
	finger(GRASS, false)
	await until(func() -> bool: return g.state == "open")
	ok(g.busy and g.caught == 1, "手打开时它在跑：抓到")
	await until(func() -> bool: return g.act.kind == "plop")
	ok(g._next_hint == "小猫被抓到了！" and g.hint_top, "说「小猫被抓到了！」")
	finger(GRASS, true)
	await wait(0.3)
	ok(g.state == "open", "这时候按了也不遮，先停一下")
	finger(GRASS, false)
	await until(func() -> bool: return not g.busy)
	ok(g.stop == was - 1 and g._here == StatueGame.SPOT[g.way[was - 1]] and g._next_hint == "", "退一步，再继续")
	await cover(0.6)
	ok(g.state in ["open", "cover"], "可以再遮")

	print("突然停住、原地踏步")
	await open()
	var stop_ := false
	for i in 60:
		g.start()
		await wait(0.4)
		g._wait = 0.0
		g.down = true
		g.shut()
		if await until(func() -> bool: return not g._run.is_empty() and g._run.held, 2.6):
			stop_ = true
			g._release()
			await wait(0.03)
			break
		g.down = false
	ok(stop_ and g.state == "open" and not g.busy and g.caught == 0 and g.act.kind == "skid", "停着的时候打开：定在半路，不算抓到")
	var fake := false
	for i in 60:
		g.start()
		await wait(0.4)
		g._wait = 0.0
		g.down = true
		g.shut()
		if await until(func() -> bool: return not g._fake.is_empty() and g._fake.t > 0.1, 1.2):
			fake = true
			await until(func() -> bool: return g.t > 0.45)
			g._release()
			await wait(0.03)
			break
		g.down = false
	ok(fake and g.state == "open" and not g.busy and g.caught == 0 and g.stop == 0, "踏步骗你的时候打开：它没动，不算")
	g.down = false

	print("摸、放手")
	await open()
	await wait(0.6)
	finger(body(), true)
	await wait(0.05)
	finger(body(), false)
	await wait(0.2)
	ok(g.state == "open" and g.glad > 0.0 and g.act.glad > 0.3, "点一下猫 = 摸，眯眼")
	finger(body(), true)
	for i in 60:
		move(body() + Vector2(sin(i * 0.3) * 20.0, 0))
		await wait(1.0 / 60.0)
	ok(g.state == "open" and g.stop == 0, "在猫身上滑 = 摸，不会遮眼")
	finger(body(), false)
	await wait(1.2)
	ok(g.act.glad < 0.05, "手拿开就变回木头")
	finger(body(), true)
	await wait(0.5)
	ok(g.state == "cover", "按在猫身上不动 = 遮眼")
	move(GRASS, false)
	await wait(0.6)
	ok(g.state == "open", "在画面外放手：手会打开")
	await until(func() -> bool: return not g.busy)
	await wait(0.4)
	finger(GRASS, true)
	await wait(0.6)
	g.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	await wait(0.6)
	ok(g.state == "open" and not g.down, "切去别的 App：手会打开")
	finger(GRASS, false)
	for i in 40:
		finger(GRASS, i % 2 == 0)
		await wait(0.05)
	finger(GRASS, false)
	await until(func() -> bool: return not g.busy and g.state != "cover")
	ok(g.state in ["open", "end"] and not g.down, "一直乱点不会卡住")

	print("小意外")
	for n: String in StatueGame.SUR:
		g.want = {"sur": n}
		g.start()
		g.set_process(false)
		for i in 60 * 300:
			if g.state == "open" and not g.busy and g.t > 0.8:
				if g.sur_on:
					break
				g.down = true
				g.shut()
			elif g.state == "cover" and not g._run.is_empty() and g._run.k >= 1.0 or g.t > 5.5:
				g._release()
			g.step(1.0 / 60.0)
		for i in 60:
			g.step(1.0 / 60.0)
		g.set_process(true)
		await wait(0.1)
		ok(g.sur_on and g.act.kind == StatueGame.SUR[n].act and g.holder.visible != (n == "不见了") and g.on_cat(Vector2(250, g.top + 100)) == (n == "倒挂"), n)
	ok(ResourceLoader.exists(StatueGame.PIC.wing), "图都在")


func _end_() -> void:
	print("结尾：摸完才结束")
	await open()
	var got := []
	g.finished.connect(func(m: String) -> void:
		got.append(m)
		g.worth = 1)
	await play()
	await until(func() -> bool: return g.t > 8.2)
	ok(g._next_hint == "摸摸它" and g.buttons().is_empty() and got.is_empty(), "跳出「摸摸它」，还没结束")
	await wait(10.0)
	ok(got.is_empty() and not g.done, "没摸就一直等")
	most = 0
	await pet(3.0)
	ok(most in [1, 2], "一直摸，同时最多 %d 颗爱心" % most)
	ok(not g.done, "还在摸就不结束")
	await wait(1.6)
	ok(g.done and got == [g.mood_name] and g._next_hint == "玩得很开心，经验 +1", "摸完：结束，经验写外面给的数字")
	ok(g.song_at()[0] == StatueRule.SONG_AT.soft, "歌轻轻回来")
	var re: Rect2 = g.buttons().again
	finger(re.get_center(), true)
	await wait(0.1)
	finger(re.get_center(), false)
	await wait(0.1)
	ok(g.state == "open" and not g.done and g.round_ == 1 and g._next_hint == "", "再玩一次：不再教")
	await play()
	await until(func() -> bool: return g.t > 8.2)
	finger(Vector2(195, g.top + g.tall * 0.42), true)
	finger(Vector2(195, g.top + g.tall * 0.42), false)
	await wait(2.0)
	ok(not g.done, "只碰一下：等一等")
	await wait(3.0)
	ok(g.done and got.size() == 2, "停了 4 秒才结束")

	print("庭院用的 home 模式")
	demo.queue_free()
	demo = null
	await process_frame
	g = StatueGame.new()
	g.home = true
	root.add_child(g)
	var shut := [0, 0]
	g.closed.connect(func() -> void: shut[0] += 1)
	g.finished.connect(func(_m: String) -> void: shut[1] += 1)
	await wait(0.5)
	finger(g.buttons().leave.get_center(), true)
	finger(g.buttons().leave.get_center(), false)
	await wait(0.1)
	ok(shut == [1, 0] and g.state == "open", "「离开」只发出 closed，不会顺便遮眼")
	await play()
	await until(func() -> bool: return g.t > 6.0)
	ok(g.buttons().has("leave"), "没摸也走得掉")
	finger(g.buttons().leave.get_center(), true)
	finger(g.buttons().leave.get_center(), false)
	ok(shut == [2, 1], "结尾没摸就走：照样算玩完")
	await wait(0.5)
	ok(g.buttons().has("done") and g.buttons().has("again"), "结尾有「好了」和「再玩一次」")
	for q: Rect2 in g.buttons().values():
		ok(q.position.x >= 8 and q.end.x <= 382 and q.end.y <= g.top + g.tall, "按钮在画面里")
	finger(g.buttons().done.get_center(), true)
	finger(g.buttons().done.get_center(), false)
	ok(shut == [3, 1], "「好了」发出 closed，不会再给一次")
	g.queue_free()
	await process_frame


func _rest() -> void:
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
	for s: String in ["按住画面，用手遮住眼睛", "放手，看它跑到哪里了", "听到它跑，马上放手", "小心，它会原地踏步骗你", "按久一点，它才敢动", "小猫被抓到了！", "退一步，再来", "玩得很开心，经验 +3", "它在等你放手", "咦，不见了？", "摸摸它", "这一局是好奇的小猫", "这一局是爱玩的小猫", "这一局是胆小的小猫", "这一局是爱睡的小猫"]:
		var l := Subtitle.lines(s, 374.0 - Subtitle.SIZE * 3.7)
		var fine := l.size() == 1
		for c in s:
			fine = fine and (Subtitle.font().has_char(c.unicode_at(0)) or Subtitle.font().fallbacks[0].has_char(c.unicode_at(0)))
		ok(fine, "一行放得下：" + s)
