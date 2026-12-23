extends CatAction
## 坐着打瞌睡：眼皮越来越重 → 头点下去 → 惊醒。坐着开始，坐着结束。
func _init() -> void:
	from = "sit"
	to = "sit"
	length = 4.6

func apply(o: Dictionary, t: float, _d: float) -> void:
	var up := ss(3.15, 3.35, t)
	var nod := ss(1.9, 3.05, t) * (1.0 - up)
	var jerk := hump(3.15, 3.95, t)
	o.lid = (0.42 * ss(0.2, 1.0, t) + 0.58 * ss(1.45, 1.8, t)) * (1.0 - up)
	o.head_rot = 0.10 * nod - 0.05 * jerk
	o.head_off = Vector2(6.0 * nod, 20.0 * nod - 9.0 * jerk)
	o.big = jerk          # startled: eyes wide open
