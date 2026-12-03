extends Node2D
## Face drawn in code (same as the web test), in the cat image's pixel coordinates.
## Sits under the Head bone, so it follows head nods. Blinks every ~4.2 s.

var t := 0.0
const EYE_DARK := Color("4a2c1a")
const IRIS := Color("9a6030")
const PUPIL := Color("2e1a10")
const BLUSH := Color(0.957, 0.655, 0.643, 0.55)
const LINE := Color("8a4a2a")
const WHISKER := Color("9a5a32")

func _process(delta: float) -> void:
	t += delta
	queue_redraw()

func _ell(c: Vector2, rx: float, ry: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 40:
		var a := TAU * i / 40.0
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	draw_colored_polygon(pts, col)
	pts.append(pts[0])
	draw_polyline(pts, col, 1.2, true)

func _eye(x: float, y: float, rx: float, ry: float, sy: float) -> void:
	_ell(Vector2(x, y), rx, ry * sy, EYE_DARK)
	if sy < 0.35:
		return
	_ell(Vector2(x, y + ry * 0.18 * sy), rx * 0.72, ry * 0.62 * sy, IRIS)
	_ell(Vector2(x, y + ry * 0.25 * sy), rx * 0.42, ry * 0.42 * sy, PUPIL)
	_ell(Vector2(x - rx * 0.3, y - ry * 0.38 * sy), rx * 0.36, rx * 0.36 * sy, Color.WHITE)
	_ell(Vector2(x + rx * 0.32, y + ry * 0.38 * sy), rx * 0.15, rx * 0.15 * sy, Color.WHITE)

func _quad(a: Vector2, c: Vector2, b: Vector2) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 13:
		var u := i / 12.0
		pts.append(a.lerp(c, u).lerp(c.lerp(b, u), u))
	return pts

func _draw() -> void:
	var bt := fmod(t, 4.2)
	var sy := 1.0
	if bt < 0.09:
		sy = max(0.08, 1.0 - bt / 0.09)
	elif bt < 0.21:
		sy = 0.08 + 0.92 * (bt - 0.09) / 0.12
	_ell(Vector2(600, 352), 34, 17, BLUSH)
	_ell(Vector2(905, 340), 30, 16, BLUSH)
	_eye(665, 300, 33, 40, sy)
	_eye(842, 292, 31, 39, sy)
	# nose
	var nose := _quad(Vector2(748, 338), Vector2(758, 331), Vector2(768, 338))
	nose.append_array(_quad(Vector2(768, 338), Vector2(758, 350), Vector2(748, 338)))
	draw_colored_polygon(nose, Color("e88e92"))
	# mouth
	draw_line(Vector2(758, 344), Vector2(758, 352), LINE, 4.0, true)
	draw_polyline(_quad(Vector2(758, 352), Vector2(749, 362), Vector2(740, 354)), LINE, 4.0, true)
	draw_polyline(_quad(Vector2(758, 352), Vector2(767, 362), Vector2(776, 354)), LINE, 4.0, true)
	# whiskers
	draw_line(Vector2(612, 332), Vector2(552, 324), WHISKER, 3.0, true)
	draw_line(Vector2(612, 344), Vector2(554, 350), WHISKER, 3.0, true)
	draw_line(Vector2(890, 326), Vector2(942, 316), WHISKER, 3.0, true)
	draw_line(Vector2(890, 338), Vector2(944, 340), WHISKER, 3.0, true)
