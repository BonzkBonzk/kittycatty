class_name SniffAction
extends CatAction
## 闻你的手（坐着）：先看一眼 → 慢慢凑过去 → 停在手指前面抽鼻子闻几下 → 退回来想一想 → 信你就用脸颊蹭一下，还不信就坐直看着你、慢慢眨一下眼。
## 往前靠用整只猫的重心（lean，脚不动），头自己只动一点点：头伸太远，后颈和胸口的线会被拉出来。
##   trust = 0 还不信你 .. 1 信你（0.5 以上会蹭）   finger = 指尖在哪（猫的坐标）   own_hand = 要不要画一只手（游戏里玩家自己的手指在那里就不用）

const AT := Vector2(690, 420)          # 小猫坐着时，鼻子前面
const SNIFFS := 5
const RATE := 0.25                     # 几秒闻一下
const NEAR := 1.15                     # 凑到了
var trust := 1.0
var finger := AT
var own_hand := true
var room := 0.8                       # 镜头右边要多留一点地方给手（试验台用）
var _think := 0.0                      # 闻完，退回来
var _then := 0.0                       # 决定了

func _init(t := 1.0) -> void:
	from = "sit"
	to = "sit"
	trust = t
	_think = NEAR + 0.1 + SNIFFS * RATE
	_then = _think + 0.85
	length = _then + (1.95 if trust >= 0.5 else 1.75)

func apply(o: Dictionary, t: float, _d: float) -> void:
	var end := length - 0.45
	var calm := 1.0 - ss(end, length, t)
	o.hold = ss(0.0, 0.1, t) * calm
	o.sleepy = ss(0.0, 0.15, t) * calm                      # 不东张西望
	var see := ss(0.05, 0.2, t)
	var back := hump(0.05, 0.55, t)                          # 看到手，先往后缩一点点
	var go := ss(0.40, NEAR, t) * (1.0 - ss(_think, _think + 0.45, t))
	# ---- 闻：每一下鼻子往上抽、头轻轻点一下，左右换地方闻 ----
	var u := (t - NEAR - 0.1) / RATE
	var on := go * ss(NEAR, NEAR + 0.1, t)
	var tick := maxf(0.0, sin(PI * fmod(u, 1.0))) if u > 0.0 and u < SNIFFS else 0.0
	var side := sin(TAU * u / 4.0) if u > 0.0 and u < SNIFFS + 1.0 else 0.0
	o.face.sniff = 1.6 * tick
	o.face.puff = 0.22 * tick
	o.lean = 0.036 * go - 0.012 * back
	o.head_off = Vector2(9, 10) * go + Vector2(-7, -3) * back + Vector2(5.0 * side, -5.5 * tick) * on
	o.head_rot = 0.055 * go - 0.04 * back + 0.034 * side * on
	o.chest_y = 3.0 * go - 2.0 * tick * on
	var seen := see * (1.0 - ss(_think, _think + 0.2, t))
	o.look = Vector2(17, 9) * seen * (1.0 - on) + Vector2(9, 15) * on           # 先看手，闻的时候看鼻尖
	o.face.open = 1.0 + 0.24 * see * (1.0 - ss(0.75, NEAR, t)) - 0.13 * on
	o.face.at = Vector2(7, 5) * go
	o.ears = -0.05 * see * (1.0 - ss(_think, _then, t)) - 0.03 * tick
	o.wag = 0.10 * go * sin(t * 3.0)
	# ---- 退回来想一想：眼睛往上看，头歪一边 ----
	var hm := ss(_think + 0.1, _think + 0.4, t) * (1.0 - ss(_then - 0.05, _then + 0.2, t))
	o.look += Vector2(-12, -13) * hm
	o.head_rot -= 0.075 * hm
	o.head_off += Vector2(-3, -3) * hm
	o.face.open += 0.08 * hm
	var h := finger
	if trust >= 0.5:
		# ---- 脸颊贴上去，从下往上蹭两下 ----
		var rub := ss(_then, _then + 0.3, t) * (1.0 - ss(end - 0.25, end + 0.2, t))
		var w := sin((t - _then - 0.2) * 7.2) * rub
		o.lean += 0.040 * rub
		o.head_off += Vector2(12.0, 7.0 - 7.0 * w) * rub
		o.head_rot += (0.13 + 0.055 * w) * rub
		o.face.joy = ss(_then + 0.10, _then + 0.22, t) * (1.0 - ss(end - 0.10, end + 0.06, t))
		o.face.blush = 0.55 + 0.4 * rub
		o.face.at += Vector2(3, 2) * rub
		o.chest_y -= 2.0 * w * rub
		o.wag += 0.20 * rub * sin((t - _then) * 5.0)
		o.flat = 0.5 * ss(_then + 0.05, _then + 0.2, t) * (1.0 - ss(end - 0.1, end + 0.1, t))
		h += Vector2(4.0, -5.0 * w) * rub
	else:
		# ---- 坐直，看着你，慢慢眨一下眼 ----
		var up := ss(_then, _then + 0.35, t) * calm
		o.head_off += Vector2(-5, -8) * up
		o.chest_y -= 4.0 * up
		o.lean -= 0.006 * up
		o.face.open = lerpf(o.face.open, 1.12, up) * (1.0 - ss(_then + 0.62, _then + 0.80, t) * (1.0 - ss(_then + 1.0, _then + 1.22, t)))
	if own_hand:
		h.x += 170.0 * (1.0 - ss(0.0, 0.35, t)) + 170.0 * ss(end - 0.05, end + 0.35, t)
		o.props = {"hand": [h, ss(0.02, 0.3, t) * (1.0 - ss(end, end + 0.38, t)), 0.10]}
