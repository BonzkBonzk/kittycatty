extends Node2D
## 睡姿的脸：跟坐着、打瞌睡、走路同一张（cat_face.gd）+ cat_fx.gd 的泡泡。挂在 Head 骨头下面，跟着头的角度转。
## 一轮 15.6 秒（跟 build_sleep.gd 的呼吸、耳朵同一个时间），头尾一样，所以接得起来。每个睡姿选一个故事（story）。
## 睡着后眼睛从头到尾闭着、不笑（我说的）。嘴松开着，跟着呼吸一点点开合；生动靠睡着的猫真的会做的小动作：
##   smack = 咂嘴的时间；press = [从, 到]：嘴轻轻合起来；yawn = [开始张, 最大, 开始合, 合上]：闭着眼的小哈欠
##   murmur = [从, 到]：嘴一张一合地说梦话；sniff = 鼻子动两下的时间
##   bubbles = [开始, 吹到最大, 开始缩, 没有了]；pop = 泡泡破掉的时间（跟旧动画的耳朵抖同时）
## 头微微沉下去（叹一口气）在 build_sleep.gd 的 SOFT "sink"。

const BREATH := 2.6
const NEVER := 99.0
const STORIES := {
	# 蜷着：说两句梦话 → 咂咂嘴 → 泡泡越吹越大、破掉 → 嘴合起来，头沉下去 → 又慢慢松开
	"bubble": {"pop": 12.4, "yawn": [], "murmur": [5.0, 7.0], "sniff": [3.6, 13.2], "smack": [7.6, 8.1, 8.6], "press": [12.4, 14.4], "bubbles": [[0.4, 2.6, 3.0, 3.6], [9.6, 11.8, NEVER, NEVER]]},
	# 头搁爪上：泡泡破掉 → 闻两下 → 闭着眼打个小哈欠 → 头沉下去 → 咂咂嘴
	"yawn": {"pop": 4.5, "yawn": [5.9, 6.6, 7.2, 7.8], "murmur": [], "sniff": [5.0, 10.4], "smack": [8.0, 11.0, 11.5], "press": [4.5, 5.6], "bubbles": [[1.0, 3.6, NEVER, NEVER], [12.6, 14.0, 14.4, 15.3]]},
	# 侧躺，在做梦：闻到什么 → 吹个泡泡又缩回去 → 说梦话，后脚跟着动 → 咂咂嘴 → 再吹泡泡 → 嘴合起来，头沉下去
	"murmur": {"pop": NEVER, "yawn": [], "murmur": [5.2, 7.6], "sniff": [1.5, 13.4], "smack": [8.0, 8.5, 9.0], "press": [12.4, 14.6], "bubbles": [[2.6, 3.9, 4.2, 4.7], [9.6, 11.2, 11.5, 12.1]]},
	# 肚子朝天，最放松：前脚动、咂嘴 → 泡泡破掉 → 闭着眼打个小哈欠，前脚又动 → 说梦话
	"limp": {"pop": 6.4, "yawn": [8.2, 8.9, 9.6, 10.2], "murmur": [11.6, 12.6], "sniff": [3.4, 7.2], "smack": [1.9, 2.4, 10.4], "press": [6.4, 7.8], "bubbles": [[4.5, 6.1, NEVER, NEVER], [12.8, 14.0, 14.4, 15.2]]},
	# 趴平：耳朵抖、鼻子闻两下 → 咂咂嘴 → 吹个大泡泡又缩回去 → 长长叹一口气，头沉下去、嘴合起来 → 又松开
	"sigh": {"pop": NEVER, "yawn": [], "murmur": [12.9, 14.3], "sniff": [1.9, 10.0], "smack": [3.0, 3.5, 4.0], "press": [9.6, 12.4], "bubbles": [[5.4, 7.6, 8.4, 9.2]]},
}

@export var story := "bubble"

