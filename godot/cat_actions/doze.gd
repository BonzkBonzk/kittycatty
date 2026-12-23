extends CatAction
## 坐着打瞌睡。大结构照旧动画 sit_doze：发困 → 头点下去 → 惊醒 → 大哈欠 → 又睡着 → 抬头。坐着开始，坐着结束。
## 「累」靠四样东西一起：表情一步步变困（不是只有睁眼、闭眼）；头分三次越点越低；肩和背跟着软下来；耳朵往两边垂。
## 惊醒是唯一快的地方：全部一下子弹回来，所以看得出刚才真的睡着了。

## [秒, 头转, 头往前, 头往下, 身体软下来 0..1, 耳朵往外]
const KEYS := [
	[0.0, 0.0, 0, 0, 0.0, 0.0],
	[1.1, 0.03, 2, 8, 0.15, 0.08],
	[1.5, 0.04, 3, 10, 0.2, 0.1],
	[2.3, 0.12, 8, 24, 0.35, 0.15],          # 第一次点头
	[2.6, 0.13, 8, 26, 0.38, 0.16],
	[3.4, 0.06, 4, 14, 0.3, 0.14],
	[3.7, 0.06, 4, 15, 0.32, 0.15],
	[4.6, 0.20, 13, 40, 0.6, 0.21],          # 第二次，更低、更久
	[5.3, 0.21, 14, 42, 0.62, 0.22],
	[6.1, 0.12, 8, 28, 0.5, 0.2],
	[6.3, 0.12, 8, 29, 0.52, 0.2],
	[7.7, 0.28, 19, 58, 0.9, 0.28],          # 第三次：睡着了，还一点点往下滑
	[9.0, 0.31, 21, 64, 1.0, 0.3],
	[9.35, 0.36, 24, 74, 1.0, 0.3],
	[9.55, -0.06, -4, -16, -0.35, -0.12],    # 惊醒：整只弹起来
	[9.8, 0.02, 0, 4, 0.05, -0.06],
	[10.1, 0.0, 0, 0, 0.0, -0.03],
	[10.7, 0.0, 0, 0, 0.0, 0.0],
	[11.3, 0.02, 1, 5, 0.1, 0.05],
	[12.0, -0.08, 0, -7, -0.1, 0.14],        # 大哈欠
	[12.9, -0.09, 0, -8, -0.1, 0.16],
	[13.6, 0.03, 2, 8, 0.25, 0.12],
	[13.9, 0.03, 2, 9, 0.28, 0.12],
	[15.4, 0.23, 16, 48, 0.85, 0.26],        # 又睡着
	[18.0, 0.26, 18, 54, 0.95, 0.28],
	[19.2, 0.05, 3, 11, 0.25, 0.1],          # 头先抬起来，眼睛最后才慢慢睁开
	[19.9, 0.0, 0, 0, 0.0, 0.0],
	[20.2, 0.0, 0, 0, 0.0, 0.0],
]
const YAWN := [11.35, 12.0, 12.9, 13.4]           # 开始张、张到最大、开始合、合上
## 表情。只看脸也要猜得到心情：
## 慢慢眨、眨得越来越久 → 头点下去 → 只睁一只眼偷看 → 撑不住，睡着嘴松开 → 吓醒愣住 → 大哈欠 → 圆圆泪眼 → 睡着、梦里偷笑 → 睁一只眼醒来
## 困不画「眼皮切掉一半」的眼睛：画了两次都像在生气。困 = 闭得久、睁不开、头和身体软。
## 眼睛 [从几秒开始, 左, 右]：名字 = face_art.gd 的画，"" = 平常的圆眼，"half" = 开和闭中间的一两帧
const EYES := [
	[0.0, ""], [0.55, "half"], [0.62, "cozy"], [0.95, "half"], [1.02, ""],
	[1.55, "half"], [1.62, "cozy"], [2.75, "cozy", "half"], [2.82, "cozy", ""], [3.34, ""],
	[3.9, "half"], [3.97, "cozy"], [5.5, "cozy", "half"], [5.57, "cozy", ""], [6.2, "cozy", "half"], [6.27, "cozy"], [7.0, "asleep"],
	[9.42, "startled"], [10.15, "cozy"], [10.27, "startled"], [10.7, "half"], [10.77, "cozy"], [11.4, "yawn"],
	[13.15, "cozy"], [13.28, "teary"], [13.8, "cozy"], [14.0, "teary"], [14.45, "half"], [14.52, "cozy"], [15.0, "asleep"], [16.4, "dream"], [17.75, "asleep"],
	[18.7, "cozy", "half"], [18.77, "cozy", ""], [19.3, "cozy"], [19.6, "half"], [19.67, ""]]
