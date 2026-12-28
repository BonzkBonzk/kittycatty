class_name CatEat
extends Node2D
## 吃饭时多出来的东西：盆、猫粮、低头趴着的身体。跟曲线猫（curve_cat.gd）放在同一个坐标里，动作（cat_actions/eat.gd）每一格说要画成怎样。
## 头和脸就是坐着那只猫的头（同一张图、同一个位置算法），所以低头时不会变成另一只猫；只有身体在头往下冲得最快时换成趴着的图。
## 由后到前：身体 → 盆的后沿 → 头和脸 → 盆的前面 → 猫粮 → 舌头、碎屑。头夹在盆的前后中间，嘴才埋得进去。
## 小猫（BODY 的 eat 有东西）：本来就矮，坐着把头伸过去就够得到，所以身体还是曲线猫自己画（curve_cat.gd 的 hunch），这里只画盆和头；盆小一号。
## 图从哪里来：tools/curve/eat/（body.py 身体，levels.py 盆和猫粮）。换身形时，这张身体图和盆还只有中猫的。

const DIR := "res://art/eat/"
## 每张图在猫的坐标里的位置
const AT := {
	"eat_body": Rect2(-381.38, 258.8, 954.27, 627.0),
	"floor": Rect2(901.1, 898.4, 95.5, 81.7), "back": Rect2(425.6, 653.3, 487.3, 147.2), "bowl": Rect2(404.0, 734.3, 528.2, 217.1),
	"food0": Rect2(451.3, 606.3, 437.0, 242.7), "food1": Rect2(451.3, 621.9, 437.0, 227.0), "food2": Rect2(451.3, 623.8, 437.0, 225.1),
	"food3": Rect2(451.3, 626.7, 437.0, 222.3), "food4": Rect2(451.3, 628.6, 437.0, 210.9), "food5": Rect2(451.3, 645.7, 437.0, 193.8),
	"food6": Rect2(472.2, 645.7, 390.9, 154.8), "food7": Rect2(472.2, 649.0, 390.9, 151.5), "food8": Rect2(472.2, 657.6, 390.9, 143.0),
	"food9": Rect2(472.2, 669.4, 390.9, 131.1), "food10": Rect2(472.2, 680.8, 390.9, 119.7), "food11": Rect2(472.2, 685.6, 390.9, 114.9),
	"food12": Rect2(472.2, 693.7, 390.9, 106.9), "food13": Rect2(472.2, 699.4, 390.9, 101.2), "food14": Rect2(472.2, 700.3, 390.9, 100.2),
	"food15": Rect2(472.2, 700.3, 390.9, 100.2), "food16": Rect2(472.2, 719.3, 390.9, 81.2), "food17": Rect2(472.2, 723.1, 390.9, 77.4),
	"food18": Rect2(472.2, 733.1, 390.9, 67.5), "food19": Rect2(472.2, 733.1, 390.9, 67.5), "food20": Rect2(472.2, 733.1, 390.9, 67.5),
	"food21": Rect2(472.2, 733.1, 390.9, 67.5), "food22": Rect2(472.2, 733.1, 390.9, 67.5), "food23": Rect2(472.2, 733.1, 390.9, 67.5),
	"food24": Rect2(589.0, 737.4, 147.7, 57.5)}