var drool := 0.0            # 刚睡着时嘴边还有口水
var calm := 1.0             # 老猫的嘴：刚躺下、快起来时 0 = 跟累累走一样微微张着
var _rest := 0.0            # 老猫：睡着时嘴宽宽地松着（cat_face.gd 的 calm）
var _face: CatFace
var _fx: CatFx

func _ready() -> void:
	_face = CatFace.new()
	_face.open = 0.0
	_face.blush = 0.8
	_face.roll = 0.0
	_face.turn = 0.0
	add_child(_face)
	_fx = CatFx.new()
	_fx.bubble_at = Vector2(20, 6)
	_fx.bubble_to = Vector2(0.84, 0.54)
	_fx.bubble_r = 31.0
	add_child(_fx)

## 不是中猫：它自己的脸（老猫的长胡须收短，不然画到脚上）
func wear(face: Dictionary) -> void:
	for k in face:
		_face.set(k, face[k])
	if not face.get("whiskers", []).is_empty():
		var out := []
		for w in face.whiskers.slice(0, 4):
			out.append(w.map(func(p: Vector2) -> Vector2: return w[0] + (p - w[0]) * Vector2(0.72, 0.55)))
		for w in face.whiskers.slice(0, 3):
			out.append(w.map(func(p: Vector2) -> Vector2: return Vector2(-w[0].x + (w[0].x - p.x) * 0.72, w[0].y + (p.y - w[0].y) * 0.55)))
		_face.whiskers = out
	_rest = face.get("calm", 0.0)
	_face.blush = lerpf(0.8, 0.35, _rest)

func _t() -> float:
	var ap: AnimationPlayer = owner.get_node_or_null("Anim") if owner else null
	return ap.current_animation_position if ap and ap.is_playing() else 0.0

func _breath(t: float) -> float:
	var u := fposmod(t, BREATH) / BREATH
	if u < 0.38:
		return 0.5 - 0.5 * cos(PI * u / 0.38)
	return 0.5 + 0.5 * cos(PI * (u - 0.38) / 0.5) if u < 0.88 else 0.0

func _process(_d: float) -> void:
	var t := _t()
	var br := _breath(t)
	var S: Dictionary = STORIES[story]
	var slack := 0.95 - 0.2 * br                                # 呼气时嘴松得最开
	if not S.murmur.is_empty():
		var talk := smoothstep(S.murmur[0], S.murmur[0] + 0.2, t) * (1.0 - smoothstep(S.murmur[1] - 0.2, S.murmur[1], t))
		slack = lerpf(slack, 0.62 + 0.38 * sin(t * 9.0) * sin(t * 3.7 + 1.0), talk)
	for at in S.smack:
		slack *= 1.0 - 0.8 * sin(PI * clampf((t - at) / 0.36, 0.0, 1.0))
	slack *= 1.0 - 0.7 * smoothstep(S.press[0], S.press[0] + 0.25, t) * (1.0 - smoothstep(S.press[1], S.press[1] + 0.9, t))
	_face.slack = slack
	_face.drool = drool
	_face.gape = 0.0 if S.yawn.is_empty() else 0.4 * smoothstep(S.yawn[0], S.yawn[1], t) * (1.0 - smoothstep(S.yawn[2], S.yawn[3], t))
	if _rest > 0.0:                 # 嘴角跟着呼吸和梦话轻轻松开、合起来
		_face.gape = _rest * calm * (0.55 + 0.45 * slack / 0.95)
	_face.sniff = 0.0
	for at in S.sniff:
		if t > at and t < at + 0.7:
			_face.sniff = pow(sin(TAU * (t - at) / 0.7), 2.0)
	var fx := []
	for b in S.bubbles:
		var k := smoothstep(b[0], b[1], t) * (1.0 - smoothstep(b[2], b[3], t))
		if k > 0.0 and (t < S.pop or b[0] > S.pop):
			fx.append(["bubble", k])
	if t >= S.pop and t < S.pop + CatFx.POP_LIFE:
		fx.append(["pop", t - S.pop])
	_fx.show_fx(fx, Vector2.ZERO, Vector2.ZERO, br)
