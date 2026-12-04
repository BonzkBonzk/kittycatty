@tool
extends Node2D
## Face of the sitting, dozing cat (same look as face.gd), drawn around the nose (0,0).
## Two values are keyed by the animation:
##   lid  0 = eyes open, 1 = closed (the upper lid comes down as a flat line; past 0.88 the eye
##        becomes the sleeping ‿ curve)
##   yawn 0..1 = mouth opening; when yawning the eyes squeeze shut (> <) and the whiskers lift

@export var lid := 0.35:
	set(v):
		lid = v
		queue_redraw()
@export var yawn := 0.0:
	set(v):
		yawn = v
		queue_redraw()

const EYE_DARK := Color("4a2c1a")
const IRIS := Color("9a6030")
const PUPIL := Color("2e1a10")
const BLUSH := Color(0.957, 0.655, 0.643, 0.55)
const LINE := Color("8a4a2a")
const WHISKER := Color("9a5a32")
const MOUTH := Color("6e2a22")
const TONGUE := Color("e8868a")

# ellipse; points above `top` are pushed down onto it (that flat edge is the eyelid)
func _ell(c: Vector2, rx: float, ry: float, col: Color, top := -INF) -> void:
	if c.y + ry <= top + 1.0:
		return
	var pts := PackedVector2Array()
	for i in 40:
		var a := TAU * i / 40.0
		var p := c + Vector2(cos(a) * rx, sin(a) * ry)
		p.y = max(p.y, top)
		pts.append(p)
	draw_colored_polygon(pts, col)

func _quad(a: Vector2, c: Vector2, b: Vector2) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 13:
		var u := i / 12.0
		pts.append(a.lerp(c, u).lerp(c.lerp(b, u), u))
	return pts

func _eye(c: Vector2, rx: float, ry: float, side: float) -> void:
	if yawn > 0.35:
		# squeezed shut: ">" for the left eye, "<" for the right
		var w := rx * 0.9
		var tip := c + Vector2(w * 0.55 * side, 0)
		var a := c + Vector2(-w * 0.55 * side, -ry * 0.42)
		var b := c + Vector2(-w * 0.55 * side, ry * 0.42)
		draw_polyline(PackedVector2Array([a, tip, b]), EYE_DARK, 7.0, true)
		for q in [a, tip, b]:
			draw_circle(q, 3.5, EYE_DARK)
		return
	if lid > 0.88:
		var l := c + Vector2(-rx, ry * 0.35)
		var r := c + Vector2(rx, ry * 0.35)
		draw_polyline(_quad(l, c + Vector2(0, ry * 0.35 + 18), r), EYE_DARK, 7.0, true)
		draw_circle(l, 3.5, EYE_DARK)
		draw_circle(r, 3.5, EYE_DARK)
		return
	var top := c.y - ry + 2.0 * ry * lid
	_ell(c, rx, ry, EYE_DARK, top)
	_ell(c + Vector2(0, ry * 0.18), rx * 0.72, ry * 0.62, IRIS, top + 5.0)
	_ell(c + Vector2(0, ry * 0.25), rx * 0.42, ry * 0.42, PUPIL, top + 5.0)
	var h1 := c + Vector2(-rx * 0.3, -ry * 0.38)
	if h1.y - rx * 0.36 > top:
		_ell(h1, rx * 0.36, rx * 0.36, Color.WHITE)
	var h2 := c + Vector2(rx * 0.32, ry * 0.38)
	if h2.y - rx * 0.15 > top:
		_ell(h2, rx * 0.15, rx * 0.15, Color.WHITE)
	if lid > 0.05:
		# heavy upper lid: a dark line across the eye, slightly wider than it
		var half: float = rx * sqrt(max(0.0, 1.0 - pow((top - c.y) / ry, 2.0))) + 3.0
		draw_polyline(_quad(Vector2(c.x - half, top + 2), Vector2(c.x, top - 3), Vector2(c.x + half, top + 2)), EYE_DARK, 7.0, true)

func _draw() -> void:
	_ell(Vector2(-158, 14), 34, 17, BLUSH)
	_ell(Vector2(147, 2), 30, 16, BLUSH)
	_eye(Vector2(-93, -38), 33, 40, 1.0)
	_eye(Vector2(84, -46), 31, 39, -1.0)
	var nose := _quad(Vector2(-10, 0), Vector2(0, -7), Vector2(10, 0))
	nose.append_array(_quad(Vector2(10, 0), Vector2(0, 12), Vector2(-10, 0)))
	draw_colored_polygon(nose, Color("e88e92"))
	if yawn > 0.04:
		# open mouth hangs from under the nose: dark oval, tongue at the bottom
		var h := 6.0 + 62.0 * yawn
		var w := 20.0 + 16.0 * yawn
		var c := Vector2(0, 12 + h)
		_ell(c, w, h, MOUTH)
		_ell(c + Vector2(0, h * 0.55), w * 0.7, h * 0.38, TONGUE, c.y + h * 0.3)
		var rim := PackedVector2Array()
		for i in 41:
			var a := TAU * i / 40.0
			rim.append(c + Vector2(cos(a) * w, sin(a) * h))
		draw_polyline(rim, LINE, 4.0, true)
	else:
		draw_line(Vector2(0, 6), Vector2(0, 14), LINE, 4.0, true)
		draw_polyline(_quad(Vector2(0, 14), Vector2(-9, 24), Vector2(-18, 16)), LINE, 4.0, true)
		draw_polyline(_quad(Vector2(0, 14), Vector2(9, 24), Vector2(18, 16)), LINE, 4.0, true)
	var up := -14.0 * yawn
	draw_line(Vector2(-146, -6), Vector2(-206, -14 + up), WHISKER, 3.0, true)
	draw_line(Vector2(-146, 6), Vector2(-204, 12 + up * 0.5), WHISKER, 3.0, true)
	draw_line(Vector2(132, -12), Vector2(184, -22 + up), WHISKER, 3.0, true)
	draw_line(Vector2(132, 0), Vector2(186, 2 + up * 0.5), WHISKER, 3.0, true)
