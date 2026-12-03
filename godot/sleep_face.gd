extends Node2D
## Sleeping face drawn in code, in cat_sleep.png pixel coordinates (same look as face.gd:
## same colours, blush, nose, mouth, whiskers), eyes closed as soft downward curves.
## Sits under the Head bone, so it rides on the breath.

const EYE_DARK := Color("4a2c1a")
const BLUSH := Color(0.957, 0.655, 0.643, 0.55)
const LINE := Color("8a4a2a")
const WHISKER := Color("9a5a32")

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

# closed eye: a ‿ curve with slightly thicker middle (like a lid line)
func _eye(c: Vector2, w: float) -> void:
	var a := c + Vector2(-w / 2.0, -4)
	var b := c + Vector2(w / 2.0, -4)
	var m := c + Vector2(0, 18)
	draw_polyline(_quad(a, m, b), EYE_DARK, 7.0, true)
	draw_circle(a, 3.5, EYE_DARK)
	draw_circle(b, 3.5, EYE_DARK)

const BREATH := 2.6          # same as build_sleep.gd
const POP_AT := 12.4         # bubble pops once per 15.6 s loop (end of the 5th out-breath)
const BUB_FILL := Color(0.78, 0.9, 1.0, 0.4)
const BUB_LINE := Color(0.5, 0.68, 0.88, 0.85)
const Z_COL := Color("b45a2a")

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

# bubble beside the mouth: swells on the out-breath, shrinks on the in-breath, pops once a loop
func _bubble(t: float) -> void:
	var base := Vector2(812, 420)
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
	draw_arc(c, r * 0.62, -2.5, -1.5, 10, Color(1, 1, 1, 0.9), max(2.0, r * 0.14), true)

# one hand-drawn "Z": rounded pencil strokes in the outline colour
func _z(c: Vector2, s: float, a: float) -> void:
	var col := Color(Z_COL, a)
	var w := 0.14 * s
	var p := [c + Vector2(-s / 2, -s / 2), c + Vector2(s / 2, -s / 2), c + Vector2(-s / 2, s / 2), c + Vector2(s / 2, s / 2)]
	for i in 3:
		draw_line(p[i], p[i + 1], col, w, true)
	for q in p:
		draw_circle(q, w / 2.0, col)

# Zzz: a new Z every 1.3 s from the top of the head, drifting up and right, growing, fading out
func _zzz(t: float) -> void:
	const EVERY := 1.3
	const LIFE := 3.9
	var start := Vector2(812, 30)   # above the head, in the gap between the ears (never over an ear)
	var first := int(floor((t - LIFE) / EVERY)) + 1
	for i in range(first, int(floor(t / EVERY)) + 1):
		var k := (t - i * EVERY) / LIFE
		if k < 0.0 or k > 1.0:
			continue
		var pos := start + Vector2(70 * k + 10 * sin(k * 5.0 + i), -230 * k)
		var a: float = min(1.0, k / 0.15) * (1.0 - smoothstep(0.65, 1.0, k))
		_z(pos, 36.0 + 34.0 * k, a)

func _draw() -> void:
	var t := _t()
	_zzz(t)
	_bubble(t)
	_ell(Vector2(640, 410), 34, 17, BLUSH)
	_ell(Vector2(940, 398), 30, 16, BLUSH)
	_eye(Vector2(705, 360), 62)
	_eye(Vector2(880, 352), 58)
	var nx := 792.0
	var ny := 400.0
	var nose := _quad(Vector2(nx - 10, ny), Vector2(nx, ny - 7), Vector2(nx + 10, ny))
	nose.append_array(_quad(Vector2(nx + 10, ny), Vector2(nx, ny + 12), Vector2(nx - 10, ny)))
	draw_colored_polygon(nose, Color("e88e92"))
	draw_line(Vector2(nx, ny + 6), Vector2(nx, ny + 14), LINE, 4.0, true)
	draw_polyline(_quad(Vector2(nx, ny + 14), Vector2(nx - 9, ny + 24), Vector2(nx - 18, ny + 16)), LINE, 4.0, true)
	draw_polyline(_quad(Vector2(nx, ny + 14), Vector2(nx + 9, ny + 24), Vector2(nx + 18, ny + 16)), LINE, 4.0, true)
	draw_line(Vector2(652, 392), Vector2(592, 384), WHISKER, 3.0, true)
	draw_line(Vector2(652, 404), Vector2(594, 410), WHISKER, 3.0, true)
	draw_line(Vector2(928, 386), Vector2(980, 376), WHISKER, 3.0, true)
	draw_line(Vector2(928, 398), Vector2(982, 400), WHISKER, 3.0, true)
