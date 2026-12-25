class_name LieAction
extends CatAction
## 躺着睡，5 种睡姿共用。跟打瞌睡（坐着，doze.gd）是两件事：先累累地走到要睡的地方（walk_tired.gd），到了直接换成睡姿。
## 一次只有一种睡姿：不伸懒腰，也不经过别的姿势（我说的，12-25）。每种睡姿一个小档案（sleep_*.gd），只写用哪一张图。
## 换图：站着的猫腿一软往下沉，掉得最快时直接换成睡姿，压扁一下再弹回来；不淡入淡出（淡的时候会看到两只猫）。醒来倒着做。

const LOW := 0.36           # 几秒后换成睡姿
const RISE := 0.4          # 醒来，换回站着的猫以后多久站直
const AWAKE := 1.3          # 站直以后多久完全清醒
const SINK := 47.0          # 换图前身体沉多少
const FACE_X := 760.0       # 睡着时脸在哪里
const DROOL := 0.6

var pose := "curl"
var nap := 20.0             # 有动作在等的时候，至少睡几秒
var end := INF              # 几秒时换回站着的猫
var _t := 0.0

func _init() -> void:
	from = "tired"
	length = LOW
	loop = true

func asleep() -> bool:
	return end == INF and _t >= LOW + 0.8

func stop() -> void:
	if end == INF and _t >= LOW + 0.8 + nap:
		end = _t + 0.5

## 马上起来，不等睡够（玩家点了下一个动作）
func hurry() -> void:
	nap = 0.0

## 躺了多少：0 = 站着，1 = 躺平。给镜头和影子用
func laid() -> float:
	return ss(0.1, LOW + 0.25, _t) * (1.0 - ss(-0.2, RISE, _t - end))

func at_rest() -> bool:
	return _t >= end + AWAKE

func over() -> bool:
	return at_rest()

func apply(o: Dictionary, t: float, _d: float) -> void:
	_t = t
	var up := t - end                                      # 换回站着的猫几秒了
	if t >= LOW and up < 0.0:
		o.sleepy = 1.0
		o.lie = [_picture(t - LOW, -up)]
		return
	var low := pow(clampf(t / LOW, 0.0, 1.0), 2.2)
	if up >= 0.0:
		low = pow(1.0 - clampf(up / RISE, 0.0, 1.0), 2.5)
		o.merge(rest("stand", body), true)
		tire(o, 1.0 - ss(0.1, 1.0, up), body)
		o.face.open = ss(0.45, 0.85, up) * (1.0 - hump(1.0, 1.22, up))          # 站起来了眼睛才睁开，再眨一下
		o.face.drool = 0.0
	else:
		o.face.open *= 1.0 - ss(0.0, 0.2, t)
	var down: float = SINK * body.get("low", 1.0)
	o.hip_y += down * low
	o.chest_y += down * low
	o.head_off += Vector2(-20, 1.15 * down) * low

## 睡姿换上来 a 秒了、还有 b 秒就换走
func _picture(a: float, b: float) -> Dictionary:
	var go := pow(clampf(1.0 - b / 0.2, 0.0, 1.0), 2.0)
	var tall: float = 1.0 + 0.08 * body.get("low", 1.0) * (1.0 - ss(0.0, 0.1, a)) - 0.07 * hump(0.03, 0.4, a) + 0.018 * hump(0.4, 0.75, a)
	tall += 0.05 * (1.0 + body.get("low", 1.0)) * go - 0.05 * hump(0.12, 0.45, b)         # 起来以前先缩一下
	return {"id": pose, "t": a, "x": FACE_X, "tall": tall, "wide": 1.0 + 0.5 * (1.0 - tall), "nod": 0.0, "turn": 0.02, "lift": 0.0,
		"show": 1.0, "calm": ss(1.3, 3.0, a) * ss(0.0, 0.4, b), "z": ss(1.2, 2.4, a) * ss(0.0, 0.5, b), "fx": ss(0.0, 0.4, b),
		"drool": 0.0 if pose == "belly" else DROOL * (1.0 - ss(1.3, 3.3, a))}
