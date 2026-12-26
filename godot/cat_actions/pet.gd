class_name PetAction
extends CatAction
## 被摸头（坐着）。不是固定播放的一段：每一帧告诉它手指在哪，猫自己反应。
##   输入：finger = 手指位置（猫的坐标，站姿 cat.png 的像素），seen = 有没有手，down = 手指有没有按着
##         trust  = 有多信任你：0 第一次见、怕生，1 很熟
## 头不拖身体（o.hold）：背和胸不跟着头拉长（用户 12-24：「整个猫的身形都变完了」）。
## 身体自己有小动作，不死板：重心慢半拍靠过来、肩膀随着蹭轻轻起伏、呼吸变深。幅度小，体型看起来一样。
## 怕生的猫：手慢慢来、停着不动，胆子（calm）就慢慢变大；手突然冲过来又会缩回去。

const HEAD := Vector2(430, 215)        # 坐着时头的中间（中猫；别的身形看 BODY 的 head）
const TOUCH := 285.0                   # 手指离头中间多近算摸到

var finger := Vector2(900, -200)
var seen := false
var down := false
var trust := 1.0

var head := HEAD
var quick := 1.0                       # 小猫蹭得快一点，头也晃得多一点
var calm := 1.0                        # 现在有多放心
var joy := 0.0                         # 有多舒服
var _near := 0.0
var _fear := 0.0
var _watch := 0.0
var _want := 0.0                       # 手停了，想要更多
var _want_t := 99.0
var _pace := 0.0
var _last := Vector2.INF
var _to := Vector2.ZERO                # 手指在头的哪边（慢半拍跟着）
var _off := Vector2.ZERO
var _vel := Vector2.ZERO
var _rot := 0.0
var _rvel := 0.0
var _touch_t := 0.0
var _lean := 0.0                       # 重心
var _shy := false
var _blink := 0.0
var _ears := 0.0
var _squint := 0.0                     # 眯眼要一下子眯好，停在半闭会像瞪人

func _init() -> void:
	from = "sit"
	to = "sit"
	loop = true
	length = 2.0

func start() -> void:
	head = body.get("head", HEAD)
	quick = lerpf(1.0, body.get("pace", 1.0), 0.8)
	calm = trust

func stop() -> void:
	seen = false
	_want_t = 99.0

func at_rest() -> bool:
	return maxf(maxf(_near, _fear), maxf(joy, _want)) < 0.01 and _off.length() < 0.5

func _go(v: float, goal: float, up: float, dn: float, d: float) -> float:
	return lerpf(v, goal, 1.0 - exp(-d * (up if goal > v else dn)))

