class_name LieAction
extends CatAction
## 躺着睡，5 种睡姿共用：坐着越来越困 → 身体趴低 → 躺平（换图）→ 有的再翻个身 → 一直睡 → 叫醒就倒着回来，坐好。
## 每种睡姿一个小档案（sleep_*.gd），只写要经过哪几张图。坐着开始，坐着结束。
## 换图那一刻：脸对着脸，高度一样，而且正在往下沉，所以看起来是同一只猫躺下去。

const LOW := 1.5            # 几秒后趴到最低、换成躺着的图
const FADE := 0.10
const ROLL := 1.7           # 躺下多久后翻身
const TURN := 0.8           # 起来时，每翻一次身多久
const UP := 0.45            # 醒来：先从躺着撑起来，再换回坐着的猫
const RISE := 1.9
## 每张图停多久才换下一张：躺下时、起来时。没写的 = 照 ROLL、TURN。down、roll 是过渡，只露一下
const STAY := {"down": 0.55, "roll": 0.3}
const STAY_UP := {"down": UP, "roll": 0.3}
const CHEST := 60.0        # 趴到最低时，胸口、屁股沉多少，头往前多少
const HIP := 40.0
const AHEAD := 30.0
const SIT_FACE := 568.0     # 坐着时，脸离地多高
const STRETCH := 1.12       # 换图那一刻，躺着的图最多拉高几倍；不够的就让它继续往下掉

var path: Array[String] = ["down", "curl"]
var nap := 20.0             # 有动作在等的时候，至少睡几秒
var end := INF
var _t := 0.0

func _init() -> void:
	from = "sit"
	to = "sit"
	length = LOW
	loop = true

func asleep() -> bool:
	return end == INF and _t >= _laid()

## 几秒时已经换到最后那张图、睡稳了
func _laid() -> float:
	return _born(path.size() - 1) + 0.8

## 第 i 张图什么时候出现
func _born(i: int) -> float:
	return path.slice(0, i).reduce(func(sum, id): return sum + STAY.get(id, ROLL), LOW)

## 醒来时，第 i 张图什么时候换回前一张
func _gone(i: int) -> float:
	return path.slice(i).reduce(func(sum, id): return sum + STAY_UP.get(id, TURN), end)

func stop() -> void:
	if end == INF and _t >= _laid() + nap:
		end = _t

## 马上起来，不等睡够（玩家点了下一个动作）
func hurry() -> void:
	nap = 0.0

## 躺了多少：0 = 坐着的样子，1 = 躺平。给镜头和影子用
func laid() -> float:
	return ss(LOW - 0.5, LOW + 0.2, _t) * (1.0 - ss(_up() - 0.2, _up() + 0.6, _t - end))

## 肚子朝天最长：快翻身时镜头才慢慢拉宽，翻回来再收
func wide() -> float:
	var i := path.find("roll")
	return 0.0 if i < 0 else ss(_born(i) - 1.3, _born(i), _t) * (1.0 - ss(_gone(i), _gone(i) + 1.0, _t))

func at_rest() -> bool:
	return _t >= end + _up() + RISE

func over() -> bool:
	return at_rest()

func _up() -> float:
	return path.reduce(func(sum, id): return sum + STAY_UP.get(id, TURN), 0.0)

