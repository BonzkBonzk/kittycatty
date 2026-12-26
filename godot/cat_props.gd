class_name CatProps
extends Node2D
## 猫的动作里用到的东西（玩家的手 …），跟曲线猫放在同一个坐标里。动作在 o.props 里说每一格要画什么、在哪；没说的就不画。
## 分两层：back 画在猫后面，front 画在猫前面。这里不记状态，每一格都能单独重画。
##   {"bush": [中间在哪, 歪多少, 多浓]}     猫躲在后面的草丛（hide.gd）
##   {"drops": [头在哪, 秒, 甩多久]}       甩水：水珠从猫后面往两边飞，不挡脸
##   {"box": [中间在哪, 多浓, 盖了多少砂, 掉下来几秒了, 飞起来的砂 [[第几下, 0 到 1], …]]}    猫砂盆（litter.gd），猫站在里面
##   {"dirt": [[在哪, 多大, 多浓, 在头上吗], …]}   身上的脏印子（wash.gd）；在头上的跟着头走
##   {"foam": [[在哪, 多大, 在头上吗], …]}        泡泡堆     {"cloth": [在哪, 多浓, 转多少]}   擦身的海绵
##   {"drip": [[在哪, 滑了多远, 多浓, 在头上吗], …]}   毛上滑下来的水珠
##   {"hand": [指尖在哪, 多浓（0 = 没有）, 转多少]}

const INK := Color("d39a78")            # 跟 cat_fx.gd 同一支浅棕彩铅
const SKIN := Color("fbdcc6")
const SKIN_LOW := Color("f3c3a8")
const CUFF := Color("bfdcea")
const CUFF_LOW := Color("a3c8dc")

const BLUE := Color("b9def2")            # 跟 cat_fx.gd 的泡泡同一种蓝
const BLUE_INK := Color("7fb6d6")

const DIRT := Color("b08259")
const FOAM := Color("fdfeff")
const CLOTH := Color("cfe6f0")

static var BUSH: Texture2D          # 矮的那丛，盖得住小猫的身体，露得出眼睛
static var BUSH_SHADE: Texture2D
const BUSH_SIZE := Vector2(1090, 398)
const BUSH_FOOT := 752.0

var cat: CurveCat
var _s := {}
var _back: Node2D
var _front: Node2D
var _top: Node2D            # 玩家手里的东西，有自己的浓淡

static func beside(c: CurveCat) -> CatProps:
	var p := CatProps.new()
	p.cat = c
	c.add_sibling(p)
	return p

func _ready() -> void:
	_back = Node2D.new()
	cat.add_sibling(_back)
	cat.get_parent().move_child(_back, cat.get_index())
	tree_exited.connect(_back.queue_free)
	_back.draw.connect(_draw_back)
	_front = Node2D.new()
	add_child(_front)
	_front.draw.connect(_draw_front)
	_top = Node2D.new()
	add_child(_top)
	_top.draw.connect(_draw_top)

func show_props(s: Dictionary) -> void:
	if s.is_empty() and _s.is_empty():
		return
	if s.has("dirt") and not _s.has("dirt"):
		head_at_rest()
	_s = s
	visible = not s.is_empty()
	transform = cat.transform
	position.y -= cat.sunk * cat.scale.y
	_back.transform = transform
	_back.visible = visible
	_back.queue_redraw()
	_front.queue_redraw()
	_top.queue_redraw()

func _draw_back() -> void:
	if _s.has("box"):
		_back.modulate.a = _s.box[1]
		_box_back(_s.box)
	else:
		_back.modulate.a = 1.0
	if _s.has("drops"):
		_drops(_s.drops[0], _s.drops[1], _s.drops[2])

