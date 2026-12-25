extends CatAction
## 坐着打瞌睡：困、大哈欠、撑不住点头 → 睡着，一直睡下去、冒 ZZZ。坐着开始，坐着结束。
## 醒来只有两种：
##   poke()  玩家碰到它：泡泡破掉、惊醒，头上冒「？」，左看右看是谁碰它，再看你，坐好。睡着后任何时候都可以碰，从当时的样子接过去。
##   stop()  有下一个动作在等：睡够 nap 秒后自己慢慢醒（不惊醒）。没有动作在等就一直睡。
## 「累」靠四样东西一起：表情一步步变困；头越点越低；肩和背跟着软下来；耳朵往两边垂。

## 睡着以前 [秒, 头转, 头往前, 头往下, 身体软下来 0..1, 耳朵往外]
const KEYS := [
	[0.0, 0.0, 0, 0, 0.0, 0.0],
	[1.1, 0.03, 2, 8, 0.15, 0.08],
	[1.5, 0.02, 1, 5, 0.1, 0.05],
	[2.2, -0.08, 0, -7, -0.1, 0.14],         # 大哈欠
	[3.1, -0.09, 0, -8, -0.1, 0.16],
	[3.8, 0.03, 2, 8, 0.25, 0.12],
	[4.1, 0.05, 4, 13, 0.3, 0.14],
	[5.0, 0.20, 13, 40, 0.6, 0.21],          # 点一下头，又撑起来
	[5.7, 0.21, 14, 42, 0.62, 0.22],
	[6.5, 0.12, 8, 28, 0.5, 0.2],
	[6.7, 0.12, 8, 29, 0.52, 0.2],
	[8.1, 0.25, 17, 50, 0.92, 0.28],          # 撑不住，睡着了
]
const YAWN := [1.55, 2.2, 3.1, 3.6]               # 开始张、张到最大、开始合、合上
## 表情（cat_face.gd）。只看脸也要猜得到心情。睡着就一直闭眼、不笑。眼睛睁多大 [秒, 0 闭 .. 0.5 半闭、累 .. 1 醒着 .. 1.3 惊醒]
const OPEN := [
	[0.0, 1.0], [0.35, 1.0], [0.95, 0.53], [1.4, 0.46], [1.7, 0.0], [3.45, 0.0], [3.8, 0.46], [4.3, 0.41],
	[4.75, 0.0], [5.55, 0.0], [6.05, 0.41], [6.7, 0.34], [7.2, 0.0]]
## 嘴跟着眼皮慢慢松开，撑醒时合起来一点 [秒, 0 端正 .. 1 合不上]
const SLACK := [
	[0.0, 0.0], [0.6, 0.0], [1.5, 0.7], [3.1, 0.7], [3.8, 0.5], [5.0, 1.0], [5.6, 1.0], [6.1, 0.5], [6.7, 0.8], [7.4, 1.0]]
const ASLEEP := 7.2

## 睡着后不是一段重播的影片：头慢慢沉、耳朵、咂嘴、泡泡各有各的周期，凑不到一起，所以看不出接缝
const DIP := 7.3            # 头慢慢往下点一次，再慢慢回来
const SMACK := 9.7          # 咂咂嘴
const Z_FIRST := 0.4        # 睡着后多久冒第一个 Z
const Z_EVERY := 1.2       # 上一个还没散，下一个就飘上来：一直看得到两三个
const BUBBLE := 10.4        # 泡泡慢慢吹大、缩小；大部分时间小小的，不跟 Z 抢

## 惊醒 [碰到后几秒, 头转, 头往前, 头往下, 身体, 耳朵往外]，第一格 = 碰到时的样子
const JERK := [
	[0.2, -0.06, -4, -16, -0.35, -0.3],
	[0.45, 0.02, 0, 4, 0.05, -0.22],
	[0.75, 0.0, 0, 0, 0.0, -0.12],
	[0.95, 0.0, 0, 0, 0.0, -0.1],
	[1.25, -0.24, -7, -3, -0.1, -0.1],       # 谁碰我？看左边
	[1.85, -0.25, -7, -3, -0.1, -0.08],
	[2.3, 0.25, 18, -24, 0.12, -0.08],       # 再看右边
	[2.9, 0.27, 19, -24, 0.12, -0.06],
	[3.35, -0.1, -4, -2, 0.0, -0.02],       # 歪头看你：原来是你
	[4.3, -0.11, -4, -2, 0.0, -0.02],
	[5.0, 0.0, 0, 0, 0.0, 0.0]]
