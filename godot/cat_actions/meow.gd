class_name MeowAction
extends CatAction
## 坐着叫你一声：低头看一看地上（干净了）→ 抬头看着你 → 看着你张嘴「喵」→ 闭一下眼。
## 叫的时候眼睛要睁着：闭眼 + 张嘴会像打哈欠（盲看说的）。
## 身体不动，只有头绕脖子小小地动，尾巴跟着摆一下。声音和泡泡由画面看 mews 来放：嘴一张开就出声。
##   kind 0 = 喵～（一声长的）  1 = 喵！（一声短的）  2 = 喵喵～（两声）

const LOOK_END := 0.95                 # 看完地上、开始看你
var mews: Array[Dictionary] = []       # {at: 几秒开始, long: 多长, open: 嘴张多大, snd: 声音}
var says := ""
var eye := Vector2.ZERO                # 接上一个动作的眼神
var perk := 0.0

func _init(kind := 0, eye_from := Vector2.ZERO, perk_from := 0.0) -> void:
	from = "sit"
	to = "sit"
	eye = eye_from
	perk = perk_from
	match kind:
		0:
			says = "喵～"
			mews = [{"at": 1.40, "long": 0.68, "open": 1.0, "snd": "meow0"}]
		1:
			says = "喵！"
			mews = [{"at": 1.40, "long": 0.42, "open": 0.85, "snd": "meow1"}]
		2:
			says = "喵喵～"
			mews = [{"at": 1.35, "long": 0.36, "open": 0.75, "snd": "meow1"}, {"at": 1.83, "long": 0.60, "open": 1.0, "snd": "meow2"}]
	length = mews[-1].at + mews[-1].long + 1.35

func apply(o: Dictionary, t: float, _d: float) -> void:
	var fin: float = mews[-1].at + mews[-1].long
	o.sleepy = ss(0.0, 0.2, t) * (1.0 - ss(length - 0.15, length, t))        # 自己的东张西望先停下
	# 看地上：从左看到右
	var down := ss(0.05, 0.3, t) * (1.0 - ss(LOOK_END - 0.05, LOOK_END + 0.2, t))
	o.look = eye * (1.0 - ss(0.0, 0.25, t)) + Vector2(lerpf(-9.0, 7.0, ss(0.35, 0.85, t)), 11.0) * down
	o.head_rot = eye.y * 0.006 * (1.0 - ss(0.0, 0.25, t)) + down * lerpf(0.095, 0.125, ss(0.35, 0.85, t))
	o.head_off = Vector2(0, 9.0) * down
	# 看着你：眼睛睁大一点，耳朵竖起来
	var see := ss(LOOK_END, LOOK_END + 0.2, t) * (1.0 - ss(length - 0.35, length, t))
	o.face.open = 1.0 + 0.16 * see
	o.ears = -0.05 * maxf(see, perk * (1.0 - ss(0.0, 0.3, t)))
	# 叫：先低一点点，再抬头张嘴
	for m in mews:
		var v: float = t - m.at
		var get_ready := hump(-0.20, 0.06, v)
		var on: float = ss(-0.02, 0.12, v) * (1.0 - ss(m.long * 0.62, m.long + 0.06, v))
		o.head_rot += 0.030 * get_ready - 0.120 * on
		o.head_off += Vector2(0, 3.0 * get_ready - 7.0 * on)
		o.face.meow = maxf(o.face.get("meow", 0.0), m.open * on)
		o.chest_y -= 7.0 * on - 3.0 * get_ready       # 吸一口气，胸口跟着提起来
		o.bob -= 3.0 * on
		o.ears -= 0.05 * on
	var swish := hump(mews[0].at - 0.1, fin + 0.35, t)
	o.amp = 0.9 * swish
	o.cyc = 0.15 + 0.9 * ss(mews[0].at - 0.1, fin + 0.35, t)
	# 闭一下眼 = 猫说喜欢你。半闭那几格会像不爽，所以先垂到 0.68 停一格，再直接闭上；睁开时倒过来
	var u := minf(t - fin - 0.38, fin + 0.94 - t)
	if u > 0.11:
		o.face.open = lerpf(0.08, 0.0, ss(0.11, 0.18, u))
	elif u > 0.0:
		o.face.open = lerpf(o.face.open, 0.68, clampf(u / 0.07, 0.0, 1.0))
	o.face.blush = 0.55 + 0.25 * ss(mews[0].at, fin, t) * (1.0 - ss(length - 0.35, length, t))
