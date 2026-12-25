class_name EatAction
extends CatAction
## 吃饭：看到盆 → 低头闻一闻 → 一口一口吃，猫粮从小山变空 → 抬头、舔嘴两下 → 坐好。坐着开始，坐着结束。
## 头的高度跟着猫粮走：小山时抬高一点吃山顶，越吃越低，最后整张脸埋进盆里。
## 这里只算「第几秒是什么样子」，写进 o（曲线猫本来就有的）和 o.eat（cat_eat.gd 画的盆、身体、舌头）。

const SIT_NOSE := Vector2(442.0, 311.1)
const NOSE_X := 652.0
## 每一层猫粮，鼻子碰到时多高（图里那一层的顶）
const TOUCH: Array[float] = [592.0, 616.0, 638.0, 660.0, 671.0, 685.0, 697.0, 708.0, 716.0]
const HOVER := 30.0                     # 嚼的时候头抬起多少
## 每一口 [几秒, 咬几下, 叼起来的那颗, 嚼的时候眼睛睁开吗, 头歪, 往左右]。长短不一样，才不像机器
const BITES := [
	[1.25, 2, "bite2", 0, 0.03, -6.0],
	[0.70, 2, "", 0, -0.02, 8.0],
	[1.35, 3, "bite", 1, -0.04, 4.0],
	[0.75, 2, "", 0, 0.03, -10.0],
	[1.20, 2, "bite2", 0, 0.04, -4.0],
	[0.70, 2, "", 0, -0.02, 10.0],
	[1.30, 3, "bite", 1, -0.03, 2.0],
	[1.10, 3, "", 0, 0.03, -8.0]]
const DOWN := 0.45                      # 开始低头
const SWAP := 0.78                      # 换成趴着的身体（头冲得最快的时候）
const NEAR := 1.25                      # 到盆上面
const FIRST := 1.85                     # 第一口
const CHEW := 4.3                       # 一秒嚼几下
const UP := 0.85                        # 抬头多久
const LICKS := [[1.0, 1.62], [1.72, 2.36]]      # 抬头开始后几秒舔
const AFTER := 3.5                      # 抬头开始后几秒坐好

var _starts: Array[float] = []
var _done := 0.0                        # 吃完、开始抬头

func _init() -> void:
	from = "sit"
	to = "sit"
	_done = FIRST
	for b in BITES:
		_starts.append(_done)
		_done += b[0]
	_done += 0.1
	length = _done + AFTER

## 鼻子要到 nose、头再转 rot，head_off 是多少
static func _reach(nose: Vector2, rot: float) -> Vector2:
	var arm := (CurveCat.NOSE - CurveCat.NECK).rotated(CurveArt.HEAD_SIT_ROT)
	return nose - SIT_NOSE - (arm.rotated(rot) - arm)

static func _keys(k: Array, t: float) -> float:
	for i in range(1, k.size()):
		if t <= k[i][0]:
			return lerpf(k[i - 1][1], k[i][1], smoothstep(k[i - 1][0], k[i][0], t))
	return k[-1][1]

