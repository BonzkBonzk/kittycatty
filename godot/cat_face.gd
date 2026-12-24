class_name CatFace
extends Node2D
## 猫脸，全部用代码画。比例照 Drive 的 cream_sleep.png 量（D = 两眼中心的距离）：
##   鼻子比两眼连线低 0.14 D，嘴低 0.31 D；眼线宽 0.28 D，外眼角比内眼角高 5–8 度，左右对称；
##   鼻宽 0.17 D，嘴宽 0.20 D；胡须两根短的，在眼睛外侧下方（离中间 0.70–0.89 D）。
## 原点 = 旧图鼻子的位置，头怎么转这张脸就整张跟着转。头微微朝右：右边是远侧，窄一点。

const D := 208.0
const ROLL := -0.095                   # 头图本身的倾斜
const FAR_W := 0.9                     # 远侧的眼和脸颊

const INK := Color("704a30")           # cream_sleep 闭眼线那种柔和的深棕
const SOFT := Color("b9835c")
const EYE := Color("6b4630")           # 深棕眼珠
const EYE_LOW := Color("8f6242")       # 眼珠下缘透一点暖棕
const PUPIL := Color("432b1e")
const PINK := Color("f3aea0")
const BLUSH := Color("f6b3a2")
const MOUTH := Color("b8705f")
const TONGUE := Color("f4b0a4")

## 眼睛睁多大 → [上眼皮的弧（负 = 往上拱，正 = 往下弯）, 下缘, 宽, 上缘多圆, 眼皮线多粗]，单位 D。
## 表情之间全部是连续变化，所以不会突然跳成另一张脸。0.3 和 0.5 中间（眼皮刚好是平的）会像不高兴，动作里要快快过去。
const LIDS := [
	[0.0, 0.056, 0.056, 0.275, 0.95, 7.0],              # 闭眼
	[0.3, 0.050, 0.100, 0.265, 0.9, 6.2],              # 很困：下弯的眼皮下面露一小截眼珠
	[0.5, -0.062, 0.140, 0.245, 0.62, 6.4],            # 眼皮重
	[1.0, -0.130, 0.150, 0.225, 0.5, 5.4],             # 醒着：圆圆的
	[1.3, -0.165, 0.175, 0.255, 0.5, 5.0]]             # 惊醒：更大
const EYE_Y := -38.0

var open := 1.0                        # 眼睛
var gape := 0.0                        # 嘴张多大，1 = 打哈欠最大
var oh := 0.0                          # 吓一跳，嘴变成小小的圆 o
var blush := 0.6
var look := Vector2.ZERO               # 眼珠往哪看

func _process(_d: float) -> void:
	queue_redraw()

func _draw() -> void:
	var face := Transform2D(ROLL, Vector2(0, EYE_Y).rotated(ROLL))       # 原点放在两眼中间
	draw_set_transform_matrix(face)
	for q in [-1.0, FAR_W]:
		_blush(Vector2(q * 0.63 * D, 0.17 * D), Vector2(0.15 * D * absf(q), 0.09 * D))
		var up := 0.035 * gape          # 打哈欠时胡须往上翘一点
		for r in [[Vector2(0.70, 0.12), Vector2(0.80, 0.09 - up * 0.5), Vector2(0.90, 0.085 - up)], [Vector2(0.70, 0.215), Vector2(0.80, 0.245 - up * 0.5), Vector2(0.89, 0.285 - up)]]:
			var k := Vector2(q * D, D)
			_stroke(_curve(r[0] * k, r[1] * k, r[2] * k), SOFT, 7.0, 0.9)
	_muzzle(Vector2(0.03 * D, (0.14 - 0.015 * gape) * D))
	_eye(face, Vector2(-0.5 * D, 0), -1.0, 1.0)
	_eye(face, Vector2(0.5 * D * 0.96, 0), 1.0, FAR_W)
	draw_set_transform_matrix(Transform2D.IDENTITY)

func _lids() -> Array:
	for i in range(1, LIDS.size()):
		if open <= LIDS[i][0] or i == LIDS.size() - 1:
			var u := clampf(inverse_lerp(LIDS[i - 1][0], LIDS[i][0], open), 0.0, 1.0)
			return range(1, 6).map(func(n): return lerpf(LIDS[i - 1][n], LIDS[i][n], u))
	return []

