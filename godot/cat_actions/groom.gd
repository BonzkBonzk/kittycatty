class_name GroomAction
extends CatAction
## 舔毛、洗脸（坐着）：看一眼自己的脚 → 慢慢抬到嘴边 → 舔几下脚背 → 头歪过去，用舔湿的脚从额角往下擦过脸 → 再补舔一口、再擦 → 放下脚，舔一下嘴，看你一眼。
## 每次不一样：舔几下、擦几下都随机。脚是坐姿本来的那条腿（o.arms），绕着肩膀转，长度不变。

const LIMB := "FF"
const REST := Vector2(546, 669)
const LICK := Vector2(604, 476)         # 舔的时候脚在嘴边
const TEMPLE := Vector2(652, 412)       # 从这里开始擦：额角
const CHEEK := Vector2(640, 462)        # 擦到嘴边
const ONE := 0.46                       # 舔一下
const WIPE := 0.78                      # 擦一下
const UP := 0.75

var _plan: Array = []                   # [做什么, 几秒开始, 几秒结束]
var _hard := 0.0                        # 那边的眼睛挤紧多少
var _down := 0.0                        # 几秒开始放下脚

func _init(licks := 0, wipes := 0) -> void:
	from = "sit"
	to = "sit"
	licks = licks if licks > 0 else randi_range(3, 5)
	wipes = wipes if wipes > 0 else randi_range(2, 3)
	var at := UP
	for i in licks:
		_plan.append(["lick", at, at + ONE])
		at += ONE
	for i in wipes:
		at += 0.16
		_plan.append(["wipe", at, at + WIPE])
		at += WIPE
		if i == 0:                          # 脚干了，再舔一口
			at += 0.10
			for k in 2:
				_plan.append(["lick", at, at + ONE])
				at += ONE
	_down = at + 0.05
	length = _down + 2.3

func apply(o: Dictionary, t: float, d: float) -> void:
	var w := t - _down
	var up := ss(0.22, UP, t) * (1.0 - ss(0.0, 0.42, w))
	var peek := ss(0.0, 0.2, t) * (1.0 - ss(UP - 0.2, UP + 0.1, t))          # 先看自己的脚
	var lick := 0.0                         # 正在舔多少
	var go := 0.0                           # 一下舔里面，舌头往上带
	var tip := 0.0
	var wipe := 0.0                         # 头歪过去多少
	var at := LICK
	var pull := 0.0                         # 擦到哪：0 额角 .. 1 嘴边
	for q in _plan:
		var v: float = (t - q[1]) / (q[2] - q[1])
		if v < -0.6 or v > 1.6:
			continue
		if q[0] == "lick":
			if v >= 0.0 and v < 1.0:
				go = sin(PI * v)
				tip = ss(0.0, 0.25, v) * (1.0 - ss(0.72, 0.98, v))
			lick = maxf(lick, ss(-0.25, 0.1, v) * (1.0 - ss(0.95, 1.2, v)))
		else:
			var on := ss(-0.20, 0.24, v) * (1.0 - ss(0.86, 1.14, v))
			if on > wipe:
				wipe = on
				pull = ss(0.26, 0.88, v)
	at = at.lerp(TEMPLE.lerp(CHEEK, pull) + Vector2(20.0 * sin(PI * pull), 0), wipe)
	at += Vector2(0, -7.0 * go) * (1.0 - wipe)
	o.arms = {LIMB: {"k": ss(0.0, 0.7, up), "at": REST.lerp(at, up) + Vector2(62.0 * sin(PI * up) * (1.0 - wipe), 0), "bend": lerpf(8.0, 20.0, wipe) * up, "long": lerpf(CurveCat.ARM_LONG, 196.0, wipe)}} if up > 0.004 else {}
	o.hold = 1.0
	o.fat = (0.05 + 0.06 * wipe) * up
	# ---- 头：舔的时候往脚上带；擦的时候歪过去迎它，跟着脚往下 ----
	o.head_off = Vector2(-2, 9) * peek + (Vector2(2, 11 - 5.0 * go) * (1.0 - wipe) + Vector2(lerpf(-28.0, -8.0, pull), lerpf(14.0, 8.0, pull)) * wipe) * up
	o.head_rot = 0.05 * peek + ((0.055 - 0.035 * go) * (1.0 - wipe) + lerpf(0.31, 0.10, pull) * wipe) * up
	o.lean = 0.010 * wipe * up
	for id in ["HN", "HF", "FN", "FF"]:
		o.paws[id].off.x -= o.lean * maxf(CurveCat.FLOOR - body.get("foot", CurveCat.FLOOR), 0.0)
	o.look = Vector2(4, 14) * maxf(peek, up * (1.0 - wipe))
	o.wag = 0.09 * sin(t * 2.1) * up
	o.ears = 0.10 * wipe * up * (1.0 - pull)          # 脚扫过耳朵根，耳朵往后让一下
	o.sleepy = ss(0.0, 0.15, t) * (1.0 - ss(length - 0.15, length, t))
	# ---- 脸：专心半眯 → 那一边的眼睛挤紧 → 舔嘴，睁圆看你 ----
	var shut := ss(UP - 0.15, UP, t) * (1.0 - ss(-0.06, 0.09, w))
	_hard = move_toward(_hard, float(wipe * up > 0.45), d / 0.14)
	var hard := ss(0.0, 1.0, _hard)                                # 半闭会像不爽：要嘛闭着、要嘛睁圆
	var licked := [0.0, 0.0]
	if w > 0.55 and w < 1.05:
		var u := (w - 0.55) / 0.5
		licked = [ss(0.0, 0.18, u) * (1.0 - ss(0.82, 1.0, u)), lerpf(1.0, -1.0, ss(0.36, 0.66, u))]
		o.head_off.y -= 4.0 * sin(PI * u)
	var see := ss(1.05, 1.25, w) * (1.0 - ss(1.95, 2.25, w))
	o.head_rot += -0.05 * see
	o.head_off += Vector2(-3, -6) * see
	o.look += Vector2(-4, -3) * see
	o.face.open = (1.0 + 0.18 * see) * (1.0 - shut * (1.0 - hard))
	o.face.wink = hard
	o.face.joy = 0.75 * shut * (1.0 - hard)
	o.face.blush = 0.55 + 0.25 * up
	o.face.at = Vector2(3, 7) * maxf(up * (1.0 - wipe), 0.6 * peek) + Vector2(5, 4) * wipe * up
	o.face.open *= blinked(1.50, w)
	if tip > 0.0 and up > 0.9:
		o.props = {"lap": tip * (1.0 - ss(0.1, 0.4, wipe))}
	else:
		o.props = {"lick": licked}