## 嘴 [从几秒开始, 哪张, 张开用几秒]
const MOUTHS := [
	[0.0, "", 0.0], [0.62, "cozy", 0.0], [7.0, "asleep", 0.5],
	[9.42, "startled", 0.07], [10.77, "cozy", 0.0], [11.25, "asleep", 0.25], [11.55, "yawn", 0.0],
	[13.15, "asleep", 0.0], [13.28, "teary", 0.0], [15.0, "asleep", 0.5], [16.4, "dream", 0.0], [17.75, "asleep", 0.4],
	[18.6, "cozy", 0.0], [19.67, "", 0.0]]
const JERK := 9.4

## 小效果：睡着时一个泡泡 + 淡淡的 Z；惊醒时泡泡破掉、跳出两颗小星星。第二次是自己慢慢醒，泡泡只是缩回去。
const ZS := [7.6, 8.5, 15.4, 16.6]

func _init() -> void:
	from = "sit"
	to = "sit"
	length = 20.2

func _now(list: Array, t: float) -> Array:
	var i := 0
	while i + 1 < list.size() and t >= list[i + 1][0]:
		i += 1
	return list[i]

func apply(o: Dictionary, t: float, _d: float) -> void:
	for i in KEYS.size() - 1:
		var a: Array = KEYS[i]
		var b: Array = KEYS[i + 1]
		if t >= a[0] and t <= b[0]:
			var u := ss(a[0], b[0], t)
			o.head_rot = lerpf(a[1], b[1], u)
			o.head_off = Vector2(lerpf(a[2], b[2], u), lerpf(a[3], b[3], u))
			var soft := lerpf(a[4], b[4], u)
			o.chest_y = 26.0 * soft         # 肩和胸沉下来最多，屁股一点点
			o.hip_y = 9.0 * soft
			o.belly = 7.0 * maxf(soft, 0.0)
			o.ears = lerpf(a[5], b[5], u)
	o.yawn = ss(YAWN[0], YAWN[1], t) * (1.0 - ss(YAWN[2], YAWN[3], t))
	o.sleepy = ss(0.0, 0.6, t) * (1.0 - ss(19.6, 20.2, t))
	var e := _now(EYES, t)
	var pair := [e[1], e[-1]]
	o.lid = 0.7 if "half" in pair else 0.0
	o.look = Vector2(0, 4.0 * o.sleepy)            # 眼睛往下看一点点
	if pair != ["", ""]:
		o.eyes = pair.map(func(n): return "" if n == "half" else n)
	var m := _now(MOUTHS, t)
	if m[1] != "":
		o.mouth = [m[1], lerpf(0.35, 1.0, ss(0.0, 1.0, (t - m[0]) / m[2])) if m[2] > 0.0 else 1.0]
	o.blush = ss(16.4, 16.8, t) * (1.0 - ss(17.7, 18.2, t))
	o.deep = ss(6.8, 8.0, t) * (1.0 - ss(9.3, 9.4, t)) + ss(14.6, 15.8, t) * (1.0 - ss(18.0, 19.0, t))
	var bubble := ss(7.0, 8.4, t) if t < JERK else ss(15.0, 16.2, t) * (1.0 - ss(18.0, 18.6, t))
	if bubble > 0.0:
		o.fx.append(["bubble", bubble])
	if t >= JERK and t < JERK + CatFx.POP_LIFE:
		o.fx.append(["pop", t - JERK])
	for i in ZS.size():
		var gone: float = 1.0 - ss(JERK, JERK + 0.2, t) if ZS[i] < JERK else 1.0
		if t > ZS[i] and t < ZS[i] + CatFx.Z_LIFE and gone > 0.0:
			o.fx.append(["z", t - ZS[i], gone, i])
	for i in 2:
		var at := t - JERK - 0.12 - 0.14 * i
		if at > 0.0 and at < CatFx.STAR_LIFE:
			o.fx.append(["star", at, i])
