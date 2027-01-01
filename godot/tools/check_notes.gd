extends SceneTree
## 小纸条的检查：真的送手指事件，把打开纸条、五件小事、中途离开、连点、坏存档、每种屏幕都走一遍。
##   godot4 --headless --path godot --fixed-fps 60 --script res://tools/check_notes.gd
## NOTE_SHOTS=资料夹（要 xvfb-run、opengl3，不能加 --headless）就顺便截图；NOTE_ONLY=leaves 只看一件
var KEY := "kittycatty_test_notes%d" % OS.get_process_id()
var yard: Node2D
var c: YardChores
var bad := 0
var dir := OS.get_environment("NOTE_SHOTS")
var only := OS.get_environment("NOTE_ONLY")
var at := Vector2.ZERO

func _initialize() -> void:
	OS.set_environment("YARD_SAVE", KEY)
	OS.set_environment("YARD_SEED", "3")
	RenderingServer.render_loop_enabled = false
	_go.call_deferred()

func ok(yes: bool, what: String) -> void:
	print("  ", "好 " if yes else "不合格 ", what)
	bad += int(not yes)

func path(x := "") -> String:
	return ProjectSettings.globalize_path("user://%s%s.json" % [KEY, x])

func wipe() -> void:
	for x in ["", "_bak", "_bad"]:
		DirAccess.remove_absolute(path(x))

func open(raw := "") -> void:
	if yard:
		yard.queue_free()
		await process_frame
	if raw != "":
		wipe()
		var f := FileAccess.open(path(), FileAccess.WRITE)
		f.store_string(raw)
		f.close()
	yard = load("res://post/note_demo.tscn").instantiate()
	root.add_child(yard)
	await process_frame
	c = yard.chores

func wait(s: float) -> void:
	for i in int(s * 60.0):
		await process_frame

func shot(n: String) -> void:
	if dir == "":
		return
	RenderingServer.render_loop_enabled = true
	for i in 3:
		await process_frame
	root.get_texture().get_image().save_png("%s/%s.png" % [dir, n])
	RenderingServer.render_loop_enabled = false

func press(down: bool, p: Vector2) -> void:
	at = p
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = down
	e.position = p
	e.global_position = p
	root.push_input(e, true)
	await process_frame

func tap(p: Vector2) -> void:
	await press(true, p)
	await press(false, p)

func move(p: Vector2, n := 10) -> void:
	var from := at
	for i in n:
		var e := InputEventMouseMotion.new()
		e.position = from.lerp(p, (i + 1.0) / n)
		e.relative = (p - from) / n
		e.button_mask = MOUSE_BUTTON_MASK_LEFT
		at = e.position
		root.push_input(e, true)
		await process_frame

## 要让拿着的东西到庭院的 p，手指该在哪里
func under(p: Vector2) -> Vector2:
	return yard.screen(p) + Vector2(0, ChoreSpot.UP * yard.talk.unit)

func coins() -> int:
	return int(GameSave.d.coins)

func tree() -> void:
	var l := PostArt.bits(yard.tree, 3)
	await tap(yard.screen(yard.tree.position + l[1].at + Vector2(0, 10)))

func note(id: String) -> void:                     # 指定今天有这件事，再从纸条点进去
	YardGrow._open().day.merge({"done": 0, "last": "", "jobs": [id] + ["leaves", "twigs", "fence"].filter(func(x: String) -> bool: return x != id).slice(0, 2)}, true)
	yard._look(1470.0)
	await tree()
	await wait(0.8)
	await tap(c.notes.buttons().go0.get_center() * yard.talk.unit)
	await wait(1.2)
	var eye: Vector2 = yard.get_viewport_rect().size
	if c.cur == null or c.cur.job != id or not Rect2(eye * 0.2, eye * 0.6).has_point(yard.screen(c._to_[0])):
		ok(false, "%s：镜头要在做事的地方" % id)

func want(id: String) -> bool:
	return only == "" or id in only.split(",")

