extends Node2D
## Test stage. Tap anywhere: walk -> stop -> each sleeping pose -> sit and doze. The doze plays once,
## then on its own: stretch (front) -> stretch (hind leg) -> walk. Ground marks scroll while walking.
## Each sleeping pose is placed on the same floor line, centred where the walking cat stands;
## the camera zooms out a little for the long lying-down poses so the whole cat fits the phone.

const STRIDE := 56.0
const DUTY := 0.6
const PERIOD := 0.9
const GROUND_Y := 885.0
const CAT_X := 470.0
# poses built by tools/build_sleep.gd (one picture each, own scene)
const POSES := ["sit_doze", "stretch", "stretch2", "sleep", "sleep_belly", "sleep_side", "sleep_flat", "sleep_paws"]
const ORDER := ["walk", "idle", "sleep", "sleep_belly", "sleep_side", "sleep_flat", "sleep_paws", "sit_doze", "stretch", "stretch2"]
# what follows a pose that plays once (or, for the looping doze, after one loop)
const NEXT := {"sit_doze": "stretch", "stretch": "stretch2", "stretch2": "walk"}

@onready var cat: Node2D = $Cat
@onready var anim: AnimationPlayer = $Cat/Anim
@onready var cam: Camera2D = $Camera
var state := "walk"
var speed := 0.0
var scroll := 0.0
var view_w := 1150.0
var view_target := 1150.0
var pose_t := 0.0

func _ready() -> void:
	for s in POSES:
		var n: Node2D = get_node(s)
		n.position = Vector2(CAT_X - float(n.get_meta("width")) / 2.0, GROUND_Y - float(n.get_meta("ground")))
		if s in NEXT:
			n.get_node("Anim").animation_finished.connect(func(_a): _done(s))
	get_viewport().size_changed.connect(_fit)
	var start := OS.get_environment("CAT_START")
	_set_state(start if start in ORDER else "walk", 0.0)
	view_w = view_target
	_fit()

func _done(s: String) -> void:
	if state == s:
		_set_state(NEXT[s], 0.0)

func _fit() -> void:
	var vs := get_viewport_rect().size
	var z: float = min(vs.x / view_w, vs.y / (view_w * 1400.0 / 1150.0))
	cam.zoom = Vector2(z, z)
	cam.position = Vector2(CAT_X + 30.0, GROUND_Y - 325.0)

func _set_state(s: String, blend: float) -> void:
	state = s
	pose_t = 0.0
	cat.visible = not (s in POSES)
	view_target = 1150.0
	for p in POSES:
		var n: Node2D = get_node(p)
		n.visible = p == s
		if p == s:
			n.get_node("Anim").play(n.get_meta("anim"))
			view_target = max(1150.0, float(n.get_meta("width")) + 100.0 + float(n.get_meta("pad", 0.0)))
	if s in POSES:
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
	if view_w != view_target:
		# zoom eases between poses of different width instead of popping at the cut
		view_w = move_toward(view_w, view_target, delta * 600.0)
		_fit()
	# the doze loops; after one full loop the cat wakes and stretches
	if state == "sit_doze" and pose_t >= get_node("sit_doze/Anim").current_animation_length:
		_set_state("stretch", 0.0)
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
		pts.append(Vector2(CAT_X, GROUND_Y + 4) + Vector2(cos(a) * rx, sin(a) * 26))
	draw_colored_polygon(pts, Color(0.55, 0.4, 0.3, 0.18))
