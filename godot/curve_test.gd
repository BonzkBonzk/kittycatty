extends Node2D
## Test stage for the curve cat. Every action can be looked at by itself (buttons in play/curve/index.html);
## "all" plays them one after the other. The actions live in cat_actions/, one file each.

const GROUND_Y := 885.0
const ALL: Array[String] = ["doze", "stand_up", "stretch", "walk", "run", "walk_tired", "sleep_curl"]

const BODIES := {"mid": null, "thin": preload("res://curve_art_thin.gd"), "fat": preload("res://curve_art_fat.gd"), "kitten": preload("res://curve_art_kitten.gd"), "old": preload("res://curve_art_old.gd")}

@onready var cat: CurveCat = $Cat
@onready var cam: Camera2D = $Camera
var player: CatPlayer
var t := 0.0
var scroll := 0.0
var bowl := 0.0             # 1 = room for the bowl (or for a hand: SniffAction.room)
var floor_x := 0.0          # how far the floor has moved in all
var last := "all"
var muddy := OS.get_environment("CAT_MUD") == "1"
var stop_at := INF
var poke_at := INF
var _js: JavaScriptObject
var _js_body: JavaScriptObject
var _stage: Node2D          # the cat and everything that belongs to it

func _ready() -> void:
	get_viewport().size_changed.connect(_fit)
	player = CatPlayer.new(cat)
	player.eat = CatEat.beside(cat)
	player.props = CatProps.beside(cat)
	player.bare = OS.get_environment("CAT_PROPS") == "0"
	if OS.get_environment("CAT_BODY") != "":
		show_body(OS.get_environment("CAT_BODY"))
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
		_js_body = JavaScriptBridge.create_callback(func(a: Array) -> void: show_body(str(a[0])))
		JavaScriptBridge.get_interface("window").catBody = _js_body
	_step(0.0)
	_fit()

## another body: thin / fat / kitten / old / mid (the first cat). Same actions, its own drawing
func show_body(name: String) -> void:
	if not BODIES.has(name):
		return
	player.clear()          # the running / lying picture and the bowl of the cat before would stay on the floor
	if _stage:
		_stage.queue_free()
	_stage = Node2D.new()
	add_child(_stage)
	cat.queue_free()
	cat = CurveCat.new()
	if BODIES[name]:
		cat.art = BODIES[name]
	_stage.add_child(cat)
	var s: float = cat.mine.size
	_stage.scale = Vector2.ONE * s
	_stage.position = Vector2(500.0 * (1.0 - s), 888.6 - cat.mine.foot * s)      # same floor, same middle
	player = CatPlayer.new(cat)
	player.eat = CatEat.beside(cat)
	player.props = CatProps.beside(cat)
	player.bare = OS.get_environment("CAT_PROPS") == "0"
	bowl = 0.0
	if last != "all" and not player.can(last):
		last = "idle"
	show_action(last)
	_step(0.0)
	_fit()

func show_action(name: String) -> void:
	if name in ["dirty", "clean"]:             # the kitten of the story, before its bath
		muddy = name == "dirty"
		name = last
	if name == "sleep":                        # 累了去睡觉：随便一种睡姿
		name = "sleep_" + ["curl", "paws", "flat", "side", "belly"].filter(func(p: String) -> bool: return player.can("sleep_" + p)).pick_random()
	if name != "all" and not (CatPlayer.ACTIONS.has(name) and player.can(name)):
		return
	player.dirty(muddy and cat.mine.bed == "curl_kitten")      # every button starts just as dirty again
	last = name
	var list: Array[String] = ALL if name == "all" else ([name] as Array[String])
	if name.begins_with("sleep_"):
		list.push_front("walk_tired")          # 睡觉以前先累累地走过去
	list = list.filter(player.can)
	player.play(list[0], true)
	for a in list.slice(1):
		player.play(a)