func apply(o: Dictionary, t: float, _d: float) -> void:
	var w := t - _done                                     # 开始抬头几秒了
	var nose := Vector2(NOSE_X, TOUCH[0] - 34.0)
	var rot := 0.0
	var level := 0.0
	var chew := 0.0                                        # 正在嚼多少
	var beat := 0.0                                        # 嚼的节拍 0..1..0
	var open := 0.0
	var bite := 0.0
	var e := {"level": 0.0, "body": 0.0, "cat": 1.0, "wide": 1.0, "tall": 1.0, "tail": 0.0, "chin": 0.0, "deep": 0.0, "wag": 0.0, "squash": 0.0, "sniff": 0.0, "lick": [0.0, 0.0], "held": ["bite", 0.0], "bits": []}

	# ---- 一口一口 ----
	var before := TOUCH[0] - 34.0                          # 上一口嚼的时候头在哪
	var lean := 0.0
	for i in BITES.size():
		var b: Array = BITES[i]
		var s := t - _starts[i]
		if s < 0.0:
			break
		var long: float = b[0]
		var many: int = b[1]
		var down := 0.16
		var munch := 0.17 * many
		var top := TOUCH[i] - HOVER * (1.0 if long > 1.0 else 0.55)
		var low := TOUCH[i + 1] - 1.0
		var x: float = lerpf(lean, b[5], ss(0.0, down, s))
		var y := lerpf(before, TOUCH[i], ss(0.0, down, s))
		if s > down:
			y = lerpf(TOUCH[i], low, ss(down, down + munch, s)) - 9.0 * absf(sin(PI * clampf((s - down) / munch, 0.0, 1.0) * many))
			y = lerpf(y, top, ss(down + munch, down + munch + 0.2, s))
			bite = 1.0 - ss(down + munch, down + munch + 0.12, s)
		var from_chew := down + munch + 0.16
		chew = ss(from_chew, from_chew + 0.08, s) * (1.0 - ss(long - 0.1, long, s)) if long > 1.0 else 0.35 * ss(down, down + 0.1, s) * (1.0 - ss(long - 0.1, long, s))
		beat = 0.5 - 0.5 * cos(TAU * CHEW * (s - from_chew))
		y -= chew * 5.0 * beat
		nose = Vector2(NOSE_X + x, y)
		rot = b[4] * ss(from_chew, from_chew + 0.25, s) * (1.0 - ss(long - 0.2, long, s))
		open = b[3] * ss(from_chew, from_chew + 0.12, s) * (1.0 - ss(long - 0.16, long - 0.04, s))
		level = i + ss(down + munch * 0.35, down + munch * 0.75, s)
		e.held = [b[2] if b[2] != "" else "bite", 0.0 * ss(down + munch * 0.6, down + munch * 0.8, s) * (1.0 - ss(from_chew + 0.14, from_chew + 0.24, s))]
		# 溅起来的碎屑
		for k in 2:
			var a: float = s - down - 0.12 - 0.13 * k
			var far: float = [-1.0, 1.0, -0.6][(k + i) % 3]
			if a > 0.0 and a < 0.42 and i < 7:
				e.bits.append(["bite", Vector2(nose.x + far * (185.0 + 190.0 * a), TOUCH[i] + 100.0 - 330.0 * a + 1000.0 * a * a), 0.34 + 0.05 * k, 7.0 * a * far, 1.0 - ss(0.3, 0.42, a)])
		before = top
		lean = b[5]

	# ---- 低头、抬头 ----
	var go := pow(clampf((t - DOWN) / (NEAR - DOWN), 0.0, 1.0), 1.0)
	go = ss(0.0, 1.0, go)
	var back := ss(0.0, UP, w)
	var k := go * (1.0 - back)                             # 0 = 坐好，1 = 在盆上面
	var at := SIT_NOSE.lerp(nose, k) + Vector2(46.0, -26.0) * sin(PI * k)          # 走弧线：先往前伸，再往下
	at += Vector2(0, -9.0) * hump(0.1, 0.5, t)             # 低头前先抬一点点
	at += Vector2(0, -8.0) * hump(UP - 0.1, UP + 0.45, w)
	rot += -0.10 * sin(PI * go) * (1.0 if t < NEAR else 0.0) + 0.05 * hump(0.0, UP, w)
	# 闻一闻
	var smell := ss(NEAR - 0.1, NEAR + 0.05, t) * (1.0 - ss(FIRST - 0.15, FIRST, t))
	e.sniff = smell * maxf(0.0, sin(TAU * 4.6 * (t - NEAR)))
	at.y += 4.0 * e.sniff
	# 舔嘴
	for l in LICKS:
		if w > l[0] and w < l[1]:
			var u: float = (w - l[0]) / (l[1] - l[0])
			var way := 1.0 if l[0] < 1.5 else -1.0
			e.lick = [ss(0.0, 0.16, u) * (1.0 - ss(0.84, 1.0, u)), way * lerpf(1.0, -1.0, ss(0.38, 0.66, u))]
			rot += 0.025 * way * sin(PI * u)
			at.y -= 4.0 * sin(PI * u)
	e.chin = ss(0.10, 0.35, k)
	e.deep = ss(618.0, 652.0, at.y)
	o.head_rot = rot
	o.head_off = _reach(at, rot)

	# ---- 身体 ----
	var swap_up := w - 0.44                                # 抬头时换回坐着的身体
	var a_down := 1.0 if t >= SWAP else 0.0
	e.body = a_down if swap_up < 0.0 else 0.0               # 直接换，不淡入淡出：淡的那几格会看到两条背
	e.cat = 1.0 - e.body
	var near := maxf(1.0 - ss(SWAP, SWAP + 0.4, t), ss(-0.36, -0.08, swap_up))          # 1 = 跟坐着的一样长
	e.wide = lerpf(1.0, 1.165, near)
	e.tail = 27.0 * near
	e.tall = 1.0 - 0.065 * near + 0.010 * sin(TAU * t / 2.8) - 0.012 * bite - 0.02 * hump(SWAP + 0.1, SWAP + 0.6, t)
	var sink := maxf(ss(DOWN, SWAP + 0.1, t) * (1.0 if w < 0.0 else 0.0), 1.0 - ss(0.3, 1.05, w) if w >= 0.0 else 0.0)
	o.chest_y = -32.0 * sink                               # 背拱起来，跟趴着的图一样高
	o.hip_y = 4.0 * sink
	o.hold = 0.55 * sink
	# 尾巴：高兴地慢慢摇，嚼的时候尾尖快一点
	var glad := ss(NEAR, FIRST + 0.5, t) * (1.0 - ss(-0.6, -0.1, w) * (1.0 - ss(0.5, 1.1, w))) * (1.0 - ss(AFTER - 0.8, AFTER, w))
	o.wag = glad * 0.10 * sin(TAU * t / 1.5)
	e.wag = o.wag + 0.05 * (1.0 - near) * sin(TAU * t / 2.6)
	e.squash = 0.022 * chew * beat + 0.012 * bite

	# ---- 脸 ----
	var face: Dictionary = o.face
	var joy := ss(FIRST - 0.35, FIRST - 0.15, t) * (1.0 - open)
	if w > 0.0:
		joy = 1.0 - ss(2.68, 2.76, w)
	face.joy = clampf(joy, 0.0, 1.0)
	face.open = 1.0 + 0.12 * hump(0.05, 0.9, t)
	face.puff = 1.0 * chew * (0.55 + 0.45 * beat)
	face.slack = 0.95 * chew * (1.0 - beat) + 0.6 * bite
	face.blush = 0.55 + 0.35 * ss(FIRST, FIRST + 1.0, t) * (1.0 - ss(AFTER - 0.7, AFTER, w))
	face.at = Vector2(0, 5.0 * k + 2.0 * chew * beat)
	o.look = Vector2(lerpf(0.0, 13.0, ss(0.05, 0.2, t)), lerpf(0.0, 14.0, ss(0.05, 0.2, t))) * (1.0 - ss(0.2, 0.5, w))
	if open > 0.0:
		o.look = Vector2(-10, -6)
	o.ears = 0.05 * hump(0.05, 0.4, t) + 0.035 * chew * sin(TAU * CHEW * 0.5 * t)
	o.droop = 0.03 * k
	o.busy = 1.0 - (1.0 - ss(0.0, 0.3, t)) - ss(AFTER - 0.5, AFTER, w)          # 吃的时候不东张西望
	e.level = level
	o.eat = e
