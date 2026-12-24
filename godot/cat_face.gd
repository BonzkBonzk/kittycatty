class_name CatFace
extends Node2D
## 猫脸，全部用代码画。比例照 Drive 的 cream_sleep.png 量（D = 两眼中心的距离）：
##   鼻子比两眼连线低 0.14 D，嘴低 0.31 D；眼线宽 0.28 D，外眼角比内眼角高 5–8 度，左右对称；
##   鼻宽 0.17 D，嘴宽 0.20 D；胡须两根短的，在眼睛外侧下方（离中间 0.70–0.89 D）。
## 原点 = 旧图鼻子的位置，头怎么转这张脸就整张跟着转。坐、站、走的头微微朝右（turn 1）：右边是远侧，窄一点；睡姿的头是正面（turn 0、roll 0）。

const D := 208.0

const INK := Color("704a30")           # cream_sleep 闭眼线那种柔和的深棕
const SOFT := Color("b9835c")
const EYE := Color("6b4630")           # 深棕眼珠
const EYE_LOW := Color("8f6242")       # 眼珠下缘透一点暖棕
const PUPIL := Color("432b1e")
const PINK := Color("f3aea0")
const BLUSH := Color("f6b3a2")
const MOUTH := Color("b8705f")
const TONGUE := Color("f4b0a4")

## 眼睛睁多大 → [上眼皮的弧（负 = 往上拱，正 = 往下弯）, 上缘多圆, 外侧眼皮往下垂多少, 眼皮线宽, 眼珠宽, 下缘, 下缘多圆, 眼线多粗, 斜几度]，单位 D。
## 表情之间全部是连续变化，所以不会突然跳成另一张脸。
const LIDS := [
	[0.0, 0.056, 0.95, 0.0, 0.275, 0.250, 0.056, 0.80, 7.0, 5.0],          # 闭眼
	[0.3, 0.030, 1.0, 0.034, 0.300, 0.280, 0.128, 0.36, 5.0, 0.5],         # 半闭再低一点
	[0.5, 0.004, 1.0, 0.036, 0.312, 0.290, 0.165, 0.31, 4.4, 0.5],         # 累、硬撑着：眼皮盖住一半。我选的（12-24）。斜度要放平，外眼角一往上就像瞪人。不画眼皮褶、下眼睑，上缘的线要细要软
	[1.0, -0.130, 0.5, 0.0, 0.262, 0.262, 0.160, 0.42, 5.4, 5.0],          # 醒着：圆圆的
	[1.3, -0.165, 0.5, 0.0, 0.280, 0.280, 0.180, 0.42, 5.0, 5.0]]          # 惊醒：更大
const JOY := [-0.080, 0.80, 0.0, 0.285, 0.262, -0.078, 0.40, 7.4, 3.0]      # 开心眯眼，栏目跟 LIDS 一样（少了第一栏）
## 用力眯眼：下缘被脸颊推上来，上缘往鼻子那边低一点。第一行 = 眯一半，第二行 = 完全闭紧
const TENSE := [[-0.068, 0.72, 0.0, 0.296, 0.280, 0.104, 0.30, 5.4, 15.0], [0.030, 0.90, 0.0, 0.285, 0.250, 0.030, 0.60, 7.6, 21.0]]
const EYE_Y := -38.0

var open := 1.0                        # 眼睛
var gape := 0.0                        # 嘴张多大，1 = 打哈欠最大
var slack := 0.0                       # 累得嘴合不上：0 端正的小嘴，1 松开、下唇垂下来
var oh := 0.0                          # 吓一跳，嘴变成小小的圆 o
var blush := 0.6
var joy := 0.0                         # 醒着、舒服得眯起来：脸颊往上推，眼睛从下面合成 ⌒（睡着不要用）
var look := Vector2.ZERO               # 眼珠往哪看
var sniff := 0.0                       # 鼻子往上动一下
var roll := -0.095                     # 头图本身的倾斜
var turn := 1.0                        # 头朝右多少：远侧的眼和脸颊会窄一点，鼻子偏过去一点
var worry := 0.0                       # 怕生：小嘴抿住，嘴角往下一点
var hiss := 0.0                        # 哈气：嘴往两边张开，露两颗小尖牙
var tense := 0.0                       # 用力眯眼：0 没有，1 眯一半，2 完全闭紧
var wince := 0.0                       # 鼻子两边皱起来，胡须往后翘
var _far := 0.9

