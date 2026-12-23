extends Node2D
## 睡姿的脸（四格图画风）：鼻子、胡须、腮红 + face_art.gd 的表情 + cat_fx.gd 的泡泡。画在鼻子 (0,0) 旁边，挂在 Head 骨头下面。
## 一轮 15.6 秒（跟 build_sleep.gd 的呼吸、耳朵同一个时间），头尾都是睡着的脸，所以接得起来。每个睡姿选一个故事（story）。

const BREATH := 2.6
## face = [从几秒开始, 左眼, 右眼, 嘴]；"" = 平常的圆眼，"half" = 开和闭中间一两帧
## bubbles = [开始, 吹到最大, 开始缩, 没有了]；pop = 泡泡破掉的时间（跟旧动画的耳朵抖同时）；yawn = [开始张, 最大, 开始合, 合上]
const STORIES := {
	# 睡着嘴松开 → 梦里偷笑、脸红 → 嚼嚼嘴 → 泡泡越吹越大、破掉 → 睁一只眼看看 → 满足地笑 → 又睡着
	"peek": {"pop": 12.4, "blush": [5.2, 7.9], "yawn": [99, 99, 99, 99], "bubbles": [[0.4, 2.6, 3.6, 4.4], [9.6, 11.8, 99, 99]], "face": [
		[0.0, "asleep", "asleep", "asleep"], [4.5, "cozy", "cozy", "cozy"], [5.3, "dream", "dream", "dream"], [7.9, "asleep", "asleep", "cozy"],
		[8.2, "asleep", "asleep", "asleep"], [8.45, "asleep", "asleep", "cozy"], [8.7, "asleep", "asleep", "asleep"], [8.95, "asleep", "asleep", "cozy"], [9.4, "asleep", "asleep", "asleep"],
		[12.4, "cozy", "cozy", "startled"], [12.6, "cozy", "half", "startled"], [12.67, "cozy", "", "startled"], [13.1, "cozy", "", "cozy"], [13.5, "cozy", "half", "cozy"],
		[13.57, "cozy", "cozy", "cozy"], [13.8, "content", "content", "content"], [15.0, "cozy", "cozy", "cozy"], [15.3, "asleep", "asleep", "asleep"]]},
	# 睡着 → 泡泡破掉，嘴缩一下 → 打个小哈欠 → 舒服地笑、脸红 → 嚼嚼嘴 → 又睡着，泡泡慢慢吹
	"yawn": {"pop": 4.5, "blush": [8.0, 11.0], "yawn": [5.9, 6.5, 7.2, 7.7], "bubbles": [[1.0, 3.6, 99, 99], [12.6, 14.0, 14.4, 15.3]], "face": [
		[0.0, "asleep", "asleep", "asleep"], [4.5, "cozy", "cozy", "startled"], [5.0, "cozy", "cozy", "cozy"], [5.9, "yawn", "yawn", "yawn"],
		[7.6, "cozy", "cozy", "cozy"], [8.1, "content", "content", "content"], [9.4, "dream", "dream", "dream"], [11.0, "asleep", "asleep", "cozy"],
		[11.3, "asleep", "asleep", "asleep"], [11.55, "asleep", "asleep", "cozy"], [11.8, "asleep", "asleep", "asleep"], [12.05, "asleep", "asleep", "cozy"], [12.4, "asleep", "asleep", "asleep"]]},
	# 睡着 → 抿嘴 → 吹个泡泡又缩回去 → 做梦偷笑（后脚也跟着动）→ 嚼嚼嘴、再吹泡泡 → 舒服地笑
	"dream": {"pop": 99.0, "blush": [4.9, 8.4], "yawn": [99, 99, 99, 99], "bubbles": [[2.6, 3.9, 4.2, 4.7], [9.6, 11.2, 11.5, 12.1]], "face": [
		[0.0, "asleep", "asleep", "asleep"], [1.6, "cozy", "cozy", "cozy"], [2.4, "asleep", "asleep", "asleep"], [4.8, "cozy", "cozy", "cozy"], [5.1, "dream", "dream", "dream"],
		[8.2, "asleep", "asleep", "cozy"], [8.5, "asleep", "asleep", "asleep"], [8.75, "asleep", "asleep", "cozy"], [9.0, "asleep", "asleep", "asleep"], [9.25, "asleep", "asleep", "cozy"], [9.5, "asleep", "asleep", "asleep"],
		[12.2, "cozy", "cozy", "cozy"], [12.6, "content", "content", "content"], [14.5, "cozy", "cozy", "cozy"], [15.1, "asleep", "asleep", "asleep"]]},
	# 肚子朝天，最放松：睡着 → 笑、前脚动 → 泡泡破掉 → 梦里偷笑、脸红、前脚又动 → 嚼嚼嘴
	"giggle": {"pop": 6.4, "blush": [8.2, 11.0], "yawn": [99, 99, 99, 99], "bubbles": [[4.5, 6.1, 99, 99], [12.8, 14.0, 14.4, 15.2]], "face": [
		[0.0, "asleep", "asleep", "asleep"], [1.7, "cozy", "cozy", "cozy"], [2.0, "content", "content", "content"], [3.8, "cozy", "cozy", "cozy"], [4.3, "asleep", "asleep", "asleep"],
		[6.4, "cozy", "cozy", "startled"], [7.0, "cozy", "cozy", "cozy"], [8.2, "dream", "dream", "dream"], [11.0, "asleep", "asleep", "cozy"],
		[11.3, "asleep", "asleep", "asleep"], [11.55, "asleep", "asleep", "cozy"], [11.8, "asleep", "asleep", "asleep"], [12.05, "asleep", "asleep", "cozy"], [12.4, "asleep", "asleep", "asleep"]]},
	# 趴平：耳朵抖一下 → 睁一只眼看看，没事 → 满足地笑 → 吹个大泡泡又缩回去 → 梦里偷笑
	"stir": {"pop": 99.0, "blush": [10.4, 13.4], "yawn": [99, 99, 99, 99], "bubbles": [[5.4, 7.6, 8.4, 9.2]], "face": [
		[0.0, "asleep", "asleep", "asleep"], [1.6, "cozy", "cozy", "cozy"], [1.9, "cozy", "half", "cozy"], [1.97, "cozy", "", "cozy"], [2.7, "cozy", "half", "cozy"], [2.77, "cozy", "cozy", "cozy"],
		[3.0, "content", "content", "content"], [4.6, "cozy", "cozy", "cozy"], [5.1, "asleep", "asleep", "asleep"], [9.4, "asleep", "asleep", "cozy"], [9.65, "asleep", "asleep", "asleep"], [9.9, "asleep", "asleep", "cozy"],
		[10.4, "dream", "dream", "dream"], [13.4, "cozy", "cozy", "cozy"], [14.2, "asleep", "asleep", "asleep"]]},
}

@export var story := "peek"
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
	var S: Dictionary = STORIES[story]
	var POP: float = S.pop
	var i := 0
	while i + 1 < S.face.size() and t >= S.face[i + 1][0]:
		i += 1
	var f: Array = S.face[i]
	_face.lid = 0.7 if f[2] == "half" else 0.0
	_face.eyes = [f[1], "" if f[2] == "half" else f[2]]
	_face.mouth = [f[3], 0.75 + 0.25 * (1.0 - br)]          # 睡着的嘴跟着呼吸一点点开合
	_face.blush = 0.6 + 0.4 * smoothstep(S.blush[0], S.blush[0] + 0.6, t) * (1.0 - smoothstep(S.blush[1], S.blush[1] + 0.6, t))
	# 头搁在爪上，嘴张太大会盖到爪子
	_face.yawn = 0.5 * smoothstep(S.yawn[0], S.yawn[1], t) * (1.0 - smoothstep(S.yawn[2], S.yawn[3], t))
	_face.queue_redraw()
	var fx := []
	for b in S.bubbles:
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