const LEVELS := 25                      # food0 = 堆成小山 … food12 = 半盆 … food24 = 空（剩一点碎屑）。同一堆，每层只少约 4 颗
const PAW := Vector2(243, 863)          # 前脚踩着不动，身体绕着这里拉宽、压低
const TAIL := Vector2(-120, 745)        # 尾巴根
const D := CatFace.D
const FOOT := Vector2(668, 923)         # 盆底中间
## 趴着的图的外框：从 MID 往外，每个角度多远（从正下方开始，顺时针转一圈；尾巴不算）
const MID := Vector2(110, 640)
const EDGE: Array[float] = [221.0, 220.5, 220.5, 221.5, 222.5, 223.5, 226.0, 227.5, 232.0, 233.5, 238.5, 236.0, 240.0, 235.5, 240.5, 238.0, 239.0, 240.0, 241.0, 242.0, 243.0, 244.0, 245.0, 246.0, 247.0, 248.0, 249.0, 250.0, 254.0, 256.0, 258.0, 260.0, 263.0, 265.0, 268.5, 273.5, 276.5, 282.5, 287.0, 289.5, 298.5, 304.0, 305.5, 315.0, 320.5, 326.5, 336.5, 343.5, 349.0, 353.5, 362.5, 369.0, 380.0, 387.0, 391.5, 402.5, 408.0, 416.0, 423.0, 426.0, 430.0, 433.0, 435.5, 438.5, 438.5, 439.0, 435.0, 432.0, 426.0, 416.5, 408.5, 397.0, 386.0, 377.0, 366.0, 359.5, 353.0, 348.0, 344.0, 344.0, 351.0, 357.5, 358.0, 344.5, 327.0, 307.5, 284.5, 252.0, 216.5, 221.0, 227.0, 227.0, 227.0, 225.5, 224.5, 223.0]
const SHOULDER := Vector2(210, 300)     # 坐着时藏在头后面的肩膀：头往前走，露出来的背是顺着往头上去的，不会塌一块
const LEG: Array[Vector2] = [Vector2(388, 725), Vector2(384, 800)]          # 坐着时近的前脚的前缘
const TAIL_SIT := Vector2(-15, 9)         # 坐着时尾巴差多少
const FRONT := 5.27                     # 胸口的线到这里为止，再下去是前脚

var cat: CurveCat
var _s := {}
var _own := {}                          # 不换趴着的图的身形：cat.mine.eat
var _put := Transform2D.IDENTITY        # 盆放在哪、多大
var _body: Node2D
var _head: Node2D
var _face: CatFace
var _shade: Node2D
var _crumbs: Sprite2D
var _water: Node2D                      # 喝水（drink.gd）：盆里是水，没有猫粮
var ground_shade: Node2D                # 盆在地上的影子，庭院晚上不跟猫一起提亮
var _food: Array[Sprite2D] = []
var _top: Node2D
var _tex := {}
var _dish: Array[Sprite2D] = []
var stays := false                      # 庭院：盆本来就摆在地上，吃之前、吃完都不长出来、不缩回去、不淡掉

## 放在猫的后面一个位置（画在猫上面）
static func beside(c: CurveCat) -> CatEat:
	var e := CatEat.new()
	e.cat = c
	c.add_sibling(e)
	return e

func _ready() -> void:
	visible = false
	_own = cat.mine.eat
	if not _own.is_empty():
		_put = Transform2D(0.0, Vector2.ONE * _own.bowl_size, 0.0, _own.bowl) * Transform2D(0.0, -FOOT)
	for n in ["eat_body", "eat_chest", "bite"]:
		_tex[n] = load(DIR + n + ".png")
	ground_shade = _painter(_draw_ground)
	_body = _painter(_draw_body)
	_crumbs = _sprite("floor")
	_sprite("back")
	var last := _sprite("food%d" % (LEVELS - 1))                 # 剩的碎屑在盆底，头伸进去时会被头挡住
	_water = _painter(_draw_water)
	_head = _painter(_draw_head)
	_face = CatFace.new()
	add_child(_face)
	_shade = _painter(_draw_shade)
	_sprite("bowl")
	for i in LEVELS - 1:
		_food.append(_sprite("food%d" % i))
	_food.append(last)
	_top = _painter(_draw_top)

## 盆在地上的影子
func _draw_ground() -> void:
	for k in 8:
		var pts := PackedVector2Array()
		for i in 48:
			pts.append(_put * (FOOT + Vector2.from_angle(TAU * i / 48.0) * Vector2(285.0 - k * 9.0, 48.0 - k * 4.0)))
		ground_shade.draw_colored_polygon(pts, Color(0.66, 0.5, 0.42, 0.028))

func _painter(f: Callable) -> Node2D:
	var n := Node2D.new()
	add_child(n)
	n.draw.connect(f)
	return n

func _sprite(id: String) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load(DIR + id + ".png")
	s.centered = false
	s.position = _put * AT[id].position
	s.scale = AT[id].size / s.texture.get_size() * _put.get_scale()
	add_child(s)
	_dish.append(s)
	return s

