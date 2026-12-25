extends Node2D
## Test stage. Tap anywhere: walk -> run (cat_run.gd) -> stop -> each sleeping pose -> wake. "wake" is the curve cat (curve_cat.gd with the
## actions of cat_actions/): dozes sitting (touch it: it wakes with a start; left alone it wakes softly after a long nap), stands up, stretches, then hands over to the walking cat, which stands in
## exactly the same place. Ground marks scroll while walking.
## Each sleeping pose is placed on the same floor line, centred where the walking cat stands;
## the camera zooms out a little for the long lying-down poses so the whole cat fits the phone.

const STRIDE := 56.0
const DUTY := 0.6
const PERIOD := 0.9
const GROUND_Y := 885.0
const CAT_X := 470.0
const RUN_SPEED := CatRun.SPEED / CatRun.PERIOD
# poses built by tools/build_sleep.gd (one picture each, own scene soft_*.tscn)
const POSES := ["sleep", "sleep_belly", "sleep_side", "sleep_flat", "sleep_paws"]
const ORDER := ["walk", "run", "idle", "sleep", "sleep_belly", "sleep_side", "sleep_flat", "sleep_paws", "wake"]
const WAKE: Array[String] = ["doze", "stand_up", "stretch", "idle"]
@onready var wake: CurveCat = $wake
@onready var runner: CatRun = $run
var player: CatPlayer

@onready var cat: Node2D = $Cat
@onready var anim: AnimationPlayer = $Cat/Anim
@onready var cam: Camera2D = $Camera
var state := "walk"
var speed := 0.0
var scroll := 0.0
var view_w := 1150.0
var view_target := 1150.0
var pose_t := 0.0
# the sitting cat is further back than the standing one: the camera goes along as it stands up
var cam_off := 0.0

func _ready() -> void:
	for s in POSES:
		var n: Node2D = get_node(s)
		n.position = Vector2(CAT_X - float(n.get_meta("width")) / 2.0, GROUND_Y - float(n.get_meta("ground")))
	RenderingServer.set_default_clear_color(Color("fdf5e8"))
	player = CatPlayer.new(wake)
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
	cat.visible = not (s in POSES) and not s in ["wake", "run"]
	wake.visible = s == "wake"
	runner.visible = s == "run"
	view_target = 1150.0
	cam_off = 0.0
	if s == "wake":
		player.lively = 1.0
		player.play(WAKE[0], true)
		for a in WAKE.slice(1):
			player.play(a)
		player.step(0.0)
		anim.play("idle")   # the hidden walking cat waits standing, so the hand-over blends idle -> walk
		_wake_view()
	if s == "run":
		view_target = 1240.0        # the tail and the reaching paws need a little more room
		speed = RUN_SPEED           # the paws are locked to the floor from the first step
		runner.run(0.0)
	else:
		speed = minf(speed, STRIDE / (DUTY * PERIOD))
	for p in POSES:
		var n: Node2D = get_node(p)
		n.visible = p == s
		if p == s:
			n.get_node("Anim").play(n.get_meta("anim"))
			view_target = max(1150.0, float(n.get_meta("width")) + 100.0 + float(n.get_meta("pad", 0.0)))
	if s in POSES or s == "wake":
		speed = 0.0
	elif s != "run":
		anim.play(s if s == "walk" else "idle", blend)
	# tapping through poses jumps straight to the new framing; automatic hand-offs ease into it
	# zooming out happens at once (hidden by the cut, and the wider cat must never be cropped);
	# zooming back in eases
	if blend > 0.0 or view_target > view_w:
		view_w = view_target
	_fit()

## the sitting cat's tail reaches further back, the stretching cat's paws further forward
func _wake_view() -> void:
	cam_off = lerpf(-385.0, 0.0, wake.fwd) + 45.0 * wake.bow
	view_target = lerpf(1290.0, 1150.0, wake.fwd) + 260.0 * wake.bow

func _unhandled_input(e: InputEvent) -> void:
	var tap: bool = e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT
	# CAT_LOCK=1: ignore taps (frame-by-frame recordings, so a stray click can't switch the pose)
	if tap and OS.get_environment("CAT_LOCK") != "1":
		if state == "wake" and player.now == "doze" and wake.hit(wake.get_global_mouse_position()):
			player.poke()          # touching the dozing cat startles it awake, it does not run off
			get_viewport().set_input_as_handled()
			return
		_set_state(ORDER[(ORDER.find(state) + 1) % ORDER.size()], 0.35)
		get_viewport().set_input_as_handled()

func _process(delta: float) -> void:
	pose_t += delta
	if state == "run":
		runner.run(pose_t / CatRun.PERIOD)
	if state == "wake":
		if player.now == WAKE[2]:          # the head comes to rest before the hand-over, or it would jump
			player.lively = 1.0 - smoothstep(player.act.length - 1.0, player.act.length - 0.1, player.t)
		player.step(minf(delta, 0.05))
		if player.now == "idle":
			_set_state("walk", 0.35)
		else:
			_wake_view()
			_fit()
	if view_w != view_target:
		# zoom eases between poses of different width instead of popping at the cut
		view_w = move_toward(view_w, view_target, delta * 600.0)
		_fit()
	var target := STRIDE / (DUTY * PERIOD) if state == "walk" else RUN_SPEED if state == "run" else 0.0
	speed = move_toward(speed, target, delta * 400.0)
	scroll = fmod(scroll + (player.speed if state == "wake" else speed) * delta, 160.0)
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(-3000, GROUND_Y - 48, 7000, 3000), Color("f9ecd9"))
	for i in range(-20, 22):
		var x := i * 160.0 - scroll
		draw_line(Vector2(x, GROUND_Y + 40), Vector2(x + 50, GROUND_Y + 40), Color("f0dfc8"), 6.0, true)
	var c := CAT_X - 25.0
	var rx := 430.0
	if state in POSES:
		c = CAT_X
		rx = float(get_node(state).get_meta("width")) / 2.0
	elif state == "wake":
		c = lerpf(75.0, c, wake.fwd) + 95.0 * wake.bow
		rx = lerpf(370.0, 430.0, wake.fwd) + 90.0 * wake.bow
	var air := clampf(runner.up / 50.0, 0.0, 1.0) if state == "run" else 0.0      # smaller and paler while it is off the floor
	rx -= 110.0 * air
	for k in 8:                         # soft edge
		var pts := PackedVector2Array()
		for i in 48:
			var a := TAU * i / 48.0
			pts.append(Vector2(c, GROUND_Y - 26) + Vector2(cos(a) * (rx + 55.0 - k * 9.0), sin(a) * (48.0 - k * 4.0) * (1.0 - 0.3 * air)))
		draw_colored_polygon(pts, Color(0.66, 0.5, 0.42, 0.028 - 0.009 * air))
	if state == "run":
		CatRun.dust(self, pose_t / CatRun.PERIOD, GROUND_Y)
