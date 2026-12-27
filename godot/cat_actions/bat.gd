class_name BatAction
extends CatAction
## 坐着用手拍（逗猫棒、纸球、落叶共用）：盯着 → 头歪一边 → 一只前脚慢慢抬、停一下 → 快快拍两三下 → 东西跑开就换另一只脚，或两只一起抱。
## 每一格告诉它东西在哪（toy，猫的坐标），猫自己反应；不是固定播放。
##   输出：hit = 这一格拍到了；power = 往哪边、多大力（东西自己弹开）

const REACH := 212.0                    # 脚从肩膀伸得到多远
const EYES := Vector2(560, 330)         # 坐着时脸的中间

var toy := Vector2(780, 470)
var lick := false                       # 不玩了：舔两轮脚就停
var play := true                        # 要不要拍；false = 只看
var hit := false
var power := Vector2.ZERO
var plan := "tap"                       # tap 一只脚拍两三下 / pat 慢慢碰一下 / hug 两只脚一起抱
var limb := "FF"
var pats := 0                           # 一共拍过几轮

var _s := 0.0                           # 这一轮过了多久
var _on := false
var _wait := 0.45
var _taps := 2
var _k := {"FF": 0.0, "FN": 0.0}
var _at := {}
var _to := Vector2.ZERO
var _off := Vector2.ZERO
var _vel := Vector2.ZERO
var _rot := 0.0
var _rvel := 0.0
var _tilt := 1.0
var _quit := false
var _f := {"open": 1.0, "oh": 0.0, "joy": 0.0, "wide": 0.0, "blush": 0.55}
var _still := 0.0
var _last := Vector2.INF
var _cat: Dictionary

func _init() -> void:
	from = "sit"
	to = "sit"
	loop = true
	length = 2.0

func stop() -> void:
	if lick:
		return
	_quit = true
	play = false

func at_rest() -> bool:
	if lick:
		return _s > 3.4
	return not _on and _off.length() < 0.6 and absf(_rot) < 0.006 and _to.length() < 0.02

func _root(id: String) -> Vector2:
	return Vector2(425, 555) if id == "FN" else Vector2(544, 557)

func _rest(id: String) -> Vector2:
	return Vector2(441, 675) if id == "FN" else Vector2(546, 669)

func near() -> bool:
	return toy.distance_to(_root("FF")) < REACH + 84.0 and toy.x > 450.0

func apply(o: Dictionary, t: float, d: float) -> void:
	hit = false
	_s += d
	if lick:
		LickPaw.lick(o, _s - 0.2, 3.0, 5)
		return
	var side := toy - EYES
	var aim := Vector2(clampf(side.x / 330.0, -1.0, 1.0), clampf(side.y / 300.0, -1.0, 1.0)) if not _quit else Vector2.ZERO
	if d > 0.0:
		_to = _to.lerp(aim, 1.0 - exp(-d * (12.0 if play else 8.0)))
		_still = _still + d if _last != Vector2.INF and toy.distance_to(_last) < 260.0 * d else 0.0
		_last = toy
	if not _on:
		_wait -= d
		if play and near() and _wait <= 0.0:
			_begin()
	var strike := 0.0
	var lift := 0.0
	if _on:
		var r := _swing(d)
		strike = r.x
		lift = r.y
	# ---- 头：跟着东西，慢半拍；想拍的时候歪一边 ----
	var goal := Vector2(_to.x * 13.0, _to.y * 11.0) + Vector2(8, 4) * strike + Vector2(-5, 2) * lift * (1.0 - strike)
	var turn := 0.09 * _to.y * signf(_to.x + 0.01) + _tilt * 0.10 * lift * (1.0 - strike) + (_tilt * 0.05 * ss(0.5, 1.2, _still) if not _quit else 0.0)
	var n := maxi(1, int(ceil(d / 0.017)))
	for i in n:
		var h := d / n
		_vel += ((goal - _off) * 120.0 - _vel * 16.0) * h
		_off += _vel * h
		_rvel += ((turn - _rot) * 120.0 - _rvel * 16.0) * h
		_rot += _rvel * h
	o.head_off = _off
	o.head_rot = _rot
	o.hold = 1.0
	o.fat = 0.04 * lift + 0.10 * strike                                # 手举起来，肚子鼓一点
	o.lean = 0.012 * _to.x + 0.016 * strike - 0.010 * lift * (1.0 - strike)
	for id in ["HN", "HF", "FN", "FF"]:
		o.paws[id].off.x -= o.lean * maxf(CurveCat.FLOOR - body.get("foot", CurveCat.FLOOR), 0.0)
	o.chest_y = 3.0 * strike - 2.0 * lift
	o.wag = 0.20 * sin(t * 5.2) * (0.35 + 0.65 * lift) * ss(0.0, 0.4, t) * (0.0 if _quit else 1.0)
	o.sleepy = 1.0 if not _quit and t > 0.0 else 0.0
	if not _quit and lift < 0.1:            # 耳朵偶尔转一下
		o.ears = 0.05 * hump(1.0, 1.25, fmod(t, 2.7))
	o.arms = {}
	for id in _k:
		if _k[id] > 0.01:
			o.arms[id] = {"k": smoothstep(0.0, 0.75, _k[id]), "at": _at[id], "bend": 10.0 * _k[id]}
	# ---- 脸：好奇 → 拍的时候眯一下、嘴张开 → 睁大看结果 ----
	var b := fmod(t, 3.4)                   # 眨眼：想拍的时候不开始眨，眨到一半就眨完
	if b >= 1.6 and b - d < 1.6 and not _on:
		_wink = 0.0
	_wink += d
	var want := {"open": 1.0 if _quit else 1.22 if lift > 0.3 else 1.10, "oh": 0.0, "joy": 0.0, "wide": 0.0, "blush": 0.55 + 0.3 * lift}
	if _on:
		want.wide = 0.34 * strike
		want.open = lerpf(want.open, 0.72, strike)
	want.joy = _glee
	for q in want:
		_f[q] = lerpf(_f[q], want[q], 1.0 - exp(-d * 24.0))
		if q != "wide" or _f[q] > 0.02:
			o.face[q] = _f[q]
	o.face.open *= 1.0 - ss(0.0, 0.16, _wink) * (1.0 - ss(0.18, 0.38, _wink))
	o.look = Vector2(_to.x * 24.0, _to.y * 17.0)
	o.face.at = Vector2(_to.x * 8.0, _to.y * 8.0)

