class_name RunFace
extends CatFace
## 跑步的脸：跟其他动作同一张（cat_face.gd），只多一个开心的小嘴：两撇小嘴角下面张开一点，看得到小舌头。
var smile := 0.0                       # 0 = 平常的小嘴，1 = 开心张到最大

func _muzzle(c: Vector2) -> void:
	if smile > 0.05:
		var o := c + Vector2(0, 0.125 * D)
		var half := 0.088 * D
		var deep := lerpf(0.03, 0.135, smile) * D
		var p := PackedVector2Array()
		for i in 13:                   # 上缘跟着小嘴的两撇
			var u := i / 12.0 * 2.0 - 1.0
			p.append(o + Vector2(u * half, 0.028 * D * sin(PI * absf(u)) - 0.012 * D * absf(u)))
		for i in range(1, 16):         # 下缘是圆的
			var a := PI * i / 16.0
			p.append(o + Vector2(cos(a) * half * 0.94, sin(a) * deep))
		draw_colored_polygon(p, MOUTH)
		_inside(p, o + Vector2(0, deep * 0.98), Vector2(half * 0.68, deep * 0.45), TONGUE)
		var low := PackedVector2Array([p[12]])
		low.append_array(p.slice(13))
		low.append(p[0])
		_stroke(low, SOFT.darkened(0.1), 5.0)
	super(c)
