class_name CatToy
extends Node2D
## 逗猫棒：棒子从画面上面伸下来，绳子吊着一撮羽毛。坐标是场景的（不是猫的）。
## 羽毛像秤锤一样吊着：手一动它慢半拍甩出去，停下来自己晃到停；碰到地会躺在地上；被拍会弹开；被按住就不动，绳子绷紧。
##   输入：want = 手指要它去哪；hold = 被按住的位置（null = 没有）；push() = 被拍
##   输出：at = 羽毛中间，pace = 走多快（慢慢跟上，猫用来分"慢慢拖"和"快快甩"）

const TUFT := preload("res://art/toy/feather.png")
const TIP := Vector2(28.8, 3.6) * 1.4        # 图里绑绳子的地方
const BIG := 0.88
const LINE := 540.0                          # 绳子多长
const LONG := 84.0                           # 绑绳子的地方到羽毛中间
const STRING := Color("d99c86")

var want := Vector2.ZERO
var hold: Variant = null
var floor_y := 885.0
var at := Vector2.ZERO
var pace := 0.0
var tight := 0.0                             # 按住时绳子被扯多紧（1 = 该滑走了）
var knot := Vector2.ZERO                     # 绑绳子的地方
var vel := Vector2.ZERO
var tip := Vector2.ZERO                      # 棒子尖
var turn := 0.0
var _spin := 0.0
var _was := Vector2.ZERO

func put(p: Vector2) -> void:
	want = p
	tip = p - Vector2(0, LINE + LONG)
	knot = p - Vector2(0, LONG)
	at = p
	_was = p
	vel = Vector2.ZERO

func push(v: Vector2) -> void:
	vel += v
	_spin += v.x * 0.010

func step(d: float) -> void:
	if d <= 0.0:
		return
	var goal := Vector2(want.x, minf(want.y, floor_y - 20.0)) - Vector2(0, LINE + LONG)
	var n := maxi(1, int(ceil(d / 0.004)))
	var h := d / n
	for i in n:
		tip = tip.lerp(goal, 1.0 - exp(-h * 16.0))
		if hold != null:
			vel = Vector2.ZERO
			knot = knot.lerp(hold, 1.0 - exp(-h * 40.0))
			continue
		vel += Vector2(0, 5200.0) * h
		vel *= exp(-h * 3.4)
		knot += vel * h
		var rope := knot - tip                       # 绳子：拉直了才有力，像橡皮筋一样软一点
		if rope.length() > LINE:
			var dir := rope.normalized()
			knot = tip + dir * lerpf(rope.length(), LINE, 1.0 - exp(-h * 90.0))
			vel -= dir * maxf(0.0, vel.dot(dir)) * (1.0 - exp(-h * 60.0))
		if knot.y > floor_y - 24.0:                  # 躺在地上，拖着走
			knot.y = floor_y - 24.0
			vel.y = minf(vel.y, 0.0)
			vel.x *= exp(-h * 5.0)
	tight = clampf(((knot - tip).length() - LINE) / 420.0, 0.0, 1.0) if hold != null else 0.0
	# 羽毛本身再慢半拍；快到地上就往旁边躺
	var low := smoothstep(floor_y - 150.0, floor_y - 40.0, knot.y)
	var lay := 1.25 * (signf(turn) if absf(turn) > 0.1 else 1.0)
	var lean := clampf(vel.x * 0.0011, -1.1, 1.1)
	_spin += ((lerpf(lean, lay, low) - turn) * 150.0 - _spin * 11.0) * d
	turn += _spin * d
	at = knot + Vector2(0, LONG).rotated(turn)
	pace = lerpf(pace, (at - _was).length() / d, 1.0 - exp(-d * 7.0))
	_was = at
	queue_redraw()

func _draw() -> void:
	var rope := knot - tip
	var slack := maxf(0.0, LINE - rope.length())
	var pts := PackedVector2Array()
	for i in 21:
		var u := i / 20.0
		pts.append(tip + rope * u + Vector2(slack * 0.22, slack * 0.55) * sin(PI * u))
	draw_polyline(pts, STRING, 4.0, true)
	# 棒子：跟小店那根同样的木头色，从画面上面伸下来，握把在画面外
	var far := tip + Vector2(0.24, -1.0) * 2600.0
	draw_line(tip, far, Color("c08a5c"), 15.0, true)
	draw_line(tip, far, Color("e2b88d"), 9.0, true)
	draw_line(tip + Vector2(-2, 0), far + Vector2(-2, 0), Color("efcfab"), 3.0, true)
	draw_circle(tip, 12.0, Color("b9793f"), true, -1.0, true)
	draw_circle(tip, 8.5, Color("dba35f"), true, -1.0, true)
	draw_set_transform(knot, turn, Vector2.ONE * BIG)
	draw_texture(TUFT, -Vector2(TIP.x + 26.0, TIP.y + 12.0))
	draw_set_transform(Vector2.ZERO)