func _process(_d: float) -> void:
	queue_redraw()

func _draw() -> void:
	_far = 1.0 - 0.1 * turn
	var face := Transform2D(roll, Vector2(0, EYE_Y).rotated(roll))       # 原点放在两眼中间
	draw_set_transform_matrix(face)
	for q in [-1.0, _far]:
		_blush(Vector2(q * 0.63 * D, 0.17 * D), Vector2(0.15 * D * absf(q), 0.09 * D))
		var up := 0.035 * gape + 0.075 * wince          # 打哈欠时胡须往上翘一点
		for r in [[Vector2(0.70, 0.12), Vector2(0.80, 0.09 - up * 0.5), Vector2(0.90, 0.085 - up)], [Vector2(0.70, 0.215), Vector2(0.80, 0.245 - up * 0.5), Vector2(0.89, 0.285 - up)]]:
			var k := Vector2(q * D, D)
			_stroke(_curve(r[0] * k, r[1] * k, r[2] * k), SOFT, 7.0, 0.9)
	_muzzle(Vector2(0.03 * turn * D, (0.14 - 0.015 * gape) * D))
	if wince > 0.0:
		for q in [-1.0, _far]:         # 鼻梁两边的皱纹，两小笔
			for r in [[Vector2(0.075, 0.035), Vector2(0.115, 0.015), Vector2(0.150, 0.025)], [Vector2(0.060, -0.020), Vector2(0.095, -0.045), Vector2(0.130, -0.040)]]:
				var at := Vector2(0.03 * turn, 0.02)
				_stroke(_curve((Vector2(q * r[0].x, r[0].y) + at) * D, (Vector2(q * r[1].x, r[1].y) + at) * D, (Vector2(q * r[2].x, r[2].y) + at) * D), SOFT, 5.0, 0.85 * wince)
	_eye(face, Vector2(-0.5 * D, 0), -1.0, 1.0)
	_eye(face, Vector2(0.5 * D * (1.0 - 0.04 * turn), 0), 1.0, _far)
	draw_set_transform_matrix(Transform2D.IDENTITY)

func _lids() -> Array:
	for i in range(1, LIDS.size()):
		if open <= LIDS[i][0] or i == LIDS.size() - 1:
			var u := clampf(inverse_lerp(LIDS[i - 1][0], LIDS[i][0], open), 0.0, 1.0)
			var l := range(1, 10).map(func(n): return lerpf(LIDS[i - 1][n], LIDS[i][n], u))
			for n in l.size() if joy > 0.0 else 0:
				l[n] = lerpf(l[n], JOY[n], joy)
			for n in l.size() if tense > 0.0 else 0:
				l[n] = lerpf(lerpf(l[n], TENSE[0][n], minf(tense, 1.0)), TENSE[1][n], maxf(tense - 1.0, 0.0))
			return l
	return []

