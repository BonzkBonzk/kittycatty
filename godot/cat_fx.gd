class_name CatFx
extends Node2D
## 小效果：睡觉泡泡、Z、小星星。独立一层，画在猫上面；不知道猫的毛色、体型，只要告诉它鼻子和头在哪。
## 动作在 o.fx 里放要画的东西（时间由动作决定，这里不记状态，所以每一帧都能单独重画）：
##   ["bubble", 0..1]            鼻子边的泡泡，跟着呼吸变大变小
##   ["pop", 秒]                 泡泡破掉
##   ["z", 秒, 浓淡, 第几个]      头后面慢慢飘上去的 Z
##   ["ask", 出来几秒, 还剩几秒]   头顶的「？」：弹出来、轻轻晃，最后淡掉
##   ["star", 秒, 第几颗]         头顶跳出来的小星星
##   ["puff", 秒, 大小]           哈气的一小口气，从嘴边飘出去
##   ["drops", 秒, 甩多久]        甩水：水珠从头和身体往两边飞
##   ["swipe", 秒]               拍手的两道弧
## 位置只用空的地方：泡泡在嘴的右下边（不碰眼睛），Z 在头的左上方，星星在两只耳朵中间的上面。

static var off := {}                   # 例如 CatFx.off["z"] = true 就不画 Z

const INK := Color("d39a78")           # 四格图的浅棕线
const CREAM := Color("fffaf0")
const BLUE := Color("b9dcf3")          # 泡泡：柔和的淡蓝，边深一点，在奶油毛色上才看得清楚
const BLUE_INK := Color("7eb0d8")
const BUTTER := Color("ffdf94")
const Z_LIFE := 3.6
const STAR_LIFE := 1.1
const POP_LIFE := 0.24
const BUBBLE_AT := Vector2(46, 18)     # 泡泡贴着的点，从鼻子算；在嘴角外面，不挡嘴
const BUBBLE_R := 38.0

var list := []
var bubble_at := BUBBLE_AT             # 泡泡贴着的点和往哪边鼓，换了脸可以改
var bubble_to := Vector2(0.72, 0.69)
var bubble_r := BUBBLE_R
var nose := Vector2.ZERO
var head := Vector2.ZERO               # 头顶中间（两只耳朵之间）
var breath := 0.0
var tilt := 0.0                        # 头歪多少：泡泡跟着脸，低头时不会碰到眼睛

func show_fx(items: Array, nose_at: Vector2, head_at: Vector2, br: float, turn := 0.0) -> void:
	list = items
	nose = nose_at
	head = head_at
	breath = br
	tilt = turn
	queue_redraw()

func _draw() -> void:
	for f in list:
		if off.get(f[0], false):
			continue
		match f[0]:
			"bubble": _bubble(f[1])
			"pop": _pop(f[1])
			"z": _z(f[1], f[2], f[3])
			"ask": _ask(f[1], f[2])
			"star": _star(f[1], f[2])
			"puff": _puff(f[1], f[2])
			"swipe": _swipe(f[1])
			"drops": _drops(f[1], f[2])

## 猫朝左时整只翻过来，字不能跟着翻
func _upright() -> Vector2:
	return Vector2(signf(global_transform.determinant()), 1.0)

## 彩铅线：两层，粗细和浓淡有一点不均匀
func _pencil(pts: PackedVector2Array, col: Color, w: float, seed_ := 0.0) -> void:
	draw_polyline(pts, Color(col, col.a * 0.35), w * 1.7, true)
	for i in pts.size() - 1:
		var n := 0.5 + 0.5 * sin(i * 2.4 + seed_) * sin(i * 0.9 + 1.0 + seed_)
		draw_line(pts[i], pts[i + 1], Color(col, col.a * lerpf(0.7, 1.0, n)), w * lerpf(0.75, 1.1, n), true)
		draw_circle(pts[i], w * 0.4, Color(col, col.a * 0.7), true, -1.0, true)

func _ring(c: Vector2, r: float, n := 40) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in n + 1:
		pts.append(c + Vector2.from_angle(TAU * i / n) * r)
	return pts

func _size(amount: float) -> float:
	return bubble_r * amount * (0.6 + 0.4 * (1.0 - breath))        # 呼气变大，吸气变小

func _middle(r: float) -> Vector2:
	return nose + (bubble_at + bubble_to * r).rotated(tilt)

