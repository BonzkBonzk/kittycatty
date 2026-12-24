extends CatFace
## 走路的脸：跟坐着、打瞌睡同一张（cat_face.gd），醒着；自己眨眼，时间跟定版走路的 face.gd 一样：4.2 秒一次
var t := 0.0

func _ready() -> void:
	blush = 0.55

func _process(d: float) -> void:
	t += d
	var bt := fmod(t, 4.2)
	open = 1.0 - clampf(bt / 0.09, 0.0, 1.0) if bt < 0.09 else clampf((bt - 0.09) / 0.12, 0.0, 1.0)
	queue_redraw()