## 猫从另一边吃，整只连盆翻过来；盆和猫粮再翻回去，才跟地上那个一样
func turn_dish(on: bool) -> void:
	var mid := (_put * FOOT).x
	for s in _dish:
		if on != (s.scale.x < 0.0):
			s.scale.x = -s.scale.x
			s.position.x = 2.0 * mid - s.position.x

## s = 动作给的 o.eat：bowl 盆在不在 0..1（只有坐着时才可以小于 1）
##   level 吃到第几层（小数 = 正在换下一层）, body 趴着的身体有多浓, cat 坐着的猫有多浓, low 趴下去多少 0..1（0 = 外框跟坐着一样）, sit [交接时头的位置, 转多少], tall 拉高几倍, chin 下巴线多浓, deep 下巴埋进盆里多少, wag 尾巴（弧度）,
##   squash 嚼的时候头压扁多少, sniff, lick [舌头伸多长 0..1, 在哪 -1 左 .. 1 右], bits [[图, 位置, 大小, 转, 浓]]
func show_eat(s: Dictionary) -> void:
	var d := get_process_delta_time()
	if s.is_empty():                                      # 没在吃：猫照常画，盆慢慢淡掉
		if visible:
			cat.visible = true
			cat.hunch = 0.0
			cat.headless = false
			cat.refresh()
			cat.modulate.a = 1.0
			for n: Node2D in [_body, _head, _face, _shade, _top]:
				n.visible = false
			modulate.a = 0.0 if stays else move_toward(modulate.a, 0.0, d * 3.0)
			visible = modulate.a > 0.0
		return
	if not visible:
		modulate.a = 0.0
		for n: Node2D in [_head, _shade, _top]:
			n.visible = true
	if stays:
		s.bowl = 1.0
		modulate.a = 1.0
	_s = s
	visible = true
	transform = cat.transform
	if _own.is_empty():
		modulate.a = move_toward(modulate.a, s.bowl, d * 5.0)
	else:                                                  # 盆从地上长出来、缩回去，不变半透明：贴着小猫的下巴，透明的盆边会跟胸口的线混在一起。头由这里画的时候盆一定是满的
		modulate.a = float(s.bowl > 0.02)
		transform *= Transform2D(0.0, Vector2.ONE * maxf(s.bowl, 0.02), 0.0, _own.bowl) * Transform2D(0.0, -_own.bowl)
	var down: bool = s.body > 0.01
	if _own.is_empty():
		cat.visible = s.cat > 0.01
		cat.modulate.a = s.cat
	else:                                                  # 头由这里画，夹在盆的前后中间；同一张图、同一个位置，看不出换
		cat.hunch = s.low
		cat.headless = down
		cat.refresh()
	_body.visible = down and _own.is_empty()
	_body.modulate.a = s.body
	_face.visible = down
	if down:
		_face.transform = _face_xf()
		var f: Dictionary = cat.new_face
		_face.open = f.open * cat.mine.lid
		_face.look = cat.look
		_face.sniff = s.sniff
		_face.wink = f.get("wink", 0.0)
		for k in ["slack", "gape", "oh", "blush", "joy", "puff", "wide"]:
			_face.set(k, f.get(k, 0.0))
	var lv: float = clampf(s.level, 0.0, LEVELS - 1.0)
	_water.visible = s.has("water")
	_crumbs.visible = not _water.visible
	_water.queue_redraw()
	for i in LEVELS:
		if _water.visible:
			_food[i].visible = false
			continue
		var a := 1.0 if i == int(lv) else 0.0
		if i == int(lv) + 1:
			a = smoothstep(0.0, 0.5, lv - int(lv))
		_food[i].visible = a > 0.0
		_food[i].modulate.a = a
		if i == int(lv) and lv > i:                      # 上一层等下一层盖好才淡掉
			_food[i].modulate.a = 1.0 - smoothstep(0.5, 1.0, lv - i)
	if _body.visible:
		_body.queue_redraw()
	_head.queue_redraw()
	_shade.queue_redraw()
	_top.queue_redraw()

func _head_xf() -> Transform2D:
	var h := cat._head_xf()
	var q: float = _s.squash
	var chin := Vector2(700, 480)
	return h * Transform2D(0.0, Vector2(1.0 + 0.6 * q, 1.0 - q), 0.0, chin) * Transform2D(0.0, -chin)

