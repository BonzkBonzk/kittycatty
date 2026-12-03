extends SceneTree
## Builds res://cat.tscn from res://art/cat.png (all coordinates = cat image pixels).
## Skeleton (hip is the root, as in Godot's cutout-animation guide):
##   Hip ─ Chest ─ Neck ─ Head(+Face) ─ EarL / EarR
##    │      └ LegFN/LegFF (thigh) ─ PawFN/PawFF (lower leg)
##    ├ LegHN/LegHF ─ PawHN/PawHF
##    └ Tail1 ─ Tail2 ─ Tail3
## Skinned Polygon2D layers: FarLegs, Body, NearLegs. AnimationPlayer: walk, idle (baked; feet stay planted).
## Run:  godot --headless --path godot --script res://tools/build_cat.gd
## NOTE: re-running overwrites cat.tscn — hand edits made in the editor would be lost.

const CELL := 12
## hj = thigh joint, knee = knee point (both image px). Near legs bend only below jy (their junction
## with the belly / thigh outline); far legs only below the belly line (edge), behind the body.
const LEGS := [
	{"id": "HN", "cx": 128.0, "hw": 66.0, "foot": 861.0, "far": false, "phase": 0.0, "front": false,
		"hj": Vector2(128, 700), "knee": Vector2(128, 768), "jy": 755.0, "jyl": 680.0},
	{"id": "HF", "cx": 322.0, "hw": 67.0, "foot": 855.0, "far": true, "phase": 0.5, "front": false,
		"hj": Vector2(322, 650), "knee": Vector2(322, 722), "edge": [260, 708, 380, 720]},
	{"id": "FN", "cx": 553.0, "hw": 79.0, "foot": 885.0, "far": false, "phase": 0.25, "front": true,
		"hj": Vector2(553, 712), "knee": Vector2(553, 765), "jy": 712.0, "jyl": 712.0},
	{"id": "FF", "cx": 740.0, "hw": 81.0, "foot": 873.0, "far": true, "phase": 0.75, "front": true,
		"hj": Vector2(740, 650), "knee": Vector2(740, 722), "edge": [665, 715, 790, 650]},
]
const HIP_P := Vector2(260, 560)
const CHEST_P := Vector2(560, 560)
const NECK_P := Vector2(600, 540)
const HEAD_P := Vector2(640, 520)
const EARL_P := Vector2(578, 142)
const EARR_P := Vector2(858, 128)
const T1_P := Vector2(165, 325)
const T2_P := Vector2(150, 262)
const T3_P := Vector2(112, 200)
const STRIDE := 56.0
const DUTY := 0.6
const PERIOD := 0.9
const LIFT := 12.0
const CURL := 0.26       # paw tucks back during swing (radians, lower leg)
const KEYS := 36
const IDLE_LEN := 5.2

var TAIL_POLY := PackedVector2Array([Vector2(-20, 130), Vector2(195, 130), Vector2(195, 285), Vector2(160, 318), Vector2(60, 318), Vector2(-20, 300)])
var HEAD_POLY := PackedVector2Array([Vector2(410, -20), Vector2(1010, -20), Vector2(1010, 545), Vector2(860, 548), Vector2(700, 535), Vector2(560, 522), Vector2(468, 455), Vector2(410, 335), Vector2(405, 215)])
var EARL_POLY := PackedVector2Array([Vector2(492, 172), Vector2(500, 15), Vector2(565, 5), Vector2(662, 100)])
var EARR_POLY := PackedVector2Array([Vector2(782, 92), Vector2(862, -5), Vector2(915, -5), Vector2(935, 165)])

func sstep(a: float, b: float, v: float) -> float:
	var t: float = clamp((v - a) / (b - a), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)

func region_w(poly: PackedVector2Array, p: Vector2, band: float) -> float:
	if Geometry2D.is_point_in_polygon(p, poly):
		return 1.0
	var d := 1e9
	for i in poly.size():
		d = min(d, p.distance_to(Geometry2D.get_closest_point_to_segment(p, poly[i], poly[(i + 1) % poly.size()])))
	return 1.0 - sstep(0.0, band, d)

