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

func _draw() -> void:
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