## 每一滴的出发时间、方向是固定的（看第几滴），所以每一格都能重画
func _drops(at_head: Vector2, t: float, long: float) -> void:
	for i in 34:
		var born := long * i / 34.0
		var u := (t - born) / 0.62
		if u <= 0.0 or u >= 1.0:
			continue
		var side := -1.0 if i % 2 else 1.0
		var back := smoothstep(0.25, 1.0, born / long)                 # 先从头飞出去，后来从身体、屁股
		var r1 := fposmod(i * 0.618, 1.0)
		var r2 := fposmod(i * 0.377, 1.0)
		var from := at_head + Vector2(0.0, -40.0).lerp(Vector2(-190.0, 130.0), back) + Vector2(side * lerpf(190.0, 230.0, back), lerpf(-130.0, 60.0, r1))      # 从轮廓外面飞出去，不挡脸
		var v := Vector2(side * lerpf(260.0, 560.0, r2), lerpf(-430.0, -120.0, r1)) * lerpf(1.0, 0.8, back)
		var s := u * 0.62
		var at := from + v * s + Vector2(0, 620.0 * s * s)
		var go := v + Vector2(0, 1240.0 * s)
		var r := lerpf(14.0, 24.0, r2) * (1.0 - 0.5 * u)
		var a := smoothstep(0.0, 0.08, u) * (1.0 - smoothstep(0.7, 1.0, u))
		_back.draw_set_transform(at, go.angle())
		var p := PackedVector2Array()
		for k in 21:                       # 水滴：前面圆、后面尖
			var g := TAU * k / 20.0
			p.append(Vector2(cos(g) * r * (1.0 if cos(g) > 0.0 else 1.9), sin(g) * r * (1.0 if cos(g) > 0.0 else 1.0 + 0.75 * cos(g))))
		_back.draw_colored_polygon(p.slice(0, 20), Color(BLUE, a))
		_back.draw_polyline(p, Color(BLUE_INK, a), 3.0, true)
		_back.draw_circle(Vector2(r * 0.3, -r * 0.3), r * 0.22, Color(1, 1, 1, a), true, -1.0, true)
	_back.draw_set_transform(Vector2.ZERO)

func _draw_front() -> void:
	_front.modulate.a = 1.0
	if _s.has("box"):
		_front.modulate.a = _s.box[1]
		_box_front(_s.box)
	if _s.has("bush") and _s.bush[2] > 0.0:
		if not BUSH:                      # 要用才读：没有草丛图的那几份网页（play/、铲屎）也开得了
			BUSH = load("res://art/yard/back_low3.png")
			BUSH_SHADE = load("res://art/yard/bush2_s.png")
		_front.modulate.a = _s.bush[2]
		_front.draw_set_transform(Vector2(_s.bush[0], BUSH_FOOT), 0.0)
		_front.draw_texture_rect(BUSH_SHADE, Rect2(-530, -44, 1060, 70), false)
		_front.draw_set_transform_matrix(Transform2D(Vector2(1, 0), Vector2(-_s.bush[1], 1), Vector2(_s.bush[0], BUSH_FOOT)))      # 摇：底下不动，上面歪
		_front.draw_texture_rect(BUSH, Rect2(-BUSH_SIZE.x / 2.0, -BUSH_SIZE.y, BUSH_SIZE.x, BUSH_SIZE.y), false)
		_front.draw_set_transform(Vector2.ZERO)
	for q in _s.get("dirt", []):
		if q[2] > 0.01:
			_dirt(_on(q[0], q[3]), q[1], q[2])
	for q in _s.get("foam", []):
		if q[1] > 1.0:
			_foam(_on(q[0], q[2]), q[1])
	for q in _s.get("drip", []):
		if q[2] > 0.02:
			_drip(_on(q[0], q[3]) + Vector2(0, q[1]), q[2])

func _draw_top() -> void:
	if _s.has("cloth") and _s.cloth[1] > 0.02:
		_top.modulate.a = _s.cloth[1]
		_cloth(_s.cloth[0], _s.cloth[2])
	if _s.has("hand") and _s.hand[1] > 0.02:
		_top.modulate.a = _s.hand[1]
		_hand(_s.hand[0], lerpf(0.8, 1.0, _s.hand[1]), _s.hand[2])

