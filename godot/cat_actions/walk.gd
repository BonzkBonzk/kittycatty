class_name WalkAction
extends CatAction
## 走路：站着开始，走到叫停为止；叫停后每只脚走完自己那一步，站好才算结束。
## Step numbers = the approved walk (tools/build_cat.gd, walk-v1).
var stride := 56.0
var duty := 0.6
var period := 0.9
var high := 1.0            # how high the paws go
const LEGS := {
	"HN": {"phase": 0.0, "curl": 0.15, "lift": 24.0},
	"HF": {"phase": 0.5, "curl": 0.15, "lift": 24.0},
	"FN": {"phase": 0.75, "curl": 0.5, "lift": 19.0},
	"FF": {"phase": 0.25, "curl": 0.5, "lift": 19.0},
}
var cyc := 0.0
var amp := 0.0
var stopping := false
var legs := {}

func _init() -> void:
	length = period
	loop = true

func start() -> void:
	cyc = 0.0
	amp = 0.0
	stopping = false
	for id in LEGS:
		legs[id] = {"x": 0.0, "from": 0.0, "v0": 0.0, "swing": false, "big": 0.0}

func stop() -> void:
	stopping = true

func at_rest() -> bool:
	if amp > 0.001:
		return false
	for id in legs:
		if absf(legs[id].x) > 0.3 or (legs[id].swing and legs[id].big > 0.02):
			return false
	return true

func apply(o: Dictionary, _t: float, d: float) -> void:
	amp = move_toward(amp, 0.0 if stopping else 1.0, d / 0.6)
	var a := smoothstep(0.0, 1.0, amp)
	cyc += d / period
	var speed := a * stride / (duty * period)
	for id in LEGS:
		var L: Dictionary = LEGS[id]
		var W: Dictionary = legs[id]
		var ph := fposmod(cyc + L.phase, 1.0)
		if ph < duty:
			# on the floor: moves exactly with the floor
			if W.swing:
				W.x = a * stride / 2.0
			W.swing = false
			W.x -= speed * d
		else:
			var v := (ph - duty) / (1.0 - duty)
			var goal := a * stride / 2.0
			if not W.swing:
				W.swing = true
				W.from = W.x
				W.v0 = v
				# how big this step is decides how high the paw goes
				W.big = clampf(absf((0.0 if stopping else maxf(goal, 14.0)) - W.x) / 40.0, 0.0, 1.0)
			var k: float = (v - W.v0) / (1.0 - W.v0)
			W.x = lerpf(W.from, goal, smoothstep(0.0, 1.0, k))
			o.paws[id].off.y -= W.big * high * L.lift * sin(PI * k)
			o.paws[id].turn += W.big * high * L.curl * sin(PI * k)
		o.paws[id].off.x += W.x
	o.amp = a
	o.cyc = cyc
	o.speed = speed
	o.bob = -5.0 * a * cos(4.0 * PI * (cyc - 0.1))
	o.belly = 5.0 * a * cos(4.0 * PI * (cyc - 0.22))
	o.hip_y = 4.0 * a * sin(TAU * (cyc - 0.05))
	o.chest_y = 3.0 * a * sin(TAU * (cyc + 0.70))
	o.head_rot = a * 0.012 * sin(TAU * (cyc * 2.0 - 0.15))
	o.smile = smoothstep(0.5, 1.0, a) * smoothstep(0.0, 0.15, sin(TAU * cyc / 6.0))      # walks along happily: three steps smiling, three not
	o.look = Vector2(4, 0) * a
