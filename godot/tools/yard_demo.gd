extends SceneTree
## 录影用：打开庭院，照剧本用手指滑。YARD_DEMO="秒:从x>到x:花几秒,..."（x = 画面宽的几分之几）
## godot --path godot --script res://tools/yard_demo.gd --write-movie /tmp/x.avi --fixed-fps 30
var t := 0.0
var moves: Array = []
var yard: Node
var last := ""
var log_ := OS.get_environment("YARD_LOG") == "1"

func _initialize() -> void:
	for m in OS.get_environment("YARD_DEMO").split(",", false):
		var a := m.split(":")
		var x := a[1].split(">")
		moves.append({"t": a[0].to_float(), "a": x[0].to_float(), "b": x[1].to_float(), "s": a[2].to_float(), "on": false, "x": 0.0})
	yard = load("res://yard.tscn").instantiate()
	root.add_child(yard)
	if OS.get_environment("YARD_PLAN") != "":          # what the cat does, e.g. "stand,hide bush2,sit,wait 5"
		yard.ready.connect(func() -> void: yard.cat.plan.assign(OS.get_environment("YARD_PLAN").split(",")))
	if OS.get_environment("YARD_X") != "":
		yard.set_deferred("look_x", OS.get_environment("YARD_X").to_float())
		yard._fit.call_deferred()

func _process(d: float) -> bool:
	t += d
	var vs := root.get_visible_rect().size
	for m in moves:
		if t < m.t or m.get("done", false):
			continue
		var k: float = clampf((t - m.t) / m.s, 0.0, 1.0)
		var p := Vector2(lerpf(m.a, m.b, k) * vs.x, vs.y * 0.6)
		if not m.on:
			m.on = true
			m.x = p.x
			_click(p, true)
		var e := InputEventMouseMotion.new()
		e.position = p
		e.global_position = p
		e.relative = Vector2(p.x - m.x, 0)
		m.x = p.x
		Input.parse_input_event(e)
		if k >= 1.0:
			m.done = true
			_click(p, false)
	if OS.get_environment("YARD_FOLLOW") == "1":      # the picture stays with the cat
		yard._look(yard.cat.position.x)
	if log_ and yard.cat.player.now + str(yard.cat.turning > 0.0) != last:
		last = yard.cat.player.now + str(yard.cat.turning > 0.0)
		print("%.2f 猫 %s %s 面向%d 往 %s 藏%s | 看 %.0f 速 %.0f" % [t, yard.cat.position.round(), yard.cat.player.now, yard.cat.face, yard.cat.way, yard.cat.hide_in.get("kind", "-"), yard.look_x, yard.speed])
	return false

func _click(p: Vector2, down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = down
	e.position = p
	e.global_position = p
	Input.parse_input_event(e)
