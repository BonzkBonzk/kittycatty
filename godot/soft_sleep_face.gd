extends Node2D
## 睡姿的脸（四格图画风）：鼻子、胡须、腮红 + face_art.gd 的表情 + cat_fx.gd 的泡泡。画在鼻子 (0,0) 旁边，挂在 Head 骨头下面。
## 一轮 15.6 秒（跟 build_sleep.gd 的呼吸、耳朵同一个时间），头尾都是睡着的脸，所以接得起来：
## 睡着嘴松开 → 梦里偷笑、脸红 → 嚼嚼嘴 → 泡泡越吹越大、破掉 → 睁一只眼看看 → 满足地笑 → 又睡着

const BREATH := 2.6
const POP := 12.4                       # 旧动画泡泡破的时间；耳朵在 12.2 抖
## [从几秒开始, 左眼, 右眼, 嘴]；"" = 平常的圆眼
const FACE := [
	[0.0, "asleep", "asleep", "asleep"], [4.5, "cozy", "cozy", "cozy"], [5.3, "dream", "dream", "dream"], [7.9, "asleep", "asleep", "cozy"],
	[8.2, "asleep", "asleep", "asleep"], [8.45, "asleep", "asleep", "cozy"], [8.7, "asleep", "asleep", "asleep"], [8.95, "asleep", "asleep", "cozy"], [9.4, "asleep", "asleep", "asleep"],
	[12.4, "cozy", "cozy", "startled"], [12.6, "cozy", "half", "startled"], [12.67, "cozy", "", "startled"], [13.1, "cozy", "", "cozy"], [13.5, "cozy", "half", "cozy"],
	[13.57, "cozy", "cozy", "cozy"], [13.8, "content", "content", "content"], [15.0, "cozy", "cozy", "cozy"], [15.3, "asleep", "asleep", "asleep"]]
## 泡泡 [开始, 吹到最大, 开始缩, 没有了]
const BUBBLES := [[0.4, 2.6, 3.6, 4.4], [9.6, 11.8, 99.0, 99.0]]

@export var mirror := true                     # 右边的胡须

var _face: Node2D
var _fx: CatFx

func _ready() -> void:
	_face = Node2D.new()
	_face.set_script(load("res://sit_face.gd"))
	_face.crayon = true
	_face.marks = false
	add_child(_face)
	_fx = CatFx.new()
	add_child(_fx)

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
	var i := 0
	while i + 1 < FACE.size() and t >= FACE[i + 1][0]:
		i += 1
	var f: Array = FACE[i]
	_face.lid = 0.7 if f[2] == "half" else 0.0
	_face.eyes = [f[1], "" if f[2] == "half" else f[2]]
	_face.mouth = [f[3], 0.75 + 0.25 * (1.0 - br)]          # 睡着的嘴跟着呼吸一点点开合
	_face.blush = 0.6 + 0.4 * smoothstep(5.2, 5.8, t) * (1.0 - smoothstep(7.6, 8.4, t))
	_face.queue_redraw()
	var fx := []
	for b in BUBBLES:
		var k := smoothstep(b[0], b[1], t) * (1.0 - smoothstep(b[2], b[3], t))
		if t < POP and k > 0.0 or t > POP and b[0] > POP and k > 0.0:
			fx.append(["bubble", k])
	if t >= POP and t < POP + CatFx.POP_LIFE:
		fx.append(["pop", t - POP])
	_fx.show_fx(fx, Vector2.ZERO, Vector2.ZERO, br)

func _draw() -> void:
	draw_texture_rect(FaceArt.NOSE[0], FaceArt.NOSE[1], false)
	draw_texture_rect(FaceArt.WHISKER[0], FaceArt.WHISKER[1], false)
	if mirror:
		draw_set_transform(Vector2(-52, -26), 0.0, Vector2(-1, 1))
		draw_texture_rect(FaceArt.WHISKER[0], FaceArt.WHISKER[1], false)
