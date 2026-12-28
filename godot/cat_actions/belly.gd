class_name BellyAction
extends LieAction
## 翻肚子给你摸（最熟的时候才会）：身子一沉趴下 → 看你一眼 → 侧倒 → 滚到肚子朝天，四只脚软软地举着，扭一扭等你摸。
##   摸肚子：眯眼笑，后脚轻轻踢空气，前脚一抱一放。
##   摸太久（TOO_LONG 秒）：突然抱住你的手、轻轻咬一下 → 停住，眼睛圆圆的 → 舔一下道歉 → 翻回来，站起来。
##   很久没人摸，或者有别的动作要做（stop）：自己翻回来。
## 输入跟 PetAction 一样：finger、seen、down。输出 hugs = 抱住咬了几次（游戏用来震动、把手弹开）。
## 没有画新图：趴着、侧躺、肚子朝天三张睡姿的图，脸换成醒着的（build_sleep.gd 的 AWAKE）；翻身 = 转得最快那一下换图，跟躺下同一个做法。

const TOO_LONG := 6.0
const WAIT := 9.0
const TIP := 0.95                        # 趴下后几秒开始侧倒
const ROLL := 0.27                       # 侧着那张停多久
const GO := 0.3                          # 翻回来以前先往反方向缩一下
const HUG := [0.22, 0.95, 1.6, 2.5]      # 抱住、咬完放开、愣住到几秒、舔完
const TUMMY := Vector2(420, 520)         # 肚子朝天时肚子的中间（猫的坐标），手离这里多近算摸到
const NEAR := 230.0

var finger := Vector2(900, -200)
var seen := false
var down := false
var hugs := 0

var _phase := "down"                     # down → up（肚子朝天）→ hug → go → back
var _p := 0.0                            # 这一段过了几秒
var _fun := 0.0                          # 摸得多开心
var _petted := 0.0                       # 一共摸了多久
var _alone := 0.0
var _leave := false
var _kick := 0.0
var _look := Vector2.ZERO
var _joy := 0.0
var _wink := 2.0
var _off := Vector2.ZERO
var _vel := Vector2.ZERO

func _init() -> void:
	super()
	pose = "lie"
	from = "stand"
	to = "stand"
	nap = 0.0

func asleep() -> bool:
	return false

func stop() -> void:
	seen = false
	down = false
	_leave = true

func hurry() -> void:
	stop()

func _to(phase: String) -> void:
	_phase = phase
	_p = 0.0

func apply(o: Dictionary, t: float, d: float) -> void:
	_t = t
	if t < LOW or t >= end:              # 站着的那两头，跟趴下一样
		LieDownAction.stand_part(o, t, t - end, body)
		return
	_p += d
	o.sleepy = 1.0
	var touch := seen and down and _phase == "up" and finger.distance_to(TUMMY) < NEAR
	_fun = lerpf(_fun, float(touch), 1.0 - exp(-d * (7.0 if touch else 3.5)))
	_petted += d if touch else 0.0
	_alone = 0.0 if touch or (seen and _phase == "up") else _alone + d
	match _phase:
		"down":
			if _p > TIP + ROLL:
				_to("up")
				_joy = 1.0
		"up":
			if _petted > TOO_LONG:
				_petted = 0.0
				hugs += 1
				_to("hug")
			elif (_leave or _alone > WAIT) and _p > 0.8:
				_to("go")
		"hug":
			if _p > HUG[3] + 0.1:
				_to("go")
		"go":
			if _p > GO:
				_to("back")
		"back":
			if _p > ROLL + 0.75 and end == INF:
				end = t + 0.5
	o.lie = [_shot(t - LOW, d)]

