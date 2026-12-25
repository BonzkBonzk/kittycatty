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
var bowl := 0.0             # 1 = room for the bowl
var floor_x := 0.0          # how far the floor has moved in all
var last := "all"
var stop_at := INF
var poke_at := INF
var _js: JavaScriptObject

func _ready() -> void:
	get_viewport().size_changed.connect(_fit)
	player = CatPlayer.new(cat)
	player.eat = CatEat.beside(cat)
	RenderingServer.set_default_clear_color(Color("fdf5e8"))
	var env := OS.get_environment("CAT_PLAY")
	show_action(env if env != "" else "all")
	# recording: ask the walk to stop after some seconds, to see it come to rest
	if OS.get_environment("CAT_STOP") != "":
		stop_at = OS.get_environment("CAT_STOP").to_float()
	if OS.get_environment("CAT_POKE") != "":          # recording: touch the dozing cat after some seconds
		poke_at = OS.get_environment("CAT_POKE").to_float()
	if OS.has_feature("web"):
		_js = JavaScriptBridge.create_callback(func(a: Array) -> void: show_action(str(a[0])))
		JavaScriptBridge.get_interface("window").catPlay = _js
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

func _fit() -> void:
	var vs := get_viewport_rect().size
	var z: float = min(vs.x / (1290.0 + 120.0 * cat.bow + 190.0 * bowl), vs.y / 1500.0)
	cam.zoom = Vector2(z, z)
	cam.position = Vector2(500.0 + lerpf(-385.0, 0.0, cat.fwd) + 45.0 * cat.bow + 160.0 * bowl, 560)

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and OS.get_environment("CAT_LOCK") != "1":
		if player.now == "doze" and cat.hit(cat.get_global_mouse_position()):
			player.poke()          # touching the dozing cat wakes it
		else:
			show_action(last)

func _process(delta: float) -> void:
	if cat.bad_fill > 0:
		push_error("curve cat: a shape could not be filled at t=%.2f" % t)
		cat.bad_fill = 0
	if OS.get_environment("CAT_CHECK") == "1" and not cat.report.is_empty():
		print("CHECK ", JSON.stringify({"t": t, "act": player.now, "seen": cat.visible, "bowl": player.eat.modulate.a if player.eat.visible else 0.0, "floor": floor_x, "reach": cat.reach, "cat": cat.report}))
	_step(minf(delta, 0.05))
	_fit()
	queue_redraw()

func _step(d: float) -> void:
	t += d
	bowl = 1.0 if player.now.begins_with("eat") else move_toward(bowl, 0.0, d * 3.0 * float(not player.eat.visible))
	if t >= stop_at:
		stop_at = INF
		player.play("idle")
	if t >= poke_at:
		poke_at = INF
		player.poke()
	player.step(d)
	scroll = fmod(scroll + player.speed * d, 160.0)
	floor_x += player.speed * d

func _draw() -> void:
	draw_rect(Rect2(-3000, GROUND_Y - 48, 7000, 3000), Color("f9ecd9"))
	for i in range(-20, 22):
		var x := i * 160.0 - scroll
		draw_line(Vector2(x, GROUND_Y + 40), Vector2(x + 50, GROUND_Y + 40), Color("f0dfc8"), 6.0, true)
	var c := lerpf(100.0, 470.0, cat.fwd) + 95.0 * cat.bow
	var rx := lerpf(370.0, 430.0, cat.fwd) + 90.0 * cat.bow
	for k in 8:                         # soft edge
		var pts := PackedVector2Array()
		for i in 48:
			var a := TAU * i / 48.0
			pts.append(Vector2(c - 25.0, GROUND_Y - 26) + Vector2(cos(a) * (rx + 55.0 - k * 9.0), sin(a) * (48.0 - k * 4.0)))
		draw_colored_polygon(pts, Color(0.66, 0.5, 0.42, 0.028))
