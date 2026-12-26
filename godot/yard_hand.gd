class_name YardHand
extends Node2D
## 摸猫时的小手：圆圆的、半透明，跟着手指走，只在摸到猫的时候出现，放开就淡掉。
## 真的手指会挡住画面，所以小手的指尖露在手指上面一点；摸到哪里照小手的指尖算（tip）。这一层用萤幕的坐标，猫动它也不跟着歪。

const UP := 34.0                 # 指尖比手指高多少（点）
const INK := Color("a9745f")
const SKIN := Color("fff3e6")
var a := 0.0                     # 现在多浓
var _size := 1.0
var _lean := 0.0
static var _shape: PackedVector2Array = []

## 手指在 p：指尖在哪里
static func tip(p: Vector2, unit: float) -> Vector2:
	return p - Vector2(0, UP * unit)

## 每一格叫一次。at = 指尖在萤幕哪里，on = 正在摸，shy = 猫不喜欢，手停住、缩一点
func live(d: float, at: Vector2, on: bool, shy: bool, unit: float) -> void:
	if on and a < 0.02:
		position = at                                  # 从手指那里出现，不从上次的地方飞过来
	var step := at - position
	if on and not shy:
		position = position.lerp(at, 1.0 - exp(-d * 28.0))
		_lean = lerpf(_lean, clampf(step.x / (60.0 * unit), -1.0, 1.0) * 0.22, 1.0 - exp(-d * 9.0))
	else:
		_lean = lerpf(_lean, 0.0, 1.0 - exp(-d * 9.0))
	a = move_toward(a, 1.0 if on else 0.0, d * (7.0 if on else 3.2))
	_size = lerpf(_size, 0.86 if shy else 1.0, 1.0 - exp(-d * 12.0))
	scale = Vector2.ONE * unit * _size * (0.85 + 0.15 * a)
	rotation = _lean
	visible = a > 0.0
	if visible:
		queue_redraw()

static func _round(p: Vector2, r: Vector2, turn := 0.0) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in 28:
		out.append(p + (Vector2.from_angle(TAU * i / 28.0) * r).rotated(turn))
	return out

## 原点 = 中间两只手指的指尖
static func shape() -> PackedVector2Array:
	if _shape.is_empty():
		_shape = _round(Vector2(0, 34), Vector2(24, 21))
		for f: PackedVector2Array in [_round(Vector2(-13.5, 16), Vector2(8.8, 13), -0.2), _round(Vector2(0, 12), Vector2(9.2, 13.5)),
				_round(Vector2(13.5, 16), Vector2(8.8, 13), 0.2), _round(Vector2(-24, 33), Vector2(8, 11.5), -0.8)]:
			_shape = Geometry2D.merge_polygons(_shape, f)[0]
	return _shape

func _draw() -> void:
	var s := shape()
	draw_colored_polygon(s, Color(SKIN, 0.5 * a))
	var line := s.duplicate()
	line.append(s[0])
	draw_polyline(line, Color(INK, 0.7 * a), 1.7, true)
