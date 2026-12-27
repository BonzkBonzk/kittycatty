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
##   {"meat": [中间在哪（地上）, 剩多少 1 到 0, 被叼起来多高, 转多少]}   地上的一小块鸡肉（snack.gd）    {"lick": [舌头伸多长, 在哪边]}
##   {"bit": 露出多少 1 到 0}   叼在嘴里的那一口肉，跟着嘴走
##   {"hands": [离开多远 0 到 1, 抱起来多少 0 到 1]}     抱猫的两只手（held.gd）：一只托屁股，一只托胸，猫夹在中间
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
	if _s.has("hands") and _s.hands[0] < 0.98:
		_back.modulate.a = 1.0 - smoothstep(0.80, 0.98, _s.hands[0])
		_hold_back(_s.hands[0], _s.hands[1])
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
	if _s.has("meat") and _s.meat[1] > 0.0:
		_meat(_s.meat[0], _s.meat[1], _s.meat[2], _s.meat[3])
	if _s.get("bit", 0.0) > 0.10:
		_bit(_s.bit)
	if _s.has("lick") and _s.lick[0] > 0.02:
		CatEat.tongue(_front, cat._head_xf() * Transform2D(0.0, CurveCat.NOSE + cat.new_face.get("at", Vector2.ZERO)), _s.lick[0], _s.lick[1])
		_front.draw_set_transform_matrix(Transform2D.IDENTITY)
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
	if _s.has("hands") and _s.hands[0] < 0.98:
		_top.modulate.a = 1.0 - smoothstep(0.80, 0.98, _s.hands[0])
		_hold_front(_s.hands[0], _s.hands[1])
	if _s.has("hand") and _s.hand[1] > 0.02:
		_top.modulate.a = _s.hand[1]
		_hand(_s.hand[0], lerpf(0.8, 1.0, _s.hand[1]), _s.hand[2])

## 抱猫的两只手。猫不知道手长什么样，手只看猫的 mine.hands（托在哪、多大）：以后换成手套，只改下面两个函数
func _seat(off: float, up: float) -> Transform2D:
	var big: float = cat.mine.hands[2]
	return Transform2D(-0.10 * off, Vector2.ONE * big, 0.0, cat.mine.hands[0] + (Vector2(-300, 40) * off + Vector2(-34, 12) * (1.0 - up)) * big)
func _chest(off: float, up: float) -> Transform2D:
	var big: float = cat.mine.hands[2]
	var most := func(m: float, p: Vector2) -> float: return maxf(m, p.x)
	var ahead: float = cat.art.CHEST_PTS.reduce(most, -INF) - cat.art.CHEST_SIT_PTS.reduce(most, -INF)      # 站着时胸口在前面这么多
	return Transform2D(0.10 * off, Vector2.ONE * big, 0.0, cat.mine.hands[1] + Vector2(ahead * cat.fwd, 0) + (Vector2(330, 40) * off + Vector2(6, 40) * (1.0 - up)) * big)

## 手的样子（两只同一套，左右翻）：庭院摸猫那只小手放大（YardHand.shape）——圆手掌、三只短短的手指、大拇指，没有手腕。
## 原点 = 手心托住猫的地方，手指朝上。glove = true：同一只手戴上连指手套
static var glove := false
const GLOVE := Color("fbcfc4")
const GLOVE_LOW := Color("eeaa9d")
const WOOL := Color("fff6ea")

static func _blob(p: Vector2, r: Vector2, turn := 0.0) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in 40:
		out.append(p + (Vector2.from_angle(TAU * i / 40.0) * r).rotated(turn))
	return out

static func _join(list: Array) -> PackedVector2Array:
	var out: PackedVector2Array = list[0]
	for q: PackedVector2Array in list.slice(1):
		out = Geometry2D.merge_polygons(out, q)[0]
	# 交接的角磨圆：胀开再缩回去
	out = Geometry2D.offset_polygon(out, 9.0, Geometry2D.JOIN_ROUND)[0]
	return Geometry2D.offset_polygon(out, -9.0, Geometry2D.JOIN_ROUND)[0]