func _fit() -> void:
	var c := player.camera(get_viewport_rect().size, GROUND_Y, 190.0 * bowl)
	cam.zoom = Vector2(c.z, c.z)
	cam.position = Vector2(c.x + 160.0 * bowl, c.y)

## 被摸头：手指在哪，猫就跟着反应（PetAction）
func _pet(e: InputEvent) -> void:
	var a: PetAction = player.act
	if e is InputEventMouseButton:
		a.down = e.pressed
		a.seen = e.pressed or not DisplayServer.is_touchscreen_available()
	if e is InputEventMouse:
		a.finger = cat.get_global_transform().affine_inverse() * (get_canvas_transform().affine_inverse() * e.position)
		a.seen = a.seen or e is InputEventMouseMotion

func _unhandled_input(e: InputEvent) -> void:
	if player.act is PetAction:
		_pet(e)
		return
	if e is InputEventMouseButton and e.pressed and OS.get_environment("CAT_LOCK") != "1":
		if player.now in ["doze", "hide"] and cat.hit(cat.get_global_mouse_position()):
			player.poke()          # touching the dozing cat wakes it, the hiding one is found
		else:
			show_action(last)

func _process(delta: float) -> void:
	if cat.bad_fill > 0:
		push_error("curve cat: a shape could not be filled at t=%.2f" % t)
		cat.bad_fill = 0
	if OS.get_environment("CAT_CHECK") == "1" and not cat.report.is_empty():
		print("CHECK ", JSON.stringify({"t": t, "act": player.now, "by": player.shown(), "seen": cat.visible, "bowl": player.eat.modulate.a if player.eat.visible else 0.0, "feet": player.run_feet(), "floor": floor_x, "cam": [cam.zoom.x, cam.position.x, cam.position.y], "at": [cat.global_position.x, cat.global_position.y, cat.global_scale.x], "reach": cat.reach, "cat": _seen()}))
	_step(minf(delta, 0.05))
	_fit()
	queue_redraw()

## the report with every line where it is seen: a cat that is carried swings a little ("at" only says where it is and how big)
func _seen() -> Dictionary:
	var turn := cat.carried.get_rotation()
	if cat.carried == Transform2D.IDENTITY:
		return cat.report
	var r := cat.report.duplicate()
	for k in r:
		if r[k] is Array and not r[k].is_empty() and r[k][0] is Vector2 and k != "head":
			var paw: bool = k in ["HN", "HF", "FN", "FF"]          # paws: how far off the floor they are matters too
			r[k] = r[k].map(func(p: Vector2) -> Vector2: return cat.carried * p if paw else p.rotated(turn))
	if r.has("head_at"):
		var h := Vector2(r.head_at[0], r.head_at[1]).rotated(turn)
		r.head_at = [h.x, h.y, r.head_at[2] + turn]
	return r

func _step(d: float) -> void:
	t += d
	var room: Variant = player.act.get("room")
	bowl = 1.0 if player.now.begins_with("eat") else room if room != null else move_toward(bowl, 0.0, d * (3.0 if last.begins_with("eat") else 1.2) * float(not player.eat.visible))
	if t >= stop_at:
		stop_at = INF
		player.hurry()
		player.play("sit" if player.act.to == "sit" else "idle")
	if t >= poke_at:
		poke_at = INF
		player.poke()
	player.step(d)
	var s: float = cat.mine.size
	scroll = fmod(scroll + player.speed * s * d, 160.0)
	floor_x += player.speed * d

func _draw() -> void:
	draw_rect(Rect2(-3000, GROUND_Y - 48, 7000, 3000), Color("f9ecd9"))
	for i in range(-20, 22):
		var x := i * 160.0 - scroll
		draw_line(Vector2(x, GROUND_Y + 40), Vector2(x + 50, GROUND_Y + 40), Color("f0dfc8"), 6.0, true)
	draw_set_transform_matrix(_stage.transform if _stage else Transform2D.IDENTITY)
	player.draw_shadow(self, cat.mine.foot - 3.6)
