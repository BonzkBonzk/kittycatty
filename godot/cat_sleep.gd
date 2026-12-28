class_name CatSleep
extends Node2D
## 躺着的猫：5 种睡姿的图（soft_sleep*.tscn，图和动作都没改），放在跟曲线猫（curve_cat.gd）同一个坐标里，由动作决定播哪一张。
## 接得上靠两件事：换图那一刻，两只猫的脸在同一个地方、同一个角度；整只的高度一样，再一起沉下去。
## 三张头朝左的图翻过来用，这样躺下前后猫都朝同一边。

const FLOOR := 885.0
const WIDE := {"curl_thin": 1094.0, "curl_fat": 1202.0, "curl_kitten": 882.0, "curl_old": 1115.0, "paws_kitten": 964.0, "flat_kitten": 878.0, "side_kitten": 900.0, "belly_kitten": 1046.0, "lie_kitten": 968.0, "tip_kitten": 900.0, "tummy_kitten": 1046.0}          # 图多宽
const SIZE := 0.9                       # 睡姿的图比坐着的猫大一点，缩到两边的头一样大
## 每张：场景、要不要翻、脸在图里哪里、脸歪几度（弧度，照图里没翻的）
const POSES := {
	"curl": {"scene": preload("res://soft_sleep.tscn"), "flip": false, "face": Vector2(771, 422), "rot": 0.09},
	"paws": {"scene": preload("res://soft_sleep_paws.tscn"), "flip": false, "face": Vector2(927, 429), "rot": 0.09},
	"flat": {"scene": preload("res://soft_sleep_flat.tscn"), "flip": true, "face": Vector2(318, 469), "rot": -0.33},
	"side": {"scene": preload("res://soft_sleep_side.tscn"), "flip": true, "face": Vector2(428, 501), "rot": -0.57},
	"belly": {"scene": preload("res://soft_sleep_belly.tscn"), "flip": true, "face": Vector2(522, 421), "rot": -1.48},
	# 另外四只只有蜷着睡：curve_art_<身形>.gd 的 BODY "bed" 写用哪张。图的大小已经跟中猫的对好
	"curl_thin": {"flip": false, "face": Vector2(819.3, 372.0), "rot": 0.075},
	"curl_fat": {"flip": false, "face": Vector2(889.3, 420.1), "rot": 0.122},
	"curl_kitten": {"flip": false, "face": Vector2(652.8, 306.6), "rot": -0.115},
	"curl_old": {"flip": false, "face": Vector2(820.0, 374.0), "rot": 0.078},
	# 小猫别的姿势：BODY 的 "beds" = {姿势: 场景}；lie = 醒着趴着（lie_down.gd）
	"paws_kitten": {"flip": false, "face": Vector2(735.0, 294.0), "rot": 0.0},
	"flat_kitten": {"flip": false, "face": Vector2(645.0, 316.0), "rot": 0.0},
	"side_kitten": {"flip": false, "face": Vector2(622.0, 312.0), "rot": 0.30},
	"belly_kitten": {"flip": false, "face": Vector2(708.0, 245.0), "rot": 1.48},
	"tip_kitten": {"flip": false, "face": Vector2(622.0, 312.0), "rot": 0.30},          # 翻肚子（belly.gd）：醒着的侧躺、肚子朝天
	"tummy_kitten": {"flip": false, "face": Vector2(708.0, 245.0), "rot": 1.48},
	"lie_kitten": {"flip": false, "face": Vector2(740.0, 292.0), "rot": 0.0}}

var _own := {}                          # 这只猫自己的样子（curve_cat.gd 的 mine），中猫是空的
var _size := SIZE
var _floor := FLOOR
var _made := {}                         # 用到才做，留着下次用

## 给另外四只用：换成它自己的图、脸；整只已经照 size 缩过，这里除回来，地面跟它的脚一样高
func wear(mine: Dictionary) -> void:
	if mine.bed == "":
		return
	_own = mine
	_size = SIZE / mine.size
	_floor = mine.foot - 3.6

## 四只的影子：[中间, 半宽, 0]，照图的宽度
static func shadow(mine: Dictionary, face_x: float, pose := "curl") -> Vector3:
	var k: float = SIZE / mine.size
	var id := _which(mine, pose)
	var w: float = WIDE[id]
	return Vector3(face_x - 36.0 + (w * 0.5 - POSES[id].face.x) * k, w * 0.5 * k, 0.0)