func _mitt(on: Node2D) -> void:
	var skin := GLOVE if glove else SKIN
	var low := GLOVE_LOW if glove else SKIN_LOW
	var parts := [_blob(Vector2(0, 74), Vector2(118, 82))]
	if glove:
		parts.append_array([_blob(Vector2(10, 14), Vector2(100, 62), 0.05)])
	else:
		parts.append_array([_blob(Vector2(-54, 4), Vector2(38, 54), -0.20), _blob(Vector2(14, -8), Vector2(39, 58)), _blob(Vector2(80, 8), Vector2(37, 53), 0.22)])
	var p := _join(parts)
	on.draw_colored_polygon(p, skin)
	for k in 8:                                    # 影子在手的外边，一层一层淡进来，跟猫身上的一样软
		for q in Geometry2D.intersect_polygons(p, _blob(Vector2(30, 176 + 5.0 * k), Vector2(200, 90), -0.16)):
			on.draw_colored_polygon(q, Color(low, 0.13))
	if not glove:
		for q in [Vector2(-60, -26), Vector2(14, -42), Vector2(88, -22)]:                  # 指尖粉粉的
			for k in 3:
				on.draw_colored_polygon(_blob(q, Vector2(24, 18) * (1.0 - 0.25 * k)), Color(0.96, 0.62, 0.55, 0.10))
		_line(on, _smooth([Vector2(-20, 6), Vector2(-21, 28), Vector2(-17, 48)], false), 4.5)
		_line(on, _smooth([Vector2(48, 6), Vector2(49, 28), Vector2(45, 48)], false), 4.5)
	_line(on, p, 6.0, true)
	if glove:
		var puffs := []                              # 毛茸茸的袖口
		for x in 5:
			puffs.append(_blob(Vector2(-84 + 42.0 * x, 146 + 9.0 * cos((x - 2) * 0.8)), Vector2(32, 31)))
		var c := _join(puffs)
		on.draw_colored_polygon(c, WOOL)
		for q in Geometry2D.intersect_polygons(c, _blob(Vector2(10, 186), Vector2(140, 24))):
			on.draw_colored_polygon(q, Color(0.93, 0.80, 0.68, 0.45))
		_line(on, c, 5.0, true)

## 大拇指：抱住猫的旁边
func _thumb(on: Node2D) -> void:
	var skin := GLOVE if glove else SKIN
	var p := _blob(Vector2(-102, 22), Vector2(37, 66), -0.62)
	on.draw_colored_polygon(p, skin)
	var i := 17                                   # 底下那段不画线，连着手掌
	_line(on, p.slice(i) + p.slice(0, 5), 6.0)

## 两只手掌都在猫的下面、后面，掌心朝上，猫的重量压在上面；托胸那只的大拇指在前面扶着
const SEAT := Vector3(66, 22, 1.44)            # 手掌在哪、转多少
const CHEST := Vector3(-44, 78, 1.22)
func _seat_at(off: float, up: float) -> Transform2D:
	return _seat(off, up) * Transform2D(SEAT.z, Vector2(0.86, 1.32), 0.0, Vector2(SEAT.x, SEAT.y))
func _chest_at(off: float, up: float) -> Transform2D:
	return _chest(off, up) * Transform2D(Vector2(-1, 0), Vector2(0, 1), Vector2(CHEST.x, CHEST.y)) * Transform2D(CHEST.z, Vector2.ZERO)

func _hold_back(off: float, up: float) -> void:
	for t: Transform2D in [_chest_at(off, up), _seat_at(off, up)]:
		_back.draw_set_transform_matrix(t)
		_mitt(_back)
	_back.draw_set_transform(Vector2.ZERO)

func _hold_front(off: float, up: float) -> void:
	_top.draw_set_transform_matrix(_chest_at(off, up))
	_thumb(_top)
	_top.draw_set_transform(Vector2.ZERO)

## 皮肤 + 底下的影子 + 线
func _skin(on: Node2D, shape: PackedVector2Array, low: Array) -> void:
	on.draw_colored_polygon(shape, SKIN)
	for q in Geometry2D.intersect_polygons(shape, _smooth(low)):
		on.draw_colored_polygon(q, SKIN.lerp(SKIN_LOW, 0.55))
	_line(on, shape, 5.0, true)

