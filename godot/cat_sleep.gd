class_name CatSleep
extends Node2D
## 躺着的猫：5 种睡姿的图（soft_sleep*.tscn，图和动作都没改），放在跟曲线猫（curve_cat.gd）同一个坐标里，由动作决定播哪一张。
## 接得上靠两件事：换图那一刻，两只猫的脸在同一个地方、同一个角度；整只的高度一样，再一起沉下去。
## 三张头朝左的图翻过来用，这样躺下前后猫都朝同一边。

const FLOOR := 885.0
const SIZE := 0.9                       # 睡姿的图比坐着的猫大一点，缩到两边的头一样大
## 每张：场景、要不要翻、脸在图里哪里、脸歪几度（弧度，照图里没翻的）
const POSES := {
	# 过渡：趴下了、头还抬着。只露面不到一秒，所以没有骨骼，脸照样用代码画
	"down": {"tex": preload("res://art/soft/lie_down.png"), "flip": false, "face": Vector2(1063, 438), "rot": 0.02},
	# 过渡：从侧躺翻到肚子朝天，翻到一半
	"roll": {"tex": preload("res://art/soft/lie_roll.png"), "flip": false, "face": Vector2(1252, 447), "rot": 1.08},
	"curl": {"scene": preload("res://soft_sleep.tscn"), "flip": false, "face": Vector2(771, 422), "rot": 0.09},
	"paws": {"scene": preload("res://soft_sleep_paws.tscn"), "flip": false, "face": Vector2(927, 429), "rot": 0.09},
	"flat": {"scene": preload("res://soft_sleep_flat.tscn"), "flip": true, "face": Vector2(318, 469), "rot": -0.33},
	"side": {"scene": preload("res://soft_sleep_side.tscn"), "flip": true, "face": Vector2(428, 501), "rot": -0.57},
	"belly": {"scene": preload("res://soft_sleep_belly.tscn"), "flip": true, "face": Vector2(522, 421), "rot": -1.48}}

var _made := {}                         # 用到才做，留着下次用

func _still(id: String) -> Node2D:
	if not _made.has(id):
		var n := Node2D.new()
		var pic := MeshInstance2D.new()
		pic.texture = POSES[id].tex
		pic.mesh = ArrayMesh.new()
		n.add_child(pic)
		_haunch(pic, id, 0.0)
		var face := CatFace.new()
		face.open = 0.0
		face.slack = 0.8
		face.blush = 0.8
		face.roll = 0.0
		face.turn = 0.0
		face.position = POSES[id].face
		face.scale = Vector2(1.12, 1.12)
		n.add_child(face)
		add_child(n)
		_made[id] = n
	return _made[id]

## 整张图铺在网格上：屁股可以比画的高一点（up = 高几成），脚还踩在地上，头和前脚不动。趴下时屁股慢慢落下来，起来时先撑起来
func _haunch(pic: MeshInstance2D, id: String, up: float) -> void:
	if pic.get_meta("up", -1.0) == up:
		return
	pic.set_meta("up", up)
	const NX := 48
	const NY := 4
	var size: Vector2 = pic.texture.get_size()
	var at := PackedVector2Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	for i in NX + 1:
		for j in NY + 1:
			var u := Vector2(float(i) / NX, float(j) / NY)
			var p := u * size
			var over := _ground(id) - p.y
			if over > 0.0:
				p.y = _ground(id) - over * (1.0 + up * (1.0 - smoothstep(0.22, 0.56, u.x)))
			p.y -= 400.0 * up * (1.0 - smoothstep(0.12, 0.25, u.x)) * smoothstep(0.0, 160.0, over)          # 尾巴跟着屁股高起来，不会一下子从背上跳到地上
			uv.append(u)
			at.append(p)
			if i < NX and j < NY:
				var a := i * (NY + 1) + j
				idx.append_array([a, a + 1, a + NY + 1, a + 1, a + NY + 2, a + NY + 1])
	var m: ArrayMesh = pic.mesh
	m.clear_surfaces()
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = at
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_INDEX] = idx
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)

func _get_pose(id: String) -> Node2D:
	if not _made.has(id):
		var n: Node2D = POSES[id].scene.instantiate()
		var ap: AnimationPlayer = n.get_node("Anim")
		ap.autoplay = ""
		ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		add_child(n)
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
	return {"down": 742.0, "roll": 734.0, "curl": 759.0, "paws": 634.0, "flat": 642.0, "side": 776.0, "belly": 757.0}[id]

## list = 这一格要画的图，后面的盖在前面上：
##   {id, t 这张图播到第几秒, x 脸的横坐标（睡稳时）, tall 高度倍数, wide 宽度倍数, nod 头再多转几弧度, lift 头再抬高多少, show 0..1, z 0..1 Z 有多浓, fx 泡泡有多浓, drool 口水, haunch 屁股撑高几成（只有没骨骼的图）}
func show_list(list: Array) -> void:
	for id in _made:
		_made[id].visible = false
	for i in list.size():
		var p: Dictionary = list[i]
		var P: Dictionary = POSES[p.id]
		var n := _still(p.id) if P.has("tex") else _get_pose(p.id)
		n.visible = p.show > 0.01
		n.modulate.a = p.show
		move_child(n, i)
		var side := -1.0 if P.flip else 1.0
		n.scale = Vector2(side * SIZE * p.wide, SIZE * p.tall)
		n.position = Vector2(p.x - P.face.x * n.scale.x, FLOOR - _ground(p.id) * n.scale.y)
		if P.has("tex"):
			_haunch(n.get_child(0), p.id, p.haunch)
			n.get_child(1).rotation = P.rot + p.nod
			n.get_child(1).drool = p.drool
			continue
		var ap: AnimationPlayer = n.get_node("Anim")
		ap.seek(fposmod(p.t, ap.current_animation_length), true)
		var head: Bone2D = n.get_node("Skeleton/Base/Head")
		head.position.y -= p.lift / n.scale.y
		head.rotation += side * clampf(p.nod, -p.turn, p.turn)         # 头再多转，耳朵根会折，其余的角度只转五官
		var face: Node2D = head.get_node("Face")
		face.rotation = P.rot + side * (p.nod - clampf(p.nod, -p.turn, p.turn))
		face._fx.modulate.a = p.fx
		face.drool = p.drool
		face._process(0.0)                    # 刚换上来的第一格，嘴和口水就要对
		n.get_node("Zzz").modulate.a = p.z
		n.get_node("Zzz").scale.x = signf(n.global_transform.determinant())          # 图翻了（或猫朝左），Z 不能翻
