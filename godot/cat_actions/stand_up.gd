extends CatAction
## 站起来：重心先沉一下 → 前脚一只一只走出去 → 屁股抬起 → 站稳。坐着开始，站着结束。
## A paw only moves during its own steps [from, to].
const STEPS := {
	"FF": {"lift": 26.0, "t": [[0.35, 0.65], [0.98, 1.28], [1.62, 1.92]]},
	"FN": {"lift": 28.0, "t": [[0.67, 0.96], [1.31, 1.60], [1.95, 2.25]]},
	"HF": {"lift": 18.0, "t": [[0.80, 1.05], [1.45, 1.72]]},
}

func _init() -> void:
	from = "sit"
	to = "stand"
	length = 2.6

func apply(o: Dictionary, t: float, _d: float) -> void:
	o.fwd = ss(0.25, 2.30, t)
	o.rise = ss(0.50, 2.00, t)
	o.tail = ss(0.70, 2.35, t)
	for id in STEPS:
		var S: Dictionary = STEPS[id]
		var p: Dictionary = o.paws[id]
		var total: Vector2 = p.off
		for s in S.t:
			var v := clampf((t - s[0]) / (s[1] - s[0]), 0.0, 1.0)
			p.off -= total / S.t.size() * smoothstep(0.0, 1.0, v)
			p.off.y -= S.lift * sin(PI * v)
			p.turn += 0.3 * sin(PI * v)
	o.bob = 12.0 * hump(0.0, 0.6, t) - 5.0 * hump(2.0, 2.6, t)
	o.belly = 7.0 * hump(2.1, 2.6, t)
	var reach := hump(0.1, 2.0, t)
	o.head_rot = 0.07 * reach
	o.head_off = Vector2(8.0, 9.0) * reach
	o.look = Vector2(6, 3) * reach          # looks where it is going