func _face_xf() -> Transform2D:
	var f: Dictionary = cat.new_face
	return (_head_xf() if _s.body > 0.01 else cat._head_xf()) * Transform2D(0.0, CurveCat.NOSE + Vector2(f.get("side", 0.0), 0.0) + f.get("at", Vector2.ZERO))

static func _turn(v: Vector2) -> float:
	return fposmod(v.angle() - PI / 2.0, TAU)

static func _edge(turn: float) -> float:
	var f := turn / TAU * EDGE.size()
	return lerpf(EDGE[int(f) % EDGE.size()], EDGE[(int(f) + 1) % EDGE.size()], f - floorf(f))

## 坐着那只猫这一刻的外框，是趴着的图的几倍（每个角度）。身体照这个变形，就跟坐着的一样；再慢慢变回图本来的样子，中间没有跳
func _sit_shape() -> PackedVector2Array:
	var was := [cat.head_off, cat.head_rot]
	cat.head_off = _s.sit[0]                               # 头走远以后，坐着的外框停在交接时的样子，不会被头拉长
	cat.head_rot = _s.sit[1]
	var l := cat._lines()
	cat.head_off = was[0]
	cat.head_rot = was[1]
	var line := cat._smooth(l.back.slice(0, 13))
	line.reverse()
	var chest: PackedVector2Array = cat._smooth(l.chest)
	chest.reverse()
	line.append(SHOULDER)
	line.append_array(chest)
	var out := PackedVector2Array([Vector2(0, 1)])
	for p in line:
		var a := _turn(p - MID)
		if a > out[-1].x and a < FRONT and (a < PI or p.y < MID.y + 20.0):
			out.append(Vector2(a, (p - MID).length() / _edge(a)))
	for p in LEG:
		out.append(Vector2(_turn(p - MID), (p - MID).length() / _edge(_turn(p - MID))))
	out.append(Vector2(TAU, 1))
	return out

## 图上的一点，这一刻在哪里
func _bent(p: Vector2, shape: PackedVector2Array) -> Vector2:
	var v := p - MID
	var a := _turn(v)
	var k := 1.0
	for i in range(1, shape.size()):
		if a <= shape[i].x:
			k = remap(a, shape[i - 1].x, shape[i].x, shape[i - 1].y, shape[i].y)
			break
	k = lerpf(k, 1.0, _s.low)
	# 里面的线（后腿、前脚）离外框越远动得越少
	var q := MID + v * lerpf(1.0, k, smoothstep(0.35, 1.0, v.length() / _edge(a)))
	q.y = lerpf(q.y, p.y, smoothstep(740.0, 800.0, p.y) * smoothstep(60.0, 160.0, p.x))          # 踩在地上的脚不上下动
	return q

## 身体的图铺在格子上：外框由坐着的样子变到趴着的样子（s.low 0..1），尾巴跟着尾巴根走、绕着根摇，整个身体绕着前脚压低一点点
func _draw_body() -> void:
	const NX := 60
	const NY := 40
	var r: Rect2 = AT.eat_body
	var pts := PackedVector2Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	var shape := _sit_shape()
	var root: Vector2 = _bent(TAIL, shape) - TAIL + TAIL_SIT * (1.0 - _s.low)
	for y in NY + 1:
		for x in NX + 1:
			var u := Vector2(x / float(NX), y / float(NY))
			var p := r.position + u * r.size
			var tail := smoothstep(4.0, 34.0, TAIL.x - p.x)
			var q: Vector2 = TAIL + root + (p - TAIL).rotated(_s.wag * smoothstep(0.0, 190.0, TAIL.x - p.x))
			p = _bent(p, shape).lerp(q, tail)
			pts.append(PAW + (p - PAW) * Vector2(1.0, _s.tall))
			uv.append(u)
			if x < NX and y < NY:
				var k := y * (NX + 1) + x
				idx.append_array([k, k + 1, k + NX + 1, k + 1, k + NX + 2, k + NX + 1])
	_mesh(_body, idx, pts, uv, _tex.eat_body)
	_mesh(_body, idx, pts, uv, _tex.eat_chest, smoothstep(0.1, 0.6, _s.low))          # 头低下去，胸前那几笔深色的毛淡掉，不然像一根棍子撑在下巴和盆中间