## 挂在毛上、慢慢滑下来的水珠
func _drip(c: Vector2, a: float) -> void:
	var p := _smooth([Vector2(0, -17), Vector2(7, -2), Vector2(9, 7), Vector2(0, 15), Vector2(-9, 7), Vector2(-7, -2)])
	for i in p.size():
		p[i] += c
	_front.draw_colored_polygon(p, Color(BLUE, a))
	_front.draw_polyline(p + PackedVector2Array([p[0]]), Color(BLUE_INK, a), 3.0, true)
	_front.draw_circle(c + Vector2(-3, 4), 2.6, Color(1, 1, 1, a), true, -1.0, true)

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
	_top.draw_set_transform(tip, turn, Vector2.ONE * size)
	var cuff := _smooth([Vector2(222, -40), Vector2(262, -47), Vector2(268, 8), Vector2(262, 66), Vector2(222, 62), Vector2(216, 10)])
	var palm := _smooth([Vector2(0, 0), Vector2(9, -15), Vector2(32, -19), Vector2(80, -20), Vector2(126, -32), Vector2(176, -36), Vector2(226, -30), Vector2(236, 10),
		Vector2(226, 50), Vector2(178, 62), Vector2(140, 66), Vector2(112, 58), Vector2(98, 42), Vector2(92, 24), Vector2(62, 17), Vector2(26, 18), Vector2(6, 13)])
	_top.draw_colored_polygon(palm, SKIN)
	for q in Geometry2D.intersect_polygons(palm, _smooth([Vector2(90, 24), Vector2(150, 36), Vector2(240, 34), Vector2(240, 80), Vector2(90, 80)])):
		_top.draw_colored_polygon(q, SKIN.lerp(SKIN_LOW, 0.55))
	_line(_top, palm, 5.0, true)
	_line(_top, _smooth([Vector2(92, 24), Vector2(116, 18), Vector2(138, 24)], false), 4.0)          # 收起来的手指
	_line(_top, _smooth([Vector2(104, 44), Vector2(126, 40), Vector2(144, 46)], false), 4.0)
	_line(_top, _smooth([Vector2(130, -14), Vector2(112, 2), Vector2(94, 6)], false), 4.0)            # 大拇指
	_top.draw_colored_polygon(cuff, CUFF)
	_line(_top, _smooth([Vector2(236, -38), Vector2(232, 10), Vector2(236, 58)], false), 3.5, false, CUFF_LOW)
	_line(_top, cuff, 5.0, true)
	_top.draw_set_transform(Vector2.ZERO)

## 坐着、头摆正时的位置 → 现在的位置（在头上的东西跟着头走）
var _head0 := Transform2D.IDENTITY
func _on(p: Vector2, head: bool) -> Vector2:
	return cat._head_xf() * (_head0.affine_inverse() * p) if head else p

func head_at_rest() -> void:
	var r := cat.head_rot
	var f := cat.head_off
	cat.head_rot = 0.0
	cat.head_off = Vector2.ZERO
	_head0 = cat._head_xf()
	cat.head_rot = r
	cat.head_off = f

## 一块脏：边是糊的，形状不圆
func _dirt(c: Vector2, r: float, a: float) -> void:
	for i in 7:
		var p := PackedVector2Array()
		for k in 28:
			var g := TAU * k / 28.0
			p.append(c + Vector2.from_angle(g) * Vector2(1.3, 0.78) * r * (1.12 - i * 0.12) * (1.0 + 0.07 * sin(2.0 * g + r) + 0.04 * sin(3.0 * g + 2.0 * r)))
		_front.draw_colored_polygon(p, Color(DIRT, a * 0.11))

## 一堆泡泡
const FOAM_PARTS := [[-0.62, 0.10, 0.44], [0.60, 0.12, 0.42], [-0.28, -0.32, 0.46], [0.30, -0.36, 0.44], [0.0, 0.10, 0.60], [0.02, -0.72, 0.30]]
func _foam(c: Vector2, r: float) -> void:
	for q in FOAM_PARTS:
		_front.draw_circle(c + Vector2(q[0], q[1]) * r, q[2] * r + 4.0, BLUE_INK.lerp(FOAM, 0.35), true, -1.0, true)
	for q in FOAM_PARTS:
		_front.draw_circle(c + Vector2(q[0], q[1]) * r, q[2] * r, BLUE.lerp(FOAM, 0.62), true, -1.0, true)
	for q in FOAM_PARTS:
		_front.draw_circle(c + Vector2(q[0] - 0.06, q[1] - 0.08) * r, q[2] * r * 0.80, FOAM, true, -1.0, true)

