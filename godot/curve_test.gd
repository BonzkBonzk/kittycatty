extends Node2D
## Test stage for the curve cat. Every action can be looked at by itself (buttons in play/curve/index.html);
## "all" plays them one after the other. The actions live in cat_actions/, one file each.

const GROUND_Y := 885.0
const ALL: Array[String] = ["doze", "stand_up", "stretch", "walk"]

@onready var cat: CurveCat = $Cat
@onready var cam: Camera2D = $Camera
var player: CatPlayer
var t := 0.0
var scroll := 0.0
var floor_x := 0.0          # how far the floor has moved in all
var last := "all"
var stop_at := INF
var _js: JavaScriptObject
var _js2: JavaScriptObject
var _paper: CanvasLayer
var _plain := RenderingServer.get_default_clear_color()

func _ready() -> void:
	get_viewport().size_changed.connect(_fit)
	player = CatPlayer.new(cat)
	var st := OS.get_environment("CAT_STYLE")
	set_style(st if st != "" else "crayon")
	var env := OS.get_environment("CAT_PLAY")
	show_action(env if env != "" else "all")
	# recording: ask the walk to stop after some seconds, to see it come to rest
	if OS.get_environment("CAT_STOP") != "":
		stop_at = OS.get_environment("CAT_STOP").to_float()
	if OS.has_feature("web"):
		_js = JavaScriptBridge.create_callback(func(a: Array) -> void: show_action(str(a[0])))
		JavaScriptBridge.get_interface("window").catPlay = _js
		_js2 = JavaScriptBridge.create_callback(func(a: Array) -> void: set_style(str(a[0])))
		JavaScriptBridge.get_interface("window").catStyle = _js2
	_step(0.0)
	_fit()

func show_action(name: String) -> void:
	if name != "all" and not CatPlayer.ACTIONS.has(name):
		return
	last = name
	var list: Array[String] = ALL if name == "all" else ([name] as Array[String])
	player.play(list[0], true)
	for a in list.slice(1):
		player.play(a)

## "rope" = rope outline, "crayon" = soft crayon on paper, "crayon_dots" = the same with dot eyes
func set_style(name: String) -> void:
	cat.crayon = name.begins_with("crayon")
	cat.dots = name == "crayon_dots"
	RenderingServer.set_default_clear_color(Color("f3d5ae") if cat.crayon else _plain)
	if _paper == null:
		_paper = CanvasLayer.new()
		var r := TextureRect.new()
		r.texture = preload("res://art/curve/paper.png")
		r.stretch_mode = TextureRect.STRETCH_TILE
		r.set_anchors_preset(Control.PRESET_FULL_RECT)
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var m := CanvasItemMaterial.new()
		m.blend_mode = CanvasItemMaterial.BLEND_MODE_MUL
		r.material = m
		_paper.add_child(r)
		add_child(_paper)
	_paper.visible = cat.crayon

func _fit() -> void:
	var vs := get_viewport_rect().size
	var z: float = min(vs.x / (1240.0 + 110.0 * cat.bow), vs.y / 1500.0)
	cam.zoom = Vector2(z, z)
	cam.position = Vector2(500.0 + lerpf(-460.0, 0.0, cat.fwd) + 65.0 * cat.bow, 560)

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and OS.get_environment("CAT_LOCK") != "1":
		show_action(last)

func _process(delta: float) -> void:
	if cat.bad_fill > 0:
		push_error("curve cat: a shape could not be filled at t=%.2f" % t)
		cat.bad_fill = 0
	if OS.get_environment("CAT_CHECK") == "1" and not cat.report.is_empty():
		print("CHECK ", JSON.stringify({"t": t, "act": player.now, "floor": floor_x, "reach": cat.reach, "cat": cat.report}))
	_step(minf(delta, 0.05))
	_fit()
	queue_redraw()

func _step(d: float) -> void:
	t += d
	if t >= stop_at:
		stop_at = INF
		player.play("idle")
	player.step(d)
	scroll = fmod(scroll + player.speed * d, 160.0)
	floor_x += player.speed * d

func _draw() -> void:
	draw_rect(Rect2(-3000, GROUND_Y + 8, 7000, 3000), Color("ebc899") if cat.crayon else Color(0.91, 0.86, 0.79))
	for i in range(-20, 22):
		var x := i * 160.0 - scroll
		draw_line(Vector2(x, GROUND_Y + 40), Vector2(x + 50, GROUND_Y + 40), Color("dcb684") if cat.crayon else Color(0.84, 0.78, 0.7), 6.0, true)
	var c := lerpf(60.0, 470.0, cat.fwd) + 95.0 * cat.bow
	var rx := lerpf(370.0, 430.0, cat.fwd) + 90.0 * cat.bow
	var pts := PackedVector2Array()
	for i in 48:
		var a := TAU * i / 48.0
		pts.append(Vector2(c, GROUND_Y - 6) + Vector2(cos(a) * rx, sin(a) * 26))
	draw_colored_polygon(pts, Color(0.55, 0.4, 0.3, 0.18))
