extends Node2D
## Test stage for the cut-out cat (cat2.tscn): fits the cat to the window on a floor line and
## plays CAT_ANIM (default "rest"). Used by the cat-anim-check render script (-Scene rig_view).

func _ready() -> void:
	RenderingServer.set_default_clear_color(Color(0.96, 0.93, 0.89))
	# CAT_RIG=cat3 shows the parts rig (tools/build_cat3.gd) instead of cat2
	var rig := OS.get_environment("CAT_RIG")
	var cat: Node2D = load("res://%s.tscn" % (rig if rig != "" else "cat2")).instantiate()
	add_child(cat)
	var vs := get_viewport_rect().size
	var cw: float = cat.get_meta("width", 1390.0)
	var k: float = min(vs.x / (cw * 1.4), vs.y * 0.6 / 950.0)   # room for the cat to reach forward / back
	cat.scale = Vector2(k, k)
	var ground: float = cat.get_meta("ground", 945.0)
	cat.position = Vector2(vs.x * 0.5 - cw * 0.5 * k, vs.y * 0.62 - ground * k)
	print("rig_view size=%s k=%.3f" % [vs, k])
	var floor_line := Line2D.new()
	floor_line.points = PackedVector2Array([Vector2(0, vs.y * 0.62), Vector2(vs.x, vs.y * 0.62)])
	floor_line.width = 2
	floor_line.default_color = Color(0.75, 0.68, 0.6)
	add_child(floor_line)
	move_child(floor_line, 0)
	var a := OS.get_environment("CAT_ANIM")
	var ap: AnimationPlayer = cat.get_node("Anim")
	ap.play(a if a != "" and ap.has_animation(a) else "rest")