func _bubble(amount: float) -> void:
	var r := _size(amount)
	if r < 2.0:
		return
	var c := _middle(r)
	var pts := _ring(c, r)
	for i in pts.size() - 1:           # 中间透亮，边上淡蓝
		draw_polygon([c, pts[i], pts[i + 1]], [Color(CREAM, 0.55), Color(BLUE, 0.85), Color(BLUE, 0.85)])
	_pencil(pts, BLUE_INK, minf(4.0, r * 0.25))
	var hl := PackedVector2Array()
	for i in 9:
		hl.append(c + Vector2.from_angle(lerpf(-2.75, -1.85, i / 8.0)) * r * 0.62)
	draw_polyline(hl, Color(1, 1, 1, 0.95), maxf(1.5, r * 0.15), true)
	draw_circle(c + Vector2(0.42, 0.42) * r, r * 0.09, Color(1, 1, 1, 0.8), true, -1.0, true)

func _pop(t: float) -> void:
	if t < 0.0 or t > POP_LIFE:
		return
	var k := t / POP_LIFE
	var c := _middle(bubble_r * 0.8)
	var out := 1.0 - pow(1.0 - k, 2.0)
	var col := Color(BLUE_INK, 1.0 - k * k)
	for i in 4:                        # 泡泡的边断成几段短弧，往外弹开
		var a := TAU * i / 4.0 + 0.5
		var arc := PackedVector2Array()
		for n in 7:
			arc.append(c + Vector2.from_angle(a + lerpf(-0.42, 0.42, n / 6.0) * (1.0 - 0.6 * k)) * bubble_r * lerpf(0.8, 1.25, out))
		draw_polyline(arc, col, 5.5 * (1.0 - 0.5 * k), true)
	for i in 3:                        # 三颗小水珠
		var d := Vector2.from_angle(TAU * i / 3.0 + 1.0)
		draw_circle(c + d * bubble_r * lerpf(0.5, 1.45, out), 6.0 * (1.0 - 0.6 * k), Color(BLUE_INK.lerp(BLUE, 0.35), 1.0 - k * k), true, -1.0, true)

func _z(t: float, strong: float, n: int) -> void:
	if t < 0.0 or t > Z_LIFE:
		return
	var k := t / Z_LIFE
	var a := smoothstep(0.0, 0.2, k) * (1.0 - smoothstep(0.6, 1.0, k)) * strong
	if a <= 0.01:
		return
	var s := lerpf(17.0, 33.0, k)
	var at := head + Vector2(-425.0 - 75.0 * k + 9.0 * sin(k * 5.0 + n), 5.0 - 280.0 * k)
	draw_set_transform(at, -0.18 + 0.12 * sin(k * 4.0 + n), _upright())
	var z := PackedVector2Array()
	for seg in [[Vector2(-1, -1), Vector2(1, -1)], [Vector2(1, -1), Vector2(-1, 1)], [Vector2(-1, 1), Vector2(1.05, 1)]]:
		for i in 6:
			z.append(seg[0].lerp(seg[1], i / 5.0) * s)
	_pencil(z, Color(INK, a), 5.5, n)
	draw_set_transform(Vector2.ZERO)

func _puff(t: float, big: float) -> void:
	var k := t / 0.9
	if k < 0.0 or k > 1.0:
		return
	var a := smoothstep(0.0, 0.08, k) * (1.0 - smoothstep(0.55, 1.0, k))
	var out := 1.0 - pow(1.0 - k, 2.5)
	draw_set_transform(nose + Vector2(lerpf(52.0, 215.0, out), lerpf(42.0, 58.0, out)), 0.0, Vector2.ONE * lerpf(0.45, 1.25, out) * lerpf(0.8, 1.1, big))
	var shape := PackedVector2Array()       # 合成一片再画，淡出时才不会看到里面的圆
	for q in [[Vector2(2, -5), 17.0], [Vector2(-17, 4), 12.0], [Vector2(21, 3), 14.0], [Vector2(4, 9), 12.0]]:
		var ring := PackedVector2Array()
		for i in 28:
			ring.append(q[0] + Vector2.from_angle(TAU * i / 28.0) * q[1])
		shape = ring if shape.is_empty() else Geometry2D.merge_polygons(shape, ring)[0]
	draw_colored_polygon(shape, Color(CREAM, a))
	shape.append(shape[0])
	draw_polyline(shape, Color(INK, a), 3.5, true)
	draw_set_transform(Vector2.ZERO)

