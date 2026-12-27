class_name LickPaw
## 坐着抬起一只前脚，低头舔几下脚背。舔毛、跌一跤以后装没事，都用这一份。
## u = 开始后几秒，long = 整段多久，n = 舔几下；身体不动，头往脚上带，不是只有舌头动
static func lick(o: Dictionary, u: float, long: float, n: int, limb := "FF") -> void:
	if u <= 0.0 or u >= long:
		return
	var up := smoothstep(0.0, 0.32, u) * (1.0 - smoothstep(long - 0.30, long, u))
	var each := (long - 0.66) / n
	var on := u > 0.34 and u < long - 0.32
	var v := fmod(u - 0.34, each) / each if on else 0.0
	var go := sin(PI * v)                               # 一下：舌头贴着脚背往上带
	var rest := Vector2(441, 675) if limb == "FN" else Vector2(546, 669)
	var at := Vector2(602, 463) if limb == "FF" else Vector2(560, 469)
	at += Vector2(0, -7.0 * go)
	o.arms = {limb: {"k": smoothstep(0.0, 0.7, up), "at": rest.lerp(at, up) + Vector2(26.0 * sin(PI * up), 0), "bend": 8.0 * up}}
	o.hold = 1.0
	o.fat = 0.05 * up                                  # 弯着身子舔，肚子鼓一点
	o.head_off += Vector2(2, 13 + 4.0 * cos(TAU * v)) * up
	o.head_rot += (0.055 - 0.03 * go) * up
	o.look = o.look.lerp(Vector2(6, 15), up)
	o.face.at = (o.face.at as Vector2).lerp(Vector2(3, 7), up)
	o.face.open = lerpf(o.face.open, 0.0 if on else 0.62, smoothstep(0.7, 1.0, up))
	o.sleepy = maxf(o.sleepy, minf(1.0, up * 3.0))
	if on:
		o.props = {"lick": [0.9 * smoothstep(0.0, 0.25, v) * (1.0 - smoothstep(0.75, 1.0, v)), 0.0]}
