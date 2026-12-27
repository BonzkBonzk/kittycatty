class_name HeldAction
extends CatAction
## 双手抱起来：两只手从旁边伸进来，一只托住前胸、一只托住屁股和后腿 → 往上抱，身体坐在手上 → 轻轻晃，放松、有点呆，前脚自然垂着 → 轻轻放下，屁股先着地，坐好，手拿开。
## 抱着的姿势是骨架算的（CurveCat.hang：屁股往前收到身体下面），头照旧，身体不拉长；手画在 CatProps，猫夹在中间。
##   demo = true    自己抱起来、放下（单独看这个动作、录影）
##   demo = false   抱着那段一直循环（up() = true 时可以拖着走）；放手叫 stop()，放好了自己接「坐」
##   stand = true   从站着开始抱；false = 从坐着
##   pull           拖得多快（猫的坐标，一秒多少，右边是正的）：身体往后飘一点，停下来会晃两下
##   high           抱多高      land = 放下的地方比原来的地板低多少（盆底 …）

const GRIP := 0.62                      # 两只手都托好
const UP := 1.55                        # 抱好了
const DOWN := 1.75                      # 从开始放到坐好

var demo := true
var high := 165.0
var land := 0.0
var pull := 0.0
var _end := INF
var _t := 0.0
var _a := 0.0                           # 晃：现在多斜、多快
var _v := 0.0
var _late := 0.0                        # 头慢半拍

func _init(d := true, stand := false) -> void:
	demo = d
	from = "stand" if stand else "sit"
	to = "sit"
	loop = not d
	length = 6.5

func stop() -> void:
	if _end == INF:
		_end = maxf(_t, UP + 0.25)

func at_rest() -> bool:
	return _t >= _end + DOWN

func over() -> bool:
	return at_rest()

func up() -> bool:
	return _t >= UP and _t < _end

func apply(o: Dictionary, t: float, d: float) -> void:
	_t = t
	if demo and t >= length - DOWN:
		_end = length - DOWN
	var u := t - _end if _end < INF else -99.0                       # 放下多久了
	# ---- 抱多高：手先吃到重量，再慢慢起来 ----
	var lift := ss(GRIP + 0.10, UP - 0.05, t) * (1.0 - ss(0.0, 0.80, u))
	var held := ss(GRIP + 0.10, UP, t) * (1.0 - ss(0.20, 0.70, u))
	# ---- 晃：两只手托着，所以很小；拖着走才往后飘 ----
	var h := d / 4.0
	for i in 4:
		_v += (-34.0 * (_a - clampf(pull / 3600.0, -0.16, 0.16)) - 4.0 * _v) * h
		_a = clampf(_a + _v * h, -0.18, 0.18)
	_late = lerpf(_late, _a, 1.0 - exp(-d * 6.0))
	var calm := ss(UP, UP + 0.8, t) * held
	var curl: float = body.get("held_soft", 0.0)                     # 小猫会缩成一团，大猫只是坐在手上
	var slow := (t - UP) * 2.3
	o.swing = _a * held + 0.022 * sin(slow) * calm
	o.hang = held
	o.hang_wag = lerpf(0.010, 0.030, curl) * sin(slow - 0.8) * calm
	o.fat = 0.45 * held * curl                                              # 坐在手上，身体软软地挤圆一点
	if from == "stand":                                              # 从站着：离地时脚才往里收
		var k := ss(GRIP + 0.16, UP - 0.05, t)
		var goal: Dictionary = rest("sit", body)
		o.fwd = 1.0 - k
		o.rise = 1.0 - k
		o.tail = 1.0 - k
		for id in o.paws:
			o.paws[id].off = goal.paws[id].off * k
	var weigh := hump(GRIP - 0.05, GRIP + 0.30, t)                   # 手一用力，身体先被往上挤一点
	var bump := hump(0.70, 1.00, u)                                  # 着地：沉一下
	o.lift = Vector2(4.0 * sin(slow * 0.5) * calm, -high * lift + land * ss(0.0, 0.80, u) - 5.0 * sin(slow * 0.5 + 1.0) * calm)
	o.bob = 6.0 * bump - 4.0 * weigh
	o.belly = 6.0 * hump(0.76, 1.10, u)
	o.hold = maxf(held, ss(0.0, 0.3, t) * (1.0 - ss(1.3, 1.7, u)))
	o.sleepy = ss(0.0, 0.2, t) * (1.0 - ss(1.4, 1.75, u))            # 不东张西望
	o.head_off = Vector2(-6, 10) * held + Vector2(0, -5) * weigh + Vector2(0, 6) * bump + Vector2(0, 2.0 * sin(slow - 0.5)) * calm
	o.head_rot = 0.05 * held - 0.6 * _late * held - 0.025 * sin(slow - 0.4) * calm
	o.paws.FN.off += Vector2(26, -18) * held                         # 前脚搭在托着胸口的手上，垂着
	o.paws.FF.off += Vector2(14, -30) * held
	o.paws.FN.turn += 0.42 * held
	o.paws.FF.turn += 0.42 * held
	o.wag = lerpf(0.04, 1.0, curl) * (-0.16 + 0.07 * sin(slow - 1.6)) * held
	o.droop = 0.04 * held
	# ---- 脸：愣一下 → 放松、呆呆的，慢慢眨眼 → 坐好了抬头看你 ----
	var b := fmod(maxf(t - 2.05, 0.0), 2.6)
	var blink := ss(0.05, 0.17, b) * (1.0 - ss(0.24, 0.46, b)) * held
	blink = maxf(blink, ss(0.68, 0.79, u) * (1.0 - ss(0.88, 1.06, u)))
	var oh := ss(0.25, 0.42, t) * (1.0 - ss(GRIP + 0.3, GRIP + 0.7, t))
	var done := ss(1.05, 1.3, u) * (1.0 - ss(1.5, 1.75, u))
	o.look = Vector2(3, 8) * oh + Vector2(-3, -2) * held + Vector2(0, -3) * done
	o.face.open = (1.0 + 0.14 * oh + 0.05 * held + 0.05 * done) * (1.0 - blink)
	o.face.blush = 0.55 + 0.25 * held
	# ---- 手：从两边伸进来，拿开时往两边退 ----
	var here := ss(0.0, GRIP - 0.05, t) * (1.0 - ss(1.02, 1.6, u))
	if here > 0.0:
		o.props = {"hands": [1.0 - here, held]}
		o.shade = 1.0 - 0.45 * lift