## 这一格画哪张、扁多少、脸和脚怎么样
func _shot(a: float, d: float) -> Dictionary:
	var side := _phase == "down" and _p > TIP or _phase == "back" and _p < ROLL
	var flat := _phase == "down" and not side or _phase == "back" and not side
	pose = "tip" if side else "lie" if flat else "tummy"
	var tall := 1.0
	var x := FACE_X
	var f := {"open": 1.0, "joy": 0.0, "slack": 0.0, "gape": 0.0, "oh": 0.0, "sniff": 0.0, "blush": 0.7, "wink": 0.0, "lick": 0.0}
	var goal := Vector2.ZERO
	var nod := 0.0
	var ear := [0.0, 0.0]
	var tail := 0.05 * sin(TAU * a / 2.6)
	var limbs := {}
	var look := Vector2(0, 3)
	if flat and _phase == "down":                          # 趴下，看你一眼，身子先往反方向缩一点，再倒
		tall += 0.04 * (1.0 - ss(0.0, 0.1, a)) - 0.06 * hump(0.03, 0.36, a) - 0.07 * ss(TIP - 0.22, TIP - 0.06, _p) + 0.13 * ss(TIP - 0.06, TIP, _p)
		x += -16.0 * ss(TIP - 0.24, TIP - 0.08, _p) + 40.0 * ss(TIP - 0.08, TIP, _p)
		f.joy = ss(0.42, 0.47, _p)
		look = Vector2(6, -4)
		nod = -0.05 * ss(0.3, 0.6, _p) + 0.09 * ss(TIP - 0.12, TIP, _p)
	elif side:
		var u := clampf((_p - TIP if _phase == "down" else _p) / ROLL, 0.0, 1.0)
		var over := u if _phase == "down" else 1.0 - u          # 0 = 还趴着那边，1 = 快翻过去了
		tall += lerpf(-0.05, 0.13, ss(0.0, 1.0, over)) - 0.05 * hump(0.0, 0.5, over)
		nod = lerpf(-0.06, 0.34, ss(0.15, 1.0, over))          # 脸先转过去，身体跟着
		limbs = {"PawH": 0.35 * ss(0.3, 1.0, over) + 0.12 * sin(_p * 30.0)}
		x += lerpf(24.0, -10.0, u) if _phase == "down" else lerpf(-10.0, 24.0, u)
		f.joy = 1.0 if _phase == "down" else 0.0
		tail = -0.30 * sin(PI * u)
	elif _phase == "back":                                 # 翻回来，趴一下，抖抖耳朵
		var q := _p - ROLL
		tall += 0.05 * (1.0 - ss(0.0, 0.1, q)) - 0.07 * hump(0.02, 0.34, q) + (0.09 * pow(clampf(1.0 - (end - _t) / 0.2, 0.0, 1.0), 2.0) - 0.05 * hump(0.12, 0.45, end - _t) if end < INF else 0.0)
		ear = [-0.14 * hump(0.25, 0.42, q), 0.14 * hump(0.32, 0.5, q)]
		f.open = 0.0 if q > 0.17 and q < 0.29 else 1.0
	else:
		tall += 0.13 * (1.0 - ss(0.0, 0.10, _p)) * float(_phase == "up") - 0.10 * hump(0.05, 0.36, _p) * float(_phase == "up") + 0.03 * hump(0.3, 0.6, _p) * float(_phase == "up")
		var push := pow(clampf(_p / GO, 0.0, 1.0), 2.0) if _phase == "go" else 0.0
		tall += 0.16 * push - 0.07 * hump(0.0, GO * 0.75, _p) * float(_phase == "go")
		x += 26.0 * push
		var land := 1.0 - ss(0.0, 0.8, _p) if _phase == "up" else 0.0
		_kick += d * lerpf(3.2, 15.0, _fun)
		var soft := 0.07 * sin(a * 2.1)
		# 踢空气：两只后脚轮流；前脚一抱一放
		limbs = {"Breath/PawH": soft + 0.42 * _fun * sin(_kick) + 0.3 * land * sin(_p * 16.0), "PawN": -soft - 0.36 * _fun * sin(_kick + 2.4) - 0.25 * land * sin(_p * 16.0 + 2.0),
			"Breath/PawF": 0.10 * sin(a * 1.7 + 1.0) - 0.50 * _fun * (0.5 + 0.5 * sin(_kick * 0.42)), "PawM": 0.08 * sin(a * 1.7) - 0.30 * _fun * (0.5 + 0.5 * sin(_kick * 0.42 + 0.5))}
		var wriggle := sin(a * 2.6) * (1.0 - _fun) * ss(0.7, 1.4, a - TIP) * (0.5 + 0.5 * sin(a * 0.9))
		nod = 0.05 * wriggle + 0.05 * _fun * sin(a * 3.6)
		goal = Vector2(5.0 * wriggle, 2.0 * absf(wriggle)) + Vector2(4, -3) * _fun
		var to_hand := (finger - Vector2(700, 480)) / 300.0 if seen else Vector2(-0.35, 0.1)
		look = Vector2(clampf(to_hand.x, -1.0, 1.0) * 20.0, clampf(to_hand.y, -1.0, 1.0) * 12.0)
		x += 8.0 * wriggle
		tall -= _fun * (0.016 + 0.014 * sin(finger.x * 0.05))          # 肚子软软的，跟着手压下去一点
		tail += 0.10 * _fun * sin(a * 5.0)
		_joy = move_toward(_joy, float(_fun > 0.5 or _phase == "up" and _p < 0.7), d / 0.09)
		f.joy = _joy
		nod -= 0.09 * push
		f.gape = 0.20 * _fun * (0.5 + 0.5 * sin(a * 3.6))
		f.blush = 0.7 + 0.3 * _fun
		_wink -= d
		if _wink < -0.17:
			_wink = randf_range(1.8, 3.4)
		if _wink < 0.0 and f.joy < 0.01:
			f.open = 0.0
		if _phase == "hug":                                # 抱住 → 轻轻咬 → 愣住 → 舔一下
			var hold := ss(0.0, HUG[0], _p) * (1.0 - ss(HUG[1], HUG[1] + 0.3, _p))
			var bite := hump(0.30, 0.55, _p) + 0.8 * hump(0.58, 0.82, _p)
			var stare := ss(HUG[1], HUG[1] + 0.08, _p) * (1.0 - ss(HUG[2], HUG[2] + 0.1, _p))
			var sorry := ss(HUG[2], HUG[2] + 0.2, _p) * (1.0 - ss(HUG[3], HUG[3] + 0.2, _p))
			var lap := absf(sin(PI * clampf((_p - HUG[2] - 0.15) / 0.75, 0.0, 1.0) * 2.0))
			limbs = {"Breath/PawF": -0.42 * hold + 0.06 * stare, "PawM": -0.34 * hold, "Breath/PawH": -0.22 * hold + 0.30 * hold * sin(_p * 22.0), "PawN": 0.22 * hold + 0.26 * hold * sin(_p * 22.0 + 2.0)}
			x += 6.0 * hold * sin(_p * 24.0) * (1.0 - ss(0.75, 0.95, _p))          # 抱着扭
			goal = Vector2(-8, -3) * hold + Vector2(-5, 0) * bite + Vector2(-8, 0) * sorry
			nod = -0.05 * hold + 0.03 * sorry * sin(_p * 8.0)
			f.joy = 0.0
			f.open = 1.12 * hold + (1.0 - hold) * (1.0 + 0.22 * stare) if sorry < 0.5 else 0.0
			f.gape = 0.42 * bite
			f.lick = lap * sorry
			look = Vector2(-22, 4) if sorry < 0.5 else Vector2.ZERO
			ear = [0.10 * hold, -0.10 * hold]
	var n := maxi(1, int(ceil(d / 0.017))) if d > 0.0 else 0
	for i in n:
		_vel += ((goal - _off) * 130.0 - _vel * 15.0) * d / n
		_off += _vel * d / n
	if pose == "tummy":                       # 脸是横的：往画面哪边看，换成脸自己的方向
		look = look.rotated(-1.48)
	_look = _look.lerp(look, 1.0 - exp(-d * 18.0))
	f.at = _look * 0.4
	return {"id": pose, "t": a, "x": x, "tall": tall, "wide": 1.0 + 0.5 * (1.0 - tall), "nod": nod, "turn": 0.02 if pose == "tip" else 0.04 if pose == "tummy" else 0.09,          # 侧躺那张头再转，耳朵会折
		 "lift": -_off.y, "side": _off.x, "show": 1.0, "calm": 1.0, "z": 0.0, "fx": 0.0, "drool": 0.0,
		"face": f, "look": _look, "ears": ear, "tail": tail, "limbs": limbs, "big": 1.14 if pose == "lie" else 1.03 if pose == "tip" else 1.0}