func apply(o: Dictionary, t: float, _d: float) -> void:
	_t = t
	var w := t - end                                       # 开始醒几秒了
	var up := w - _up()                                    # 换回坐着的猫几秒了
	# 越趴越快，换图后才慢下来（起来时相反）：换图的那一下动得最快，眼睛看不出是两张图
	var low := pow(clampf((t - 0.35) / (LOW - 0.35), 0.0, 1.0), 2.2) if up < 0.0 else 1.0 - _ease_out(up / 1.25)
	var ends: String = path[0]
	# ---- 坐着的猫：困、趴低 ----
	var face := CatSleep.face_rot(ends)
	o.chest_y = CHEST * low
	o.hip_y = HIP * low
	o.head_rot = minf(face, 0.2) * low - 0.03 * hump(0.0, 0.5, t)
	o.head_off = Vector2(AHEAD * low, _drop() * low - 8.0 * hump(0.0, 0.5, t))
	o.droop = 0.10 * low
	o.sleepy = ss(0.0, 0.4, t) * (1.0 - ss(1.2, RISE, up)) if up > 0.0 else ss(0.0, 0.4, t)
	o.look = Vector2(0, 4) * o.sleepy
	if up < 0.0:
		o.face.open = 1.0 - ss(0.15, 0.95, t)          # 慢慢合上，不停在半闭（停住会像不爽）
		o.face.slack = 0.8 * ss(0.3, 1.2, t)
	else:                                                  # 头先抬起来，眼睛最后才睁开，再眨一下
		o.face.open = ss(0.85, 1.35, up) * (1.0 - hump(1.5, 1.72, up))
		o.face.slack = 0.8 * (1.0 - ss(0.5, 1.3, up))
	o.face.blush = 0.55 + 0.25 * low
	o.deep = 0.0
	if t < LOW or up >= FADE:
		return
	# ---- 躺着的图 ----
	var list := []
	var many := path.size()
	for i in many:
		var born := _born(i)
		var gone := _gone(i)
		if t < born or t >= gone + FADE:
			continue
		if i + 1 < many and t > _born(i + 1) + FADE and t < _gone(i + 1) - FADE - 0.04:
			continue                                       # 被后面那张盖住了
		var p := _lay(i, t - born, gone - t)
		if i + 1 < many:
			p.z = 0.0
			if t < end:
				p.show = minf(p.show, 1.0 - ss(_born(i + 1), _born(i + 1) + FADE, t))
			if t > end:
				var swap := _gone(i + 1)
				p.show = minf(p.show, ss(swap - FADE, swap, t))          # 上面那张淡出多少，这张就淡入多少
				p.t = maxf(0.0, t - swap + FADE)
			p.tall -= 0.05 * hump(-0.5, 0.1, t - _born(i + 1)) * (0.0 if path[i] in STAY else 1.0)          # 翻身前先缩一下、用力
		p.fx = 1.0 - ss(0.0, 0.3, w)
		list.append(p)
	o.lie = list

## 趴到最低时头降多少：尽量降到躺着的图那么高
func _drop() -> float:
	return minf(SIT_FACE - STRETCH * CatSleep.face_up(path[0]), 200.0)

## 第 i 张图刚出现 a 秒、还有 b 秒就要换走时的样子
func _lay(i: int, a: float, b: float) -> Dictionary:
	var id: String = path[i]
	var up := CatSleep.face_up(id)
	var near := maxf(1.0 - ss(0.0, 0.42, a), 1.0 - ss(0.0, UP, b))        # 1 = 还跟前一个姿势一样
	var from_up := SIT_FACE - _drop()
	var from_rot := minf(CatSleep.face_rot(id), 0.2) + CurveArt.HEAD_SIT_ROT - 0.095
	if i > 0:
		from_up = CatSleep.face_up(path[i - 1])
		from_rot = CatSleep.face_rot(path[i - 1])
	var tall := clampf(from_up / up, 0.88, STRETCH)
	var lift := clampf(from_up - up * tall, -20.0, 20.0) * near * (1.0 if i == 0 else 0.2)          # 头抬太多，耳朵根会裂开一个角
	tall = lerpf(1.0, tall, near) - 0.04 * hump(0.25, 0.8, a) + 0.012 * hump(0.8, 1.2, a)          # 沉到底，弹一点点
	return {"id": id, "t": a, "x": FACE_X, "tall": tall, "wide": 1.0 + 0.3 * (1.0 - tall), "nod": (from_rot - CatSleep.face_rot(id)) * near, "turn": 0.06 if i == 0 else 0.02, "lift": lift,
		"show": minf(ss(0.0, FADE, a), 1.0 - ss(-FADE, 0.0, -b)), "z": ss(1.2, 2.4, a) * ss(0.0, 0.5, b)}

const FACE_X := 478.0

func _ease_out(u: float) -> float:
	u = clampf(u, 0.0, 1.0)
	return u * (2.0 - u) * (1.0 - 0.35 * sin(PI * u) * (1.0 - u))