## 这只猫做这个姿势用哪张图：有自己的就用自己的，没有就蜷着
static func _which(mine: Dictionary, pose: String) -> String:
	return pose + "_" + mine.bed.trim_prefix("curl_") if mine.get("beds", {}).has(pose) else mine.bed

func _get_pose(id: String) -> Node2D:
	if not _made.has(id):
		var n: Node2D = (POSES[id].scene if _own.is_empty() else _own.beds[id.get_slice("_", 0)] if _own.get("beds", {}).has(id.get_slice("_", 0)) else _own.bed_scene).instantiate()
		var ap: AnimationPlayer = n.get_node("Anim")
		ap.autoplay = ""
		ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		add_child(n)
		if not _own.is_empty():
			n.get_node("Skeleton/Base/Head/Face").wear(_own.face)
		n.move_child(n.get_node("Body"), 0)               # 脸画在身体后面那一步，不用 z_index：在庭院里才会被前面的草丛盖住
		n.get_node("Skeleton/Base/Head/Face").z_index = 0
		ap.play(n.get_meta("anim"))
		_made[id] = n
	return _made[id]

## 脸离地多高、歪多少（翻过以后、睡稳时）
static func face_up(id: String) -> float:
	return (_ground(id) - POSES[id].face.y) * SIZE

static func face_rot(id: String) -> float:
	return -POSES[id].rot if POSES[id].flip else POSES[id].rot

static func _ground(id: String) -> float:
	return {"curl": 759.0, "paws": 634.0, "flat": 642.0, "side": 776.0, "belly": 757.0,
		"curl_thin": 676.0, "curl_fat": 737.0, "curl_kitten": 513.0, "paws_kitten": 479.0, "flat_kitten": 474.0, "side_kitten": 479.0, "belly_kitten": 464.0, "lie_kitten": 527.0, "tip_kitten": 479.0, "tummy_kitten": 464.0, "curl_old": 630.0}[id]

## list = 这一格要画的图，后面的盖在前面上：
##   {id, t 这张图播到第几秒, x 脸的横坐标（睡稳时）, tall 高度倍数, wide 宽度倍数, nod 头再多转几弧度, lift 头再抬高多少, show 0..1, z 0..1 Z 有多浓, fx 泡泡有多浓, drool 口水}
func show_list(list: Array) -> void:
	for id in _made:
		_made[id].visible = false
	for i in list.size():
		var p: Dictionary = list[i]
		var id: String = p.id if _own.is_empty() else _which(_own, p.id)
		var P: Dictionary = POSES[id]
		var n := _get_pose(id)
		n.visible = p.show > 0.01
		n.modulate.a = p.show
		move_child(n, i)
		var side := -1.0 if P.flip else 1.0
		n.scale = Vector2(side * _size * p.wide, _size * p.tall)
		n.position = Vector2(p.x - P.face.x * n.scale.x, _floor - _ground(id) * n.scale.y)
		var ap: AnimationPlayer = n.get_node("Anim")
		ap.seek(fposmod(p.t, ap.current_animation_length), true)
		var head: Bone2D = n.get_node("Skeleton/Base/Head")
		head.position.y -= p.lift / n.scale.y
		head.rotation += side * clampf(p.nod, -p.turn, p.turn)         # 头再多转，耳朵根会折，其余的角度只转五官
		var face: Node2D = head.get_node("Face")
		face.rotation = P.rot + side * (p.nod - clampf(p.nod, -p.turn, p.turn))
		face._fx.modulate.a = p.fx
		face.drool = p.drool
		face.calm = p.get("calm", 1.0)
		face._process(0.0)                    # 刚换上来的第一格，嘴和口水就要对
		if p.has("face"):                     # 醒着：表情、耳朵、尾巴都听动作的
			face.show_face(p.face, p.look)
			head.position.x += p.get("side", 0.0) / n.scale.x
			head.scale = Vector2.ONE * p.get("big", 1.0)          # 趴着的图头画得比站着小一点，放大到换图时看不出
			for q in [["Base/Head/EarL", p.ears[0]], ["Base/Head/EarR", p.ears[1]], ["Base/Tail", p.tail]]:
				n.get_node("Skeleton/" + q[0]).rotation += side * q[1]
			for q in p.get("limbs", {}):
				n.get_node("Skeleton/Base/" + q).rotation += side * p.limbs[q]
			continue
		n.get_node("Zzz").modulate.a = p.z
		n.get_node("Zzz").scale.x = signf(n.global_transform.determinant())          # 图翻了（或猫朝左），Z 不能翻
