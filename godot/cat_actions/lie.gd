class_name LieAction
extends CatAction
## 躺着睡，5 种睡姿共用。跟打瞌睡（坐着，doze.gd）是两件事：先累累地走到要睡的地方（walk_tired.gd），站着接过来。
## 前脚往前伸、胸口趴下 → 屁股一软，啪嗒坐倒（换图）→ 有的再翻个身 → 一直睡 → 叫醒：屁股先起来，顺势伸懒腰、打哈欠 → 站好。
## 趴下和起来都是伸懒腰（stretch.gd）那套已经定案的身体，没有另外变形。每种睡姿一个小档案（sleep_*.gd），只写要经过哪几张图。
## 换图那一刻：两边的脸、前脚、屁股在同一个地方，而且正掉得最快，所以直接换。

const BOW := 1.9            # 伸懒腰的第几秒 = 前脚伸出去、胸口贴地
const WAKE := 1.75          # 醒来从伸懒腰的第几秒接下去 = 快要打哈欠
const SINK := 1.75          # 几秒后胸口贴地、屁股开始掉
const LOW := 2.05           # 几秒后换成躺着的图
const HIP := 34.0           # 换图前屁股掉多少
const ROLL := 1.7           # 躺下多久后翻身
const TURN := 0.8           # 起来时，每翻一次身多久
const UP := 0.6             # 醒来：先动一动，再换回站得起来的猫
const RISE := 0.25          # 屁股抬起来多久
## 每张图停多久才换下一张：躺下时、起来时。没写的 = 照 ROLL、TURN。down、roll 是过渡
const STAY := {"down": 0.9, "roll": 0.3}
const STAY_UP := {"down": UP, "roll": 0.3}
const FACE_X := 757.0       # 趴着时脸在哪里
const FACE_UP := 265.0      # 离地多高
const FADE := 0.13          # 躺着的图换下一张
const DROOL := 0.6
const TAIL := 0.62         # 趴下时尾巴抬起一点点，再低，尾巴根的线会断

var path: Array[String] = ["down", "curl"]
var nap := 20.0             # 有动作在等的时候，至少睡几秒
var end := INF
var _t := 0.0
var _body := StretchAction.new()

func _init() -> void:
	from = "tired"
	length = LOW
	loop = true

func start() -> void:
	_body.start()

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

## 躺了多少：0 = 站着，1 = 躺平。给镜头和影子用
func laid() -> float:
	return ss(0.6, LOW + 0.3, _t) * (1.0 - ss(0.0, 2.6, _t - _gone(0)))

## 肚子朝天最长：快翻身时镜头才慢慢拉宽，翻回来再收
func wide() -> float:
	var i := path.find("roll")
	return 0.0 if i < 0 else ss(_born(i) - 1.3, _born(i), _t) * (1.0 - ss(_gone(i), _gone(i) + 1.0, _t))

func at_rest() -> bool:
	return _t >= _gone(0) + _body.length - WAKE

func over() -> bool:
	return at_rest()

func apply(o: Dictionary, t: float, d: float) -> void:
	_t = t
	var lie := _pictures(t)
	if not lie.is_empty():
		o.lie = lie
	if t >= LOW and t < _gone(0):
		o.sleepy = 1.0
		return
	var up := t - _gone(0)                                 # 换回画的猫几秒了
	var calm := CatAction.rest("stand")
	var hip := 0.0
	if up < 0.0:
		var k := 1.0 - ss(0.2, 1.3, t)                     # 还带着多少累的站姿
		_body.apply(calm, BOW * minf(t / SINK, 1.0), 0.0)
		calm.happy = 0.0
		calm.look = Vector2.ZERO
		calm.lid = 0.0
		tire(calm, 1.0)
		calm.tail = lerpf(TAIL, calm.tail, k)
		calm.head_off *= k
		calm.head_rot *= k
		calm.chest_y *= k
		calm.hip_y *= k
		calm.face.open *= 1.0 - ss(0.1, 0.7, t)            # 前脚一伸出去眼睛就合上了
		calm.face.drool = DROOL
		calm.tail_bow = 0.0                                # 伸懒腰是翘尾巴，累了是垂着
		hip = pow(clampf((t - SINK + 0.25) / (LOW - SINK + 0.25), 0.0, 1.0), 2.0)
	else:
		_body.apply(calm, minf(WAKE + up, _body.length), d)
		var low := 1.0 - ss(0.0, RISE, up)
		hip = 1.0 - _ease_out(up / RISE)
		calm.tail = lerpf(1.0, TAIL, low)
		calm.tail_bow *= 1.0 - low
		calm.sleepy = 1.0 - ss(3.0, 3.6, up)
		calm.face.slack = 0.8 * low
		calm.lid = maxf(calm.lid, 0.95 * low)
		calm.face.open = 1.0 - minf(maxf(calm.lid / 0.95, calm.happy), 1.0)
	calm.hip_y += HIP * hip
	o.merge(calm, true)

