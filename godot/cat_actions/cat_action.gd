class_name CatAction
extends RefCounted
## One action of the cat = one file in this folder. An action knows nothing about the other actions:
##   from / to = the pose it starts and ends in ("sit" / "stand" / "tired" = standing, about to fall asleep); the player only uses these to link actions
##   length    = seconds (loops: one round)
##   apply()   = fills in the state `o` for its own time t (o arrives as the resting pose `from`)
## At t = 0 the state must be exactly the pose `from`, at t = length exactly the pose `to`
## (tools/check_actions.gd tests this), so any action can follow any other that starts where it ends.

var from := "stand"
var to := "stand"
var length := 1.0
var loop := false
var body := {}              # CurveCat.mine of the cat that plays it (the player sets it): where its own paws are when it sits, how far it reaches

## what the cat looks like at rest in each pose; paws = offset from the standing spot
static func rest(pose: String, own := {}) -> Dictionary:
	var sit := pose == "sit"
	var k := 0.0 if sit else 1.0
	var o := {"fwd": k, "rise": k, "tail": k, "bob": 0.0, "belly": 0.0, "hip_y": 0.0, "chest_y": 0.0,
		"head_rot": 0.0, "head_off": Vector2.ZERO, "lid": 0.0, "yawn": 0.0, "tear": 0.0, "happy": 0.0, "smile": 0.0, "big": 0.0, "ears": 0.0, "droop": 0.0, "face": {"open": 1.0, "slack": 0.0, "gape": 0.0, "oh": 0.0, "blush": 0.55, "joy": 0.0, "side": 0.0, "worry": 0.0, "drool": 0.0, "at": Vector2.ZERO}, "wag": 0.0, "hold": 0.0, "lean": 0.0, "flat": 0.0, "sleepy": 0.0, "deep": 0.0, "eyes": [], "mouth": [], "blush": 0.0, "look": Vector2.ZERO, "bow": 0.0, "tail_bow": 0.0,
		"fx": [], "lift": Vector2.ZERO, "amp": 0.0, "cyc": 0.0, "speed": 0.0,
		"paws": {
			"HN": {"off": Vector2.ZERO, "turn": 0.0},
			"HF": {"off": Vector2(-190, 0) if sit else Vector2.ZERO, "turn": 0.0},
			"FN": {"off": CurveArt.FN_SIT_PTS[5] - CurveArt.FN_PTS[5] if sit else Vector2.ZERO, "turn": 0.0},
			"FF": {"off": CurveArt.FF_SIT_PTS[5] - CurveArt.FF_PTS[5] if sit else Vector2.ZERO, "turn": 0.0}}}
	if sit:
		for id in own.get("sit_paws", {}):
			o.paws[id].off = own.sit_paws[id]
	if pose == "tired":
		tire(o, 1.0, own)
	return o

## 累：头和肩沉下来、尾巴和耳朵垂着、眼睛半闭、嘴松开流口水。k = 多累，0 = 平常
static func tire(o: Dictionary, k: float, own := {}) -> void:
	if not own.get("tail_arc", false):      # a tail that hangs anyway stays as it is
		o.tail = lerpf(o.tail, 0.12, k)
	o.head_off += Vector2(20, 84) * k
	o.head_rot += 0.13 * k
	o.chest_y += 20.0 * k
	o.hip_y += 8.0 * k
	o.droop += 0.12 * k
	o.sleepy = maxf(o.sleepy, k)
	o.look += Vector2(0, 4) * k
	o.face.open = lerpf(o.face.open, 0.38, k)
	o.face.slack = lerpf(o.face.slack, 0.8, k)
	o.face.blush = lerpf(o.face.blush, 0.75, k)
	o.face.drool = lerpf(o.face.drool, 0.6, k)

func start() -> void:
	pass

func apply(_o: Dictionary, _t: float, _d: float) -> void:
	pass

## a loop may need a moment to come to rest before the next action (walk: finish the step)
func stop() -> void:
	pass

func at_rest() -> bool:
	return true

## a loop that ends by itself (dozing: woken by a touch), also when nothing is waiting
func over() -> bool:
	return false

## the player touches the cat; true = this action answers to it
func poke() -> bool:
	return false

## 眨一下眼：从 a 秒开始，乘在 open 上。半闭那几格会像不爽，所以只垂一点就直接闭上，再直接张开
static func blinked(a: float, t: float, long := 0.13) -> float:
	var u := t - a
	return 0.58 if u > 0.0 and u < 0.034 or u >= long and u < long + 0.034 else 0.0 if u >= 0.034 and u < long else 1.0

static func ss(a: float, b: float, v: float) -> float:
	return smoothstep(a, b, v)

## 0 -> 1 -> 0 between a and b
static func hump(a: float, b: float, v: float) -> float:
	return sin(PI * clampf((v - a) / (b - a), 0.0, 1.0))
