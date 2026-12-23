extends Node2D
## Test stage for the curve cat: dozes sitting -> wakes -> stands up stepping its front paws out -> walks off.
## Tap = play again from the start. One cat, one drawing: nothing is swapped anywhere in between.

const STRIDE := 56.0        # walk numbers = the approved walk (tools/build_cat.gd, walk-v1)
const DUTY := 0.6
const PERIOD := 0.9
const GROUND_Y := 885.0
const LEGS := {
	"HN": {"phase": 0.0, "curl": 0.15, "heel": 0.03, "lift": 24.0},
	"HF": {"phase": 0.5, "curl": 0.15, "heel": 0.03, "lift": 24.0},
	"FN": {"phase": 0.75, "curl": 0.5, "heel": 0.1, "lift": 14.0},
	"FF": {"phase": 0.25, "curl": 0.5, "heel": 0.1, "lift": 14.0},
}
const UP := 3.0             # starts to get up
const WALK := 6.3           # starts to walk
# steps while getting up: paw -> [start x offset from its standing spot, [from, to] times after UP]
const GETUP := {
	"FF": {"x": -428.0, "y": -14.0, "lift": 30.0, "t": [[0.40, 0.75], [1.28, 1.65]]},
	"FN": {"x": -314.0, "y": -14.0, "lift": 34.0, "t": [[0.80, 1.15], [1.75, 2.10]]},
	"HF": {"x": -190.0, "y": 0.0, "lift": 22.0, "t": [[1.18, 1.55]]},
}

@onready var cat: CurveCat = $Cat
@onready var cam: Camera2D = $Camera
var t := 0.0
var cyc := 0.0
var amp := 0.0
var scroll := 0.0
var cam_x := 0.0

func ss(a: float, b: float, v: float) -> float:
	return smoothstep(a, b, v)

func _ready() -> void:
	get_viewport().size_changed.connect(_fit)
	var from := OS.get_environment("CAT_T")
	_step(0.0)
	if from != "":
		while t < from.to_float():
			_step(1.0 / 60.0)
	_fit()

func _fit() -> void:
	var vs := get_viewport_rect().size
	var z: float = min(vs.x / 1190.0, vs.y / 1450.0)
	cam.zoom = Vector2(z, z)
	cam.position = Vector2(500.0 + cam_x, 560)

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and OS.get_environment("CAT_LOCK") != "1":
		t = 0.0
		cyc = 0.0
		amp = 0.0
		scroll = 0.0

func _process(delta: float) -> void:
	if cat.bad_fill > 0:
		push_error("curve cat: a shape could not be filled at t=%.2f" % t)
		cat.bad_fill = 0
	_step(minf(delta, 0.05))
	_fit()
	queue_redraw()

func _step(d: float) -> void:
	t += d
	var u := t - UP
	# ---- getting up ----
	cat.fwd = ss(0.25, 2.30, u)
	cat.rise = ss(0.50, 2.00, u)
	cat.tail_p = ss(0.70, 2.35, u)
	# ---- walking: same steps as the approved walk ----
	amp = ss(0.0, 0.7, t - WALK)
	cyc += d / PERIOD * (1.0 if t > WALK else 0.0)
	scroll = fmod(scroll + amp * STRIDE / (DUTY * PERIOD) * d, 160.0)
	for id in LEGS:
		var L: Dictionary = LEGS[id]
		var off := Vector2.ZERO
		var turn := 0.0
		if GETUP.has(id):
			var G: Dictionary = GETUP[id]
			var n: int = G.t.size()
			off = Vector2(G.x, lerpf(G.y, 0.0, cat.fwd))
			for s in G.t:
				var v := clampf((u - s[0]) / (s[1] - s[0]), 0.0, 1.0)
				off.x -= G.x / n * smoothstep(0.0, 1.0, v)
				off.y -= G.lift * sin(PI * v)
				turn += 0.35 * sin(PI * v)
		var ph := fposmod(cyc + L.phase, 1.0)
		if ph < DUTY:
			off.x += amp * (STRIDE / 2.0 - STRIDE * ph / DUTY)
			turn -= 0.0
		else:
			var v := (ph - DUTY) / (1.0 - DUTY)
			off += amp * Vector2(-STRIDE / 2.0 + STRIDE * smoothstep(0.0, 1.0, v), -L.lift * sin(PI * v))
			turn += amp * L.curl * sin(PI * v)
		cat.paws[id] = {"off": off, "turn": turn}
	# ---- body: weight goes onto the leg that carries, belly and tail follow late ----
	var still := 1.0 - amp
	cat.breath = still * (0.5 - 0.5 * cos(TAU * t / 2.8))
	cat.bob = -5.0 * amp * cos(4.0 * PI * (cyc - 0.1)) + 12.0 * sin(PI * clampf(u / 0.6, 0.0, 1.0)) - 5.0 * sin(PI * clampf((u - 2.0) / 0.6, 0.0, 1.0))
	cat.belly = 5.0 * amp * cos(4.0 * PI * (cyc - 0.22)) + 7.0 * sin(PI * clampf((u - 2.1) / 0.5, 0.0, 1.0))
	cat.hip_y = 4.0 * amp * sin(TAU * (cyc - 0.05))
	cat.chest_y = 3.0 * amp * sin(TAU * (cyc + 0.70))
	cat.tail_wag = 0.10 * sin(TAU * t / 2.6) * still + 0.16 * amp * sin(TAU * (cyc - 0.15))
	# ---- head: nods off, jerks awake, looks where it goes; steady while walking ----
	var doze := ss(0.0, 1.7, t) * (1.0 - ss(1.75, 1.95, t))
	var wake := sin(PI * clampf((t - 1.75) / 0.7, 0.0, 1.0))
	cat.lid = clampf(0.55 + 0.45 * ss(0.0, 1.0, t) - 1.0 * ss(1.75, 1.95, t), 0.0, 1.0)
	cat.blink = false
	for b in [2.45, 5.6, 8.2, 11.4]:
		cat.blink = cat.blink or (t > b and t < b + 0.12)
	if t > 13.0:
		cat.blink = fmod(t, 3.7) < 0.12
	var reach := sin(PI * clampf((u - 0.1) / 1.9, 0.0, 1.0))
	cat.head_rot = 0.10 * doze - 0.05 * wake + 0.07 * reach + amp * 0.012 * sin(TAU * (cyc * 2.0 - 0.15))
	cat.head_off = Vector2(6.0 * doze + 8.0 * reach, 20.0 * doze - 9.0 * wake + 9.0 * reach + cat.bob * 0.7 - 2.0 * cat.breath)
	cat.refresh()
	cam_x = lerpf(-425.0, 0.0, ss(0.2, 2.6, u))

func _draw() -> void:
	draw_rect(Rect2(-3000, GROUND_Y + 8, 7000, 3000), Color(0.91, 0.86, 0.79))
	for i in range(-20, 22):
		var x := i * 160.0 - scroll
		draw_line(Vector2(x, GROUND_Y + 40), Vector2(x + 50, GROUND_Y + 40), Color(0.84, 0.78, 0.7), 6.0, true)
	var c := lerpf(90.0, 470.0, cat.fwd)
	var rx := lerpf(330.0, 430.0, cat.fwd)
	var pts := PackedVector2Array()
	for i in 48:
		var a := TAU * i / 48.0
		pts.append(Vector2(c, GROUND_Y - 6) + Vector2(cos(a) * rx, sin(a) * 26))
	draw_colored_polygon(pts, Color(0.55, 0.4, 0.3, 0.18))