## 跟曲线猫坐着时画头的方法一样（同一张没有五官的头图，耳朵可以抖）
func _draw_head() -> void:
	var art := cat.art
	var r: Rect2 = art.HEAD_RECT
	if _s.body <= 0.01:
		_draw_chin(cat._head_xf())
		return
	var h := _head_xf()
	if not _own.is_empty():                                # 头图的下沿是淡掉的，先垫一层底色，盆才不会从腮帮透出来
		for q in Geometry2D.offset_polygon(PackedVector2Array(art.HEAD_POLY_SIT), -0.5 if _s.has("water") else -5.0):
			_head.draw_colored_polygon(h * q, cat.fill)
	var pts := PackedVector2Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	var n: int = art.GRID + 1
	for i in art.HEAD_GRID.size():
		var q: Vector2 = art.HEAD_GRID_SIT[i]
		pts.append(h * cat._ear(art.HEAD_GRID[i], q))
		uv.append((q - r.position) / r.size)
	for y in n - 1:
		for x in n - 1:
			var k := y * n + x
			idx.append_array([k, k + 1, k + n, k + 1, k + n + 1, k + n])
	_mesh(_head, idx, pts, uv, CurveCat.BLANK.get(art.HEAD_SIT, art.HEAD_SIT))
	_draw_chin(h)

func _mesh(on: Node2D, idx: PackedInt32Array, pts: PackedVector2Array, uv: PackedVector2Array, tex: Texture2D, a := 1.0) -> void:
	var col := PackedColorArray()
	col.resize(pts.size())
	col.fill(Color(1, 1, 1, a))
	RenderingServer.canvas_item_add_triangle_array(on.get_canvas_item(), idx, pts, col, uv, PackedInt32Array(), PackedFloat32Array(), tex.get_rid())

## 坐着时下巴压在胸前，图里那一段没有线；头伸出去以后要补上
const CHIN: Array[Vector2] = [Vector2(612, 496), Vector2(660, 501), Vector2(710, 502), Vector2(757, 497), Vector2(832, 486), Vector2(884, 471)]
func _draw_chin(h: Transform2D) -> void:
	if _s.chin < 0.02:
		return
	var line := cat._smooth(PackedVector2Array(_own.get("chin", CHIN)))
	if not _own.is_empty():                                # 头图的下沿是淡掉的，后面是盆的时候要补满
		var under := PackedVector2Array()
		var full := PackedColorArray()
		var rungs := PackedInt32Array()
		for i in line.size():
			var c := Color(cat.fill, _s.chin * smoothstep(line[0].x, line[0].x + 60.0, line[i].x) * (1.0 - smoothstep(line[-1].x - 25.0, line[-1].x, line[i].x)))          # 两边是腮毛，不盖
			for up in [0.0, 30.0, 60.0]:
				under.append(h * (line[i] - Vector2(0, up)))
				full.append(Color(c, c.a if up < 60.0 else 0.0))
			if i > 0:
				var q := i * 3
				rungs.append_array([q - 3, q - 2, q, q - 2, q + 1, q, q - 2, q - 1, q + 1, q - 1, q + 2, q + 1])
		RenderingServer.canvas_item_add_triangle_array(_head.get_canvas_item(), rungs, under, full)
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	var n := line.size()
	for i in n:
		var u := i / (n - 1.0)
		var d := (line[mini(i + 1, n - 1)] - line[maxi(i - 1, 0)]).normalized().orthogonal()
		var half := 3.6 + 0.9 * sin(i * 0.9) + 0.6 * sin(i * 2.3)
		for e in [[-half - 1.8, 0.0], [-half, 1.0], [half, 1.0], [half + 1.8, 0.0]]:
			pts.append(h * (line[i] + d * e[0]))
			cols.append(Color(Color("cf9c70"), e[1] * _s.chin * smoothstep(0.0, 0.3, u) * 0.95))
		if i < n - 1:
			for j in 3:
				var k := i * 4 + j
				idx.append_array([k, k + 1, k + 4, k + 1, k + 5, k + 4])
	RenderingServer.canvas_item_add_triangle_array(_head.get_canvas_item(), idx, pts, cols)

