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
	return yard.screen(p) + Vector2(0, YardChores.UP * yard.talk.unit)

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
	if c.job != id or not Rect2(eye * 0.2, eye * 0.6).has_point(yard.screen(c._to_[0])):
		ok(false, "%s：镜头要在做事的地方" % id)

func want(id: String) -> bool:
	return only == "" or id in only.split(",")

func done(id: String, had: int) -> void:
	ok(c.ending >= 0.0 and coins() == had + 3 and not YardGrow.jobs().any(func(j: Dictionary) -> bool: return j.id == id), id + "：做好了，3 金币，换一张新的")
	await wait(0.35)
	await shot(id + "_3")
	await wait(3.4)
	ok(c.job == "" and yard.near == 0.0 and c._extra.is_empty() and coins() == had + 3, "  镜头回来，摆出来的东西收走")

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
	ok(c.open_ and c.job == "", "连点：没有跳进别的地方")
	await shot("1_open")
	await tap(c.notes.buttons().x.get_center() * yard.talk.unit)
	await wait(1.0)
	ok(not c.open_ and yard.near == 0.0 and not c.notes.visible, "叉叉：关上")
	var had := coins()
	if want("leaves"):
		await note("leaves")
		await shot("leaves_1")
		ok(c.job == "leaves" and c.things.size() == 15, "扫落叶")
		await press(true, under(c.lawn))
		for k in 3:
			for i in 14:
				var a := TAU * i / 14.0
				await move(under(c.lawn + Vector2(cos(a) * 112.0, sin(a) * 76.0)), 5)
				await move(under(c._pile()), 7)
				if k == 0 and i == 8:
					await shot("leaves_2")
				if c.ending >= 0.0:
					break
			if c.ending >= 0.0:
				break
		await press(false, at)
		await done("leaves", had)
		had = coins()
	if want("twigs"):
		await note("twigs")
		await shot("twigs_1")
		var q0: Dictionary = c.things[0]
		await press(true, yard.screen(q0.at))
		await move(under(c.lawn + Vector2(60, -40)), 14)
		await press(false, at)
		ok(not q0.in and c.ending < 0.0, "树枝放在篮子外面：留在那里")
		for i in c.things.size():
			await press(true, yard.screen(c.things[i].at))
			await move(under(c.lawn + Vector2(4, 40)), 14)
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
		var wrong := (c._where + 1) % 3
		await tap(yard.screen(c.things[wrong].at + Vector2(0, -20)))
		ok(c._step == 0 and "不在这里" in c._words.words, "找错一丛：再找找看")
		await wait(0.5)
		await tap(yard.screen(c.things[c._where].at + Vector2(0, -20)))
		await wait(1.6)
		ok(c._step == 2 and c._s == 1.0, "找到，毛线球滚出来")
		await press(true, yard.screen(c._ball()))
		for i in 30:
			var s := 1.0 - (i + 1) / 30.0
			var was := c._s
			c._s = s
			var p := c._ball()
			c._s = was
			await move(under(p), 4)
			if i == 14:
				await shot("lost_yarn_2")
		await press(false, at)
		await done("lost_yarn", had)
		had = coins()
	if want("pond"):
		await note("pond")
		await shot("pond_1")
		await press(true, under(c.things[0].at))
		for i in c.things.size():
			var p: Vector2 = c.things[i].at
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
		var foot := c._foot()
		await press(true, yard.screen(foot + Vector2(0, -70).rotated(c._angle)))
		await move(yard.screen(foot + Vector2(-8, -70)), 8)
		await press(false, at)
		await wait(0.5)
		ok(c._step == 0, "扶一半放手：慢慢歪回去 %.2f" % c._angle)
		await press(true, yard.screen(foot + Vector2(0, -70).rotated(c._angle)))
		await move(yard.screen(foot + Vector2(4, -70)), 24)
		await wait(0.4)
		await press(false, at)
		ok(c._step == 1 and c._angle == 0.0, "扶正了")
		await wait(0.4)
		await shot("fence_2")
		await tap(yard.screen(c._nail(0)))
		await wait(0.1)
		await shot("fence_25")
		await wait(0.3)
		await tap(yard.screen(c._nail(1)))
		await done("fence", had)
		had = coins()
	ok(yard.items.filter(func(it: Dictionary) -> bool: return it.kind == "fence").all(func(it: Dictionary) -> bool: return it.nodes[-1].get_child(0).region_rect.size.x > 1000.0), "栅栏恢复原样")

	print("离开、点旁边")
	await note("leaves")
	await tap(yard.talk._buttons().back.get_center() * yard.talk.unit)
	await wait(1.2)
	ok(c.job == "" and coins() == had and yard.near == 0.0 and YardGrow.jobs().any(func(j: Dictionary) -> bool: return j.id == "leaves"), "按「返回」：回庭院，纸条还在")
	await note("twigs")
	await tap(yard.screen(c.lawn + Vector2(0, -210)))
	await wait(1.2)
	ok(c.job == "" and c._extra.is_empty(), "轻点很旁边：也回庭院")
	await note("twigs")
	await press(true, yard.screen(c.lawn + Vector2(0, -210)))
	await move(yard.screen(c.lawn + Vector2(80, -210)), 20)
	await press(false, at)
	await wait(1.0)
	ok(c.job == "twigs", "拖着不会退出")
	await tap(yard.talk._buttons().back.get_center() * yard.talk.unit)
	await wait(1.2)
	var look: float = yard.look_x
	await press(true, Vector2(300, 600))
	await move(Vector2(160, 600), 8)
	await press(false, at)
	ok(absf(yard.look_x - look) > 40.0, "回来以后庭院可以滑")

	print("做满 6 件")
	YardGrow._open().day.merge({"done": 6, "jobs": []}, true)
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

	var all := "".join(YardChores.HELP.values()) + "做好了，送你 0123456789 金币不在这里，再找找看找到了！拖着毛线球，把线卷回来点一点钉子，敲紧它"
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
				for q in c.things:
					var p: Vector2 = yard.screen(q.at)
					fine = fine and Rect2(Vector2.ZERO, v).has_point(p)
				fine = fine and c.job == id
				yard.go_close("")
				await wait(1.0)
			ok(fine, "%dx%d：按钮、要做的东西都在画面里" % [v.x, v.y])
	wipe()
	print("全部合格" if bad == 0 else "%d 项不合格" % bad)
	quit(int(bad > 0))