func apply(o: Dictionary, t: float, d: float) -> void:
	t *= quick
	var gap := finger - head
	var close := (1.0 - ss(300.0, 640.0, gap.length())) if seen else 0.0
	var touch := seen and down and gap.length() < TOUCH
	if d > 0.0:
		_pace = _go(_pace, finger.distance_to(_last) / d if seen and _last != Vector2.INF else 0.0, 12.0, 5.0, d)
		_last = finger if seen else Vector2.INF
	# ---- 心情 ----
	if close > 0.3:
		if _pace > 1500.0 and not touch:
			calm = maxf(trust, calm - 1.6 * d)
		else:
			calm = minf(1.0, calm + (0.26 if touch else 0.17) * d)
	elif not seen:
		calm = move_toward(calm, trust, 0.08 * d)
	var brave := ss(0.3, 0.75, calm)
	_near = _go(_near, close, 6.0, 3.0, d)
	_fear = _go(_fear, close * (1.0 - brave), 9.0, 2.6, d)
	var was := joy
	joy = _go(joy, ss(0.45, 0.8, calm) if touch else 0.0, 4.5, 6.0, d)
	_squint = move_toward(_squint, 1.0 if joy > (0.55 if _squint < 0.5 else 0.4) else 0.0, d / 0.13)
	if touch and _touch_t == 0.0:
		_shy = calm < 0.92
	_touch_t = _touch_t + d if touch else 0.0
	if not touch and was > 0.5 and _want_t > 3.4:
		_want_t = 0.0
	if touch:
		_want_t = 99.0
	_want_t += d
	_want = _go(_want, 1.0 if _want_t > 0.12 and _want_t < 3.0 else 0.0, 5.0, 3.0, d)
	_watch = _go(_watch, maxf(close, 0.9 * _want), 7.0, 3.0, d)
	# ---- 手在哪边 ----
	var side := Vector2(clampf(gap.x / 200.0, -1.0, 1.0), clampf(gap.y / 200.0, -1.0, 1.0))
	_to = _to.lerp(side if seen else _to, 1.0 - exp(-d * 9.0))
	var low := ss(-0.35, 0.5, _to.y)                    # 摸头顶 0，摸脸颊 1
	var rub := sin(t * 2.7)                             # 手不动时，猫自己也会蹭
	var look := _watch * (1.0 - joy)
	var goal := Vector2(_to.x * 6.0, _to.y * 6.0) * look * (1.0 - _fear)            # 抬头看
	goal += Vector2(-16, 24) * _fear                                                 # 低头、往后缩一点
	goal += Vector2(_to.x * 12.0 + rub * 4.0, lerpf(-5.0, 3.0, low) + 3.0 * cos(t * 5.4)) * joy
	goal += Vector2(3, -6) * _want
	var turn := 0.07 * _to.x * look * (1.0 - _fear) - 0.10 * _fear
	turn += (_to.x * lerpf(0.17, -0.17, low) * quick + 0.04 * rub) * joy + 0.10 * _want
	var press := 180.0 * (1.0 - ss(0.0, 0.16, _touch_t)) if touch else 0.0           # 手放上来，头先被压低一下再顶回去
	var n := maxi(1, int(ceil(d / 0.017)))
	for i in n:                         # 弹簧：有一点点弹性，不会硬邦邦跟着手指
		var h := d / n
		_vel += ((goal - _off) * 95.0 - _vel * 15.0 + Vector2(0, press * 3.0)) * h
		_off += _vel * h
		_rvel += ((turn - _rot) * 95.0 - _rvel * 15.0) * h
		_rot += _rvel * h
	o.head_off = _off
	o.head_rot = _rot
	# ---- 身体 ----
	o.hold = 1.0
	_lean = _go(_lean, (0.020 * _to.x + 0.004 * rub) * joy + 0.007 * _to.x * look * (1.0 - _fear) + 0.008 * _want - 0.018 * _fear, 3.2, 3.2, d)
	o.lean = _lean
	o.chest_y = 7.0 * _fear + (3.0 * sin(t * 2.7 + 0.9) - 2.0) * joy - 3.0 * _want
	o.hip_y = 3.0 * _fear + 1.5 * sin(t * 2.7 - 0.6) * joy
	o.belly = 2.0 * joy * sin(t * 2.7)
	o.deep = 0.7 * joy
	o.droop = -0.05 * _want
	# 怕 = 耳朵全压（1），舒服 = 半压（0.5，重画过的中间那张）。不要用 droop 拉：耳朵外侧会变直，头变方
	var scared := _fear > (0.35 if _ears < 0.75 else 0.22)
	_ears = move_toward(_ears, 1.0 if scared else (0.5 if joy > (0.5 if _ears < 0.3 else 0.35) else 0.0), d / 0.2)
	o.flat = _ears
	o.tail = 0.0
	o.wag = 0.20 * joy * sin(t * 2.9) + 0.13 * _want * sin(t * 5.0) - 0.16 * _fear
	# ---- 表情 ----
	var busy := maxf(maxf(_near, _want), maxf(joy, _fear))
	o.sleepy = clampf(busy * 1.4, 0.0, 1.0)             # 看着手时不东张西望
	var b := fmod(t, 3.1)
	_blink = ss(0.0, 0.07, b) * (1.0 - ss(0.11, 0.30, b)) * o.sleepy * (1.0 - _fear)
	var jump := ss(0.0, 0.07, _touch_t) * (1.0 - ss(0.7, 0.85, _touch_t)) if touch and _shy else 0.0        # 怕生：第一下碰到，先闭着眼忍一下，发现很舒服才变成眯眯笑
	o.look = Vector2(_to.x * 26.0, _to.y * 18.0) * _watch * (1.0 - joy)
	var mew := hump(0.75, 1.35, _want_t)                # 「再摸一下嘛」
	o.face = {"open": lerpf(1.0, 1.32, maxf(_fear, 0.35 * _want)) * (1.0 - maxf(_blink * (1.0 - _squint), jump)),
		"joy": _squint, "worry": 0.65 * _fear, "slack": mew, "gape": 0.30 * mew, "oh": 0.0,
		"blush": 0.55 + 0.4 * joy - 0.2 * _fear,
		"at": Vector2(_to.x * 8.0, _to.y * 7.0) * look * (1.0 - _fear) + Vector2(_to.x * 5.0, lerpf(0.0, 4.0, low)) * joy + Vector2(-10, 8) * _fear + Vector2(2, -4) * _want}
