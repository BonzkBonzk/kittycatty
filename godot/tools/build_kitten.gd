extends "res://tools/build_cat_soft.gd"
## 小猫走路：跟成年同一副骨架、同一个走路公式，只换关节位置（照小猫的图）和步子（小、快、有点蹦）→ res://cat_kitten.tscn
## 图先用 tools/curve/split_kitten.py 生成并 --import。图里站高跟成年一样，进场景用 SIZE 缩小。

const SIZE := 0.66
const BELLY := [Vector2(230, 790), Vector2(260, 775), Vector2(297, 754), Vector2(352, 780), Vector2(417, 790), Vector2(592, 789), Vector2(669, 777), Vector2(738, 747), Vector2(805, 704), Vector2(862, 700)]

func build() -> void:
	art_dir = "res://art/kitten/"
	HIP_P = Vector2(235, 590)
	SPINE_P = Vector2(380, 610)
	CHEST_P = Vector2(545, 622)
	NECK_P = Vector2(670, 590)
	HEAD_P = Vector2(690, 430)
	EARL_P = Vector2(440, 212)
	EARL_TIP = Vector2(385, 82)
	EARR_P = Vector2(890, 180)
	EARR_TIP = Vector2(941, 27)
	T1_P = Vector2(130, 480)
	T2_P = Vector2(72, 405)
	T3_P = Vector2(105, 295)
	CROUCH_P = Vector2(660, 640)
	STRIDE = 46.0
	DUTY = 0.56
	PERIOD = 0.52
	BOB = 15.0
	SWAY = 1.7
	HEAD_HOLD = 0.6
	HEAD_POLY = PackedVector2Array([Vector2(335, 0), Vector2(1020, 0), Vector2(1020, 500), Vector2(965, 570), Vector2(820, 606), Vector2(690, 610), Vector2(560, 600), Vector2(470, 540), Vector2(400, 455), Vector2(345, 350)])
	EARL_POLY = PackedVector2Array([Vector2(345, 280), Vector2(350, 70), Vector2(410, 60), Vector2(560, 150)])
	EARR_POLY = PackedVector2Array([Vector2(795, 125), Vector2(925, 0), Vector2(975, 0), Vector2(995, 260)])
	LEGS = [
		{"id": "HN", "cx": 181.0, "hw": 74.0, "foot": 862.0, "far": false, "phase": 0.0, "front": false, "p": Vector2(200, 545), "j1": Vector2(242, 722), "j2": Vector2(172, 800),
			"jy": 765.0, "jyl": 690.0, "band": 75.0, "bandl": 130.0, "curl": 0.18, "heel": 0.05, "lift": 40.0},
		{"id": "HF", "cx": 343.0, "hw": 72.0, "foot": 848.0, "far": true, "phase": 0.5, "front": false, "p": Vector2(343, 615), "j1": Vector2(378, 712), "j2": Vector2(322, 790),
			"edge": [297, 754, 417, 790], "split": true, "pin0": -56.0, "pin": -6.0, "curl": 0.06, "heel": 0.04, "lift": 13.0},
		{"id": "FN", "cx": 519.0, "hw": 84.0, "foot": 884.0, "far": false, "phase": 0.75, "front": true, "p": Vector2(520, 645), "j1": Vector2(468, 738), "j2": Vector2(520, 815),
			"jy": 745.0, "jyl": 752.0, "band": 90.0, "wrist_band": 45.0, "skin_x1": 660.0, "curl": 0.32, "heel": 0.08, "lift": 42.0},
		{"id": "FF", "cx": 749.0, "hw": 86.0, "foot": 870.0, "far": true, "phase": 0.25, "front": true, "p": Vector2(748, 640), "j1": Vector2(694, 728), "j2": Vector2(748, 803),
			"edge": [669, 777, 805, 704], "split": true, "pin": 115.0, "wrist_band": 40.0, "curl": 0.25, "heel": 0.08, "lift": 23.0}]
	var root := Node2D.new()
	root.name = "Kitten"
	root.scale = Vector2.ONE * SIZE
	var skel := make_skeleton(root)
	var paths := []
	for k in weights(Vector2.ZERO).keys():
		if not str(k).begins_with("_"):
			paths.append(k)
	_mesh(root, skel, "Tail", "tail", paths, func(p: Vector2) -> Dictionary: return tail_weights(p), "")
	for L in LEGS:
		if L.far:
			_mesh(root, skel, "Far" + L.id, "far", paths, _far_weights.bind(L, PackedVector2Array(BELLY)), L.id)
	_mesh(root, skel, "Body", "body", paths, weights, "body")
	_mesh(root, skel, "NearLegs", "body", paths, weights, "near")
	var face := Node2D.new()
	face.name = "Face"
	face.set_script(load("res://kitten_face.gd"))
	face.scale = Vector2.ONE * 233.0 / CatFace.D
	face.position = Vector2(755.8, 408.6) - Vector2(0, CatFace.EYE_Y).rotated(-0.095) * face.scale.x - HEAD_P
	face.z_index = 1
	attach(skel.get_node("Hip/Spine/Chest/Neck/Head"), face, root)
	make_anims(root)
	root.set_meta("ground_speed", STRIDE / (DUTY * PERIOD) * SIZE)
	var ps := PackedScene.new()
	ps.pack(root)
	print("cat_kitten.tscn saved err=%d ik_miss=%.2f speed=%.1f" % [ResourceSaver.save(ps, "res://cat_kitten.tscn"), ik_miss, STRIDE / (DUTY * PERIOD) * SIZE])
	quit()

func tail_weights(p: Vector2) -> Dictionary:
	var t2 := sstep(460.0, 370.0, p.y)
	return {"Hip/Tail1/Tail2": t2, "Hip/Tail1": 1.0 - t2}

## the kitten's legs are only 70–150 px long below the belly: they swing fully from L.pin px below it.
## The far hind leg is even shorter: pin above the line = it stays whole and slides behind the belly instead of being squashed flat.
## shorter than about 100 on the front leg = the outline shears flat and looks snapped when the leg swings forward
func _far_weights(p: Vector2, L: Dictionary, belly: PackedVector2Array) -> Dictionary:
	var by := poly_y(Array(belly), p.x)
	var pin := 1.0 - sstep(by + float(L.get("pin0", -15.0)), by + float(L.pin), p.y)
	var w := {}
	leg_split(w, L, p.y, 1.0 - pin)
	w[leg_parent(L)] = pin
	return w
