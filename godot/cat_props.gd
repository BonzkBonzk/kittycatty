class_name CatProps
extends Node2D
## 猫的动作里用到的东西（玩家的手 …），跟曲线猫放在同一个坐标里。动作在 o.props 里说每一格要画什么、在哪；没说的就不画。
## 分两层：back 画在猫后面，front 画在猫前面。这里不记状态，每一格都能单独重画。
##   {"bush": [中间在哪, 歪多少, 多浓]}     猫躲在后面的草丛（hide.gd）
##   {"hand": [指尖在哪, 多浓（0 = 没有）, 转多少]}

const INK := Color("d39a78")            # 跟 cat_fx.gd 同一支浅棕彩铅
const SKIN := Color("fbdcc6")
const SKIN_LOW := Color("f3c3a8")
const CUFF := Color("bfdcea")
const CUFF_LOW := Color("a3c8dc")

const BUSH: Texture2D = preload("res://art/yard/back_low3.png")          # 矮的那丛，盖得住小猫的身体，露得出眼睛
const BUSH_SHADE: Texture2D = preload("res://art/yard/bush2_s.png")
const BUSH_SIZE := Vector2(1090, 398)
const BUSH_FOOT := 752.0

var cat: CurveCat
var _s := {}
var _back: Node2D
var _front: Node2D

static func beside(c: CurveCat) -> CatProps:
	var p := CatProps.new()
	p.cat = c
	c.add_sibling(p)
	return p

func _ready() -> void:
	_back = Node2D.new()
	_back.z_index = -1
	add_child(_back)
	_back.draw.connect(_draw_back)
	_front = Node2D.new()
	add_child(_front)
	_front.draw.connect(_draw_front)

func show_props(s: Dictionary) -> void:
	if s.is_empty() and _s.is_empty():
		return
	_s = s
	visible = not s.is_empty()
	transform = cat.transform
	position.y -= cat.sunk * cat.scale.y
	_back.queue_redraw()
	_front.queue_redraw()

func _draw_back() -> void:
	pass

func _draw_front() -> void:
	_front.modulate.a = 1.0
	if _s.has("bush") and _s.bush[2] > 0.0:
		_front.modulate.a = _s.bush[2]
		_front.draw_set_transform(Vector2(_s.bush[0], BUSH_FOOT), 0.0)
		_front.draw_texture_rect(BUSH_SHADE, Rect2(-530, -44, 1060, 70), false)
		_front.draw_set_transform_matrix(Transform2D(Vector2(1, 0), Vector2(-_s.bush[1], 1), Vector2(_s.bush[0], BUSH_FOOT)))      # 摇：底下不动，上面歪
		_front.draw_texture_rect(BUSH, Rect2(-BUSH_SIZE.x / 2.0, -BUSH_SIZE.y, BUSH_SIZE.x, BUSH_SIZE.y), false)
		_front.draw_set_transform(Vector2.ZERO)
	if _s.has("hand") and _s.hand[1] > 0.02:
		_front.modulate.a = _s.hand[1]
		_hand(_s.hand[0], lerpf(0.8, 1.0, _s.hand[1]), _s.hand[2])

func _smooth(p: Array, closed := true) -> PackedVector2Array:
	var o := PackedVector2Array()
	var n := p.size()
	for i in n if closed else n - 1:
		var a: Vector2 = p[posmod(i - 1, n)] if closed or i > 0 else p[0]
		var d: Vector2 = p[(i + 2) % n] if closed or i + 2 < n else p[n - 1]
		for j in 8:
			o.append((p[i] as Vector2).cubic_interpolate(p[(i + 1) % n], a, d, j / 8.0))
	if not closed:
		o.append(p[n - 1])
	return o

func _line(on: Node2D, p: PackedVector2Array, w: float, closed := false, col := INK) -> void:
	var q := p.duplicate()
	if closed:
		q.append(p[0])
		q.append(p[1])
	on.draw_polyline(q, Color(col, 0.35), w * 1.7, true)
	on.draw_polyline(q, col, w, true)

## 玩家的手：食指往左伸出来，其他手指收着。原点 = 指尖，画的时候往右边长
func _hand(tip: Vector2, size: float, turn: float) -> void:
	_front.draw_set_transform(tip, turn, Vector2.ONE * size)
	var cuff := _smooth([Vector2(222, -40), Vector2(262, -47), Vector2(268, 8), Vector2(262, 66), Vector2(222, 62), Vector2(216, 10)])
	var palm := _smooth([Vector2(0, 0), Vector2(9, -15), Vector2(32, -19), Vector2(80, -20), Vector2(126, -32), Vector2(176, -36), Vector2(226, -30), Vector2(236, 10),
		Vector2(226, 50), Vector2(178, 62), Vector2(140, 66), Vector2(112, 58), Vector2(98, 42), Vector2(92, 24), Vector2(62, 17), Vector2(26, 18), Vector2(6, 13)])
	_front.draw_colored_polygon(palm, SKIN)
	for q in Geometry2D.intersect_polygons(palm, _smooth([Vector2(90, 24), Vector2(150, 36), Vector2(240, 34), Vector2(240, 80), Vector2(90, 80)])):
		_front.draw_colored_polygon(q, SKIN.lerp(SKIN_LOW, 0.55))
	_line(_front, palm, 5.0, true)
	_line(_front, _smooth([Vector2(92, 24), Vector2(116, 18), Vector2(138, 24)], false), 4.0)          # 收起来的手指
	_line(_front, _smooth([Vector2(104, 44), Vector2(126, 40), Vector2(144, 46)], false), 4.0)
	_line(_front, _smooth([Vector2(130, -14), Vector2(112, 2), Vector2(94, 6)], false), 4.0)            # 大拇指
	_front.draw_colored_polygon(cuff, CUFF)
	_line(_front, _smooth([Vector2(236, -38), Vector2(232, 10), Vector2(236, 58)], false), 3.5, false, CUFF_LOW)
	_line(_front, cuff, 5.0, true)
	_front.draw_set_transform(Vector2.ZERO)
