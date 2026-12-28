class_name LieDownAction
extends LieAction
## 醒着趴下：看一眼地上 → 身子一沉，换成趴着的图（跟睡觉一样的换法，lie_action）→ 压扁一下弹回来，满足地眯眯眼 → 趴着，想到什么做什么
## → 有别的动作要做（stop）就起来。
## 趴着时每隔一两秒随机挑一件小事做，不连续重复：看左边、看右边、慢慢眨眼歪头、小哈欠、低头闻闻脚、耳朵听到声音。
## 图只有一张（curve_kitten/lie.png）；脸、耳朵、尾巴、头都是活的。

const IDEAS := {"left": 2.4, "right": 2.4, "trust": 2.2, "yawn": 2.1, "sniff": 1.9, "hear": 1.6}          # 做什么、几秒

var _idea := ""
var _since := 0.0                       # 这件事做了几秒
var _gap := 0.4                         # 还有几秒才做下一件
var _wink := 1.0                        # 还有几秒眨眼（负 = 正在眨）
var _head := Vector2.ZERO
var _vel := Vector2.ZERO
var _rot := 0.0
var _rvel := 0.0
var _look := Vector2.ZERO
var _at := Vector2.ZERO

func _init() -> void:
	super()
	pose = "lie"
	from = "stand"
	to = "stand"
	nap = 0.0

func stop() -> void:
	if end == INF and _t >= LOW + 0.6:
		end = _t + 0.55

## 现在趴着、没有在起来
func lying() -> bool:
	return _t > LOW + 0.6 and end == INF

func asleep() -> bool:
	return false

func apply(o: Dictionary, t: float, d: float) -> void:
	_t = t
	var up := t - end
	if t >= LOW and up < 0.0:
		o.sleepy = 1.0
		o.lie = [_picture(t - LOW, -up).merged(_alive(t - LOW, -up, d), true)]
		return
	stand_part(o, t, up, body)

## 换图以前沉下去（up < 0）、换回来以后撑起来（up = 几秒了）
static func stand_part(o: Dictionary, t: float, up: float, own: Dictionary) -> void:
	var low := pow(clampf(t / LOW, 0.0, 1.0), 2.2)
	if up >= 0.0:
		low = pow(1.0 - clampf(up / RISE, 0.0, 1.0), 2.5)
		o.sleepy = 1.0 - ss(0.4, 1.0, up)
	else:                                  # 先低头看一眼要趴的地方
		o.look = Vector2(4, 16) * ss(0.0, 0.12, t)
		o.sleepy = ss(0.0, 0.12, t)
	o.wag = -0.55 * low                    # 尾巴先放下来，起来时才翘回去
	if up < 0.0:
		o.bow = 0.26 * low                 # 前脚先往前伸、胸口先低下去，再整只趴下
	var down: float = SINK * own.get("low", 1.0) * (1.0 if up < 0.0 else 2.0)          # 起来：从低低的一下撑起来
	o.hip_y += down * low
	o.chest_y += down * low
	o.head_off += Vector2(-20 if up < 0.0 else 8, 1.15 * down) * low

## 趴着 a 秒了、还有 b 秒就起来：脸、耳朵、尾巴、头
func _alive(a: float, b: float, d: float) -> Dictionary:
	var leaving := b < 0.6
	_since += d
	if _idea != "" and _since > IDEAS[_idea]:
		_idea = ""
		_gap = randf_range(0.3, 0.9)
	elif _idea == "" and not leaving and a > 1.0:
		_gap -= d
		if _gap <= 0.0:
			var was := _last
			while _last == was:
				_last = IDEAS.keys().pick_random()
			_idea = _last
			_since = 0.0
	if leaving:
		_idea = ""
	var s := _since
	var goal := Vector2.ZERO
	var turn := 0.0
	var look := Vector2(0, 3)
	var ear := [0.0, 0.0]
	var f := {"open": 1.0, "joy": 0.0, "slack": 0.0, "gape": 0.0, "oh": 0.0, "wide": 0.0, "sniff": 0.0, "blush": 0.6}
	var on: float = ss(0.0, 0.2, s) * (1.0 - ss(IDEAS.get(_idea, 9.0) - 0.45, IDEAS.get(_idea, 9.0) - 0.15, s))
	match _idea:
		"left", "right":                       # 耳朵先、眼睛、头最后
			var q := -1.0 if _idea == "left" else 1.0
			look = Vector2(20.0 * q, -3.0) * on
			goal = Vector2(11.0 * q, -5.0) * on
			turn = 0.035 * q * on
			ear[0 if q < 0.0 else 1] = 0.16 * q * hump(0.0, 0.3, s)
			f.open = 1.0 + 0.12 * on
		"trust":                               # 慢慢眨眼 = 信任你
			turn = -0.055 * on
			goal = Vector2(-3, 4) * on
			f.open = 1.0 if s < 0.55 or s > 1.35 else 0.0
			f.blush = 0.6 + 0.25 * on
		"yawn":
			var g := ss(0.35, 0.75, s) * (1.0 - ss(1.25, 1.5, s))
			f.gape = 0.95 * g
			f.open = 1.0 if s < 0.35 or s > 1.62 else 0.0
			goal = Vector2(-6, -14) * g
			turn = -0.075 * g
			ear = [-0.13 * g, 0.13 * g]
		"sniff":                               # 低头闻闻自己的脚
			goal = Vector2(6, 13) * on
			look = Vector2(5, 17) * on
			f.sniff = on * maxf(0.0, sin(TAU * 3.6 * s))
		"hear":                                # 只有耳朵动，头懒得转
			ear = [-0.17 * (hump(0.05, 0.3, s) + hump(0.42, 0.62, s)), 0.15 * hump(0.75, 1.0, s)]
			look = Vector2(-14, -2) * ss(0.35, 0.45, s) * (1.0 - ss(1.1, 1.2, s))
	# ---- 刚趴下：满足地眯一下 ----
	var glad := ss(0.14, 0.19, a) * (1.0 - ss(0.95, 1.01, a))
	if leaving:
		glad = 0.0
	f.joy = glad
	f.blush += 0.25 * glad
	# ---- 平常的眨眼 ----
	_wink -= d
	if _wink < -0.17:
		_wink = randf_range(1.6, 3.6)
	if _wink < 0.0 and _idea in ["", "left", "right", "sniff", "hear"] and f.joy < 0.01:
		f.open *= 0.6 if _wink > -0.034 or _wink < -0.136 else 0.0
	var n := maxi(1, int(ceil(d / 0.017))) if d > 0.0 else 0
	for i in n:                                # 弹簧：头慢慢到，会过头一点点
		var h := d / n
		_vel += ((goal - _head) * 90.0 - _vel * 14.0) * h
		_head += _vel * h
		_rvel += ((turn - _rot) * 90.0 - _rvel * 14.0) * h
		_rot += _rvel * h
	_look = _look.lerp(look, 1.0 - exp(-d * 20.0))
	_at = _at.lerp(Vector2(_look.x * 0.45, _look.y * 0.35), 1.0 - exp(-d * 11.0))
	f.at = _at
	var pat := sin(TAU * fmod(a, 1.6) / 0.8) * float(fmod(a, 4.8) < 1.6)
	return {"face": f, "look": _look, "ears": ear, "nod": _rot, "turn": 0.09, "side": _head.x, "lift": -_head.y, "big": 1.14, "drool": 0.0, "z": 0.0, "fx": 0.0,
		"tail": 0.055 * pat * ss(1.0, 1.6, a) + 0.03 * sin(TAU * a / 3.3) - 0.12 * hump(0.02, 0.5, a)}

var _last := ""
