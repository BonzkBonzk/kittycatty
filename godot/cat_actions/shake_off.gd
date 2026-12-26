class_name ShakeOffAction
extends CatAction
## 甩水（站着）：停住、低头、吸一口气 → 从头开始甩，传到肩膀、屁股、尾巴；前面停了，后面还在甩 → 停下来有点晕，站不太稳 → 毛蓬起来，再慢慢落平，清爽了。
## 每一段身体用同一个左右扭的波，后面的慢半拍。脚一直踩在原地。
##   wet_now = 开始时已经是湿的（刚洗完）；false = 一开始才变湿（单独看这个动作时）

const RATE := 5.6                       # 一秒甩几个来回
var wet_now := false

func _init() -> void:
	length = 3.6

## 甩的力气：从 a 开始，b 停
func _power(a: float, b: float, t: float) -> float:
	return ss(a, a + 0.18, t) * (1.0 - ss(b - 0.35, b, t))

func apply(o: Dictionary, t: float, _d: float) -> void:
	var out := 1.0 - ss(length - 0.35, length, t)
	var ready_ := ss(0.10, 0.45, t) * (1.0 - ss(0.52, 0.66, t))     # 预备：低头，身体往下沉
	var head := _power(0.55, 1.62, t)
	var chest := _power(0.66, 1.76, t)
	var hip := _power(0.78, 2.20, t)
	var tip := _power(0.88, 2.45, t)
	var w := func(late: float) -> float: return sin(TAU * RATE * (t - 0.55 - late))
	var h: float = w.call(0.0) * head
	var c: float = w.call(0.055) * chest
	var p: float = w.call(0.11) * hip
	o.head_rot = 0.10 * ready_ + 0.05 * head + 0.19 * h
	o.head_off = Vector2(4, 24) * ready_ + Vector2(0, 14) * head + Vector2(11.0 * h, -5.0 * absf(h))
	o.lean = 0.013 * c
	o.chest_y = 5.0 * ready_ + 14.0 * c
	o.hip_y = 4.0 * ready_ + 14.0 * p
	o.belly = 13.0 * p
	o.bob = 6.0 * ready_ + 9.0 * maxf(head, hip)
	o.wag = 0.42 * w.call(0.17) * tip
	o.ears = 0.16 * w.call(0.05) * head                               # 耳朵甩到飞
	o.droop = 0.10 * head * (0.5 + 0.5 * w.call(0.12)) + 0.05 * ready_
	for id in o.paws:                                                  # 脚踩着不动
		o.paws[id].off.x -= o.lean * maxf(CurveCat.FLOOR - body.get("foot", CurveCat.FLOOR), 0.0)
	# ---- 停下来：晕，头还在画小圈，差点站不稳 ----
	var dizzy := ss(1.55, 1.75, t) * (1.0 - ss(2.35, 2.6, t))
	var turn := (t - 1.6) * 8.5
	o.head_off += Vector2(8.0 * sin(turn), 6.0 + 4.0 * cos(turn)) * dizzy
	o.head_rot += 0.075 * sin(turn) * dizzy
	o.look = Vector2(17.0 * cos(turn * 1.35), 11.0 * sin(turn * 1.35)) * dizzy
	# ---- 毛蓬起来，停一下，再慢慢落平 ----
	var puff := ss(2.12, 2.32, t) * (1.0 - ss(2.65, 3.3, t))
	o.fat = 0.55 * puff
	o.fluff = 0.9 * puff
	# ---- 脸：挤紧 → 有点晕 → 清爽睁大、笑 ----
	var shut := ss(0.38, 0.45, t) * (1.0 - ss(1.66, 1.73, t))
	var fresh := ss(2.50, 2.66, t) * out
	o.face.open = (1.0 - 0.10 * dizzy + 0.22 * fresh) * (1.0 - shut)
	o.face.puff = 0.8 * shut + 0.3 * dizzy
	o.face.slack = 0.35 * dizzy
	o.face.worry = 0.5 * shut
	o.smile = 0.0
	o.face.joy = ss(2.86, 2.98, t) * (1.0 - ss(3.32, 3.39, t))
	o.face.blush = 0.55 + 0.35 * fresh
	o.sleepy = ss(0.0, 0.1, t) * out
	o.wet = (1.0 if wet_now else ss(0.0, 0.25, t)) * (1.0 - ss(0.9, 2.0, t))
	if t > 0.6 and t < 2.7:
		o.wet = maxf(o.wet, 0.05)                    # 水珠飞完才全干
		o.props = {"drops": [Vector2(690, 300), t - 0.6, 1.25]}