func leg_parent(L: Dictionary) -> String:
	return "Hip/Chest" if L.front else "Hip"

## weights per bone path (relative to the Skeleton2D)
func weights(p: Vector2) -> Dictionary:
	var w := {}
	var used := 0.0
	var group := "body"
	# near legs: whole leg + thigh, cut along their own outline
	var near := 0.0
	for L in LEGS:
		if L.far:
			continue
		# bends only below the junction line jy (where the leg's outline meets the belly / thigh line),
		# so those junctions stay put; the leg flexes softly instead of the junction sliding
		var dx: float = abs(p.x - L.cx) - L.hw
		var col: float = 1.0 if dx <= 0.0 else clamp(1.0 - dx / 28.0, 0.0, 1.0)
		# junction line: jyl at the leg's left edge -> jy at its right edge (hind: the rear outline has no junction, so it can bend higher up)
		var jx: float = lerp(float(L.jyl), float(L.jy), clamp((p.x - (L.cx - L.hw)) / (2.0 * L.hw), 0.0, 1.0))
		var r: float = col * sstep(jx, jx + 45.0, p.y)
		var lo: float = col * sstep(L.knee.y - 10.0, L.knee.y + 30.0, p.y)
		w["%s/Leg%s/Paw%s" % [leg_parent(L), L.id, L.id]] = lo
		w["%s/Leg%s" % [leg_parent(L), L.id]] = r - lo
		near += r
		if r > 0.5:
			group = "near"
	near = min(near, 1.0)
	used = near
	# far legs: only what is below the belly line, behind the body
	var col := [0.0, 0.0, 0.0, 0.0]
	var sum := 0.0
	for i in 4:
		if LEGS[i].far:
			var d: float = abs(p.x - LEGS[i].cx) - LEGS[i].hw
			col[i] = 1.0 if d <= 0.0 else clamp(1.0 - d / 28.0, 0.0, 1.0)
			sum += col[i]
	var farw := 0.0
	for i in 4:
		var L: Dictionary = LEGS[i]
		if not L.far:
			continue
		var c: float = col[i] / sum if sum > 1.0 else col[i]
		var e: Array = L.edge
		var ye: float = lerp(float(e[1]), float(e[3]), clamp((p.x - e[0]) / (e[2] - e[0]), 0.0, 1.0))
		var vis: float = c * sstep(ye + 8.0, ye + 34.0, p.y) * (1.0 - near)
		var lo := vis * sstep(L.knee.y - 20.0, L.knee.y + 22.0, p.y)
		w["%s/Leg%s/Paw%s" % [leg_parent(L), L.id, L.id]] = lo
		w["%s/Leg%s" % [leg_parent(L), L.id]] = vis - lo
		used += vis
		farw += vis
		if vis > 0.5 and group == "body":
			group = "far"
	var tail := region_w(TAIL_POLY, p, 30.0) * (1.0 - used)
	var t3 := sstep(240.0, 205.0, p.y)
	var t2 := sstep(305.0, 270.0, p.y) - t3
	w["Hip/Tail1/Tail2/Tail3"] = tail * t3
	w["Hip/Tail1/Tail2"] = tail * t2
	w["Hip/Tail1"] = tail * (1.0 - t2 - t3)
	var head := region_w(HEAD_POLY, p, 60.0) * (1.0 - tail) * (1.0 - used)
	var el := region_w(EARL_POLY, p, 30.0)
	var er := region_w(EARR_POLY, p, 30.0)
	w["Hip/Chest/Neck/Head/EarL"] = head * el
	w["Hip/Chest/Neck/Head/EarR"] = head * er * (1.0 - el)
	w["Hip/Chest/Neck/Head"] = head * (1.0 - el) * (1.0 - er)
	w["Hip/Chest/Neck"] = 0.0
	var rest: float = max(0.0, 1.0 - used - tail - head)
	var cf := sstep(330.0, 480.0, p.x)
	w["Hip/Chest"] = rest * cf
	w["Hip"] = rest * (1.0 - cf)
	w["_far"] = farw
	w["_group"] = group
	return w

