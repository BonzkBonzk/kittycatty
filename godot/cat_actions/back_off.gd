class_name BackOffAction
extends CatAction
## 退后躲开（站着）：吓一下，身体先往后缩、头低下来、耳朵往两边 → 后脚先退、前脚跟，每只脚三小步 → 停住，还是看着你，慢慢没那么怕。
## 脚步是另外排的，不是走路倒着播：后脚先往后找地方，身体的重心再移过去，前脚最后收回来。可怜，不要凶。
##   要退远一点就重复播。地面往前跑（o.speed 是负的），庭院里就是猫往后退。

const BACK := 141.0                    # 一共退多远（猫的坐标）
## 每只脚什么时候离地、什么时候放下
const STEP := {
	"HN": [[0.32, 0.49], [0.76, 0.93], [1.20, 1.37]],
	"HF": [[0.43, 0.60], [0.87, 1.04], [1.31, 1.48]],
	"FN": [[0.54, 0.71], [0.98, 1.15], [1.42, 1.59]],
	"FF": [[0.65, 0.82], [1.09, 1.26], [1.53, 1.70]]}
const FROM := 0.33
const TO := 1.68
var _root := 0.0

func _init() -> void:
	length = 3.4

func start() -> void:
	_root = 0.0

func apply(o: Dictionary, t: float, d: float) -> void:
	var out := 1.0 - ss(length - 0.6, length, t)              # 最后慢慢放松
	var start_ := hump(0.0, 0.34, t)                          # 吓一跳：先往上弹一点
	var fear := ss(0.05, 0.26, t) * out
	var calm := ss(1.8, 2.25, t)                             # 停住，开始打量你
	# ---- 退：身体平平地往后移，地面跟着往前 ----
	var root := BACK * ss(FROM, TO, t)
	o.speed = -(root - _root) / d if d > 0.0 else 0.0
	_root = root
	for id in STEP:
		var x := 0.0
		for s in STEP[id]:
			var v := clampf((t - s[0]) / (s[1] - s[0]), 0.0, 1.0)
			x += BACK / 3.0 * smoothstep(0.0, 1.0, v)
			o.paws[id].off.y -= 15.0 * sin(PI * v)
			o.paws[id].turn -= 0.10 * sin(PI * v)
		o.paws[id].off.x += root - x
	# ---- 身体：缩低，重心压在后脚 ----
	var step := sin(TAU * (t - FROM) / 0.44) * ss(FROM, FROM + 0.1, t) * (1.0 - ss(TO - 0.1, TO + 0.05, t))
	o.lean = -0.045 * fear * (1.0 - 0.4 * calm)
	o.bob = -8.0 * start_ + 17.0 * fear * (1.0 - 0.3 * calm)
	o.hip_y = 4.0 * fear + 2.5 * step
	o.chest_y = 5.0 * fear - 2.5 * step
	o.head_off = Vector2(-16.0 + 1.6 * sin(t * 55.0) * calm, 40.0) * fear * (1.0 - 0.35 * calm) + Vector2(-5, -12) * start_
	o.head_rot = -0.075 * fear * (1.0 - 0.5 * calm) + 0.015 * step
	o.flat = 1.0 if t > 0.07 and t < length - 0.48 else 0.5 if t > 0.03 and t < length - 0.32 else 0.0      # 耳朵压平：画好的三张图
	o.tail = 1.0 - 0.55 * fear
	o.wag = -0.10 * fear + 0.05 * sin(t * 9.0) * fear * calm
	o.sleepy = ss(0.0, 0.1, t) * out                          # 一直盯着你
	for id in o.paws:                                         # 身体往后靠，脚踩着不动（lean 的底线比小猫的脚低，会带着脚走）
		o.paws[id].off.x -= o.lean * maxf(CurveCat.FLOOR - body.get("foot", CurveCat.FLOOR), 0.0)
	# ---- 脸：吓到睁大 → 怕（眼睛圆、嘴小）→ 观察 ----
	var fright := ss(0.0, 0.10, t) * (1.0 - ss(0.34, 0.6, t))
	o.face.open = 1.0 + 0.32 * fright + 0.24 * fear * (1.0 - fright) * (1.0 - 0.3 * calm)
	o.face.oh = 0.9 * fright
	o.face.worry = 0.85 * fear * (1.0 - 0.2 * calm)
	o.face.blush = 0.55 - 0.25 * fear * (1.0 - calm)
	o.face.at = Vector2(-7, 5) * fear * (1.0 - 0.6 * calm)
	o.look = Vector2(lerpf(12.0, 6.0, calm), -4) * fear
	var b := t - 2.4                                          # 打量一下，眨一次眼
	o.face.open *= 1.0 - ss(0.0, 0.10, b) * (1.0 - ss(0.13, 0.30, b))