const JERK_OPEN := [[0.1, 1.3], [0.85, 1.25], [1.3, 1.12], [1.96, 1.1], [2.04, 0.0], [2.11, 0.0], [2.2, 1.12], [2.96, 1.1], [3.04, 0.0], [3.11, 0.0], [3.2, 1.05], [5.0, 1.0]]
## 眼珠先动，头才跟着转 [秒, 左右, 上下]
const JERK_LOOK := [[0.0, 0, 0], [0.85, 0, 0], [1.05, -20, 0], [1.95, -20, 0], [2.15, 20, 0], [2.95, 20, 0], [3.2, -6, 1], [4.3, -6, 1], [4.9, 0, 0]]
## 脸跟着头转过去 [秒, 左右]
const JERK_SIDE := [[0.0, 0], [0.9, 0], [1.25, -20], [1.9, -20], [2.3, 15], [2.9, 15], [3.35, -5], [4.3, -5], [5.0, 0]]
## 耳朵也跟着找声音：看哪边就往哪边转
const JERK_EARS := [[0.0, 0], [0.9, 0], [1.1, 0.13], [1.9, 0.11], [2.2, -0.11], [2.9, -0.09], [3.3, 0]]
const ASK := [0.4, 3.5]                 # 「？」什么时候冒出来、什么时候散掉（看到你就散）
const JERK_LEN := 5.0
## 自己慢慢醒：头先抬起来，眼睛最后才睁开
const CALM := [
	[1.2, 0.05, 3, 11, 0.25, 0.1],
	[1.9, 0.0, 0, 0, 0.0, 0.0]]
const CALM_OPEN := [[0.4, 0.0], [0.9, 0.38], [1.3, 0.44], [1.45, 0.0], [1.53, 0.0], [1.9, 1.0]]
const CALM_SLACK := [[0.2, 0.9], [0.9, 0.45], [1.35, 0.4], [1.8, 0.0]]
const CALM_LEN := 1.9

var nap := 20.0             # 有动作在等的时候，至少睡几秒才自己醒
var end := INF              # 几秒时开始醒
var poked := false
var _at_end := {}           # 开始醒那一刻的样子
var _t := 0.0

func _init() -> void:
	from = "sit"
	to = "sit"
	length = ASLEEP
	loop = true

func asleep() -> bool:
	return end == INF and _t >= ASLEEP

## 玩家碰到它。true = 这一下把它吵醒了
func poke() -> bool:
	if poked:
		return false
	_wake(true)
	return true

func stop() -> void:
	if end == INF and _t >= ASLEEP + nap:
		_wake(false)

func at_rest() -> bool:
	return _t >= end + (JERK_LEN if poked else CALM_LEN)

## 醒完了：不用等下一个动作来叫，自己结束
func over() -> bool:
	return at_rest()

func _wake(by_hand: bool) -> void:
	_at_end = _state(_t)
	end = _t
	poked = by_hand

func _at(keys: Array, t: float) -> float:
	for i in range(1, keys.size()):
		if t <= keys[i][0]:
			return lerpf(keys[i - 1][1], keys[i][1], ss(keys[i - 1][0], keys[i][0], t))
	return keys[-1][1]

func _pose(keys: Array, t: float) -> Array:
	for i in range(1, keys.size()):
		if t <= keys[i][0]:
			var u := ss(keys[i - 1][0], keys[i][0], t)
			return range(1, 6).map(func(k): return lerpf(keys[i - 1][k], keys[i][k], u))
	return keys[-1].slice(1)

## 每隔 every 秒一次，从第 first 秒开始，一次 long 秒：0 → 1 → 0
func _now_and_then(s: float, every: float, first: float, long: float) -> float:
	return hump(0.0, long, fposmod(s - first, every)) if s > first else 0.0

