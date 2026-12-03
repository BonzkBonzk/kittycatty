extends Node2D
## Sleeping face drawn in code (same look as face.gd: same colours, blush, nose, mouth, whiskers),
## eyes closed as soft downward curves, plus a bubble beside the mouth.
## Drawn around the nose (0,0); the node sits under the Head bone at the nose and is rotated to
## the head's angle, so the same face works for every sleeping pose.

const EYE_DARK := Color("4a2c1a")
const BLUSH := Color(0.957, 0.655, 0.643, 0.55)
const LINE := Color("8a4a2a")
const WHISKER := Color("9a5a32")
const BREATH := 2.6          # same as build_sleep.gd
const POP_AT := 12.4         # bubble pops once per 15.6 s loop (end of the 5th out-breath)
const BUB_FILL := Color(0.78, 0.9, 1.0, 0.4)
const BUB_LINE := Color(0.5, 0.68, 0.88, 0.85)

func _process(_d: float) -> void:
	queue_redraw()

# animation clock, so the bubble breathes in time with the body
func _t() -> float:
	var ap: AnimationPlayer = owner.get_node_or_null("Anim") if owner else null
	return ap.current_animation_position if ap and ap.is_playing() else Time.get_ticks_msec() / 1000.0

func _breath(t: float) -> float:
	var u := fposmod(t, BREATH) / BREATH
	if u < 0.38:
		return 0.5 - 0.5 * cos(PI * u / 0.38)
	if u < 0.88:
		return 0.5 + 0.5 * cos(PI * (u - 0.38) / 0.5)
	return 0.0

func _ell(c: Vector2, rx: float, ry: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 40:
		var a := TAU * i / 40.0
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	draw_colored_polygon(pts, col)

func _quad(a: Vector2, c: Vector2, b: Vector2) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 13:
		var u := i / 12.0
		pts.append(a.lerp(c, u).lerp(c.lerp(b, u), u))
	return pts

# closed eye: a ‿ curve (like a lid line)
func _eye(c: Vector2, w: float) -> void:
	var a := c + Vector2(-w / 2.0, -4)
	var b := c + Vector2(w / 2.0, -4)
	draw_polyline(_quad(a, c + Vector2(0, 18), b), EYE_DARK, 7.0, true)
	draw_circle(a, 3.5, EYE_DARK)
	draw_circle(b, 3.5, EYE_DARK)

# bubble beside the mouth: swells on the out-breath, shrinks on the in-breath, pops once a loop
func _bubble(t: float) -> void:
	var base := Vector2(20, 20)
	if t >= POP_AT and t < POP_AT + 0.25:
		var k := (t - POP_AT) / 0.25
		var c := base + Vector2(30, 4)
		for i in 7:
			var a := TAU * i / 7.0 + 0.3
			draw_line(c + Vector2(cos(a), sin(a)) * (14 + 26 * k), c + Vector2(cos(a), sin(a)) * (22 + 32 * k), Color(BUB_LINE, 1.0 - k), 3.0, true)
		return
	if t >= POP_AT + 0.25 and t < POP_AT + 0.6:
		return
	var r := 7.0 + 25.0 * (1.0 - _breath(t))
	var c := base + Vector2(r * 0.9, 2)
	draw_circle(c, r, BUB_FILL)
	draw_arc(c, r, 0, TAU, 40, BUB_LINE, 4.5, true)
	# highlight stays at the top-left of the screen whatever the head's angle
	var hl := -rotation
	draw_arc(c, r * 0.62, hl - 2.5, hl - 1.5, 10, Color(1, 1, 1, 0.9), max(2.0, r * 0.14), true)

func _draw() -> void:
	_bubble(_t())
	_ell(Vector2(-152, 10), 34, 17, BLUSH)
	_ell(Vector2(148, -2), 30, 16, BLUSH)
	_eye(Vector2(-87, -40), 62)
	_eye(Vector2(88, -48), 58)
	var nose := _quad(Vector2(-10, 0), Vector2(0, -7), Vector2(10, 0))
	nose.append_array(_quad(Vector2(10, 0), Vector2(0, 12), Vector2(-10, 0)))
	draw_colored_polygon(nose, Color("e88e92"))
	draw_line(Vector2(0, 6), Vector2(0, 14), LINE, 4.0, true)
	draw_polyline(_quad(Vector2(0, 14), Vector2(-9, 24), Vector2(-18, 16)), LINE, 4.0, true)
	draw_polyline(_quad(Vector2(0, 14), Vector2(9, 24), Vector2(18, 16)), LINE, 4.0, true)
	draw_line(Vector2(-140, -8), Vector2(-200, -16), WHISKER, 3.0, true)
	draw_line(Vector2(-140, 4), Vector2(-198, 10), WHISKER, 3.0, true)
	draw_line(Vector2(136, -14), Vector2(188, -24), WHISKER, 3.0, true)
	draw_line(Vector2(136, -2), Vector2(190, 0), WHISKER, 3.0, true)