## 洗澡的海绵：厚厚一块，有小洞
const PORES := [[-44, -16, 6], [-18, -26, 4], [8, -14, 7], [38, -22, 5], [54, -4, 4], [-30, 4, 4], [26, 6, 4]]
func _cloth(c: Vector2, turn: float) -> void:
	_top.draw_set_transform(c, turn, Vector2.ONE * 0.92)
	var p := _smooth([Vector2(-62, -40), Vector2(-20, -46), Vector2(30, -43), Vector2(66, -36), Vector2(76, -6), Vector2(70, 34), Vector2(30, 46), Vector2(-26, 46), Vector2(-70, 36), Vector2(-77, -4)])
	_top.draw_colored_polygon(p, CLOTH)
	for q in Geometry2D.intersect_polygons(p, _smooth([Vector2(-90, 12), Vector2(-40, 20), Vector2(30, 21), Vector2(90, 10), Vector2(90, 70), Vector2(-90, 70)])):
		_top.draw_colored_polygon(q, CLOTH.lerp(CUFF_LOW, 0.55))
	for q in PORES:
		_top.draw_circle(Vector2(q[0], q[1]), q[2], CUFF_LOW, true, -1.0, true)
	_line(_top, p, 5.0, true, CUFF_LOW.lerp(INK, 0.45))
	_top.draw_set_transform(Vector2.ZERO)

## 猫砂盆：跟庭院那个一样，蜜桃色的椭圆盆。后面的边和砂画在猫后面，前面的边画在猫前面
const BOX := Color("f3c5a9")
const BOX_LOW := Color("e6ac8c")
const BOX_LIP := Color("f9d8c3")
const SAND := Color("f3dfc0")
const SAND_LOW := Color("e2c79f")
const POO := Color("a9805f")
const BOX_Y := 636.0                     # 盆口的中间多高
const BOX_R := Vector2(465, 74)
const BOX_H := 104.0

func _oval(c: Vector2, r: Vector2, a := 0.0, b := TAU, n := 72) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in n + 1:
		var g := lerpf(a, b, i / float(n))
		p.append(c + Vector2(signf(cos(g)) * pow(absf(cos(g)), 0.72), signf(sin(g)) * pow(absf(sin(g)), 0.88)) * r)
	return p

## 两条线中间涂满（点数一样多）
func _between(on: Node2D, a: PackedVector2Array, b: PackedVector2Array, col: Color) -> void:
	for i in a.size() - 1:
		for t in [[a[i], a[i + 1], b[i]], [a[i + 1], b[i + 1], b[i]]]:
			if absf((t[1] - t[0]).cross(t[2] - t[0])) > 0.01:
				on.draw_primitive(PackedVector2Array(t), PackedColorArray([col, col, col]), PackedVector2Array())