## foot offset from rest, plus swing amount (0 in stance) for the paw curl
func foot(ph: float) -> Array:
	if ph < DUTY:
		return [Vector2(STRIDE / 2.0 - STRIDE * (ph / DUTY), 0.0), 0.0]
	var u := (ph - DUTY) / (1.0 - DUTY)
	var e := 2.0 * u * u if u < 0.5 else 1.0 - 2.0 * (1.0 - u) * (1.0 - u)
	return [Vector2(-STRIDE / 2.0 + STRIDE * e, LIFT * sin(PI * u)), sin(PI * u)]

## Bone values for one moment. walk=1: cyc = 0..1 of the cycle. walk=0: idle, t = seconds.
func pose(cyc: float, t: float, walk: float) -> Dictionary:
	var it := 1.0 - walk
	var bob := -5.0 * walk * cos(4.0 * PI * (cyc - 0.1)) - it * 2.5 * sin(TAU * t / 2.6)
	var pitch := walk * 0.012 * sin(TAU * (cyc - 0.3))
	var chest_rot := walk * -0.018 * sin(TAU * (cyc - 0.05)) + it * 0.006 * sin(TAU * t / 2.6)
	var hip := Transform2D(pitch, HIP_P + Vector2(0, bob))
	var chest := hip * Transform2D(chest_rot, CHEST_P - HIP_P)
	var o := {"Hip:position": HIP_P + Vector2(0, bob), "Hip:rotation": pitch, "Hip/Chest:rotation": chest_rot}
	for L in LEGS:
		var f: Array = foot(fposmod(cyc + L.phase, 1.0))
		var off: Vector2 = f[0] * walk
		var c: float = CURL * f[1] * walk
		var par: Transform2D = chest if L.front else hip
		var parent_p: Vector2 = CHEST_P if L.front else HIP_P
		var target := Vector2(L.cx + off.x, L.foot - off.y)
		# exact: thigh rotates about hj, lower leg curls by c and stretches by s, paw lands on target
		var U: Vector2 = L.knee - L.hj
		var Lv: Vector2 = Vector2(L.cx, L.foot) - L.knee
		var vt: Vector2 = par.affine_inverse() * target - (L.hj - parent_p)
		var d := vt.length()
		var Lc := Lv.rotated(c)
		var qa := Lv.length_squared()
		var qb := 2.0 * U.dot(Lc)
		var qc := U.length_squared() - d * d
		var s := (-qb + sqrt(max(0.0, qb * qb - 4.0 * qa * qc))) / (2.0 * qa)
		var th := vt.angle() - (U + Lc * s).angle()
		var base := "%s/Leg%s" % [leg_parent(L), L.id]
		o[base + ":rotation"] = U.angle() + th
		o[base + "/Paw%s:rotation" % L.id] = Lv.angle() - U.angle() + c
		o[base + "/Paw%s:scale" % L.id] = Vector2(s, 1.0)
	var lag := TAU * cyc * 2.0
	var tt := TAU * t / IDLE_LEN
	o["Hip/Tail1:rotation"] = walk * 0.06 * sin(lag) + it * 0.04 * sin(tt)
	o["Hip/Tail1/Tail2:rotation"] = walk * 0.08 * sin(lag - 0.9) + it * 0.05 * sin(tt - 0.7)
	o["Hip/Tail1/Tail2/Tail3:rotation"] = walk * 0.11 * sin(lag - 1.8) + it * 0.07 * sin(tt - 1.4)
	o["Hip/Chest/Neck:rotation"] = walk * 0.005 * sin(TAU * (cyc * 2.0 - 0.25)) - chest_rot * 0.3
	o["Hip/Chest/Neck/Head:rotation"] = walk * 0.006 * sin(TAU * (cyc * 2.0 - 0.15)) + it * 0.02 * sin(tt + 1.0)
	o["Hip/Chest/Neck/Head:position"] = HEAD_P - NECK_P + Vector2(0, -bob * 0.2)
	# ears: lag a little behind the head bob; idle = a quick twitch now and then
	var tw := 0.0
	var ph := fmod(t, IDLE_LEN)
	if ph > 3.4 and ph < 3.8:
		tw = sin(PI * (ph - 3.4) / 0.4)
	o["Hip/Chest/Neck/Head/EarL:rotation"] = walk * 0.03 * sin(TAU * (cyc * 2.0 - 0.35)) - it * 0.12 * tw
	o["Hip/Chest/Neck/Head/EarR:rotation"] = walk * 0.03 * sin(TAU * (cyc * 2.0 - 0.45)) + it * 0.04 * tw
	return o

