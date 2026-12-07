extends Node2D
## Test stage. Tap anywhere: walk -> stop -> each sleeping pose -> wake: the cut-out cat (cat2.tscn)
## dozes sitting, wakes, stands, stretches (bow + yawn, then hind leg) and steps off; then it walks on
## its own. Ground marks scroll while walking.
## Each sleeping pose is placed on the same floor line, centred where the walking cat stands;
## the camera zooms out a little for the long lying-down poses so the whole cat fits the phone.

const STRIDE := 56.0
const DUTY := 0.6
const PERIOD := 0.9
const GROUND_Y := 885.0
const CAT_X := 470.0
# poses built by tools/build_sleep.gd (one picture each, own scene)
const POSES := ["sleep", "sleep_belly", "sleep_side", "sleep_flat", "sleep_paws"]
const ORDER := ["walk", "idle", "sleep", "sleep_belly", "sleep_side", "sleep_flat", "sleep_paws", "wake"]
# the wake-up cat ends standing 110 px (its last steps) further on: it starts that much back, so it
# ends exactly where the walking cat stands and hands over without a jump
const WAKE_STEP := 110.0
@onready var wake: Node2D = $wake

@onready var cat: Node2D = $Cat
@onready var anim: AnimationPlayer = $Cat/Anim
@onready var cam: Camera2D = $Camera
var state := "walk"
var speed := 0.0
var scroll := 0.0
var view_w := 1150.0
var view_target := 1150.0
var pose_t := 0.0
# while waking, the camera trails the cat as it steps forward (no zoom change at the hand-over)
var cam_off := 0.0

func _ready() -> void:
	for s in POSES:
		var n: Node2D = get_node(s)
		n.position = Vector2(CAT_X - float(n.get_meta("width")) / 2.0, GROUND_Y - float(n.get_meta("ground")))
	wake.position = Vector2(-WAKE_STEP, 0)
	wake.get_node("Anim").animation_finished.connect(func(_a): if state == "wake": _set_state("walk", 0.35))
	get_viewport().size_changed.connect(_fit)
	var start := OS.get_environment("CAT_START")
	_set_state(start if start in ORDER else "walk", 0.0)
	view_w = view_target
	_fit()
	# coat test: CAT_COAT=grey / ginger / black recolours the walking cat with cat_coat.gdshader (no new art)
	var coat := OS.get_environment("CAT_COAT")
	if COATS.has(coat):
		_apply_coat(cat, COATS[coat])
	# test recordings: play any animation of the walking cat (e.g. CAT_ANIM=act_test with CAT_START=idle)
	var test_anim := OS.get_environment("CAT_ANIM")
	if test_anim != "" and anim.has_animation(test_anim):
		anim.play(test_anim)

## coat presets: [fur fill, outline, inner ear]
const COATS := {
	"grey": [Color(0.80, 0.80, 0.83), Color(0.33, 0.33, 0.39), Color(0.96, 0.70, 0.76)],
	"ginger": [Color(0.99, 0.78, 0.50), Color(0.62, 0.27, 0.07), Color(0.96, 0.66, 0.66)],
	"black": [Color(0.27, 0.26, 0.30), Color(0.09, 0.09, 0.11), Color(0.85, 0.55, 0.62)],
}

func _apply_coat(n: Node, c: Array) -> void:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://cat_coat.gdshader")
	mat.set_shader_parameter("enabled", true)
	mat.set_shader_parameter("fill_col", c[0])
	mat.set_shader_parameter("line_col", c[1])
	mat.set_shader_parameter("ear_col", c[2])
	for p in n.find_children("*", "Polygon2D", true, false):
		p.material = mat

func _fit() -> void:
	var vs := get_viewport_rect().size
	var z: float = min(vs.x / view_w, vs.y / (view_w * 1400.0 / 1150.0))
	cam.zoom = Vector2(z, z)
	cam.position = Vector2(CAT_X + 30.0 + cam_off, GROUND_Y - 325.0)

func _set_state(s: String, blend: float) -> void:
	state = s
	pose_t = 0.0
	cat.visible = not (s in POSES) and s != "wake"
	wake.visible = s == "wake"
	view_target = 1150.0
	if s == "wake":
		wake.get_node("Anim").play("stretch")
		anim.play("idle")   # the hidden walking cat waits standing, so the hand-off blends idle -> walk
		cam_off = -WAKE_STEP - 70.0   # the sitting cat's tail reaches further back
	for p in POSES:
		var n: Node2D = get_node(p)
		n.visible = p == s
		if p == s:
			n.get_node("Anim").play(n.get_meta("anim"))
			view_target = max(1150.0, float(n.get_meta("width")) + 100.0 + float(n.get_meta("pad", 0.0)))
	if s in POSES or s == "wake":
		speed = 0.0
	else:
		anim.play(s if s == "walk" else "idle", blend)
	# tapping through poses jumps straight to the new framing; automatic hand-offs ease into it
	# zooming out happens at once (hidden by the cut, and the wider cat must never be cropped);
	# zooming back in eases
	if blend > 0.0 or view_target > view_w:
		view_w = view_target
	_fit()

func _unhandled_input(e: InputEvent) -> void:
	var tap: bool = e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT
	# CAT_LOCK=1: ignore taps (frame-by-frame recordings, so a stray click can't switch the pose)
	if tap and OS.get_environment("CAT_LOCK") != "1":
		_set_state(ORDER[(ORDER.find(state) + 1) % ORDER.size()], 0.35)
		get_viewport().set_input_as_handled()

func _process(delta: float) -> void:
	pose_t += delta
	var hx: float = wake.get_node("Skeleton/Hip").position.x - 233.0 if state == "wake" else WAKE_STEP
	var off: float = move_toward(cam_off, clamp(hx - WAKE_STEP, -WAKE_STEP - 70.0, 0.0), delta * 80.0)
	if off != cam_off:
		cam_off = off
		_fit()
	if view_w != view_target:
		# zoom eases between poses of different width instead of popping at the cut
		view_w = move_toward(view_w, view_target, delta * 600.0)
		_fit()
	var target := STRIDE / (DUTY * PERIOD) if state == "walk" else 0.0
	speed = move_toward(speed, target, delta * 400.0)
	scroll = fmod(scroll + speed * delta, 160.0)
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(-3000, GROUND_Y + 8, 7000, 3000), Color(0.91, 0.86, 0.79))
	for i in range(-20, 22):
		var x := i * 160.0 - scroll
		draw_line(Vector2(x, GROUND_Y + 40), Vector2(x + 50, GROUND_Y + 40), Color(0.84, 0.78, 0.7), 6.0, true)
	var rx := 430.0
	if state in POSES:
		rx = float(get_node(state).get_meta("width")) / 2.0 - 40.0
	var pts := PackedVector2Array()
	for i in 48:
		var a := TAU * i / 48.0
		pts.append(Vector2(CAT_X + cam_off, GROUND_Y + 4) + Vector2(cos(a) * rx, sin(a) * 26))
	draw_colored_polygon(pts, Color(0.55, 0.4, 0.3, 0.18))