## 每一滴的出发时间、方向是固定的（看第几滴），所以每一格都能重画
func _drops(t: float, long: float) -> void:
	for i in 34:
		var born := long * i / 34.0
		var u := (t - born) / 0.62
		if u <= 0.0 or u >= 1.0:
			continue
		var side := -1.0 if i % 2 else 1.0
		var back := smoothstep(0.25, 1.0, born / long)                 # 先从头飞出去，后来从身体、屁股
		var r1 := fposmod(i * 0.618, 1.0)
		var r2 := fposmod(i * 0.377, 1.0)
		var from := nose + Vector2(-20.0, -90.0).lerp(Vector2(-250.0, 120.0), back) + Vector2(side * lerpf(170.0, 130.0, back), lerpf(-110.0, 70.0, r1))
		var v := Vector2(side * lerpf(260.0, 560.0, r2), lerpf(-430.0, -120.0, r1)) * lerpf(1.0, 0.75, back)
		var s := u * 0.62
		var at := from + v * s + Vector2(0, 620.0 * s * s)
		var go := v + Vector2(0, 1240.0 * s)
		var r := lerpf(9.0, 15.0, r2) * (1.0 - 0.5 * u)
		var a := smoothstep(0.0, 0.08, u) * (1.0 - smoothstep(0.7, 1.0, u))
		draw_set_transform(at, go.angle())
		var p := PackedVector2Array()
		for k in 21:                       # 水滴：前面圆、后面尖
			var g := TAU * k / 20.0
			p.append(Vector2(cos(g) * r * (1.0 if cos(g) > 0.0 else 1.9), sin(g) * r * (1.0 if cos(g) > 0.0 else 1.0 + 0.75 * cos(g))))
		draw_colored_polygon(p.slice(0, 20), Color(BLUE, a))
		draw_polyline(p, Color(BLUE_INK, a), 3.0, true)
		draw_circle(Vector2(r * 0.3, -r * 0.3), r * 0.22, Color(1, 1, 1, a), true, -1.0, true)
	draw_set_transform(Vector2.ZERO)

func _swipe(t: float) -> void:
	var k := t / 0.27
	if k < 0.0 or k > 1.0:
		return
	for q in [[Vector2(672, 402), Vector2(716, 392), Vector2(752, 428)], [Vector2(694, 372), Vector2(748, 362), Vector2(790, 408)]]:
		var p := PackedVector2Array()
		for i in 13:
			var u := lerpf(0.35, 1.0, smoothstep(0.0, 0.3, k)) * i / 12.0
			p.append(q[0].lerp(q[1], u).lerp(q[1].lerp(q[2], u), u))
		_pencil(p, Color(INK, 1.0 - smoothstep(0.55, 1.0, k)), 7.5)

## 圆圆的「？」，跟 Z 同一支彩铅，粗一点、深一点；跟着头动
func _ask(t: float, left: float) -> void:
	var a := smoothstep(0.0, 0.08, t) * smoothstep(0.0, 0.35, left)
	if a <= 0.01:
		return
	var s := 62.0 * (smoothstep(0.0, 0.16, t) + 0.22 * sin(PI * clampf((t - 0.06) / 0.26, 0.0, 1.0)))
	draw_set_transform(head + Vector2(-6.0, -172.0 - 14.0 * (1.0 - smoothstep(0.0, 0.35, left))), 0.1 + 0.09 * sin(t * 3.6), _upright())
	var p := PackedVector2Array()
	for i in 19:                       # 上面的弯钩
		p.append((Vector2(0, -0.62) + Vector2.from_angle(lerpf(-PI * 1.02, PI * 0.36, i / 18.0)) * Vector2(0.56, 0.52)) * s)
	for i in range(1, 7):              # 收回中间，再往下一小段
		var u := i / 6.0
		p.append((Vector2(0.24, -0.15).lerp(Vector2(0.0, 0.02), u).lerp(Vector2(0.0, 0.02).lerp(Vector2(0.0, 0.34), u), u)) * s)
	_pencil(p, Color(INK.darkened(0.12), a), 14.0, 2.0)
	draw_circle(Vector2(0, 0.80) * s, 0.155 * s, Color(INK.darkened(0.12), a), true, -1.0, true)
	draw_set_transform(Vector2.ZERO)

func _star(t: float, n: int) -> void:
	if t < 0.0 or t > STAR_LIFE:
		return
	var k := t / STAR_LIFE
	var a := 1.0 - smoothstep(0.55, 1.0, k)
	var grow := smoothstep(0.0, 0.16, k) * (1.0 + 0.18 * sin(PI * clampf(k / 0.35, 0.0, 1.0)))
	var r: float = [23.0, 16.0][n % 2] * grow
	if r < 2.0:
		return
	var side: float = [-1.0, 1.0][n % 2]
	var up := 1.0 - pow(1.0 - k, 3.0)
	draw_set_transform(head + Vector2(-28.0 + side * lerpf(20.0, 34.0, up), -60.0 - [84.0, 46.0][n % 2] * up), side * lerpf(-0.3, 0.2, up))
	var pts := PackedVector2Array()    # 圆角星星
	for i in 61:
		var u := TAU * i / 60.0
		pts.append(Vector2.from_angle(u - PI / 2.0) * r * (0.78 + 0.22 * cos(5.0 * u) + 0.04 * cos(10.0 * u)))
	draw_colored_polygon(pts.slice(0, 60), Color(BUTTER, a))
	_pencil(pts, Color(INK, a), 3.5, n)
	draw_set_transform(Vector2.ZERO)