## out = 外眼角在哪边（-1 左、1 右），外眼角比内眼角高 5 度
func _eye(face: Transform2D, c: Vector2, out: float, squeeze: float) -> void:
	draw_set_transform_matrix(face * Transform2D(Vector2(out, 0), Vector2(0, 1), c) * Transform2D(-deg_to_rad(5.0), Vector2.ZERO))
	var l := _lids()
	var top: float = l[0] * D
	var low: float = l[1] * D
	var w: float = l[2] * D * squeeze
	var ball := lerpf(0.46, 0.5, smoothstep(0.2, 0.6, open)) * w      # 眼珠半宽
	const N := 32
	var lid := PackedVector2Array()
	var upper := PackedVector2Array()
	var under := PackedVector2Array()
	for i in N + 1:
		var u := -cos(PI * i / N)
		var v := u * ball / (0.5 * w)
		lid.append(Vector2(u * w * 0.5, top * pow(maxf(0.0, 1.0 - u * u), l[3])))
		upper.append(Vector2(u * ball, top * pow(maxf(0.0, 1.0 - v * v), l[3])))
	for i in N + 1:
		var u := -cos(PI * i / N)
		under.append(Vector2(u * ball, lerpf(upper[i].y, maxf(low, upper[i].y), pow(maxf(0.0, 1.0 - u * u), lerpf(0.8, 0.42, smoothstep(0.3, 0.5, open))))))
	if low - top > 0.02 * D:
		var shape := upper.duplicate()
		for i in range(N - 1, 0, -1):
			shape.append(under[i])
		draw_colored_polygon(shape, EYE_LOW)
		var mid := Vector2(out * look.x, look.y) * 0.5 + Vector2(0, (maxf(top, 0.0) + low) * 0.5 if top > 0.0 else 0.0)
		var tall := (low - minf(top, 0.0)) * 0.5
		for i in 7:
			var k := i / 6.0
			_inside(shape, mid + Vector2(0, -0.10 * tall), Vector2(lerpf(0.98, 0.60, k) * ball, lerpf(0.98, 0.66, k) * tall), Color(EYE.lerp(PUPIL, k), 0.38))
		# 高光：醒着时在左上，困了缩小、沉到露出来的那一截
		var s := smoothstep(0.3, 0.9, open)
		_inside(shape, Vector2(-out * lerpf(0.13, 0.16, s) * w, lerpf(lerpf(top, low, 0.6), -0.06 * D, s)) + Vector2(out * look.x, look.y) * 0.3, Vector2(lerpf(0.011, 0.026, s), lerpf(0.009, 0.030, s)) * D, Color(1, 0.96, 0.90, lerpf(0.7, 0.95, s)))
		_stroke(under, INK, 3.0, 0.55)
	_stroke(lid, INK, l[4])

func _blush(c: Vector2, r: Vector2) -> void:
	for i in 14:
		var p := PackedVector2Array()
		for j in 32:
			p.append(c + Vector2.from_angle(TAU * j / 32.0) * r * (1.0 - i / 14.0))
		draw_colored_polygon(p, Color(BLUSH, blush / 14.0))

func _inside(shape: PackedVector2Array, c: Vector2, r: Vector2, col: Color) -> void:
	var p := PackedVector2Array()
	for i in 36:
		p.append(c + Vector2.from_angle(TAU * i / 36.0) * r)
	for q in Geometry2D.intersect_polygons(shape, p):
		if q.size() > 2 and not Geometry2D.triangulate_polygon(q).is_empty():
			draw_colored_polygon(q, col)

## 彩铅线：两头细，边是软的，浓淡有一点不均匀
func _stroke(p: PackedVector2Array, col: Color, w: float, alpha := 1.0, feather := 2.2) -> void:
	if alpha < 0.02:
		return
	var n := p.size()
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	for i in n:
		var u := i / (n - 1.0) * 2.0 - 1.0
		var half := 0.5 * w * pow(maxf(0.0, 1.0 - u * u), 0.42) + 0.3
		var d := (p[mini(i + 1, n - 1)] - p[maxi(i - 1, 0)]).normalized().orthogonal()
		var grain := 0.9 + 0.1 * sin(i * 1.3) * sin(i * 0.5 + 1.0)
		for e in [[-half - feather, 0.0], [-half + 0.4 * feather, 1.0], [half - 0.4 * feather, 1.0], [half + feather, 0.0]]:
			pts.append(p[i] + d * e[0])
			cols.append(Color(col, alpha * grain * e[1]))
		if i < n - 1:
			for j in 3:
				var k := i * 4 + j
				idx.append_array([k, k + 1, k + 4, k + 1, k + 5, k + 4])
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), idx, pts, cols)

func _curve(a: Vector2, b: Vector2, c: Vector2, n := 18) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in n + 1:
		var u := i / float(n)
		p.append(a.lerp(b, u).lerp(b.lerp(c, u), u))
	return p

## 小圆鼻子、人中、小小的放松的嘴。打哈欠时嘴从人中下面张开，软软的椭圆，里面有舌头
func _muzzle(c: Vector2) -> void:
	var line := SOFT.darkened(0.1)
	var m := c + Vector2(0, 0.115 * D)
	var g := clampf(gape, 0.0, 1.0)
	if g > 0.02 or oh > 0.02:
		var r := (Vector2(lerpf(0.030, 0.112, g), 0.155 * g) if oh <= 0.02 else Vector2(0.042, 0.050) * oh) * D
		var at := m + Vector2(0, r.y + 0.012 * D)
		var hole := PackedVector2Array()
		for i in 48:
			var a := TAU * i / 48.0 - PI / 2.0
			hole.append(at + Vector2(cos(a) * r.x * (1.0 + 0.12 * sin(a)), sin(a) * r.y))
		draw_colored_polygon(hole, MOUTH)
		_inside(hole, at + Vector2(0, r.y * 0.75), Vector2(r.x * 0.78, r.y * 0.70), TONGUE)
		hole.append(hole[0])
		draw_polyline(hole, Color(line, minf(1.0, maxf(g, oh) * 8.0)), 4.6, true)
	var nose := PackedVector2Array()
	for i in 40:
		var a := TAU * i / 40.0
		nose.append(c + Vector2(cos(a) * (0.080 - 0.014 * sin(a)), sin(a) * 0.055) * D)
	draw_colored_polygon(nose, PINK)
	nose.append(nose[0])
	draw_polyline(nose, PINK, 2.0, true)
	_stroke(PackedVector2Array([c + Vector2(0, 0.05 * D), c.lerp(m, 0.6), c.lerp(m, 0.8), m]), line, 5.6)
	for q in [-1.0 * (1.0 - oh), FAR_W * (1.0 - oh)]:
		if oh > 0.9:
			break
		_stroke(_curve(m, m + Vector2(q * 0.045, 0.070) * D, m + Vector2(q * 0.10, 0.018 + 0.05 * g) * D), line, 6.0)
