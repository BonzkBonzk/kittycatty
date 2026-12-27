class_name EatAction
extends CatAction
## 吃饭：看到盆 → 低头闻一闻 → 一口一口吃，猫粮从小山变空 → 抬头、舔嘴两下 → 坐好。坐着开始，坐着结束。
## 头的高度跟着猫粮走：小山时抬高一点吃山顶，越吃越低，最后整张脸埋进盆里。
## 这里只算「第几秒是什么样子」，写进 o（曲线猫本来就有的）和 o.eat（cat_eat.gd 画的盆、身体、舌头）。

## 饿不饿决定吃得多快：hunger 0 = 平常（小口、多嚼几下、停一停、抬头看看你），1 = 很饿（大口、嚼两三下就再吃）。
## 快慢靠节奏，不是把整段放慢。饱肚的数值由别的地方算，这里只收 0 到 1。

const SIT_NOSE := Vector2(442.0, 311.1)
const NOSE_X := 652.0
const LAYERS := 24.0                    # 猫粮从小山到剩碎屑分几层（cat_eat.gd 的图 food0 … food24）
## 吃到第几层，鼻子碰到猫粮时多高
const TOUCH: Array[Vector2] = [Vector2(0, 595), Vector2(1, 613), Vector2(4, 621), Vector2(6, 638), Vector2(8, 655), Vector2(10, 673), Vector2(13, 689), Vector2(16, 701), Vector2(20, 711), Vector2(24, 716)]
const HOVER := 30.0                     # 嚼的时候头抬起多少
const PEEK := 492.0                     # 停下来看你的时候鼻子多高：下巴要整个高过盆边，不然下巴线和盆边叠成两条
## 每一口不一样，才不像机器：[嚼多久的倍数, 头歪, 往左右]
const MOOD := [[1.15, 0.03, -6.0], [0.55, -0.02, 8.0], [1.30, -0.04, 4.0], [0.65, 0.03, -10.0], [1.20, 0.04, -4.0], [0.60, -0.02, 10.0], [1.30, -0.03, 2.0], [0.90, 0.03, -8.0], [1.25, -0.03, 6.0], [0.60, 0.02, -3.0], [1.10, 0.04, 7.0], [1.00, -0.02, -5.0]]
const PEEK_BACK := 47.0                 # 抬头看你时头也往后收一点
const DOWN := 0.45                      # 开始低头
## 头和身体一起走：k = 头走了多少（0 坐好，1 在盆上面），身体的外框用同一个 k 变，头永远不会离开脖子
const SWAP := 0.06                      # k 到这里换成趴着的图：这一刻把它的外框变成跟坐着一样，所以看不出换。直接换，不淡入淡出
const PEEK_K := 0.80                    # 抬头看你的时候，头回到路上的这个地方，身体也跟着起来一点
const NEAR := 1.25                      # 到盆上面
const UP := 0.85                        # 抬头多久
const LICKS := [[1.0, 1.62], [1.72, 2.36]]      # 抬头开始后几秒舔
const TUCK := -95.0
const AFTER := 3.5                      # 抬头开始后几秒坐好

var hunger := 0.0
var _first := 0.0                       # 第一口
var _chew := 0.0                        # 一秒嚼几下
var _bites: Array[Dictionary] = []
var _done := 0.0                        # 吃完、开始抬头

var _own := {}                          # 小猫：坐着伸头吃，数字在它自己的 BODY 的 eat
var _pace := 1.0
var _full := 0.0                        # 开始时猫粮在第几层：一盆分几次吃，盆里剩多少就从那里吃起

