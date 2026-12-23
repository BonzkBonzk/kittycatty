extends CatAction
## 坐着打瞌睡：节奏和姿势照旧动画 sit_doze（tools/build_sleep.gd 的 DOZE 表）：发困 → 头点下去 → 惊醒 → 大哈欠 → 又睡着 → 抬头。
## 只有眼睛换做法：「整颗」和「闭上的线」两种，不停在半闭（半闭的眼睛很恐怖）。坐着开始，坐着结束。
## [秒, 头转, 头往下, 哈欠, 耳朵往后]
const KEYS := [
	[0.0, 0.0, 0.0, 0.0, 0.0],
	[1.6, 0.0, 0.0, 0.0, 0.0],
	[4.6, 0.094, 14.0, 0.0, 0.05],
	[5.4, 0.105, 16.0, 0.0, 0.05],
	[5.62, -0.022, -4.0, 0.0, -0.1],
	[6.0, 0.0, 0.0, 0.0, 0.0],
	[6.7, 0.0, 0.0, 0.0, 0.0],
	[7.4, -0.072, -6.0, 0.95, 0.14],
	[8.3, -0.082, -7.0, 1.0, 0.16],
	[8.9, 0.0, 0.0, 0.0, 0.0],
	[9.3, 0.0, 0.0, 0.0, 0.0],
	[13.6, 0.066, 9.0, 0.0, 0.03],
	[14.6, 0.066, 9.0, 0.0, 0.03],
	[15.6, 0.0, 0.0, 0.0, 0.0],
]
## [开始闭, 闭好, 开始睁, 睁好]：两次睡着的时间照旧动画；前面各加一次慢慢的眨眼，代替旧的半闭眼
const SHUTS := [
	[0.85, 0.98, 1.05, 1.2], [2.0, 2.16, 2.55, 2.75], [3.3, 3.5, 5.42, 5.56], [6.3, 6.37, 6.42, 6.52],
	[6.75, 6.9, 8.75, 8.95], [9.55, 9.7, 9.95, 10.12], [11.6, 11.8, 15.0, 15.2]]

## 小效果：睡着时一个泡泡 + 淡淡的 Z；惊醒时泡泡破掉、跳出两颗小星星。第二次是自己慢慢醒，泡泡只是缩回去。
const JERK := 5.42
const ZS := [3.9, 4.7, 11.9, 12.9]

func _init() -> void:
	from = "sit"
	to = "sit"
	length = 15.6

func apply(o: Dictionary, t: float, _d: float) -> void:
	for i in KEYS.size() - 1:
		var a: Array = KEYS[i]
		var b: Array = KEYS[i + 1]
		if t >= a[0] and t <= b[0]:
			var u := ss(a[0], b[0], t)
			o.head_rot = lerpf(a[1], b[1], u)
			o.head_off = Vector2(0, lerpf(a[2], b[2], u))
			o.yawn = lerpf(a[3], b[3], u)
			o.ears = lerpf(a[4], b[4], u)
	for s in SHUTS:
		o.lid = maxf(o.lid, ss(s[0], s[1], t) * (1.0 - ss(s[2], s[3], t)))
	o.sleepy = ss(0.0, 0.6, t) * (1.0 - ss(15.0, 15.6, t))
	var bubble := ss(3.6, 4.7, t) if t < JERK else ss(11.9, 12.9, t) * (1.0 - ss(14.5, 15.0, t))
	if bubble > 0.0:
		o.fx.append(["bubble", bubble])
	if t >= JERK and t < JERK + CatFx.POP_LIFE:
		o.fx.append(["pop", t - JERK])
	for i in ZS.size():
		var gone: float = 1.0 - ss(JERK, JERK + 0.2, t) if ZS[i] < JERK else 1.0
		if t > ZS[i] and t < ZS[i] + CatFx.Z_LIFE and gone > 0.0:
			o.fx.append(["z", t - ZS[i], gone, i])
	for i in 2:
		var at := t - JERK - 0.06 - 0.14 * i
		if at > 0.0 and at < CatFx.STAR_LIFE:
			o.fx.append(["star", at, i])
