class_name RefuseAction
extends CatAction
## 不给摸（坐着）：好感不够时用。跟 PetAction 一样，每一帧告诉它手指在哪，猫自己反应，一次比一次认真：
##   缩开 → 小声哈气 → 大声哈气 → 拍手 → 哼，转开头 → 气消
## 每多碰一次、或者一直摸着不放，就进一级；手拿开一会儿就消气。
##   输入：finger、seen、down（同 PetAction）   输出：hits = 拍了几下（游戏用来把手弹开、震动）
## 中猫举起来的脚是一张图（swat、arm）；小猫用它坐着的那只前脚现场弯起来（arms，跟逗猫棒同一套），朝着手拍。
## 要奶凶，不能真凶：眼睛圆、嘴小、头只是稍微往前顶一下。身体轮廓不变（o.hold）。

const HEAD := Vector2(430, 215)
const TOUCH := 285.0
const FACES := {
	"calm": {"open": 1.0, "worry": 0.0, "brave": 0.0, "puff": 0.0, "blush": 0.55},
	"duck": {"open": 0.98, "worry": 0.85, "brave": 0.72, "puff": 1.0, "blush": 0.7},
	"hiss1": {"open": 0.95, "worry": 0.9, "brave": 0.65, "puff": 1.0, "blush": 1.0},
	"hiss2": {"open": 1.2, "worry": 0.9, "brave": 0.9, "puff": 0.3, "blush": 0.6},
	"swat": {"open": 0.95, "worry": 1.0, "brave": 0.5, "puff": 1.0, "blush": 0.9},
	"huff": {"open": 1.0, "worry": 0.8, "brave": 0.4, "puff": 1.0, "blush": 1.0}}
## [头移多少, 头歪, 尾巴, 尾巴炸毛, 五官移多少]
const POSE := {
	"calm": [Vector2.ZERO, 0.0, 0.0, 0.0, Vector2.ZERO],
	"duck": [Vector2(-10, 28), -0.11, -0.16, 0.0, Vector2(-14, 8)],
	"hiss1": [Vector2(-10, 12), -0.07, 0.10, 0.5, Vector2(4, 0)],
	"hiss2": [Vector2(-10, 12), -0.07, 0.12, 1.0, Vector2(4, 0)],
	"swat": [Vector2(-6, 8), -0.07, 0.14, 0.8, Vector2(6, 2)],
	"huff": [Vector2(-9, 10), -0.05, -0.08, 0.2, Vector2(-20, 2)]}
const NEXT := {"calm": "duck", "duck": "hiss1", "hiss1": "hiss2", "hiss2": "swat", "huff": "hiss1"}
const LEAST := {"calm": 0.0, "duck": 0.8, "hiss1": 1.15, "hiss2": 1.3, "swat": 1.45, "huff": 2.4}      # 每一级至少演完
const STRIKES: Array[float] = [0.42, 0.68]                                      # 拍两下
const LOW := 0.60                                                               # 脚换成手臂那一刻的角度

const PAW := Vector2(546, 669)                                                  # 小猫的前脚：平常放哪、肩膀在哪
const SHOULDER := Vector2(550, 540)

var finger := Vector2(900, -200)
var seen := false
var down := false
var mood := "calm"
var hits := 0

var _t := 99.0                         # 这一级过了多久
var _free := 99.0                      # 手离开多久
var _held := 0.0
var _was := false
var _again := false                    # 这一级里手拿开过又来碰
var _off := Vector2.ZERO
var _vel := Vector2.ZERO
var _rot := 0.0
var _rvel := 0.0
var _ears := 0.0
var _wag := 0.0
var _puffy := 0.0
var _at := Vector2.ZERO
var _look := Vector2.ZERO
var _f := {}
var _aim := Vector2(0.8, -0.6)        # 往哪边拍

func _init() -> void:
	from = "sit"
	to = "sit"
	loop = true
	length = 2.0
	_f = FACES.calm.duplicate()

func stop() -> void:
	seen = false
	down = false

func at_rest() -> bool:
	return mood == "calm" and _off.length() < 0.3 and absf(_rot) < 0.003 and _ears == 0.0 and _look.length() < 0.3 and _at.length() < 0.3 and absf(_wag) < 0.003 and _f.puff < 0.005

func _to(m: String) -> void:
	mood = m
	_t = 0.0
	_again = false
	_held = 0.0

func _mood(d: float) -> void:
	var touch: bool = seen and down and finger.distance_to(body.get("head", HEAD)) < TOUCH * body.get("size", 1.0)
	_t += d
	_free = 0.0 if touch else _free + d
	_held = _held + d if touch else 0.0
	_again = _again or (touch and not _was)
	_was = touch
	if _t < LEAST[mood]:
		return
	if mood == "swat":
		_to("huff")
	elif _again or _held > 1.0:
		_to(NEXT[mood])
	elif mood == "huff" or (mood == "duck" and _free > 1.4):
		_to("calm")
	elif mood != "calm" and _free > 1.6:
		_to("huff")