func done(id: String, had: int) -> void:
	ok(c.cur.ending >= 0.0 and coins() == had + GrowTable.JOB_COINS and not YardGrow.jobs().any(func(j: Dictionary) -> bool: return j.id == id), id + "：做好了，%d 金币，换一张新的" % GrowTable.JOB_COINS)
	await wait(0.35)
	await shot(id + "_3")
	await wait(3.4)
	ok(c.cur == null and yard.near == 0.0 and c.shown().is_empty() and coins() == had + GrowTable.JOB_COINS, "  镜头回来，摆出来的东西收走")

## 直接摆在庭院里：两件同时摆、点了就做、做一半离开、猫来捣乱、按着摸猫
func _yard() -> void:
	print("摆在庭院里")
	var log_ := []
	c.started.connect(func(id: String) -> void: log_.append(id))
	c.ended.connect(func(id: String, done_: bool) -> void: log_.append([id, done_]))
	YardGrow._open().day.merge({"done": 0, "last": "", "jobs": ["leaves", "fence", "pond"]}, true)
	yard._look(1240.0)
	ok(c.show("leaves", YardChores.LAWNS[0]) and c.show("fence") and not c.show("fence"), "摆两件，同一件不会摆两次")
	await wait(0.5)
	await shot("yard_0")
	await wait(1.4)
	await shot("yard_1")
	ok(c.shown() == ["leaves", "fence"] and c.mark("fence").distance_to(YardChores.FENCE) < 125.0 and c.area("leaves").has_point(c.mark("leaves")) and c.mark("pond") == Vector2.INF, "叹号、范围")
	ok(c.tool_spot() == Vector2.INF, "没在做：没有拿着的东西")
	ok(c.start("leaves") and not c.start("fence") and log_ == ["leaves"], "不经过纸条直接开始，一次一件")
	await wait(1.2)
	ok(c.cur.on and yard.near == 1.0 and c.tool_spot() != Vector2.INF, "镜头直接推近")
	await press(true, under(c.cur.lawn + Vector2(100, 0)))
	await move(under(c.cur.lawn + Vector2(100, -10)), 10)
	await move(under(c.cur._pile()), 20)
	await press(false, at)
	await wait(0.5)
	var in_ := c.cur.things.filter(func(q: Dictionary) -> bool: return q.in).size()
	ok(in_ > 0, "扫进 %d 片" % in_)
	var hit_ := c.bother(c.cur._pile(), 1.0)
	await wait(1.0)
	var now_ := c.cur.things.filter(func(q: Dictionary) -> bool: return q.in).size()
	ok(hit_ and now_ < in_ and now_ >= in_ - 3, "猫踩过那一堆：踢散 %d 片" % (in_ - now_))
	await shot("yard_2")
	var spot := c.cur
	await tap(yard.talk._buttons().back.get_center() * yard.talk.unit)
	await wait(1.2)
	ok(c.cur == null and c.shown().size() == 2 and log_[-1] == ["leaves", false] and spot.things.filter(func(q: Dictionary) -> bool: return q.in).size() == now_, "做一半离开：样子留着")
	await shot("yard_3")
	yard._look(1470.0)
	await tree()
	await wait(0.8)
	var i := 0
	while c.notes.jobs[i].id != "leaves":
		i += 1
	await tap(c.notes.buttons()["go%d" % i].get_center() * yard.talk.unit)
	await wait(1.4)
	ok(c.cur == spot, "从纸条去做：用摆着的那一份")
	for k in 60:                                     # 猫一直捣乱也做得完
		if c.cur.ending >= 0.0:
			break
		var out := c.cur.things.filter(func(q: Dictionary) -> bool: return not q.in)
		if at != Vector2.ZERO:
			await press(false, at)
		var from: Vector2 = c.cur._pile() + (out[0].at - c.cur._pile()) * 1.35
		c.cur.tool = from
		await press(true, under(from))
		await move(under(c.cur._pile()), 14)
		if k in [3, 6]:
			c.bother(c.cur._pile(), -1.0)
	await press(false, at)
	ok(c.cur.ending >= 0.0, "捣乱以后还是扫得完")
	await wait(3.6)
	ok(c.shown() == ["fence"] and log_[-1] == ["leaves", true], "做完收走，另一件还在")
	ok(c.bother(YardChores.FENCE, 1.0) and c.hide("fence") and c.shown().is_empty(), "收走栅栏")
	await wait(0.8)
	# 其余三件：捣乱以后数目只多一点点
	c.show("pond")
	c.show("twigs", YardChores.LAWNS[1])
	await wait(1.6)
	var p: ChoreSpot = c.spots.pond
	var many := 0
	for k in 20:
		many += int(c.bother(YardChores.POND + Vector2.from_angle(k) * Vector2(190, 110), 1.0))
	ok(many == 2 and p.things.size() == 9, "池塘最多 9 个脚印")
	var w: ChoreSpot = c.spots.twigs
	var was: Vector2 = w.things[0].at
	ok(c.bother(was, 1.0), "树枝被碰开")
	await wait(1.0)
	ok(w.things[0].at.distance_to(was) > 15.0 and w.area().has_point(w.things[0].at), "  还在那块草地里")
	c.hide("pond")
	c.show("lost_yarn", YardChores.LAWNS[0])
	yard.cat.position = YardChores.LAWNS[0] + Vector2(-20, 52)
	yard.cat.plan.assign(["seat"])
	await wait(1.6)
	c.start("lost_yarn")
	yard.cat.stay()
	await wait(1.6)
	var y := c.cur
	await tap(yard.screen(y.things[y._where].at + Vector2(0, -24)))
	await wait(1.6)
	y._held = -1
	y._s = 0.5
	ok(c.bother(y._ball(), 1.0), "毛线球被拍一下")
	await wait(0.8)
	ok(y._step == 2 and y._s > 0.65 and y._s < 0.8, "  滚出去一点")
	await shot("yard_4")
	var on_cat: Vector2 = yard.screen(yard.cat.middle())
	await press(true, on_cat)
	await move(on_cat + Vector2(26, 0), 12)
	ok(yard.stroke.on and not y.down, "做事时从猫身上滑：摸猫")
	await press(false, at)
	await tap(yard.screen(yard.cat.middle()))
	await wait(0.3)
	ok(c.cur == y and yard.goal == 1.0, "点一下猫：不会退出")
	yard.go_close("")
	await wait(1.4)
	for id: String in c.shown():
		c.hide(id)
	await wait(0.8)
	ok(c.get_children().filter(func(x: Node) -> bool: return x is ChoreSpot).is_empty(), "全部收走")
	yard.cat.hold = false

