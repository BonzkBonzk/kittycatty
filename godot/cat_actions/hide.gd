class_name HideAction
extends WalkAction
## 躲起来：先看你一眼 → 小跑到草丛后面 → 蹲下去，只剩耳朵尖（它以为自己很小，没人看得到）→ 慢慢升上来露出两只圆眼睛，看到你就缩回去
## → 过一会儿抬头小声喵一下，又缩回去 → 被找到（poke）：眼睛一亮，跳一下，开心地跑出来。
## 站着开始，站着结束。蹲下去 = 整只猫往下移（o.sink），身体被草丛挡着；地面以下的由 curve_cat.gd 裁掉。
##   peeks    = 探头几次以后自己出来（游戏里要等玩家找，就设很大）
##   own_bush = 要不要自己带一丛草（庭院里已经有东西可以躲，就不用；那时候 near、away 设成要走多远）

const DOWN := 290.0                     # 蹲到只剩耳朵尖
const DEEP := 425.0                     # 吓到的时候，整只缩到看不见
const BUSH_X := 640.0                   # 草丛在猫的正前方
const TROT := 0.30                      # 小跑停下来要多少秒的路（起步、停下各 0.6 秒，平均一半）

var peeks := 2
var own_bush := true
var near := 850.0
var away := 1500.0
var state := "look"                     # look → go → hide → found → out → done
var gone := 0.0                         # 走了多远
var _t := 0.0                           # 这一段过了几秒
var _n := 0                             # 第几次探头
var _rustle := 99.0
var _sink := 0.0
var _left := false

func _init() -> void:
	super()
	stride = 56.0
	period = 0.52
	duty = 0.58
	high = 1.25

func start() -> void:
	super()
	_go("look")
	gone = 0.0
	_n = 0
	_sink = 0.0
	_left = false

func _go(s: String) -> void:
	state = s
	_t = 0.0

func stop() -> void:                    # 有别的动作在等：自己出来
	_left = true

func poke() -> bool:
	if state != "hide" or _t < 0.5:
		return false
	_left = true
	return true

func at_rest() -> bool:
	return state == "done"

func over() -> bool:
	return state == "done"

func _trot(o: Dictionary, d: float, far: float) -> bool:
	var v := stride / (duty * period)
	stopping = far - gone <= v * TROT * 1.0 and amp > 0.0 or stopping
	super.apply(o, 0.0, d)
	gone += o.speed * d
	o.bob *= 0.6                          # 小碎步，身体不要颠太高
	return stopping and super.at_rest()

func apply(o: Dictionary, _time: float, d: float) -> void:
	_t += d
	_rustle += d
	o.sleepy = 1.0 - ss(near + away - 130.0, near + away - 15.0, gone)      # 不东张西望、不眨眼；快停下来才慢慢恢复
	var bush := BUSH_X + near - gone
	match state:
		"look":                         # 回头看你有没有在看，再偷偷跑
			var k := ss(0.0, 0.15, _t) * (1.0 - ss(1.0, 1.2, _t))
			o.sleepy = ss(0.0, 0.15, _t)
			o.look = Vector2(lerpf(-14.0, 14.0, ss(0.55, 0.68, _t)), 0) * k
			o.head_rot = lerpf(-0.07, 0.04, ss(0.58, 0.8, _t)) * k
			o.head_off = Vector2(lerpf(-8.0, 6.0, ss(0.58, 0.8, _t)), 5.0) * k
			o.face.open = 1.0 + 0.24 * k
			o.ears = -0.05 * k
			o.bob = 5.0 * ss(0.85, 1.1, _t) * (1.0 - ss(1.1, 1.2, _t))
			if _t >= 1.2:
				_go("go")
		"go":
			if _trot(o, d, near):
				_go("hide")
			o.look = Vector2(8, 2) * o.amp
			o.smile = 0.0
			o.face.open = 1.0 + 0.15 * o.amp
		"hide":
			_hide(o)
		"found":                        # 被找到：冒出来、眼睛一亮、开心地跳一下
			var up := ss(0.0, 0.16, _t)
			_sink = lerpf(_sink, 0.0, up)
			var joy := ss(0.62, 0.76, _t)
			var hop := hump(0.70, 1.02, _t)
			o.face.open = 1.0 + 0.32 * up * (1.0 - joy)
			o.face.joy = joy
			o.face.blush = 0.55 + 0.4 * joy
			o.ears = -0.07 * up
			o.bob = 6.0 * hump(0.55, 0.72, _t) - 3.0 * hop
			_sink -= 42.0 * hop
			o.head_rot = -0.04 * hump(0.0, 0.5, _t)
			for i in 2:
				var at := _t - 0.16 - 0.12 * i
				if at > 0.0 and at < CatFx.STAR_LIFE:
					o.fx.append(["star", at, i])
			if _t >= 1.05:
				_go("out")
				_sink = 0.0
				super.start()
		"out":
			var here := _trot(o, d, near + away)
			o.look = Vector2(4, 0) * o.amp
			var glad := 1.0 - ss(1.2, 1.35, _t)
			o.face.joy = glad
			o.face.blush = 0.55 + 0.4 * glad
			for i in 2:
				var at := _t + 1.05 - 0.16 - 0.12 * i
				if at < CatFx.STAR_LIFE:
					o.fx.append(["star", at, i])
			if here:
				_go("done")
	o.sink = _sink
	if own_bush and state != "done":
		var b := 1.0 - ss(near + away - 170.0, near + away - 20.0, gone)
		o.props = {"bush": [bush, 0.05 * exp(-_rustle * 3.2) * sin(_rustle * 26.0), b]}

