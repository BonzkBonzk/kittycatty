class_name SnackAction
extends CatAction
## 在地上吃一小块鸡肉（站着，没有饭盆）：看到了，闻一下 → 前脚往前踏、头凑到地上 → 张大嘴咬住 → 扯下一口叼起来 → 嘴一开一合地嚼，腮帮鼓起来
## → 再咬下一口，肉越来越小 → 站起来舔嘴 → 抬头看你：还有吗？
## 嘴里那一口、鸡肉、舌头都画在 CatProps（bit、meat、lick）。
##   show_meat = false  鸡肉由别的地方画（玩家拖过来的那块）：放在 MEAT_AT，看 left（1 到 0）还剩多少
##   咬住是第几秒：BITES[i] + SHUT；扯断、left 少一截：BITES[i] + TEAR（可以配声音）

const MEAT_AT := Vector2(806, 708)      # 鸡肉要放在哪：猫的坐标，地上
const LOW := 0.80                       # 几秒开始低头
const FIRST := 1.35
const ONE := 1.70                       # 一口多久
const MANY := 3
const SHUT := 0.34                      # 一口里面，嘴合上咬住的那一刻
const TEAR := 0.56                      # 扯断的那一刻：地上的肉少一截、掉回去，嘴里多一口
const BITES := [FIRST, FIRST + ONE, FIRST + ONE * 2.0]
const END := FIRST + ONE * MANY         # 吃完
const LICKS := [[0.80, 1.28], [1.36, 1.84]]          # 吃完后几秒舔
const TILT := [0.05, -0.05, 0.05]

var show_meat := true
var left := 1.0

func _init(meat := true) -> void:
	show_meat = meat
	length = END + 3.35

func start() -> void:
	left = 1.0

func apply(o: Dictionary, t: float, _d: float) -> void:
	var w := t - END
	var out := 1.0 - ss(length - 0.35, length, t)
	var down := ss(LOW, FIRST, t) * (1.0 - ss(0.05, 0.75, w))
	var see := ss(0.05, 0.22, t) * (1.0 - ss(LOW, FIRST, t))
	var smell := ss(0.35, 0.5, t) * (1.0 - ss(LOW - 0.05, LOW + 0.1, t))
	# ---- 一口：张嘴凑下去 → 咬住 → 扯下来、头抬高一点 → 嚼四下、咽下去 ----
	var on := t >= FIRST and w < 0.0
	var i := clampi(int((t - FIRST) / ONE), 0, MANY - 1)
	var s := t - FIRST - i * ONE if on else 0.0
	var dip := ss(0.04, 0.26, s) * (1.0 - ss(0.42, 0.72, s))               # 头低到嘴碰着肉
	var agape := ss(0.0, 0.14, s) * (1.0 - ss(0.30, SHUT, s))             # 张大嘴
	var tug := hump(0.38, 0.80, s)
	var chewing := ss(0.74, 0.82, s) * (1.0 - ss(1.56, ONE, s))
	var munch := 0.5 - 0.5 * cos(TAU * (s - 0.78) / 0.20)                 # 1 = 嘴张开，0 = 咬合
	var grab := ss(0.24, SHUT, s) * (1.0 - ss(TEAR, TEAR + 0.08, s))       # 肉被咬着提起来多少
	var full := ss(TEAR - 0.01, TEAR + 0.02, s) * (1.0 - ss(0.84, 1.42, s))       # 嘴里那一口还露出多少
	left = 1.0 - (i + ss(TEAR - 0.02, TEAR + 0.02, s)) / MANY if on else (1.0 if w < 0.0 else 0.0)
	# ---- 身体 ----
	o.bow = 0.77 * down
	o.head_off = Vector2(0, 6) * down + Vector2(0, 13.0 * dip - 10.0 * tug + 10.0 * munch * chewing)
	o.head_off += Vector2(14, 22) * smell + Vector2(0, 5.0 * sin(TAU * 4.5 * t)) * smell + Vector2(-4, -8) * hump(0.02, 0.4, t)
	o.head_rot = 0.07 * smell + 0.02 * down + TILT[i] * (tug + 0.5 * chewing)
	# 前脚各往前踏一小步，胸口才低得下去；吃完再踏回来
	for q in [["FF", LOW + 0.04, 0.35], ["FN", LOW + 0.22, 0.53]]:
		var go := clampf((t - q[1]) / 0.26, 0.0, 1.0)
		var back := clampf((w - q[2]) / 0.26, 0.0, 1.0)
		o.paws[q[0]].off = Vector2(140.0 * (smoothstep(0.0, 1.0, go) - smoothstep(0.0, 1.0, back)), -20.0 * (sin(PI * go) + sin(PI * back)))
		o.paws[q[0]].turn = 0.2 * (sin(PI * go) + sin(PI * back))
	o.chest_y = 6.0 * smell
	o.tail_bow = 0.0
	o.sleepy = ss(0.0, 0.1, t) * out                          # 眼睛只看肉
	o.wag = 0.16 * sin(t * 7.5) * down + 0.10 * sin(t * 6.0) * ss(0.6, 1.0, w) * out
	o.ears = 0.05 * hump(0.05, 0.4, t) + 0.02 * chewing * munch
	# ---- 舔嘴，再抬头看你 ----
	var lick := [0.0, 0.0]
	for l in LICKS:
		if w > l[0] and w < l[1]:
			var u: float = (w - l[0]) / (l[1] - l[0])
			var way := 1.0 if l[0] < 1.3 else -1.0
			lick = [ss(0.0, 0.18, u) * (1.0 - ss(0.82, 1.0, u)), way * lerpf(1.0, -1.0, ss(0.36, 0.66, u))]
			o.head_rot += 0.025 * way * sin(PI * u)
			o.head_off.y -= 4.0 * sin(PI * u)
	var ask := ss(1.88, 2.16, w) * out                         # 还有吗？
	o.head_rot += -0.065 * ask
	o.head_off += Vector2(-6, -9) * ask
	# ---- 脸：吃的时候眼睛张着看肉，舔嘴时才笑着眯起来 ----
	var joy := ss(0.62, 0.82, w) * (1.0 - ss(1.82, 1.98, w))
	o.face.joy = joy
	o.face.open = 1.0 + 0.22 * see + 0.20 * ask
	o.face.sniff = maxf(0.0, sin(TAU * 4.5 * t)) * smell
	o.face.wide = maxf(agape, maxf(0.45 * maxf(full, grab) * (1.0 - chewing), 0.62 * munch * chewing))
	o.face.puff = chewing * (1.0 - 0.6 * munch)
	o.face.blush = 0.55 + 0.35 * joy
	o.face.at = Vector2(0, 20.0 * down + 33.0 * dip)          # 五官往下移 = 低着头看肉
	o.look = Vector2(10, 15) * see + Vector2(2, 24) * down * (1.0 - 0.45 * chewing) + Vector2(-5, -5) * ask
	var blink := ss(2.45, 2.56, w) * (1.0 - ss(2.60, 2.78, w))
	o.face.open *= 1.0 - blink
	o.props = {"lick": lick}
	if full > 0.10:
		o.props.bit = full
	if show_meat and left > 0.02:
		o.props.meat = [MEAT_AT, left, 45.0 * grab, 0.16 * TILT[i] / 0.05 * grab]