## 下巴埋进盆里：下巴下面露一弯盆的内壁，再描一条毛毛的下巴线，才像头伸进盆里，不是糊成一片白
const HOLE := Vector2(665, 731)         # 盆口的中心
const HOLE_R := Vector2(200, 64)
func _draw_shade() -> void:
	if not _own.is_empty() and _s.body > 0.02:
		_draw_rim()
	if _s.body < 0.02 or _s.deep < 0.02:
		return
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	var wall := Color(Color("cd8069"), _s.deep)
	var line := Color(Color("cf9c70"), _s.deep)
	var clear := Color(Color("e6b795"), 0.0)
	for i in 81:
		var a := PI * i / 80.0
		var edge := HOLE + Vector2(cos(a), sin(a)) * HOLE_R
		var up := 30.0 * pow(sin(a), 0.7) + 1.6 * sin(i * 0.9) + 1.1 * sin(i * 2.3)          # 下巴离盆边多高
		for e in [[0.0, wall], [up - 3.5, wall], [up - 3.5, line], [up + 3.5, line], [up + 5.0, Color(clear, 0.35 * _s.deep * smoothstep(0.1, 0.5, sin(a)))], [up + 46.0 * sin(a), clear]]:
			pts.append(_put * (edge - Vector2(0, maxf(0.0, e[0]))))
			cols.append(e[1])
		if i < 80:
			for j in 5:
				var k := i * 6 + j
				idx.append_array([k, k + 1, k + 6, k + 1, k + 7, k + 6])
	RenderingServer.canvas_item_add_triangle_array(_shade.get_canvas_item(), idx, pts, cols)

## 腮帮靠在盆的左沿上：盆前面那张图在这里是淡掉的，头盖过去时补一条毛毛的边
const RIM: Array[Vector2] = [Vector2(433, 743), Vector2(443, 738), Vector2(459, 736), Vector2(474, 740)]
func _draw_rim() -> void:
	var h := _head_xf()
	var low := -INF                                        # 下巴的线在盆沿那里有多低
	for p in cat._smooth(PackedVector2Array(_own.chin)):
		var q := _put.affine_inverse() * (h * p)
		if absf(q.x - 455.0) < 8.0:
			low = maxf(low, q.y)
	var a := smoothstep(738.0, 752.0, low)
	if a > 0.0:
		_shade.draw_polyline(_put * cat._smooth(PackedVector2Array(RIM)), Color(Color("cf9c70"), a), 6.0, true)

## 盆里的水：s.water = [[圆圈中心的横坐标, 圆圈过了多久 0..1], …]
func _draw_water() -> void:
	var c := HOLE + Vector2(0, 5)
	var r := HOLE_R * Vector2(0.985, 0.94)
	var oval := func(at: Vector2, size: Vector2) -> PackedVector2Array:
		var p := PackedVector2Array()
		for i in 64:
			p.append(_put * (at + Vector2.from_angle(TAU * i / 64.0) * size))
		return p
	for i in 8:                                             # 边上深一点，中间亮
		_water.draw_colored_polygon(oval.call(c + Vector2(0, 1.0 * i), r * (1.0 - 0.07 * i)), Color("9fcbd6").lerp(Color("c9e6ea"), i / 7.0))
	for q in _s.get("water", []):
		var g: float = q[1]
		var ring: PackedVector2Array = oval.call(Vector2(q[0], c.y + 18.0), Vector2(26.0 + 92.0 * g, 9.0 + 26.0 * g))
		for piece in Geometry2D.intersect_polyline_with_polygon(ring + PackedVector2Array([ring[0]]), oval.call(c, r * 0.97)):
			if piece.size() > 1:
				_water.draw_polyline(piece, Color(1, 1, 1, 0.75 * (1.0 - g)), 4.0 * _put.get_scale().x, true)
	for q in [[-0.62, -0.30, 0.17], [-0.40, -0.52, 0.07]]:       # 反光
		_water.draw_colored_polygon(oval.call(c + r * Vector2(q[0], q[1]), Vector2(r.x * q[2], 4.5)), Color(1, 1, 1, 0.7))