func _pictures(t: float) -> Array:
	var list := []
	for i in path.size():
		var late := i + 1 == path.size()
		var born := _born(i)
		var gone := _gone(i)
		var next := INF if late else _born(i + 1)
		var back := INF if late else _gone(i + 1)
		var p := {}
		if t < end and t >= born and t < next + FADE:
			p = _lay(i, t - born, next - t)
			p.show = 1.0 - ss(FADE * 0.5, FADE, t - next)                  # 上面那张先淡进来，下面这张才淡走，中间不会透明
		elif t >= end and t < gone + (FADE if i > 0 else 0.0) and (late or t >= back):
			p = _lay(i, t - (born if late else back), gone - t)
			p.show = 1.0 - ss(0.0, FADE * 0.5, t - gone)
			if not late and t < back + FADE:
				p.show = 1.0
		if p.is_empty():
			continue
		if i > 0 and t < end:
			p.show = minf(p.show, ss(0.0, FADE * 0.5, t - born))
		p.fx = 1.0 - ss(0.0, 0.3, t - end)
		p.drool = DROOL * (1.0 - ss(_laid() + 0.5, _laid() + 2.5, t))
		list.append(p)
	return list

## 第 i 张图刚出现 a 秒、还有 b 秒就要换走时的样子
func _lay(i: int, a: float, b: float) -> Dictionary:
	var id: String = path[i]
	var waking := _t >= end
	var fall := 1.0 if i == 0 and not waking else 0.45      # 第一下掉得最重，翻身轻一点
	# 换过来时还比较高 → 压扁一下 → 弹回来；换走以前先缩一下、用力
	var tall := 1.0 + fall * (0.09 * (1.0 - ss(0.0, 0.1, a)) - 0.08 * hump(0.04, 0.42, a) + 0.018 * hump(0.4, 0.75, a))
	tall -= (0.03 if i == 0 and waking else 0.06) * ss(-0.35, -0.08, -b) - 0.03 * ss(-0.08, 0.0, -b)
	# 屁股比前脚后落地、先离地：整张图绕着前脚歪一点点
	var tilt := 0.0
	if i == 0:
		var go := pow(clampf(1.0 - b / 0.2, 0.0, 1.0), 2.0) if waking else 0.0          # 胸口压低、屁股抬高，越来越快，换图时最快
		tall -= 0.08 * go
		tilt = 0.11 * go if waking else 0.05 * (1.0 - ss(0.0, 0.1, a))
	var nod := 0.0
	if i > 0 and not waking:
		nod = (CatSleep.face_rot(path[i - 1]) - CatSleep.face_rot(id)) * (1.0 - ss(0.0, 0.4, a))
	return {"id": id, "t": a, "x": FACE_X, "tall": tall, "wide": 1.0 + 0.5 * (1.0 - tall), "tilt": tilt, "nod": nod - tilt, "turn": 0.02, "lift": 0.0,
		"show": 1.0, "z": ss(1.2, 2.4, a) * ss(0.0, 0.5, b) if i + 1 == path.size() else 0.0}

func _ease_out(u: float) -> float:
	u = clampf(u, 0.0, 1.0)
	return u * (2.0 - u)
