extends "res://sit_face.gd"
## 四格图画风的脸，装在走路骨架的头上（自己眨眼，时间跟定版走路的 face.gd 一样：4.2 秒一次）
var t := 0.0

func _ready() -> void:
	crayon = true
	marks = false
	lid = 0.0

func _process(d: float) -> void:
	t += d
	var bt := fmod(t, 4.2)
	shut = clampf(bt / 0.09, 0.0, 1.0) if bt < 0.09 else 1.0 - clampf((bt - 0.09) / 0.12, 0.0, 1.0)
	queue_redraw()