func bone(name: String, pos: Vector2, rot: float, length: float, angle: float) -> Bone2D:
	var b := Bone2D.new()
	b.name = name
	b.position = pos
	b.rotation = rot
	b.set_autocalculate_length_and_angle(false)
	b.set_length(length)
	b.set_bone_angle(angle)
	b.rest = b.transform
	return b

func attach(parent: Node, child: Node, owner_node: Node) -> void:
	parent.add_child(child)
	child.owner = owner_node

func _init() -> void:
	var img := Image.load_from_file("res://art/cat.png")
	var W := img.get_width()
	var H := img.get_height()
	var nx := int(ceil(float(W) / CELL))
	var ny := int(ceil(float(H) / CELL))
	var vid := {}
	var verts := PackedVector2Array()
	var wts := []
	var tris := {"far": [], "body": [], "near": []}
	for j in ny:
		for i in nx:
			var found := false
			for y in range(max(0, j * CELL - 2), min(H, j * CELL + CELL + 2), 2):
				for x in range(max(0, i * CELL - 2), min(W, i * CELL + CELL + 2), 2):
					if img.get_pixel(x, y).a > 0.03:
						found = true
						break
				if found:
					break
			if not found:
				continue
			var ids := []
			for c in [[i, j], [i + 1, j], [i, j + 1], [i + 1, j + 1]]:
				var key: int = c[1] * (nx + 1) + c[0]
				if not vid.has(key):
					vid[key] = verts.size()
					var p := Vector2(min(c[0] * CELL, W), min(c[1] * CELL, H))
					verts.append(p)
					wts.append(weights(p))
				ids.append(vid[key])
			var g: String = weights(Vector2(i * CELL + CELL / 2.0, j * CELL + CELL / 2.0))["_group"]
			tris[g].append(PackedInt32Array([ids[0], ids[1], ids[2]]))
			tris[g].append(PackedInt32Array([ids[1], ids[3], ids[2]]))
	var n := verts.size()
	var colors := PackedColorArray()
	var bw := {}
	for k in wts[0].keys():
		if not str(k).begins_with("_"):
			bw[k] = PackedFloat32Array()
	for k in n:
		var w: Dictionary = wts[k]
		var t: float = 1.0 - 0.09 * w["_far"]
		colors.append(Color(1.0 - 0.6 * (1.0 - t), t, 1.0 - 1.4 * (1.0 - t)))
		for path in bw.keys():
			bw[path].append(w[path])
	# ---- skeleton ----
	var root := Node2D.new()
	root.name = "Cat"
	var skel := Skeleton2D.new()
	skel.name = "Skeleton"
	attach(root, skel, root)
	var hip := bone("Hip", HIP_P, 0.0, 300.0, 0.0)
	attach(skel, hip, root)
	var chest := bone("Chest", CHEST_P - HIP_P, 0.0, 50.0, (NECK_P - CHEST_P).angle())
	attach(hip, chest, root)
	var neck := bone("Neck", NECK_P - CHEST_P, 0.0, 45.0, (HEAD_P - NECK_P).angle())
	attach(chest, neck, root)
	var head := bone("Head", HEAD_P - NECK_P, 0.0, 180.0, -PI / 2.0)
	attach(neck, head, root)
	attach(head, bone("EarL", EARL_P - HEAD_P, 0.0, 110.0, (Vector2(530, 30) - EARL_P).angle()), root)
	attach(head, bone("EarR", EARR_P - HEAD_P, 0.0, 110.0, (Vector2(885, 15) - EARR_P).angle()), root)
	var t1 := bone("Tail1", T1_P - HIP_P, 0.0, (T2_P - T1_P).length(), (T2_P - T1_P).angle())
	attach(hip, t1, root)
	var t2 := bone("Tail2", T2_P - T1_P, 0.0, (T3_P - T2_P).length(), (T3_P - T2_P).angle())
	attach(t1, t2, root)
	attach(t2, bone("Tail3", T3_P - T2_P, 0.0, 70.0, deg_to_rad(-150.0)), root)
	for L in LEGS:
		var par: Bone2D = chest if L.front else hip
		var parent_p: Vector2 = CHEST_P if L.front else HIP_P
		var U: Vector2 = L.knee - L.hj
		var Lv: Vector2 = Vector2(L.cx, L.foot) - L.knee
		var up := bone("Leg" + L.id, L.hj - parent_p, U.angle(), U.length(), 0.0)
		attach(par, up, root)
		attach(up, bone("Paw" + L.id, Vector2(U.length(), 0), Lv.angle() - U.angle(), Lv.length(), 0.0), root)
	var tex: Texture2D = load("res://art/cat.png")
	for g in ["far", "body", "near"]:
		var poly := Polygon2D.new()
		poly.name = {"far": "FarLegs", "body": "Body", "near": "NearLegs"}[g]
		poly.texture = tex
		poly.polygon = verts
		poly.uv = verts
		poly.vertex_colors = colors
		poly.polygons = tris[g]
		attach(root, poly, root)
		poly.skeleton = poly.get_path_to(skel)
		for path in bw.keys():
			poly.add_bone(NodePath(path), bw[path])
	var face := Node2D.new()
	face.name = "Face"
	face.set_script(load("res://face.gd"))
	face.position = -HEAD_P
	face.z_index = 1
	attach(head, face, root)
	# ---- animations ----
	var lib := AnimationLibrary.new()
	lib.add_animation("walk", bake(true))
	lib.add_animation("idle", bake(false))
	var ap := AnimationPlayer.new()
	ap.name = "Anim"
	attach(root, ap, root)
	ap.add_animation_library("", lib)
	ap.autoplay = "walk"
	var ps := PackedScene.new()
	ps.pack(root)
	var err := ResourceSaver.save(ps, "res://cat.tscn")
	print("cat.tscn saved err=%d verts=%d tris far=%d body=%d near=%d" % [err, n, tris.far.size(), tris.body.size(), tris.near.size()])
	quit()

func bake(walking: bool) -> Animation:
	var a := Animation.new()
	var length := PERIOD if walking else IDLE_LEN
	a.length = length
	a.loop_mode = Animation.LOOP_LINEAR
	var keys := KEYS if walking else 52
	var tr := {}
	for k in keys:
		var time := length * k / keys
		var P := pose(float(k) / keys, time, 1.0 if walking else 0.0)
		for prop in P.keys():
			if not tr.has(prop):
				var i := a.add_track(Animation.TYPE_VALUE)
				a.track_set_path(i, NodePath("Skeleton/" + prop))
				a.track_set_interpolation_type(i, Animation.INTERPOLATION_LINEAR)
				a.track_set_interpolation_loop_wrap(i, true)
				tr[prop] = i
			a.track_insert_key(tr[prop], time, P[prop])
	return a
