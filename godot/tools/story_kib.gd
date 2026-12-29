extends SceneTree
## 开头故事用的「小猫吃猫粮」：把游戏里的吃饭动作（EatHungryAction）一格一格拍成图，MUD=1 就是洗澡以前脏脏的样子。
##   MUD=1 OUT=/某个空资料夹 xvfb-run -a godot4 --path godot --rendering-driver opengl3 --script res://tools/story_kib.gd
##   → 172 张 png，再用 tools/yard/story_sheet.py <OUT> 拼成 play/yard-test/story/cat/dkib*.webp
## 吃饭时头是 cat_eat.gd 另外画的，那里没有泥巴和叶子，所以这里补一层，画法跟 curve_cat.gd 的 _wear、_leaf 一样。
const N := 172
const STEP := 1.433 / 1.2 / 1.2 / 16.667          # 故事里一秒 16.667 格；这样一格一格都跟洗干净的 kib 对得上
const SIZE := Vector2i(444, 336)          # 跟 kib 那几张一样的格子
var cat: CurveCat
var eat: CatEat
var over: Node2D

func _initialize() -> void:
	_go.call_deferred()

func _go() -> void:
	var v := SubViewport.new()
	v.size = SIZE
	v.transparent_bg = true
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(v)
	var stage := Node2D.new()

	stage.scale = Vector2.ONE * 0.4
	stage.position = Vector2(-4.0, 16.0)
	v.add_child(stage)
	cat = CurveCat.new()
	cat.art = preload("res://curve_art_kitten.gd")
	stage.add_child(cat)
	var player := CatPlayer.new(cat)
	eat = CatEat.beside(cat)
	eat.stays = true
	player.eat = eat
	await process_frame
	if OS.get_environment("MUD") == "1":
		player.dirty(true)
		eat._head.self_modulate = CurveCat.DULL
		over = Node2D.new()
		eat.add_child(over)
		eat.move_child(over, eat._head.get_index() + 1)
		over.draw.connect(_mud)
	player.play("eat_hungry", true)
	for i in N:
		player.step(0.0 if i == 0 else STEP)
		if over:
			over.visible = eat._s.body > 0.01
			over.queue_redraw()
		await process_frame
		await process_frame
		v.get_texture().get_image().save_png("%s/%03d.png" % [OS.get_environment("OUT"), i])
	quit()

func _mud() -> void:
	var h := eat._head_xf()
	var shape := PackedVector2Array(cat.art.HEAD_POLY_SIT)
	over.draw_set_transform_matrix(h)
	for i in CurveCat.MUD.size():
		var m: Dictionary = CurveCat.MUD[i]
		if m.on != "head":
			continue
		var x := Transform2D(m.turn, m.at)
		var s: Vector2 = m.size * 1.5
		var back := x.affine_inverse()
		for q in Geometry2D.intersect_polygons(shape, x * PackedVector2Array([-s, Vector2(s.x, -s.y), s, Vector2(-s.x, s.y)])):
			var uv := PackedVector2Array()
			for p in q:
				uv.append((back * p / s + Vector2.ONE) / 2.0)
			over.draw_colored_polygon(q, Color(CurveCat.MUD_COLOR, 0.86), uv, load("res://art/mud/mud%d.png" % (i % 3)))
	over.draw_set_transform_matrix(h * Transform2D(-0.50, cat.leaf_at))
	var p := PackedVector2Array()
	for i in 24:
		var g := PI * i / 23.0
		p.append(Vector2(-52.0 * cos(g), -27.0 * pow(sin(g), 1.3)))
	for i in range(1, 23):
		var g := PI * i / 23.0
		p.append(Vector2(52.0 * cos(g), 22.0 * pow(sin(g), 1.3)))
	over.draw_colored_polygon(p, CurveCat.LEAF)
	p.append(p[0])
	over.draw_polyline(p, CurveCat.LEAF_INK, 5.0, true)
	for q in [[Vector2(-50, 0), Vector2(-76, 8), 6.0], [Vector2(-50, 0), Vector2(34, 0), 3.5], [Vector2(-18, 0), Vector2(-6, -13), 3.0], [Vector2(-4, 0), Vector2(8, 11), 3.0], [Vector2(12, 0), Vector2(22, -11), 3.0]]:
		over.draw_line(q[0], q[1], CurveCat.LEAF_INK, q[2], true)
	over.draw_set_transform_matrix(Transform2D.IDENTITY)
