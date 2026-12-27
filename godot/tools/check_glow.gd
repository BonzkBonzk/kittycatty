extends SceneTree
## 夜里边缘漏光：傍晚、晚上、半夜，猫、饭盆、猫砂盆、小灯的边外面不能比没有它的时候亮。要真的画出来才看得到，所以不能用 --headless。
## xvfb-run godot4 --path godot --rendering-driver opengl3 --resolution 860x1864 --fixed-fps 30 --script res://tools/check_glow.gd
const MOST := 0.012              # 比草地亮超过这么多就看得到
var yard: Node2D
var bad := 0

func _initialize() -> void:
	OS.set_environment("YARD_SAVE", "kittycatty_test_glow")
	for k in ["", "_bak", "_bad"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://kittycatty_test_glow%s.json" % k))
	yard = load("res://yard.tscn").instantiate()
	root.add_child(yard)
	_go.call_deferred()

func _shot() -> Image:
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	var im := root.get_texture().get_image()
	im.convert(Image.FORMAT_RGB8)
	return im

## n 藏起来、只剩影子、整个，三张比：影子那圈不可以比没有的时候亮
func _look(what: String, n: CanvasItem, at: Vector2, h: float) -> void:
	yard._look(at.x)
	await process_frame
	yard.set_process(false)          # 萤火虫、灯都停住，两张才能比
	yard.talk.visible = false
	var a := n.modulate
	n.modulate.a = 0.0
	var without: Image = await _shot()
	n.modulate = a
	var with: Image = await _shot()
	var c: Vector2 = yard.screen(at) * (Vector2(without.get_size()) / root.get_visible_rect().size)
	var k: float = yard.screen(at + Vector2(1, 0)).distance_to(yard.screen(at)) * without.get_width() / root.get_visible_rect().size.x
	var r := Rect2i(Vector2i(c - Vector2(130, 150) * k), Vector2i(Vector2(260, 200) * k)).intersection(Rect2i(Vector2i.ZERO, without.get_size()))
	# 变很多 = 东西本身；东西 3 点以外还变亮 = 漏光
	var body := {}
	var lit: Array[Vector2i] = []
	var most := 0.0
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			var p := without.get_pixel(x, y)
			var q := with.get_pixel(x, y)
			if maxf(absf(p.r - q.r), maxf(absf(p.g - q.g), absf(p.b - q.b))) > 0.07:
				body[Vector2i(x, y)] = true
			elif q.get_luminance() - p.get_luminance() > MOST:
				lit.append(Vector2i(x, y))
	var glow := 0
	for v in lit:
		var near := false
		for dy in range(-3, 4):
			for dx in range(-3, 4):
				near = near or body.has(v + Vector2i(dx, dy))
		if not near:
			glow += 1
			most = maxf(most, with.get_pixelv(v).get_luminance() - without.get_pixelv(v).get_luminance())
			with.set_pixelv(v, Color.RED)
	if OS.get_environment("GLOW_PIC") != "":          # 想看哪里漏：红点
		with.get_region(r).save_png("%s/%d_%s.png" % [OS.get_environment("GLOW_PIC"), int(h), what])
	yard.set_process(true)
	yard.talk.visible = true
	# 盆角颜色跟草地太像的几十点不算；原本漏光那次是 2700 点
	var fine := glow < 300 and body.size() > 500
	bad += int(not fine)
	print("%s %2d 点 %s：边外变亮 %d 点，最多亮 %.3f" % ["合格  " if fine else "不合格  ", int(h), what, glow, most])

func _go() -> void:
	await process_frame
	var cat: YardCat = yard.cat
	cat.by_clock = false
	for id: String in YardGoods.LIT:
		YardGrow._open().own.append(id)
		yard.goods.put(id)
	for h: float in [18.0, 21.0, 2.5]:
		GameSave.fake_now = 1798300800 + int(h * 3600)
		yard.sky.now = YardSky.at(h)
		cat.position = Vector2(700, 860)
		cat.way.clear()
		cat.plan.assign(["wait 999"])
		cat.player.play("sit", true)
		for i in 90:                 # 等灯慢慢亮完
			yard.goods.live(0.05)
		for i in 4:
			await process_frame
		await _look("坐着的猫", cat, cat.position, h)
		cat.position.x = 300
		await process_frame
		for b in [1, 2, 3, 4]:
			GameSave.d.own.box = b
			await process_frame
			await _look("猫砂盆 %d" % b, yard.litter, yard.litter.position, h)
		var it: Dictionary = yard.items.filter(func(q: Dictionary) -> bool: return q.kind == "litter")[0]
		var by := Vector2(120, 260)
		yard.mover.shift(it, by)
		await process_frame
		await _look("搬过的猫砂盆", yard.litter, yard.litter.position, h)
		yard.mover.shift(it, -by)
		await _look("饭盆", yard.food, yard.food.position, h)
		for id: String in YardGoods.LIT:
			yard.goods._glow[id].visible = false          # 灯自己的光是故意的，只看灯身
			await _look(id, yard.goods.placed[id].nodes[-1], yard.goods.placed[id].foot, h)
			yard.goods._glow[id].visible = true
	print("全部合格" if bad == 0 else "%d 项不合格" % bad)
	quit(int(bad > 0))