## 一次探头：[从几秒, 蹲多低]。第二次喵一声，头抬高一点
func _hide(o: Dictionary) -> void:
	var meow := _n % 2 == 1
	var t := _t
	var goal := 0.0
	if t < 0.42:                        # 蹲下去：吓到那次快一点
		goal = lerpf(_from, DEEP, ss(0.0, 0.16 if _n > 0 else 0.42, t))
	else:
		goal = lerpf(DEEP, DOWN, ss(0.75, 1.05, t))                    # 耳朵尖先出来
		goal = lerpf(goal, -8.0, ss(1.75, 2.45, t))                     # 慢慢升上来
	if _n == 0 and t < 0.05:
		_rustle = 0.0
	_sink = goal
	var tips := ss(1.0, 1.1, t) * (1.0 - ss(1.6, 1.7, t))
	o.ears = 0.09 * sin(t * 21.0) * tips * ss(0.0, 0.3, sin(t * 6.0))     # 耳朵尖抖一抖
	var eyes := ss(2.2, 2.4, t)
	var saw := ss(3.05, 3.12, t)
	o.look = Vector2(lerpf(-20.0, 20.0, ss(2.55, 2.68, t)) * (1.0 - ss(2.95, 3.03, t)), 2.0) * eyes      # 左边看、右边看，然后看到你
	o.face.open = 1.0 + 0.16 * eyes + 0.16 * saw
	o.head_rot = 0.03 * sin(t * 1.7) * eyes + 0.10 * ss(0.4, 0.7, t) * (1.0 - ss(1.9, 2.3, t))      # 蹲着时头放平，两只耳朵尖才会一起露出来
	var end := 3.45
	if meow:                            # 看着你，抬头喵一声
		var m := ss(3.35, 3.47, t) * (1.0 - ss(3.75, 3.98, t))
		o.face.meow = 0.85 * m
		o.head_off = Vector2(0, -18.0 * ss(3.2, 3.45, t) * (1.0 - ss(3.95, 4.2, t)))
		_sink -= 14.0 * ss(3.2, 3.45, t) * (1.0 - ss(3.95, 4.2, t))
		o.head_rot -= 0.07 * m
		o.ears -= 0.05 * m
		end = 4.35
	_sink -= 16.0 * ss(end - 0.13, end, t)                             # 缩下去以前，先往上弹一点点
	if _left and t > 0.5:
		_go("found")
		_rustle = 0.0
	elif t >= end:
		_n += 1
		_from = _sink
		if _n >= peeks:
			_left = true
		_rustle = 0.0
		_t = 0.0

var _from := 0.0