func apply(o: Dictionary, _time: float, d: float) -> void:
	if d > 0.0:
		_mood(d)
	var p: Array = POSE[mood]
	var small: bool = body.get("size", 1.0) < 0.8                    # 小猫
	var mid: Vector2 = body.get("head", HEAD)
	var side := Vector2(clampf((finger.x - mid.x) / 200.0, -1.0, 1.0), clampf((finger.y - mid.y) / 200.0, -1.0, 1.0)) if seen else Vector2.ZERO
	var goal: Vector2 = p[0]
	var turn: float = p[1]
	var look := Vector2(side.x * 24.0, side.y * 12.0)
	# ---- 哈气：先吸一口气往后，再往前顶、张嘴，嘴很快收回去 ----
	var blow := 0.0
	if mood == "hiss1" or mood == "hiss2":
		var end := 0.72 if mood == "hiss1" else 0.92
		var big := 0.7 if mood == "hiss1" else 1.0
		var gasp := hump(0.0, 0.24, _t)
		blow = ss(0.14, 0.23, _t) * (1.0 - ss(end, end + 0.14, _t))
		goal += Vector2(-5, -8) * gasp + Vector2(13, 5) * blow * big
		turn += (0.045 * blow + 0.006 * sin(_t * 40.0) * blow) * big
		o.chest_y = (-5.0 * gasp + 3.0 * blow) * big
		o.fx = [["puff", _t - 0.18, big]] if _t > 0.18 and _t < 1.1 else []
	# ---- 拍手：脚先离地，手臂抬起来，拍两下，放回去 ----
	if mood == "swat":
		var up := ss(0.0, 0.12, _t) * (1.0 - ss(1.03, 1.17, _t))
		if small:
			up = ss(0.0, 0.26, _t) * (1.0 - ss(0.96, 1.24, _t))
			if d > 0.0 and _t < 0.3:
				_aim = Vector2(maxf(finger.x - SHOULDER.x, 170.0), clampf(finger.y - SHOULDER.y, -95.0, -30.0)).normalized()
		else:
			o.paws.FF.off += Vector2(120, -135) * up
			o.paws.FF.turn = -0.5 * up
			o.swat = 1.0 if _t > 0.11 and _t < 1.02 else 0.0
		var push := 0.0
		var chest := -4.0 * up
		var a := lerpf(LOW, -0.12, ss(0.09, 0.28, _t))
		for s in STRIKES:
			var last: bool = s == STRIKES[-1]       # 拍完最后一下直接放下，手举着不动会像打招呼
			a += -0.16 * hump(s - 0.12, s + 0.01, _t) + 0.68 * ss(s, s + 0.06, _t) - (0.0 if last else 0.68 * ss(s + 0.10, s + 0.20, _t))
			var hit := hump(s - 0.03, s + 0.24, _t)
			push = maxf(push, ss(s - 0.01, s + 0.05, _t) * (1.0 - ss(s + 0.09, s + 0.20, _t)))
			goal += Vector2(26, 14) * hit - Vector2(8, 5) * hump(s - 0.16, s, _t)
			turn += 0.07 * hit
			chest += 7.0 * hit
			if d > 0.0 and _t >= s + 0.05 and _t - d < s + 0.05:
				hits += 1
			if _t > s + 0.03 and _t < s + 0.30:
				o.fx = [["swipe", _t - s - 0.03, SHOULDER + _aim * 236.0 - Vector2(742, 392) if small else Vector2.ZERO]]
		if small:
			var cock := SHOULDER + _aim.rotated(-0.42) * 128.0 + Vector2(16.0, 14.0)
			var at := PAW.lerp(cock, up) + Vector2(34.0 * sin(PI * up), 0.0)
			o.arms = {"FF": {"k": smoothstep(0.0, 0.75, up), "at": at.lerp(SHOULDER + _aim.rotated(0.10) * 232.0, push * up), "bend": 10.0 * up}}
		else:
			o.arm = lerpf(a, LOW, ss(0.88, 1.03, _t))
		o.chest_y = chest
	# ---- 哼：闭着眼转开，再偷偷看你一眼 ----
	var sulk := 0.0
	if mood == "huff":
		sulk = ss(0.10, 0.18, _t) * (1.0 - ss(1.25, 1.42, _t))
		look = Vector2(-22, 2).lerp(look, ss(1.4, 1.6, _t))
		goal += Vector2(0, -7) * hump(0.05, 0.6, _t)
	var n := maxi(1, int(ceil(d / 0.017))) if d > 0.0 else 0
	for i in n:                         # 弹簧
		var h := d / n
		_vel += ((goal - _off) * 170.0 - _vel * 21.0) * h
		_off += _vel * h
		_rvel += ((turn - _rot) * 170.0 - _rvel * 21.0) * h
		_rot += _rvel * h
	var k := 1.0 - exp(-d * 13.0)
	for q in _f:
		_f[q] = lerpf(_f[q], FACES[mood][q], k)
	if mood == "swat" and small:             # 小猫脸小，拍的时候眼睛睁大一点、逞强一点才看得出认真
		_f.open = lerpf(_f.open, 1.15, k)
		_f.brave = lerpf(_f.brave, 0.9, k)
	_at = _at.lerp(p[4], k)
	_look = _look.lerp(look if mood != "calm" else look * 0.6, 1.0 - exp(-d * 16.0))
	_wag = lerpf(_wag, p[2], 1.0 - exp(-d * 7.0))
	_puffy = lerpf(_puffy, p[3], 1.0 - exp(-d * 9.0))
	_ears = move_toward(_ears, 0.0 if mood == "calm" else 1.0, d / 0.14)
	o.hold = 1.0
	o.head_off = _off
	o.head_rot = _rot
	o.flat = _ears
	o.fluff = _puffy
	o.wag = _wag + (0.05 * sin(_t * 9.0) * smoothstep(0.0, 0.5, _puffy))      # 不高兴，尾巴尖一直甩
	o.look = _look
	o.sleepy = 1.0 if mood != "calm" or seen else 0.0
	o.face = {"open": _f.open * (1.0 - sulk), "worry": _f.worry * (1.0 - blow), "brave": _f.brave, "puff": _f.puff, "blush": _f.blush, "at": _at,
		"hiss": blow * (0.72 if mood == "hiss1" else 1.05), "joy": 0.0, "slack": 0.0, "gape": 0.0, "oh": 0.0}
