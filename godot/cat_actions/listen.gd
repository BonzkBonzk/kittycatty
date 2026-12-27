class_name ListenAction
extends CatAction
## 听到声音（坐着、站着都能用）：耳朵先转过去，0.15 秒后头才转，眼睛最后到 → 停着听，那边的耳朵再抖一下 → 转回来，眨一下眼。
##   side = 声音在哪边（-1 左、1 右）；warm = 多想理它：0 = 只有耳朵转、头不动（叫名字时不熟的猫），1 = 整个转过去

var side := 1.0
var warm := 1.0
var _hold := 0.9

func _init(which := 0.0, how_warm := -1.0) -> void:
	_pose()
	side = which if which != 0.0 else [-1.0, 1.0].pick_random()
	warm = how_warm if how_warm >= 0.0 else 1.0
	_hold = randf_range(0.7, 1.3)
	length = 1.6 + _hold

func _pose() -> void:
	from = "sit"
	to = "sit"

func apply(o: Dictionary, t: float, _d: float) -> void:
	var back := 0.62 + _hold                              # 几秒开始转回来
	var ear := ss(0.0, 0.13, t) * (1.0 - ss(back + 0.10, back + 0.45, t))
	var head := ss(0.15, 0.46, t) * (1.0 - ss(back, back + 0.42, t)) * warm
	var eyes := ss(0.30, 0.46, t) * (1.0 - ss(back - 0.10, back + 0.12, t)) * warm
	var over := hump(0.30, 0.80, t) * warm                # 转过头一点点再回来
	# 两只耳朵一起转向那边，那边的一只转得多；停着听的时候再抖一下
	var twitch := hump(0.80, 0.98, t) + 0.8 * hump(1.02, 1.18, t)
	var l := side * lerpf(0.13, 0.23, float(side < 0.0)) * ear
	var r := side * lerpf(0.13, 0.23, float(side > 0.0)) * ear
	if side > 0.0:
		r -= 0.17 * twitch
	else:
		l += 0.17 * twitch
	# ear_l = (ears + droop), ear_r = -(ears - droop)
	o.ears = 0.5 * (-l + r)
	o.droop = 0.5 * (-l - r)
	o.hold = 1.0 if from == "sit" else 0.0
	o.head_off = Vector2(side * 17.0, -4.0) * head + Vector2(side * 4.0, 0) * over
	o.head_rot = side * 0.035 * head + 0.10 * side * hump(0.9, back + 0.3, t) * warm      # 听着听着，头歪一点
	o.face.at = Vector2(side * 25.0, -3.0) * head
	o.look = Vector2(side * 17.0, -2.0) * eyes
	o.face.open = 1.0 + 0.16 * eyes
	o.face.oh = 0.0
	o.chest_y = -2.5 * head
	if from == "sit":                                     # 身体慢半拍跟过去一点
		o.lean = side * 0.012 * ss(0.30, 0.75, t) * (1.0 - ss(back + 0.05, back + 0.55, t)) * warm
		for id in ["HN", "HF", "FN", "FF"]:
			o.paws[id].off.x -= o.lean * maxf(CurveCat.FLOOR - body.get("foot", CurveCat.FLOOR), 0.0)
	o.sleepy = ss(0.0, 0.08, t) * (1.0 - ss(length - 0.15, length, t))
	o.wag = 0.06 * sin(t * 6.0) * head
	o.face.open *= blinked(back + 0.16, t)          # 转回来时眨一下