var _glee := 0.0
var _wink := 9.0
var _got := false
func _begin() -> void:
	_on = true
	_got = false
	_s = 0.0
	pats += 1
	limb = "FN" if limb == "FF" else "FF"
	_tilt = -_tilt
	var r := randf()
	plan = "hug" if r < 0.22 else "pat" if r < 0.42 else "tap"
	_taps = 2 if randf() < 0.55 else 3

const UP := 0.34                        # 慢慢抬
const HOLD := 0.16                      # 停一下
const TAP := 0.20                       # 拍一下（去 + 回）

## 前脚怎么动；回 [正在打下去多少, 抬着多少]
func _swing(d: float) -> Vector2:
	var both := plan == "hug"
	var taps := 1 if plan != "tap" else _taps
	var each := TAP if plan == "tap" else 0.42 if plan == "pat" else 0.62
	var start_ := UP + HOLD
	var end := start_ + taps * each
	var done := end + 0.30
	var up := ss(0.0, UP, _s) * (1.0 - ss(end, done - 0.02, _s))
	var strike := 0.0
	for id in (["FF", "FN"] if both else [limb]):
		var late := 0.05 if both and id == "FN" else 0.0
		var root := _root(id)
		var way := (toy - root)
		var long := clampf(way.length(), 95.0, REACH)
		var aim := root + way.normalized() * long
		if way.x < 30.0:
			aim = root + Vector2(30.0, way.y).normalized() * long
		var cock := root + (aim - root).rotated(-0.55).normalized() * 118.0 + Vector2(-6, 0)      # 抬起来：往上、往回收一点
		var at := _rest(id).lerp(cock, up)
		at += Vector2(34.0 * sin(PI * up), 0)                                 # 从前面绕上去，不穿过胸口
		if _s > start_ + late and _s < end + late:
			var u := fmod(_s - start_ - late, each) / each
			var go := ss(0.0, 0.38, u) * (1.0 - ss(0.50 if plan != "hug" else 0.8, 1.0, u))
			at = at.lerp(aim, go)
			if both:
				at += Vector2(0, -16.0 if id == "FF" else 18.0) * go
			strike = maxf(strike, go)
			var before := u - d / each
			if before < 0.36 and u >= 0.36 and not (both and id == "FN"):
				if toy.distance_to(at) < 150.0:
					hit = true
					_got = true
					power = Vector2(0.75, 0.35).rotated(randf_range(-0.7, 0.4)) * (1.0 if plan == "tap" else 0.45)
		_k[id] = up
		_at[id] = at
	for id in _k:
		if not (both or id == limb):
			_k[id] = 0.0
	_glee = 0.0
	if both and _got and _s > start_ + 0.2 and _s < end:
		_glee = 1.0
	if _s >= done:
		_on = false
		_k = {"FF": 0.0, "FN": 0.0}
		_wait = randf_range(0.25, 0.8)
		_glee = 0.0
	return Vector2(strike, up)
