extends CatFace
## 小猫的脸：跟成年同一张（cat_face.gd），眼睛大一点，眨得快一点；走着走着会好奇地看一看上面、看一看前面
var t := 0.0

func _ready() -> void:
	blush = 0.7

func _process(d: float) -> void:
	t += d
	var b := fmod(t + 2.0, 3.4)
	open = 0.0 if b < 0.12 else clampf(0.8 + (b - 0.12) / 0.3, 0.0, 1.0)          # 直接闭上、直接睁开：半闭那格像不爽
	var q := fmod(t, 5.2)
	look = Vector2(7, -9) * smoothstep(0.8, 1.0, q) * (1.0 - smoothstep(2.0, 2.2, q))
	sniff = maxf(0.0, sin(TAU * q * 3.0)) * smoothstep(2.6, 2.8, q) * (1.0 - smoothstep(3.4, 3.6, q))
	queue_redraw()

## 睁开时眼睛又大又圆（照定案的小猫图），闭眼跟成年一样
func _lids() -> Array:
	var l := super()
	var a := smoothstep(0.5, 1.0, open)
	for q in [[0, -0.165], [3, 0.298], [4, 0.298], [5, 0.170], [6, 0.29]]:
		l[q[0]] = lerpf(l[q[0]], q[1], a)
	return l
