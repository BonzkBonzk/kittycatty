class_name LieDownAction
extends CatAction
## 醒着趴下：看一眼地上 → 前脚先弯，胸口下去，停半拍，屁股再下去 → 前脚左右挪两下，收在胸口前 → 趴着：呼吸、尾巴尖拍一拍、耳朵各转各的、看看旁边、慢慢眨眼
## → 有别的动作要做（stop）就起来：屁股先起，前脚再撑。
## 用跑步那副骨架摆的（cat_run.gd 的 strike），从头到尾没有换图。
##   watch 照样有用（cat_player.gd）：趴着也会看羽毛

const CHEST := 0.30                     # 几秒开始弯前脚
const HIPS := 0.95                      # 屁股开始下去
const SHUFFLE := 1.55                   # 前脚左右挪
const DOWN := 2.35                      # 趴好
const RISE := 1.25                      # 起来要多久
const DEEP := 60.0                      # 胸口低多少
const RUMP := 70.0                      # 屁股低多少：比胸口多，才像坐实了

var _up := INF                          # 几秒开始起来
var _t := 0.0

func _init() -> void:
	loop = true
	length = DOWN

func start() -> void:
	_up = INF

func stop() -> void:
	if _up == INF and _t >= DOWN + 0.2:
		_up = _t

func at_rest() -> bool:
	return _t >= _up + RISE

func over() -> bool:
	return at_rest()

## 现在趴着、没有在动
func lying() -> bool:
	return _t > DOWN and _up == INF

func apply(o: Dictionary, t: float, _d: float) -> void:
	_t = t
	var w := t - _up                                       # 开始起来几秒了
	var chest := ss(CHEST, CHEST + 0.42, t) * (1.0 - ss(0.45, 0.95, w))
	var hips := ss(HIPS, HIPS + 0.42, t) * (1.0 - ss(0.12, 0.58, w))
	var amp := ss(0.0, 0.3, t) * (1.0 - ss(RISE - 0.35, RISE - 0.02, w))
	if t <= 0.0 or w >= RISE - 0.001:
		return
	var still := ss(DOWN - 0.3, DOWN + 0.5, t) * (1.0 - ss(0.0, 0.2, w))
	var span: float = body.get("run", {}).get("spine", 425.0)
	var deep: float = DEEP
	var settle := 4.0 * hump(CHEST + 0.34, CHEST + 0.75, t) + 5.0 * hump(HIPS + 0.34, HIPS + 0.80, t)      # 坐实了压一下再弹回来
	var y := 0.5 * (deep * chest + RUMP * hips) + settle
	var tip := rad_to_deg(atan2(deep * chest - RUMP * hips, span))
	var breath := 0.5 - 0.5 * cos(TAU * t / 3.0)
	y -= 2.6 * breath * still
	# ---- 脚：每只自己收 ----
	var feet := {"HN": [38.0 * hips, 0.0, 0.0], "HF": [30.0 * hips, 0.0, 0.0], "FN": [0.0, 0.0, 0.0], "FF": [0.0, 0.0, 0.0]}
	for q in [["FN", SHUFFLE, 26.0, 0.72], ["FF", SHUFFLE + 0.24, 14.0, 0.58]]:
		var v := clampf((t - q[1]) / 0.24, 0.0, 1.0)
		var back := clampf((w - q[3] + 0.30) / 0.26, 0.0, 1.0)
		feet[q[0]] = [q[2] * (smoothstep(0.0, 1.0, v) - smoothstep(0.0, 1.0, back)), 9.0 * (sin(PI * v) + sin(PI * back)), 0.0]
	# ---- 趴着时的小动作：东看西看、耳朵、尾巴尖、慢慢眨眼 ----
	var u := t - DOWN
	var c := fmod(maxf(u, 0.0), 11.0)
	var left := ss(1.6, 2.0, c) * (1.0 - ss(3.6, 4.1, c)) * still
	var right := ss(6.2, 6.6, c) * (1.0 - ss(8.0, 8.5, c)) * still
	var peek := ss(0.05, 0.25, t) * (1.0 - ss(HIPS, HIPS + 0.3, t))
	var ear_l := 0.55 * (hump(1.35, 1.60, c) + hump(4.8, 5.0, c)) * still
	var ear_r := -0.55 * (hump(5.05, 5.25, c) + hump(5.95, 6.2, c)) * still
	var pat := sin(TAU * fmod(t, 1.7) / 0.85) * float(fmod(t, 5.1) < 1.7) * still
	var pushy := hump(0.10, 0.9, w)
	var sway := 3.0 * (hump(SHUFFLE, SHUFFLE + 0.26, t) - hump(SHUFFLE + 0.24, SHUFFLE + 0.50, t))          # 挪脚时身体左右让一下
	o.run = {"pose": {"amp": amp, "x": 6.0 * (chest + hips) * 0.5 + sway, "y": y, "pitch": tip, "arch": 4.0 * hips + 3.0 * pushy, "long": 1.0 - 0.02 * hips,
		"head": [Vector2(4.0 * chest - 10.0 * left + 8.0 * right, 10.0 * peek * chest + 12.0 * chest - 5.0 * hips + 1.5 * breath * still - 3.0 * (left + right)), 0.05 * peek - 0.035 * left + 0.045 * right - deg_to_rad(tip) * 0.35],
		"tail": [0.55 * hips, 0.10 * hips + 0.10 * pat], "ears": [ear_l, ear_r], "smile": 0.0, "up": 0.0, "feet": feet}}
	o.look = Vector2(5, 14) * peek + Vector2(-17, -1) * left + Vector2(17, -2) * right
	o.face.at = Vector2(2, 8) * peek + Vector2(-12, 0) * left + Vector2(10, 0) * right
	o.sleepy = ss(0.0, 0.1, t) * (1.0 - ss(RISE - 0.15, RISE, w))
	o.busy = o.sleepy
	# ---- 脸：看地上 → 趴稳，满足地眯一下 → 睁着、偶尔慢慢眨眼 ----
	var pleased := ss(HIPS + 0.50, HIPS + 0.57, t) * (1.0 - ss(DOWN + 0.35, DOWN + 0.42, t))
	o.face.joy = pleased
	o.face.blush = 0.55 + 0.25 * pleased
	var slow := maxf(blink_slow(4.3, c), blink_slow(9.4, c)) * still
	o.face.open = 1.0 - slow

## 慢慢眨眼（信任你的意思）：闭着久一点；中间半闭那几格很快过去
static func blink_slow(a: float, t: float) -> float:
	var u := t - a
	return 0.0 if u < 0.0 or u > 0.62 else 0.25 if u < 0.04 or u > 0.58 else 1.0