## 舌头往下伸：喝水、舔自己的脚。out = 伸多长，far = 最长多少
static func lap(on: CanvasItem, f: Transform2D, out: float, far := 50.0) -> void:
	var at := Vector2(6.0, 27.0)
	on.draw_set_transform_matrix(f)
	if out <= 0.12:
		return
	var hole := PackedVector2Array()
	for i in 28:
		hole.append(at + Vector2(0, 5) + Vector2.from_angle(TAU * i / 28.0) * Vector2(15.0, 12.0 * minf(1.0, out * 2.0) + 1.0))
	on.draw_colored_polygon(hole, Color("9c5a4c"))
	var long := maxf(far * out, 8.0)
	var p := PackedVector2Array()
	for i in 41:                                            # 上面窄、下面圆的一片，左边往下、右边往上；尖端微微往左弯
		var a := PI * i / 40.0
		var u := (1.0 - cos(a * 2.0)) / 2.0 if i <= 20 else (1.0 - cos((PI - a) * 2.0)) / 2.0
		var side := -1.0 if i <= 20 else 1.0
		var wide := lerpf(10.0, 19.0, smoothstep(0.0, 0.62, u)) * sqrt(maxf(0.0, 1.0 - pow(maxf(0.0, (u - 0.55) / 0.45), 2.0)))
		p.append(at + Vector2(side * wide - 5.0 * u * u * out, u * long))
	on.draw_colored_polygon(p, CatFace.TONGUE.lerp(Color("f29a93"), 0.45))
	on.draw_polyline(p, Color("d08f80"), 3.0, true)
	on.draw_line(at + Vector2(0, 6), at + Vector2(-1.5, long * 0.55), Color("e08f86"), 2.6, true)
	on.draw_set_transform_matrix(Transform2D.IDENTITY)

func _draw_top() -> void:
	for b in _s.bits:
		_kibble(b[0], Transform2D(b[3], Vector2.ONE * b[2], 0.0, b[1]), b[4])
	var f := _face_xf()
	if _s.get("lap", 0.0) > 0.02:
		lap(_top, f, _s.lap, 74.0)
	if _s.lick[0] > 0.02:
		tongue(_top, f, _s.lick[0], _s.lick[1])

func _kibble(id: String, x: Transform2D, a: float) -> void:
	_top.draw_set_transform_matrix(x)
	var size: Vector2 = _tex[id].get_size() * 0.766          # 图缩过，这是 1 单位几个像素
	_top.draw_texture_rect(_tex[id], Rect2(-size / 2.0, size), false, Color(1, 1, 1, a))
	_top.draw_set_transform_matrix(Transform2D.IDENTITY)

## 小舌头沿着上唇从一边舔到另一边，尖端往上翘
static func tongue(on: CanvasItem, f: Transform2D, out: float, side: float) -> void:
	var at := Vector2(6.0 + 15.0 * side, 25.0)           # 从嘴里伸出来的地方
	var dir := Vector2(0.75 * side, -1.0 + 0.35 * absf(side)).normalized()
	var wide := 0.088 * D * lerpf(0.45, 1.0, out)
	var p := PackedVector2Array()
	for i in 40:
		var a := TAU * i / 40.0
		var v := Vector2(cos(a) * wide * (1.0 + 0.12 * sin(a)), sin(a) * 0.128 * D * out - 0.072 * D * out)
		p.append(at + v.rotated(dir.angle() + PI / 2.0))
	on.draw_set_transform_matrix(f)
	var hole := PackedVector2Array()                       # 张开一点的嘴，舌头从这里出来
	for i in 24:
		hole.append(Vector2(6.0 + 7.0 * side, 21.0) + Vector2.from_angle(TAU * i / 24.0) * Vector2(17.0, 11.0) * out)
	on.draw_colored_polygon(hole, Color("9c5a4c"))
	on.draw_colored_polygon(p, CatFace.TONGUE.lerp(Color("f29a93"), 0.45))
	on.draw_polyline(p.slice(18) + p.slice(0, 3), Color("c98474"), 4.0, true)          # 靠嘴的那一边不描线，才像连着嘴
	on.draw_line(at, at + dir * 0.10 * D * out, Color("d98579"), 3.0, true)
	on.draw_set_transform_matrix(Transform2D.IDENTITY)