func _init(how_hungry := 0.0, level_from := 0.0, level_to := LAYERS) -> void:
	from = "sit"
	to = "sit"
	hunger = clampf(how_hungry, 0.0, 1.0)
	_full = level_from
	_first = NEAR + lerpf(1.25, 0.6, hunger)
	_chew = lerpf(3.3, 4.3, hunger)
	var many := roundi(lerpf(12.0, 8.0, hunger))
	var at := _first
	for i in many:
		var m: Array = MOOD[i]
		var peek := hunger < 0.5 and (i == many / 3 or i == many * 3 / 4)
		var b := {"at": at, "from": lerpf(level_from, level_to, i / float(many)), "to": lerpf(level_from, level_to, (i + 1) / float(many)), "tilt": m[1], "x": m[2],
			"down": lerpf(0.24, 0.16, hunger), "times": 2 if hunger < 0.5 or m[0] < 1.0 else 3, "up": lerpf(0.28, 0.2, hunger),
			"chew": lerpf(1.2, 0.4, hunger) * m[0], "rest": lerpf(0.28, 0.0, hunger) * m[0], "peek": 1.0 if peek else 0.0,
			"open": 1.0 if peek or (hunger >= 0.5 and i % 4 == 2) else 0.0}
		if peek:
			b.chew = 1.9
			b.up = 0.42
		b.munch = lerpf(0.26, 0.17, hunger) * b.times
		b.long = b.down + b.munch + b.up + b.chew + b.rest
		_bites.append(b)
		at += b.long
	_done = at + 0.1
	length = _done + AFTER

func start() -> void:
	_own = body.get("eat", {})
	if not _own.is_empty():
		_pace = _own.pace
		length = (_done + AFTER) / _pace

func _touch(level: float) -> float:
	return _height(level) + _own.get("dy", 0.0)

static func _height(level: float) -> float:
	for i in range(1, TOUCH.size()):
		if level <= TOUCH[i].x:
			return remap(level, TOUCH[i - 1].x, TOUCH[i].x, TOUCH[i - 1].y, TOUCH[i].y)
	return TOUCH[-1].y

## 鼻子要到 nose、头再转 rot，head_off 是多少
func _reach(nose: Vector2, rot: float) -> Vector2:
	var sit: Vector2 = _own.get("nose", SIT_NOSE)
	var arm: Vector2 = (CurveCat.NOSE - CurveCat.NECK).rotated(CurveArt.HEAD_SIT_ROT) if _own.is_empty() else sit - _own.neck
	return nose - sit - (arm.rotated(rot) - arm)

static func _keys(k: Array, t: float) -> float:
	for i in range(1, k.size()):
		if t <= k[i][0]:
			return lerpf(k[i - 1][1], k[i][1], smoothstep(k[i - 1][0], k[i][0], t))
	return k[-1][1]