## 第 t 秒的样子：{pose: [头转, 往前, 往下, 身体, 耳朵], open, slack, gape, oh, blush, deep, bubble}
func _state(t: float) -> Dictionary:
	if t >= end:
		return _waking(t - end)
	var s := t - ASLEEP
	var deep := ss(0.0, 1.4, s)
	var o := {"pose": _pose(KEYS, t), "open": _at(OPEN, t), "slack": _at(SLACK, t), "gape": ss(YAWN[0], YAWN[1], t) * (1.0 - ss(YAWN[2], YAWN[3], t)),
		"oh": 0.0, "blush": lerpf(0.55, 0.8, deep), "deep": 1.6 * deep, "bubble": 0.0}          # 呼吸比醒着深，手机上也看得到身体起伏
	if s > 0.0:
		var u := fposmod(s, DIP) / DIP                      # 沉下去慢，回来快一点，但都不急
		var dip := ss(0.05, 0.6, u) * (1.0 - ss(0.68, 0.98, u)) * ss(0.9, 2.5, s)
		o.pose[0] += 0.07 * dip
		o.pose[1] += 4.0 * dip
		o.pose[2] += 18.0 * dip
		o.pose[3] += 0.06 * dip
		o.slack *= 1.0 - 0.75 * maxf(_now_and_then(s, SMACK, 4.6, 0.36), _now_and_then(s, SMACK, 5.1, 0.36))
		o.bubble = ss(0.3, 2.0, s) * (0.45 + 0.55 * sin(PI * fposmod(s / BUBBLE, 1.0)) ** 2)
	return o

func _waking(w: float) -> Dictionary:
	var a := _at_end
	var gone := 1.0 - ss(0.0, 0.1 if poked else 1.0, w)
	var pose := _pose([[0.0] + a.pose] + (JERK if poked else CALM), w)
	var open := _at([[0.0, a.open]] + (JERK_OPEN if poked else CALM_OPEN), w)
	return {"pose": pose, "open": open,
		"slack": a.slack * (1.0 - ss(0.0, 0.08, w)) if poked else _at([[0.0, a.slack]] + CALM_SLACK, w),
		"gape": a.gape * gone,
		"oh": ss(0.03, 0.12, w) * (1.0 - ss(0.9, 1.2, w)) if poked else 0.0,          # 吓一跳，嘴张成小小的 o
		"blush": lerpf(0.55, a.blush, gone), "deep": a.deep * gone, "bubble": 0.0 if poked else a.bubble * (1.0 - ss(0.0, 0.6, w))}

func apply(o: Dictionary, t: float, _d: float) -> void:
	_t = t
	var s := _state(t)
	var w := t - end                               # 醒了几秒（还没醒 = 负的）
	o.head_rot = s.pose[0] * 0.5                   # 歪少一点（两只眼看起来才一样斜），低头的份量改用往下沉补回来
	var sink: float = body.get("sink", 1.0)
	o.head_off = Vector2(s.pose[1], (s.pose[2] + 120.0 * maxf(s.pose[0], 0.0)) * lerpf(0.4, 1.0, sink))
	o.chest_y = 26.0 * sink * s.pose[3]                   # 肩和胸沉下来最多，屁股一点点
	o.hip_y = 9.0 * sink * s.pose[3]
	o.belly = 7.0 * sink * maxf(s.pose[3], 0.0)
	o.droop = 0.45 * s.pose[4]
	var last := JERK_LEN if poked else CALM_LEN
	o.sleepy = ss(0.0, 0.6, t) * (1.0 - ss(last - 0.6, last, w))
	o.look = Vector2(0, 4.0 * o.sleepy)            # 眼睛往下看一点点
	if poked:
		o.look = o.look * (1.0 - ss(0.0, 0.3, w)) + Vector2(_at(JERK_LOOK, w), _at(JERK_LOOK.map(func(k): return [k[0], k[2]]), w))
	if poked:
		o.ears = _at(JERK_EARS, w)
	o.face = {"open": s.open, "slack": s.slack, "gape": s.gape, "oh": s.oh, "blush": s.blush, "side": _at(JERK_SIDE, w) if poked else 0.0}
	o.deep = s.deep
	if s.bubble > 0.0:
		o.fx.append(["bubble", s.bubble])
	if poked and w < CatFx.POP_LIFE and _at_end.bubble > 0.1:
		o.fx.append(["pop", w])
	if poked and w > ASK[0] and w < ASK[1]:
		o.fx.append(["ask", w - ASK[0], ASK[1] - w])
	# Z：一个接一个，醒了就不再冒；惊醒时马上散掉，慢慢醒时在眼睛睁开以前淡掉
	var gone := 1.0 - (ss(0.0, 0.2, w) if poked else ss(0.0, 0.6, w))
	var n := int(floor((t - ASLEEP - Z_FIRST) / Z_EVERY))
	for i in range(maxi(n - 3, 0), n + 1):
		var born := ASLEEP + Z_FIRST + i * Z_EVERY
		if born < end and t > born and t < born + CatFx.Z_LIFE and gone > 0.0:
			o.fx.append(["z", t - born, gone, i % 4])