func _go() -> void:
	if dir == "":
		root.size = Vector2i(390, 844)
	wipe()
	await open()
	await wait(0.5)
	ok(YardGrow.jobs().size() == 3, "树上夹着 3 张：%s" % [YardGrow.jobs().map(func(j: Dictionary) -> String: return j.name)])
	await shot("0_tree")
	await tree()
	ok(c.open_, "点树上的纸条：马上打开")
	await tap(at)
	await tap(at)
	await wait(0.8)
	ok(c.open_ and c.cur == null, "连点：没有跳进别的地方")
	await shot("1_open")
	await tap(c.notes.buttons().x.get_center() * yard.talk.unit)
	await wait(1.0)
	ok(not c.open_ and yard.near == 0.0 and not c.notes.visible, "叉叉：关上")
	var had := coins()
	if want("leaves"):
		await note("leaves")
		await shot("leaves_1")
		ok(c.cur.job == "leaves" and c.cur.things.size() == 15, "扫落叶")
		await press(true, under(c.cur.lawn))
		for k in 3:
			for i in 14:
				var a := TAU * i / 14.0
				await move(under(c.cur.lawn + Vector2(cos(a) * 112.0, sin(a) * 76.0)), 5)
				await move(under(c.cur._pile()), 7)
				if k == 0 and i == 8:
					await shot("leaves_2")
				if c.cur.ending >= 0.0:
					break
			if c.cur.ending >= 0.0:
				break
		await press(false, at)
		await done("leaves", had)
		had = coins()
	if want("twigs"):
		await note("twigs")
		await shot("twigs_1")
		var q0: Dictionary = c.cur.things[0]
		await press(true, yard.screen(q0.at))
		await move(under(c.cur.lawn + Vector2(60, -40)), 14)
		await press(false, at)
		ok(not q0.in and c.cur.ending < 0.0, "树枝放在篮子外面：留在那里")
		for i in c.cur.things.size():
			await press(true, yard.screen(c.cur.things[i].at))
			await move(under(c.cur.lawn + Vector2(4, 40)), 14)
			await wait(0.2)
			if i == 3:
				await shot("twigs_2")
			await press(false, at)
			await wait(0.3)
		await done("twigs", had)
		had = coins()
	if want("lost_yarn"):
		await note("lost_yarn")
		await shot("lost_yarn_1")
		var wrong := (c.cur._where + 1) % 3
		await tap(yard.screen(c.cur.things[wrong].at + Vector2(0, -20)))
		ok(c.cur._step == 0 and "不在这里" in c._words.words, "找错一丛：再找找看")
		await wait(0.5)
		await tap(yard.screen(c.cur.things[c.cur._where].at + Vector2(0, -20)))
		await wait(1.6)
		ok(c.cur._step == 2 and c.cur._s == 1.0, "找到，毛线球滚出来")
		await press(true, yard.screen(c.cur._ball()))
		for i in 30:
			var s := 1.0 - (i + 1) / 30.0
			var was := c.cur._s
			c.cur._s = s
			var p := c.cur._ball()
			c.cur._s = was
			await move(under(p), 4)
			if i == 14:
				await shot("lost_yarn_2")
		await press(false, at)
		await done("lost_yarn", had)
		had = coins()
	if want("pond"):
		await note("pond")
		await shot("pond_1")
		await press(true, under(c.cur.things[0].at))
		for i in c.cur.things.size():
			var p: Vector2 = c.cur.things[i].at
			await move(under(p), 8)
			for k in 5:
				await move(under(p + Vector2(-20, 0)), 4)
				await move(under(p + Vector2(20, 0)), 4)
			if i == 3:
				await shot("pond_2")
		await press(false, at)
		await done("pond", had)
		had = coins()
	if want("fence"):
		await note("fence")
		await shot("fence_1")
		var foot := c.cur._foot()
		await press(true, yard.screen(foot + Vector2(0, -70).rotated(c.cur._angle)))
		await move(yard.screen(foot + Vector2(-8, -70)), 8)
		await press(false, at)
		await wait(0.5)
		ok(c.cur._step == 0, "扶一半放手：慢慢歪回去 %.2f" % c.cur._angle)
		await press(true, yard.screen(foot + Vector2(0, -70).rotated(c.cur._angle)))
		await move(yard.screen(foot + Vector2(4, -70)), 24)
		await wait(0.4)
		await press(false, at)
		ok(c.cur._step == 1 and c.cur._angle == 0.0, "扶正了")
		await wait(0.4)
		await shot("fence_2")
		await tap(yard.screen(c.cur._nail(0)))
		await wait(0.1)
		await shot("fence_25")
		await wait(0.3)
		await tap(yard.screen(c.cur._nail(1)))
		await done("fence", had)
		had = coins()
	ok(yard.items.filter(func(it: Dictionary) -> bool: return it.kind == "fence").all(func(it: Dictionary) -> bool: return it.nodes[-1].get_child(0).region_rect.size.x > 1000.0), "栅栏恢复原样")

	print("离开、点旁边")
	await note("leaves")
	await tap(yard.talk._buttons().back.get_center() * yard.talk.unit)
	await wait(1.2)
	ok(c.cur == null and coins() == had and yard.near == 0.0 and YardGrow.jobs().any(func(j: Dictionary) -> bool: return j.id == "leaves"), "按「返回」：回庭院，纸条还在")
	await note("twigs")
	await tap(yard.screen(c.cur.lawn + Vector2(0, -210)))
	await wait(1.2)
	ok(c.cur == null and c.shown().is_empty(), "轻点很旁边：也回庭院")
	await note("twigs")
	await press(true, yard.screen(c.cur.lawn + Vector2(0, -210)))
	await move(yard.screen(c.cur.lawn + Vector2(80, -210)), 20)
	await press(false, at)
	await wait(1.0)
	ok(c.cur and c.cur.job == "twigs", "拖着不会退出")
	await tap(yard.talk._buttons().back.get_center() * yard.talk.unit)
	await wait(1.2)
	var look: float = yard.look_x
	await press(true, Vector2(300, 600))
	await move(Vector2(160, 600), 8)
	await press(false, at)
	ok(absf(yard.look_x - look) > 40.0, "回来以后庭院可以滑")

	if want("yard"):
		await _yard()

	print("做满 %d 件" % GrowTable.JOB_MAX)
	YardGrow._open().day.merge({"done": GrowTable.JOB_MAX, "jobs": []}, true)
	yard._look(1470.0)
	await wait(1.0)
	await tree()
	await wait(0.8)
	ok(c.open_ and c.notes.jobs.is_empty(), "全部做完：打开看到「去陪陪猫吧」")
	await shot("2_empty")
	await tap(c.notes.buttons().x.get_center() * yard.talk.unit)
	await wait(1.0)
	GameSave.d.yard.land = []
	var pond := false
	for i in 40:
		YardGrow._open().day.merge({"done": 0, "jobs": [], "last": ""}, true)
		pond = pond or YardGrow.jobs().any(func(j: Dictionary) -> bool: return j.id == "pond")
	ok(not pond, "池塘那块没铲开：不会叫人去擦")

	var all := "".join(ChoreSpot.HELP.values()) + "做好了，送你 0123456789 金币不在这里，再找找看找到了！拖着毛线球，把线卷回来点一点钉子，敲紧它"
	for x in all:
		if not Subtitle.font().has_char(x.unicode_at(0)) and not Subtitle.font().fallbacks[0].has_char(x.unicode_at(0)):
			ok(false, "字体没有这个字：" + x)
	print("坏存档、屏幕")
	for raw: String in ['{"v":1,"note_test":0,"coins":80}', '{"v":1,"note_test":0,"coins":50,"grow":{"day":{"jobs":["zzz",3],"done":-4}}}', '{"v":1,"coins":7']:
		await open(raw)
		await wait(0.3)
		await tree()
		await wait(0.7)
		ok(c.open_ and c.notes.jobs.size() == 3, "打得开：" + raw.left(40))
	if dir == "":
		for v: Vector2i in [Vector2i(320, 568), Vector2i(375, 667), Vector2i(390, 664), Vector2i(430, 932), Vector2i(820, 1180), Vector2i(1280, 720)]:
			root.size = v
			wipe()
			await open()
			await wait(0.4)
			await tree()
			await wait(0.7)
			var fine := c.open_
			for r: Rect2 in c.notes.buttons().values():
				fine = fine and Rect2(0, 0, yard.talk.wide, yard.talk.tall).encloses(r) and r.size.y * yard.talk.unit >= 28.0
			await tap(c.notes.buttons().x.get_center() * yard.talk.unit)
			await wait(1.0)
			for id: String in ["leaves", "twigs", "lost_yarn", "pond", "fence"]:
				await note(id)
				for q in c.cur.things:
					var p: Vector2 = yard.screen(q.at)
					fine = fine and Rect2(Vector2.ZERO, v).has_point(p)
				fine = fine and c.cur and c.cur.job == id
				yard.go_close("")
				await wait(1.0)
			ok(fine, "%dx%d：按钮、要做的东西都在画面里" % [v.x, v.y])
	wipe()
	print("全部合格" if bad == 0 else "%d 项不合格" % bad)
	quit(int(bad > 0))