func apply(o: Dictionary, t: float, _d: float) -> void:
	t *= _pace
	var sit_nose: Vector2 = _own.get("nose", SIT_NOSE)
	var nose_x: float = _own.get("x", NOSE_X)
	var w := t - _done                                     # 开始抬头几秒了
	var nose := Vector2(nose_x, _touch(_full) - 34.0)
	var rot := 0.0
	var level := _full
	var chew := 0.0                                        # 正在嚼多少
	var beat := 0.0                                        # 嚼的节拍 0..1..0
	var open := 0.0
	var bite := 0.0
	var agape := 0.0                                       # 凑下去时张大嘴（小猫）
	var crumb := 0.0                                       # 咬着提起来的那一颗还露出多少（小猫）
	var yum := 0.0                                         # 这一口特别好吃：嚼的时候笑着眯一下（小猫）
	var peek := 0.0                                        # 停下来看你
	var rise := 0.0                                        # 看你的时候头抬起来多少
	var e := {"bowl": 1.0, "level": _full, "body": 0.0, "cat": 1.0, "low": 0.0, "sit": [Vector2.ZERO, 0.0], "tall": 1.0, "chin": 0.0, "deep": 0.0, "wag": 0.0, "squash": 0.0, "sniff": 0.0, "lick": [0.0, 0.0], "bits": []}

	# ---- 一口一口 ----
	var before := _touch(_full) - 34.0                        # 上一口嚼的时候头在哪
	var lean := 0.0
	for i in _bites.size():
		var b := _bites[i]
		var s: float = t - b.at
		if s < 0.0:
			break
		var bit: float = b.down + b.munch                    # 咬完
		var high: float = bit + b.up                         # 头抬好、开始嚼
		var end: float = high + b.chew
		var hit := _touch(b.from)
		var low := _touch(b.to) - 1.0
		var small: float = 0.55 if b.chew < 0.4 else 1.0
		agape = ss(0.0, 0.5 * b.down, s) * (1.0 - ss(b.down + 0.02, b.down + 0.12, s))
		var top: float = _touch(b.to) - _own.get("hover", HOVER) * small
		var y := lerpf(before, hit, ss(0.0, b.down, s))
		crumb = ss(b.down, bit, s) * (1.0 - ss(high + 0.04, high + 0.30, s))
		yum = ss(high + 0.35, high + 0.45, s) * (1.0 - ss(end - 0.25, end - 0.12, s)) * float(i % 3 == 1 and b.peek == 0.0)
		if s > b.down:
			var m := clampf((s - b.down) / b.munch, 0.0, 1.0)
			y = lerpf(hit, low, m) - 9.0 * absf(sin(PI * m * b.times))
			y = lerpf(y, top, ss(bit, high, s))
			rise = b.peek * ss(bit, high + 0.1, s) * (1.0 - ss(end - 0.35, b.long, s))
			y = lerpf(y, _own.get("peek", PEEK), rise)
			bite = 1.0 - ss(bit, bit + 0.12, s)
		var on := ss(high - 0.06, high + 0.04, s)
		chew = on * (1.0 - ss(end - 0.1, end, s)) * (1.0 if small == 1.0 else 0.6)
		beat = 0.5 - 0.5 * cos(TAU * _chew * (s - high))
		y -= chew * 5.0 * beat
		y += 4.0 * hump(end, b.long, s) * signf(b.rest)      # 吞下去，头点一下
		nose = Vector2(nose_x + lerpf(lean, b.x, ss(0.0, b.down, s)) - PEEK_BACK * rise, y)
		rot = (b.tilt - 0.05 * b.peek) * ss(high - 0.05, high + 0.25, s) * (1.0 - ss(end - 0.1, b.long, s))
		open = b.open * ss(high - 0.05, high, s) * (1.0 - ss(end - 0.05, end, s))
		peek = b.peek * open
		level = lerpf(b.from, b.to, ss(b.down + 0.05, bit, s))
		# 溅起来的碎屑
		for k in 1 + int(hunger >= 0.5):
			var a: float = s - b.down - 0.12 - 0.13 * k
			var far: float = [-1.0, 1.0, -0.6][(k + i) % 3]
			if a > 0.0 and a < 0.42 and b.to < 20.0:
				e.bits.append(["bite", Vector2(nose.x + far * (185.0 + 190.0 * a), hit + 100.0 - 330.0 * a + 1000.0 * a * a), 0.34 + 0.05 * k, 7.0 * a * far, 1.0 - ss(0.3, 0.42, a)])
		before = top
		lean = b.x

	# ---- 低头、抬头 ----
	var go := pow(clampf((t - DOWN) / (NEAR - DOWN), 0.0, 1.0), 1.0)
	go = ss(0.0, 1.0, go)
	nose.y = lerpf(nose.y, _touch(_full) - 34.0, ss(0.0, 0.4, w))          # 先从盆里抬出来，再跟身体一起起来
	var back := ss(0.1, UP, w)
	var k := go * (1.0 - back)                             # 0 = 坐好，1 = 在盆上面
	var at := sit_nose.lerp(nose, k) + Vector2(0.0, -12.0) * sin(PI * k)          # 走一点点弧线
	at += Vector2(0, -9.0) * hump(0.1, 0.5, t)             # 低头前先抬一点点
	at += Vector2(0, -8.0) * hump(UP - 0.1, UP + 0.45, w)
	rot += -0.10 * sin(PI * go) * (1.0 if t < NEAR else 0.0) + 0.05 * hump(0.0, UP, w)
	# 闻一闻
	var smell := ss(NEAR - 0.1, NEAR + 0.05, t) * (1.0 - ss(_first - 0.15, _first, t))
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
	e.deep = ss(618.0, 652.0, at.y - _own.get("dy", 0.0)) * float(_own.is_empty())
	o.head_rot = rot
	o.head_off = _reach(at, rot)

	# 远的那只前脚：盆在的时候收到近的那只后面，不然只露出一条深色的边，夹在猫和盆中间。盆淡掉以后再踏回去
	# 小猫的盆小，挡不住胸口下面，所以反过来：盆先收走，脚才慢慢踏回去
	var mid := _own.is_empty()
	var tucked := 0.24 if mid else 0.36
	var out := AFTER - (0.65 if mid else 0.76)
	var done := AFTER - (0.05 if mid else 0.02)
	var tuck := ss(0.0, tucked, t) * (1.0 - ss(out, done, w))
	o.paws.FF.off += Vector2(_own.get("tuck", TUCK) * tuck, -10.0 * (hump(0.0, tucked, t) + hump(out, done, w)))
	e.bowl = ss(0.12, 0.34, t) * (1.0 - ss(AFTER - 0.85, AFTER - 0.45, w)) if mid else ss(0.36, 0.56, t) * (1.0 - ss(AFTER - 1.12, AFTER - 0.78, w))

	# ---- 身体 ----
	e.body = 1.0 if k > SWAP else 0.0
	e.cat = 1.0 - e.body
	var near := minf(1.0, SWAP / maxf(k, 0.001))        # 坐着的外框停在换好的那一刻
	e.sit = [_reach(sit_nose.lerp(nose, minf(k, SWAP)) + Vector2(0.0, -12.0) * sin(PI * minf(k, SWAP)), rot * near) if k > SWAP else o.head_off, rot * near]
	e.low = clampf((k * lerpf(1.0, PEEK_K, rise) - SWAP) / (1.0 - SWAP), 0.0, 1.0)
	e.tall = 1.0 + e.low * (0.010 * sin(TAU * t / 2.8) - 0.012 * bite)
	# 尾巴：高兴地慢慢摇，嚼的时候尾尖快一点
	var glad := ss(NEAR, _first + 0.5, t) * (1.0 - ss(-0.6, -0.1, w) * (1.0 - ss(0.5, 1.1, w))) * (1.0 - ss(AFTER - 0.8, AFTER, w))
	o.wag = glad * 0.10 * sin(TAU * t / lerpf(2.4, 1.5, hunger))
	e.wag = o.wag + 0.05 * e.low * sin(TAU * t / 2.6)
	e.squash = 0.022 * chew * beat + 0.012 * bite

	# ---- 脸 ----
	var face: Dictionary = o.face
	var joy := ss(_first - 0.35, _first - 0.15, t) * (1.0 - open)
	if w > 0.0:
		joy = 1.0 - ss(2.68, 2.76, w)
	face.joy = clampf(joy, 0.0, 1.0)
	face.open = 1.0 + 0.12 * hump(0.05, 0.9, t)
	face.puff = 1.0 * chew * (0.55 + 0.45 * beat)
	face.slack = 0.95 * chew * (1.0 - beat) + 0.6 * bite
	face.blush = 0.55 + 0.35 * ss(_first, _first + 1.0, t) * (1.0 - ss(AFTER - 0.7, AFTER, w))
	face.at = Vector2(0, 5.0 * k + 2.0 * chew * beat)
	o.look = Vector2(lerpf(0.0, 13.0, ss(0.05, 0.2, t)), lerpf(0.0, 14.0, ss(0.05, 0.2, t))) * (1.0 - ss(0.2, 0.5, w))
	if open > 0.0:
		o.look = Vector2(-10, -6) * (1.0 - peek)
		face.open *= 1.0 - clampf(2.5 * hump(0.45, 0.6 if _own.is_empty() else 0.85, fposmod(t, 1.7)), 0.0, 1.0) * peek      # 看你的时候眨一下眼
	# 小猫：跟吃鸡肉一样，眼睛张着看猫粮，张大嘴咬，嘴一开一合地嚼。舔嘴时才眯起来笑
	if not mid:
		face.joy = yum if w < 0.0 else ss(0.80, 0.98, w) * (1.0 - ss(2.68, 2.76, w))
		face.slack = 0.0
		face.wide = maxf(agape, 0.62 * chew * (1.0 - beat))
		face.puff = chew * (0.4 + 0.6 * beat)
		face.at.y += 9.0 * k * (1.0 - peek)                # 低着头看猫粮
		if crumb > 0.05 and w < 0.0:
			e.bits.append(["bite", at + face.at + Vector2(4, 33), 0.95 * crumb, 0.3, 1.0])
		if open <= 0.0 and w < 0.0:
			o.look = Vector2(lerpf(13.0, 4.0, k), lerpf(14.0, 22.0, k)) * ss(0.05, 0.2, t)
	o.ears = 0.05 * hump(0.05, 0.4, t) + 0.06 * peek * hump(0.0, 0.5, fposmod(t, 1.1)) + 0.035 * chew * sin(TAU * _chew * 0.5 * t)
	o.droop = 0.03 * k
	o.busy = 1.0 - (1.0 - ss(0.0, 0.3, t)) - ss(AFTER - 0.5, AFTER, w)          # 吃的时候不东张西望
	e.level = level
	o.eat = e