## out = 外眼角在哪边（-1 左、1 右）
func _eye(face: Transform2D, c: Vector2, out: float, squeeze: float) -> void:
	var l := _lids()
	draw_set_transform_matrix(face * Transform2D(Vector2(out, 0), Vector2(0, 1), c) * Transform2D(-deg_to_rad(l[8]), Vector2.ZERO))
	var top: float = l[0] * D
	var tip: float = l[2] * D
	var wide: float = l[3] * D * squeeze * 0.5
	var ball: float = l[4] * D * squeeze * 0.5
	var low: float = l[5] * D
	var edge := func(x: float) -> float:
		var u := clampf(x / wide, -1.0, 1.0)
		return top * pow(maxf(0.0, 1.0 - u * u), l[1]) + tip * pow(maxf(u, 0.0), 2.0)
	const N := 32
	var lid := PackedVector2Array()
	var upper := PackedVector2Array()
	var under := PackedVector2Array()
	for i in N + 1:
		var u := -cos(PI * i / N)
		lid.append(Vector2(u * wide, edge.call(u * wide)))
		var y: float = edge.call(u * ball)
		upper.append(Vector2(u * ball, y))
		under.append(Vector2(u * ball, lerpf(y, maxf(low, y), pow(maxf(0.0, 1.0 - u * u), l[6]))))
	var shape := upper.duplicate()
	for i in range(N - 1, 0, -1):
		shape.append(under[i])
	if low - top > 0.02 * D and not Geometry2D.triangulate_polygon(shape).is_empty():
		var awake := smoothstep(0.5, 0.95, open)
		var seen := minf(top, 0.0)                          # 看得到的眼珠从哪里开始
		var tall := low - maxf(top, seen)
		draw_colored_polygon(shape, EYE_LOW)
		var mid := Vector2(out * look.x * 0.5, look.y * 0.5 * awake + maxf(top, seen) + tall * lerpf(0.42, 0.47, awake))
		for i in 7:
			var k := i / 6.0
			_inside(shape, mid, Vector2(lerpf(0.98, 0.60, k) * ball, lerpf(0.54, 0.36, k) * tall), Color(EYE.lerp(PUPIL, k), 0.37))
		var heavy := smoothstep(0.1, 0.4, open) * (1.0 - awake)      # 眼皮落在眼珠上的影子
		if heavy > 0.02:
			var shade := upper.duplicate()
			for i in range(N, -1, -1):
				shade.append(upper[i] + Vector2(0, 0.022 * D))
			for q in Geometry2D.intersect_polygons(shape, shade):
				if q.size() > 2 and not Geometry2D.triangulate_polygon(q).is_empty():
					draw_colored_polygon(q, Color(PUPIL, 0.22 * heavy))
		# 高光：醒着时亮亮的在上面，累了缩小变暗、沉到下面
		_inside(shape, Vector2(-out * 0.30 * ball + out * look.x * 0.3, lerpf(lerpf(maxf(top, seen) + tall * 0.52, -0.06 * D, awake), top + tall * 0.36, minf(tense, 1.0))), Vector2(lerpf(0.013, 0.027, awake), lerpf(0.012, 0.031, awake)) * D, Color(1, 0.96, 0.90, lerpf(0.6 * smoothstep(0.15, 0.4, open), 0.95, awake)))
		_stroke(under, INK, 3.0, 0.55)
	_stroke(lid, INK, l[7], 1.0, 2.8)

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