## 袖口：中间在哪，往哪个方向
func _cuff(on: Node2D, at: Vector2, way: float) -> void:
	var t := Transform2D(way, at)
	on.draw_colored_polygon(t * _smooth([Vector2(-14, -58), Vector2(40, -64), Vector2(78, -62), Vector2(84, 0), Vector2(78, 62), Vector2(40, 64), Vector2(-14, 58), Vector2(-20, 0)]), CUFF)
	_line(on, t * _smooth([Vector2(6, -58), Vector2(0, 0), Vector2(6, 58)], false), 3.5, false, CUFF_LOW)
	_line(on, t * _smooth([Vector2(-14, -58), Vector2(40, -64), Vector2(78, -62), Vector2(84, 0), Vector2(78, 62), Vector2(40, 64), Vector2(-14, 58), Vector2(-20, 0)]), 5.0, true)

## 一小块鸡肉，跟故事里那块一样：圆圆一条，两道纹。从上面一口一口少掉，越来越短
const MEAT := Color("fdeedb")
const MEAT_INK := Color("c98f62")
const MEAT_SKIN := Color("f2b56b")
const MEAT_LINE := Color("dcb78c")
func _bit(left: float) -> void:
	_front.draw_set_transform_matrix(cat._head_xf() * Transform2D(0.0, CurveCat.NOSE + cat.new_face.get("at", Vector2.ZERO)))
	var h := lerpf(9.0, 25.0, left)
	var w := lerpf(10.0, 20.0, left)
	var p := _smooth([Vector2(-w, 41), Vector2(0, 38), Vector2(w, 41), Vector2(w * 0.92, 37 + h * 0.6), Vector2(w * 0.3, 37 + h), Vector2(-w * 0.55, 37 + h * 0.9)])
	_front.draw_colored_polygon(p, MEAT)
	for q in Geometry2D.intersect_polygons(p, PackedVector2Array([Vector2(-60, 37 + h * 0.45), Vector2(60, 37 + h * 0.35), Vector2(60, 100), Vector2(-60, 100)])):
		_front.draw_colored_polygon(q, MEAT_SKIN)
	_line(_front, p, 4.0, true, MEAT_INK)
	_front.draw_set_transform_matrix(Transform2D.IDENTITY)

func _meat(c: Vector2, left: float, high: float, turn: float) -> void:
	var w := lerpf(0.40, 1.0, left)
	if high < 12.0:
		var sh := _oval(c + Vector2(0, -4), Vector2(104.0 * w, 15), 0.0, TAU, 32)
		_front.draw_colored_polygon(sh, Color(0.54, 0.40, 0.29, 0.16))
	_front.draw_set_transform(c - Vector2(0, high), turn, Vector2.ONE * minf(1.0, left * 8.0))
	var h := lerpf(1.08, 1.30, left)
	var p := _smooth([Vector2(-104 * w, -10 * h), Vector2(-88 * w, -34 * h), Vector2(-46 * w, -62 * h), Vector2(6 * w, -80 * h), Vector2(58 * w, -76 * h), Vector2(90 * w, -58 * h), Vector2(84 * w, -30 * h), Vector2(92 * w, -8 * h), Vector2(60 * w, 1), Vector2(-20 * w, 2), Vector2(-84 * w, 1)])
	_front.draw_colored_polygon(p, MEAT)
	for q in Geometry2D.intersect_polygons(p, _smooth([Vector2(-120, -22 * h), Vector2(-40, -14 * h), Vector2(40, -16 * h), Vector2(120, -34 * h), Vector2(120, 30), Vector2(-120, 30)])):
		_front.draw_colored_polygon(q, MEAT.lerp(MEAT_LINE, 0.35))
	# 上面一层金黄的皮，跟饭盘上切片的鸡肉一样
	for q in Geometry2D.intersect_polygons(p, _smooth([Vector2(-140, -120), Vector2(120, -120), Vector2(120, -60 * h), Vector2(62 * w, -62 * h), Vector2(8 * w, -63 * h), Vector2(-42 * w, -44 * h), Vector2(-84 * w, -16 * h), Vector2(-140, 10)])):
		_front.draw_colored_polygon(q, MEAT_SKIN)
	for q in [[-34, -20, 0.8], [8, -28, 1.0], [48, -30, 0.9]]:              # 肉的纹路，斜斜几条
		_line(_front, _smooth([Vector2((q[0] - 16) * w, (q[1] + 14) * h), Vector2((q[0] - 2) * w, q[1] * h), Vector2((q[0] + 14) * w, (q[1] - 14 * q[2]) * h)], false), 3.6, false, MEAT_LINE)
	_line(_front, p, 5.0, true, MEAT_INK)
	_front.draw_set_transform(Vector2.ZERO)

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