func _box_back(q: Array) -> void:
	var c := Vector2(q[0], BOX_Y)
	var rim := _oval(c, BOX_R)
	_back.draw_colored_polygon(rim, BOX_LIP)
	_line(_back, rim, 5.0, true)
	var sand := _oval(c + Vector2(0, 5), BOX_R - Vector2(26, 13))
	_back.draw_colored_polygon(sand, SAND)
	for i in 5:                          # 里面靠后的地方有一点影子
		var top := _oval(c + Vector2(0, 5), BOX_R - Vector2(26, 13), PI, TAU)
		var low := _oval(c + Vector2(0, 5 + 5.0 * (i + 1)), BOX_R - Vector2(26, 13), PI, TAU)
		_between(_back, top, low, Color(SAND_LOW, 0.16))
	_line(_back, sand, 3.0, true, INK.lerp(SAND_LOW, 0.5))
	for i in 26:
		var g := i * 2.4
		_back.draw_circle(c + Vector2(cos(g) * 0.84, sin(g) * 0.7) * (BOX_R - Vector2(26, 13)) * sqrt((i + 0.5) / 26.0) + Vector2(0, 5), 3.0 + i % 3, Color(SAND_LOW, 0.8), true, -1.0, true)
	if q[3] < 90.0:                      # 掉下来的，和盖上去的砂
		var at := Vector2(q[0] - 222.0, BOX_Y + 26.0 - 34.0 * pow(1.0 - minf(q[3] / 0.16, 1.0), 2.0))
		for k in [[Vector2(0, 0), Vector2(34, 15)], [Vector2(3, -14), Vector2(24, 13)], [Vector2(-1, -27), Vector2(12, 10)]]:
			var p := _oval(at + k[0], k[1], 0.0, TAU, 28)
			_back.draw_colored_polygon(p, POO)
			_line(_back, p, 3.5, true, POO.darkened(0.25))
		if q[2] > 0.0:
			var h: float = 52.0 * q[2]
			var m := _smooth([Vector2(-78, 12), Vector2(-46, 4 - h * 0.65), Vector2(0, 2 - h), Vector2(48, 4 - h * 0.6), Vector2(80, 12), Vector2(0, 22)])
			for i in m.size():
				m[i] += Vector2(q[0] - 222.0, BOX_Y + 26.0)
			_back.draw_colored_polygon(m, SAND.lerp(SAND_LOW, 0.75))
			_line(_back, m, 3.5, true, INK.lerp(SAND_LOW, 0.15))

func _box_front(q: Array) -> void:
	var c := Vector2(q[0], BOX_Y)
	for s in q[4]:                       # 飞起来的砂：每一颗的方向、快慢、大小各不相同（看第几颗，所以每一格都能重画）
		for i in 11:
			var r: Array[float] = []
			for k in 4:
				r.append(fposmod(sin(i * 12.99 + k * 78.2 + s[0] * 37.7) * 4375.8, 1.0))
			var u: float = s[1] * 0.45 - 0.06 * r[3]
			if u <= 0.0:
				continue
			var at := c + Vector2(60.0 + 50.0 * r[2], 24) + Vector2(lerpf(-150.0, -1150.0, r[0]), lerpf(-260.0, -900.0, r[1])) * u + Vector2(0, 1900.0 * u * u)
			if at.y > c.y + 40.0:
				continue
			var big := lerpf(6.0, 11.0, r[2])
			_front.draw_circle(at, big + 2.0, INK.lerp(SAND_LOW, 0.45), true, -1.0, true)
			_front.draw_circle(at, big, SAND_LOW, true, -1.0, true)
	# 前面的盆壁：盆口的前半圈往下
	var lip := _oval(c, BOX_R, 0.0, PI)
	var base := _oval(c + Vector2(0, BOX_H), BOX_R - Vector2(46, 22), 0.0, PI)
	_between(_front, lip, base, BOX)
	for i in 6:                          # 底下深一点
		var k := 0.10 + 0.09 * i
		var low := PackedVector2Array()
		for j in base.size():
			low.append(base[j].lerp(lip[j], k))
		_between(_front, low, base, Color(BOX_LOW, 0.15))
	var inner := _oval(c + Vector2(0, 5), BOX_R - Vector2(26, 13), 0.0, PI)      # 盆口的前边：猫的脚在它后面
	_between(_front, lip, inner, BOX_LIP)
	_line(_front, inner, 3.0, false, INK.lerp(SAND_LOW, 0.5))
	_line(_front, lip, 4.5)
	_line(_front, PackedVector2Array([lip[0]]) + base + PackedVector2Array([lip[lip.size() - 1]]), 5.0)
	for k in [[0, 0, 17], [-20, -19, 7], [-7, -28, 7], [9, -28, 7], [22, -18, 7]]:       # 猫掌印
		_front.draw_circle(c + Vector2(k[0], 134 + k[1] * 0.8), k[2] * 0.85, Color(BOX_LIP, 0.95), true, -1.0, true)
