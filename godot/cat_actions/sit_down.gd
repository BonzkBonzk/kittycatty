extends CatAction
## 坐下：低头看一眼要坐的地方 → 后脚一步步踩进身体下面，前脚只退一点 → 屁股往下坐 → 坐实弹一下、尾巴最后放下 → 满足地眯眼笑。
## 站着开始，坐着结束。不是把"站起来"倒着播：站起来是前脚走出去，坐下是后脚走进来，胸口几乎留在原地。
const TUCK := 250.0         # how far the hind paws come in under the body; the floor runs back under the cat by as much
## A paw only moves during its own steps [from, to].
const STEPS := {
	"HN": {"lift": 22.0, "turn": 0.12, "t": [[0.32, 0.58], [0.84, 1.10], [1.36, 1.60]]},
	"FF": {"lift": 17.0, "turn": 0.25, "t": [[0.58, 0.82], [1.56, 1.80]]},
	"HF": {"lift": 18.0, "turn": 0.12, "t": [[1.10, 1.36]]},
	"FN": {"lift": 19.0, "turn": 0.25, "t": [[1.80, 2.06]]},
}
var _root := 0.0

func _init() -> void:
	from = "stand"
	to = "sit"
	length = 3.6

func start() -> void:
	_root = 0.0

func apply(o: Dictionary, t: float, d: float) -> void:
	# the body goes back over the hind paws exactly as fast as the floor comes forward: seen from the floor it only sinks
	var back := ss(0.30, 2.05, t)
	var goal: Dictionary = rest("sit", body).paws
	var tuck: float = TUCK * goal.FN.off.x / rest("sit").paws.FN.off.x          # a shorter cat tucks its paws in less far
	var root := tuck * back
	o.speed = (root - _root) / d if d > 0.0 else 0.0
	_root = root
	o.fwd = 1.0 - back
	o.rise = 1.0 - ss(0.55, 2.05, t)
	o.tail = 1.0 - ss(1.05, 2.65, t)
	for id in STEPS:
		var S: Dictionary = STEPS[id]
		var way: Vector2 = goal[id].off + Vector2(tuck, 0)       # over the floor
		var p: Dictionary = o.paws[id]
		p.off.x -= root
		for s in S.t:
			var v := clampf((t - s[0]) / (s[1] - s[0]), 0.0, 1.0)
			p.off += way / S.t.size() * smoothstep(0.0, 1.0, v)
			p.off.y -= S.lift * sin(PI * v)
			p.turn += S.turn * sin(PI * v)
	# the weight arrives: down, a little back up, still
	o.bob = 5.0 * hump(0.05, 0.50, t) + 11.0 * hump(1.90, 2.32, t) - 4.0 * hump(2.32, 2.70, t)
	o.belly = 7.0 * hump(1.98, 2.40, t) - 3.0 * hump(2.40, 2.75, t)
	# face: looks down where it will sit, then pleased with its spot
	var peek := ss(0.05, 0.35, t) * (1.0 - ss(1.30, 1.75, t))
	o.look = Vector2(-7, 7) * peek
	o.head_rot = 0.06 * peek - 0.035 * hump(2.0, 2.45, t) + 0.05 * hump(2.45, 3.6, t)
	o.head_off = Vector2(-4, 10) * peek + Vector2(0, 5) * hump(1.95, 2.40, t)
	o.happy = ss(2.42, 2.54, t) * (1.0 - ss(3.28, 3.46, t))
	o.smile = ss(2.45, 2.65, t) * (1.0 - ss(3.30, 3.55, t))
	o.face.open = 1.0 - o.happy
	o.face.blush = lerpf(0.55, 0.8, o.happy)
