class_name CatEat
extends Node2D
## 吃饭时多出来的东西：盆、猫粮、低头趴着的身体。跟曲线猫（curve_cat.gd）放在同一个坐标里，动作（cat_actions/eat.gd）每一格说要画成怎样。
## 头和脸就是坐着那只猫的头（同一张图、同一个位置算法），所以低头时不会变成另一只猫；只有身体在头往下冲得最快时换成趴着的图。
## 由后到前：身体 → 盆的后沿 → 头和脸 → 盆的前面 → 猫粮 → 舌头、碎屑。头夹在盆的前后中间，嘴才埋得进去。
## 图从哪里来：tools/curve/eat/（body.py 身体，levels.py 盆和猫粮）。换身形时，这张身体图和盆还只有中猫的。

const DIR := "res://art/eat/"
## 每张图在猫的坐标里的位置
const AT := {
	"eat_body": Rect2(-350.75, 258.8, 893.0, 627.0),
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

var cat: CurveCat
var _s := {}
var _body: Node2D
var _head: Node2D
var _face: CatFace
var _shade: Node2D
var _food: Array[Sprite2D] = []
var _top: Node2D
var _tex := {}

## 放在猫的后面一个位置（画在猫上面）
static func beside(c: CurveCat) -> CatEat:
	var e := CatEat.new()
	e.cat = c
	c.add_sibling(e)
	return e

func _ready() -> void:
	visible = false
	for n in ["eat_body", "bite"]:
		_tex[n] = load(DIR + n + ".png")
	_body = _painter(_draw_body)
	_sprite("floor")
	_sprite("back")
	var last := _sprite("food%d" % (LEVELS - 1))                 # 剩的碎屑在盆底，头伸进去时会被头挡住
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
func _draw() -> void:
	for k in 8:
		var pts := PackedVector2Array()
		for i in 48:
			pts.append(Vector2(668, 923) + Vector2.from_angle(TAU * i / 48.0) * Vector2(285.0 - k * 9.0, 48.0 - k * 4.0))
		draw_colored_polygon(pts, Color(0.66, 0.5, 0.42, 0.028))

func _painter(f: Callable) -> Node2D:
	var n := Node2D.new()
	add_child(n)
	n.draw.connect(f)
	return n

func _sprite(id: String) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load(DIR + id + ".png")
	s.centered = false
	s.position = AT[id].position
	s.scale = AT[id].size / s.texture.get_size()
	add_child(s)
	return s

## s = 动作给的 o.eat：bowl 盆在不在 0..1（只有坐着时才可以小于 1）
##   level 吃到第几层（小数 = 正在换下一层）, body 趴着的身体有多浓, cat 坐着的猫有多浓, wide 身体拉宽几倍, tall 拉高几倍, tail 尾巴低多少, chin 下巴线多浓, deep 下巴埋进盆里多少, wag 尾巴（弧度）,
##   squash 嚼的时候头压扁多少, sniff, lick [舌头伸多长 0..1, 在哪 -1 左 .. 1 右], bits [[图, 位置, 大小, 转, 浓]]
func show_eat(s: Dictionary) -> void:
	var d := get_process_delta_time()
	if s.is_empty():                                      # 没在吃：猫照常画，盆慢慢淡掉
		if visible:
			cat.visible = true
			cat.modulate.a = 1.0
			for n: Node2D in [_body, _head, _face, _shade, _top]:
				n.visible = false
			modulate.a = move_toward(modulate.a, 0.0, d * 3.0)
			visible = modulate.a > 0.0
		return
	if not visible:
		modulate.a = 0.0
		for n: Node2D in [_head, _shade, _top]:
			n.visible = true
	_s = s
	visible = true
	modulate.a = move_toward(modulate.a, s.bowl, d * 5.0)
	transform = cat.transform
	cat.visible = s.cat > 0.01
	cat.modulate.a = s.cat
	var down: bool = s.body > 0.01
	_body.visible = down
	_body.modulate.a = s.body
	_face.visible = down
	if down:
		_face.transform = _face_xf()
		var f: Dictionary = cat.new_face
		_face.open = f.open
		_face.look = cat.look
		_face.sniff = s.sniff
		for k in ["slack", "gape", "oh", "blush", "joy", "puff"]:
			_face.set(k, f.get(k, 0.0))
	var lv: float = clampf(s.level, 0.0, LEVELS - 1.0)
	for i in LEVELS:
		var a := 1.0 if i == int(lv) else 0.0
		if i == int(lv) + 1:
			a = smoothstep(0.0, 0.5, lv - int(lv))
		_food[i].visible = a > 0.0
		_food[i].modulate.a = a
		if i == int(lv) and lv > i:                      # 上一层等下一层盖好才淡掉
			_food[i].modulate.a = 1.0 - smoothstep(0.5, 1.0, lv - i)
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

## 身体的图铺在格子上：尾巴绕着根摇，越尾端摇越多；身体绕着前脚拉宽、压低
func _draw_body() -> void:
	const NX := 36
	const NY := 20
	var r: Rect2 = AT.eat_body
	var pts := PackedVector2Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	for y in NY + 1:
		for x in NX + 1:
			var u := Vector2(x / float(NX), y / float(NY))
			var p := r.position + u * r.size
			var far := smoothstep(0.0, 190.0, TAIL.x - p.x)
			p = TAIL + (p - TAIL).rotated(_s.wag * far)
			# 尾巴只跟着尾巴根走，不跟着身体变宽；换图那一刻低一点，跟坐着时同高
			var root := PAW + (TAIL - PAW) * Vector2(_s.wide, _s.tall)
			p = root + (p - TAIL) + Vector2(0, _s.tail * smoothstep(0.0, 60.0, TAIL.x - p.x)) if p.x < TAIL.x else PAW + (p - PAW) * Vector2(_s.wide if p.x < PAW.x else 1.0, _s.tall)      # 只有背和屁股拉长，胸口留在原地，胸线才不会冲出去
			pts.append(p)
			uv.append(u)
			if x < NX and y < NY:
				var k := y * (NX + 1) + x
				idx.append_array([k, k + 1, k + NX + 1, k + 1, k + NX + 2, k + NX + 1])
	_mesh(_body, idx, pts, uv, _tex.eat_body)

## 跟曲线猫坐着时画头的方法一样（同一张没有五官的头图，耳朵可以抖）
func _draw_head() -> void:
	var art := cat.art
	var r: Rect2 = art.HEAD_RECT
	if _s.body <= 0.01:
		_draw_chin(cat._head_xf())
		return
	var h := _head_xf()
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

func _mesh(on: Node2D, idx: PackedInt32Array, pts: PackedVector2Array, uv: PackedVector2Array, tex: Texture2D) -> void:
	var col := PackedColorArray()
	col.resize(pts.size())
	col.fill(Color.WHITE)
	RenderingServer.canvas_item_add_triangle_array(on.get_canvas_item(), idx, pts, col, uv, PackedInt32Array(), PackedFloat32Array(), tex.get_rid())

## 坐着时下巴压在胸前，图里那一段没有线；头伸出去以后要补上
const CHIN: Array[Vector2] = [Vector2(612, 496), Vector2(660, 501), Vector2(710, 502), Vector2(757, 497), Vector2(832, 486), Vector2(884, 471)]
func _draw_chin(h: Transform2D) -> void:
	if _s.chin < 0.02:
		return
	var line := cat._smooth(PackedVector2Array(CHIN))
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
			pts.append(edge - Vector2(0, maxf(0.0, e[0])))
			cols.append(e[1])
		if i < 80:
			for j in 5:
				var k := i * 6 + j
				idx.append_array([k, k + 1, k + 6, k + 1, k + 7, k + 6])
	RenderingServer.canvas_item_add_triangle_array(_shade.get_canvas_item(), idx, pts, cols)

func _draw_top() -> void:
	for b in _s.bits:
		_kibble(b[0], Transform2D(b[3], Vector2.ONE * b[2], 0.0, b[1]), b[4])
	var f := _face_xf()
	if _s.lick[0] > 0.02:
		_tongue(f, _s.lick[0], _s.lick[1])

func _kibble(id: String, x: Transform2D, a: float) -> void:
	_top.draw_set_transform_matrix(x)
	var size: Vector2 = _tex[id].get_size() * 0.766          # 图缩过，这是 1 单位几个像素
	_top.draw_texture_rect(_tex[id], Rect2(-size / 2.0, size), false, Color(1, 1, 1, a))
	_top.draw_set_transform_matrix(Transform2D.IDENTITY)

## 小舌头沿着上唇从一边舔到另一边，尖端往上翘
func _tongue(f: Transform2D, out: float, side: float) -> void:
	var at := Vector2(6.0 + 15.0 * side, 25.0)           # 从嘴里伸出来的地方
	var dir := Vector2(0.75 * side, -1.0 + 0.35 * absf(side)).normalized()
	var wide := 0.088 * D * lerpf(0.45, 1.0, out)
	var p := PackedVector2Array()
	for i in 40:
		var a := TAU * i / 40.0
		var v := Vector2(cos(a) * wide * (1.0 + 0.12 * sin(a)), sin(a) * 0.128 * D * out - 0.072 * D * out)
		p.append(at + v.rotated(dir.angle() + PI / 2.0))
	_top.draw_set_transform_matrix(f)
	var hole := PackedVector2Array()                       # 张开一点的嘴，舌头从这里出来
	for i in 24:
		hole.append(Vector2(6.0 + 7.0 * side, 21.0) + Vector2.from_angle(TAU * i / 24.0) * Vector2(17.0, 11.0) * out)
	_top.draw_colored_polygon(hole, Color("9c5a4c"))
	_top.draw_colored_polygon(p, CatFace.TONGUE.lerp(Color("f29a93"), 0.45))
	_top.draw_polyline(p.slice(18) + p.slice(0, 3), Color("c98474"), 4.0, true)          # 靠嘴的那一边不描线，才像连着嘴
	_top.draw_line(at, at + dir * 0.10 * D * out, Color("d98579"), 3.0, true)
	_top.draw_set_transform_matrix(Transform2D.IDENTITY)