## 小圆鼻子、人中、小嘴。累的时候嘴慢慢松开（slack），打哈欠再从那里张大（gape），所以两个之间也是连续的
func _muzzle(c: Vector2) -> void:
	var line := SOFT.darkened(0.1)
	var m := c + Vector2(0, 0.115 * D)
	var g := clampf(gape, 0.0, 1.0)
	var s := maxf(slack, smoothstep(0.0, 0.25, g))
	if hiss > 0.02:
		_hiss(m - Vector2(0, 0.03 * D), line)
	elif oh > 0.02:
		_hole(m + Vector2(0, 0.012 * D), 0.042 * oh, 0.100 * oh, 0.0, 0.6, line, oh)
	elif s > 0.02:
		_hole(m - Vector2(0, 0.024 * g * D), lerpf(lerpf(0.030, 0.078, s), 0.152, g), lerpf(0.112 * s, 0.405, g), -0.010 * s * (1.0 - g), g, line, smoothstep(0.0, 0.3, s))
	var nose := PackedVector2Array()
	for i in 40:
		var a := TAU * i / 40.0
		nose.append(c + Vector2(cos(a) * (0.080 - 0.014 * sin(a)) * (1.0 + 0.1 * sniff), sin(a) * 0.055 - 0.018 * sniff) * D)
	draw_colored_polygon(nose, PINK)
	nose.append(nose[0])
	draw_polyline(nose, PINK, 2.0, true)
	var lip := m - Vector2(0, 0.035 * g * D)
	_stroke(PackedVector2Array([c + Vector2(0, 0.05 * D), c.lerp(lip, 0.6), c.lerp(lip, 0.8), lip]), line, 5.6)
	var side := 1.0 - maxf(smoothstep(0.0, 0.45, s), maxf(oh, smoothstep(0.0, 0.3, hiss)))       # 端正小嘴的两撇，嘴松开时收回去
	if side > 0.08:
		for q in [-side, _far * side]:
			_stroke(_curve(m, m + Vector2(q * (0.045 + 0.012 * joy), 0.070 + 0.010 * joy - 0.072 * worry) * D, m + Vector2(q * (0.10 + 0.030 * joy - 0.025 * worry), 0.018 - 0.014 * joy + 0.022 * worry) * D), line, 6.0)

## 哈气的嘴：上面窄、下面宽，嘴角往下拉（往上就变成在笑），两颗小尖牙
func _hiss(o: Vector2, line: Color) -> void:
	var w := lerpf(0.05, 0.195, hiss) * D
	var h := lerpf(0.02, 0.225, hiss) * D
	var p := PackedVector2Array()
	for i in 21:               # 上唇：中间高，往两边斜下去
		var u := i / 10.0 - 1.0
		p.append(o + Vector2(u * w * 0.86, h * 0.52 * pow(absf(u), 1.7)))
	for i in range(1, 28):     # 下巴：宽宽的圆角
		var a := PI * i / 28.0
		p.append(o + Vector2(signf(cos(a)) * pow(absf(cos(a)), 0.72) * w * (0.86 + 0.14 * sin(a)), h * (0.52 + 0.48 * pow(sin(a), 0.6))))
	draw_colored_polygon(p, MOUTH)
	_inside(p, o + Vector2(0, h * 1.02), Vector2(w * 0.66, h * 0.34), TONGUE)
	for q in [-1.0, 1.0]:
		var at := o + Vector2(q * w * 0.50, h * 0.17)
		draw_colored_polygon(PackedVector2Array([at + Vector2(-0.025 * D, -0.012 * D * q), at + Vector2(0.025 * D, 0.012 * D * q), at + Vector2(0.006 * D, 0.066 * D * hiss), at + Vector2(-0.006 * D, 0.066 * D * hiss)]), Color("fffaf0"))
	p.append(p[0])
	draw_polyline(p, line, 5.0, true)

## 张开的嘴：上面窄、下面宽，没有往上翘的嘴角，所以不会像在笑。big 0 = 松开的小嘴，1 = 大哈欠
func _hole(o: Vector2, half: float, deep: float, lean: float, big: float, line: Color, alpha: float) -> void:
	var p := PackedVector2Array()
	for i in 49:
		var a := TAU * i / 48.0
		var v := 0.5 - 0.5 * cos(a)
		p.append(o + Vector2(signf(sin(a)) * half * pow(absf(sin(a)), lerpf(0.8, 1.0, big)) * lerpf(lerpf(0.45, 0.84, big), lerpf(1.12, 1.16, big), v) + lean * v, deep * v) * D)
	var body := p.slice(0, 48)
	draw_colored_polygon(body, Color(MOUTH, alpha))
	_inside(body, o + Vector2(lean, deep * lerpf(0.98, 0.86, big)) * D, Vector2(half * 0.80, deep * lerpf(0.36, 0.31, big)) * D, Color(TONGUE, alpha))
	draw_polyline(p, Color(line, alpha), 5.0, true)
