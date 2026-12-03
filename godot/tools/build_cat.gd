extends SceneTree
## Builds res://cat.tscn from res://art/cat.png:
##   Skeleton2D (Root -> 4 legs, Tail, Head) + 3 skinned Polygon2D layers (far legs, body, near legs)
##   + AnimationPlayer with baked "walk" and "idle" (feet stay planted: one-bone IK with stretch).
## Run:  godot --headless --path godot --script res://tools/build_cat.gd
## After this, the scene can be opened and tweaked in the Godot editor (bones, weights, keys).

const CELL := 12
const LEGS := [
	{"name": "LegHN", "cx": 128.0, "hw": 66.0, "foot": 861.0, "far": false, "phase": 0.0},
	{"name": "LegHF", "cx": 322.0, "hw": 67.0, "foot": 855.0, "far": true, "phase": 0.5},
	{"name": "LegFN", "cx": 553.0, "hw": 79.0, "foot": 885.0, "far": false, "phase": 0.25},
	{"name": "LegFF", "cx": 740.0, "hw": 81.0, "foot": 873.0, "far": true, "phase": 0.75},
]
const PIVOT_Y := 650.0
const BLEND_A := 690.0
const BLEND_B := 742.0
const ROOT_P := Vector2(450, 600)
const TAIL_P := Vector2(150, 320)
const HEAD_P := Vector2(640, 520)
const STRIDE := 84.0
const DUTY := 0.6
const PERIOD := 0.9
const LIFT := 22.0
const KEYS := 36
const IDLE_LEN := 5.2

var TAIL_POLY := PackedVector2Array([Vector2(-20, 130), Vector2(195, 130), Vector2(195, 285), Vector2(160, 318), Vector2(60, 318), Vector2(-20, 300)])
var HEAD_POLY := PackedVector2Array([Vector2(410, -20), Vector2(1010, -20), Vector2(1010, 545), Vector2(860, 548), Vector2(700, 535), Vector2(560, 522), Vector2(468, 455), Vector2(410, 335), Vector2(405, 215)])

func sstep(a: float, b: float, v: float) -> float:
	var t: float = clamp((v - a) / (b - a), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)

func region_w(poly: PackedVector2Array, p: Vector2, band: float) -> float:
	if Geometry2D.is_point_in_polygon(p, poly):
		return 1.0
	var d := 1e9
	for i in poly.size():
		var a := poly[i]
		var b := poly[(i + 1) % poly.size()]
		d = min(d, p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b)))
	return 1.0 - sstep(0.0, band, d)

func weights(p: Vector2) -> Dictionary:
	var legs := [0.0, 0.0, 0.0, 0.0]
	var wy := sstep(BLEND_A, BLEND_B, p.y)
	if wy > 0.0:
		var sum := 0.0
		for i in 4:
			var d: float = abs(p.x - LEGS[i].cx) - LEGS[i].hw
			legs[i] = 1.0 if d <= 0.0 else clamp(1.0 - d / 28.0, 0.0, 1.0)
			sum += legs[i]
		for i in 4:
			if sum > 1.0:
				legs[i] /= sum
			legs[i] *= wy
	var tail := region_w(TAIL_POLY, p, 30.0)
	var head := region_w(HEAD_POLY, p, 40.0) * (1.0 - tail)
	var legsum: float = legs[0] + legs[1] + legs[2] + legs[3]
	head *= (1.0 - legsum)
	return {"legs": legs, "tail": tail, "head": head}

func foot_offset(ph: float) -> Vector2:
	if ph < DUTY:
		return Vector2(STRIDE / 2.0 - STRIDE * (ph / DUTY), 0.0)
	var u := (ph - DUTY) / (1.0 - DUTY)
	var e := 2.0 * u * u if u < 0.5 else 1.0 - 2.0 * (1.0 - u) * (1.0 - u)
	return Vector2(-STRIDE / 2.0 + STRIDE * e, LIFT * sin(PI * u))

## Bone poses for one moment. walk=1 walking (cyc = cycle 0..1), walk=0 idle (t = seconds).
func pose(cyc: float, t: float, walk: float) -> Dictionary:
	var bob := -5.0 * walk * cos(4.0 * PI * (cyc - 0.1)) - (1.0 - walk) * 2.5 * sin(TAU * t / 2.6)
	var pitch := walk * 0.012 * sin(TAU * (cyc - 0.3))
	var root_xf := Transform2D(pitch, ROOT_P + Vector2(0, bob))
	var out := {"root_pos": ROOT_P + Vector2(0, bob), "root_rot": pitch}
	for L in LEGS:
		var off := foot_offset(fposmod(cyc + L.phase, 1.0)) * walk
		var target := Vector2(L.cx + off.x, L.foot - off.y)
		var q: Vector2 = root_xf.affine_inverse() * target
		var v: Vector2 = q - (Vector2(L.cx, PIVOT_Y) - ROOT_P)
		out[L.name] = {"rot": atan2(v.y, v.x), "sx": v.length() / (L.foot - PIVOT_Y)}
	out["tail_rot"] = walk * 0.10 * sin(TAU * cyc * 2.0) + (1.0 - walk) * 0.06 * sin(TAU * t / IDLE_LEN)
	out["head_rot"] = walk * 0.018 * sin(TAU * (cyc * 2.0 - 0.2)) + (1.0 - walk) * 0.02 * sin(TAU * t / IDLE_LEN + 1.0)
	out["head_pos"] = HEAD_P - ROOT_P + Vector2(0, -bob * 0.45)
	return out

func make_bone(name: String, pos: Vector2, rot: float, length: float) -> Bone2D:
	var b := Bone2D.new()
	b.name = name
	b.position = pos
	b.rotation = rot
	b.set_autocalculate_length_and_angle(false)
	b.set_length(length)
	b.set_bone_angle(0.0)
	b.rest = b.transform
	return b

func _init() -> void:
	var img := Image.load_from_file("res://art/cat.png")
	var W := img.get_width()
	var H := img.get_height()
	var nx := int(ceil(float(W) / CELL))
	var ny := int(ceil(float(H) / CELL))
	# ---- mesh ----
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
			var wc := weights(Vector2(i * CELL + CELL / 2.0, j * CELL + CELL / 2.0))
			var best := -1
			var bv := 0.5
			for k in 4:
				if wc.legs[k] > bv:
					bv = wc.legs[k]
					best = k
			var g: String = "body" if best < 0 else ("far" if LEGS[best].far else "near")
			tris[g].append(PackedInt32Array([ids[0], ids[1], ids[2]]))
			tris[g].append(PackedInt32Array([ids[1], ids[3], ids[2]]))
	var n := verts.size()
	var colors := PackedColorArray()
	var bw := {"Root": PackedFloat32Array(), "Root/Tail": PackedFloat32Array(), "Root/Head": PackedFloat32Array()}
	for L in LEGS:
		bw["Root/" + L.name] = PackedFloat32Array()
	for k in n:
		var w: Dictionary = wts[k]
		var t: float = 1.0 - 0.09 * (w.legs[1] + w.legs[3])
		colors.append(Color(1.0 - 0.6 * (1.0 - t), t, 1.0 - 1.4 * (1.0 - t)))
		var rest: float = 1.0 - w.tail - w.head
		for i in 4:
			bw["Root/" + LEGS[i].name].append(w.legs[i])
			rest -= w.legs[i]
		bw["Root/Tail"].append(w.tail)
		bw["Root/Head"].append(w.head)
		bw["Root"].append(max(0.0, rest))
	# ---- nodes ----
	var root := Node2D.new()
	root.name = "Cat"
	var skel := Skeleton2D.new()
	skel.name = "Skeleton"
	root.add_child(skel)
	skel.owner = root
	var rb := make_bone("Root", ROOT_P, 0.0, 80.0)
	skel.add_child(rb)
	rb.owner = root
	for L in LEGS:
		var b := make_bone(L.name, Vector2(L.cx, PIVOT_Y) - ROOT_P, PI / 2.0, L.foot - PIVOT_Y)
		rb.add_child(b)
		b.owner = root
	var tb := make_bone("Tail", TAIL_P - ROOT_P, 0.0, 120.0)
	rb.add_child(tb)
	tb.owner = root
	var hb := make_bone("Head", HEAD_P - ROOT_P, 0.0, 200.0)
	rb.add_child(hb)
	hb.owner = root
	var tex: Texture2D = load("res://art/cat.png")
	for g in ["far", "body", "near"]:
		var poly := Polygon2D.new()
		poly.name = {"far": "FarLegs", "body": "Body", "near": "NearLegs"}[g]
		poly.texture = tex
		poly.polygon = verts
		poly.uv = verts
		poly.vertex_colors = colors
		poly.polygons = tris[g]
		poly.internal_vertex_count = 0
		root.add_child(poly)
		poly.owner = root
		poly.skeleton = poly.get_path_to(skel)
		for path in bw.keys():
			poly.add_bone(NodePath(path), bw[path])
	var face := Node2D.new()
	face.name = "Face"
	face.set_script(load("res://face.gd"))
	face.position = -HEAD_P
	face.z_index = 1
	hb.add_child(face)
	face.owner = root
	# ---- animations ----
	var lib := AnimationLibrary.new()
	lib.add_animation("walk", bake(true))
	lib.add_animation("idle", bake(false))
	var ap := AnimationPlayer.new()
	ap.name = "Anim"
	root.add_child(ap)
	ap.owner = root
	ap.add_animation_library("", lib)
	ap.autoplay = "walk"
	var ps := PackedScene.new()
	var err := ps.pack(root)
	if err != OK:
		push_error("pack failed %d" % err)
	err = ResourceSaver.save(ps, "res://cat.tscn")
	print("cat.tscn saved err=%d verts=%d tris far=%d body=%d near=%d" % [err, n, tris.far.size(), tris.body.size(), tris.near.size()])
	quit()

func bake(walking: bool) -> Animation:
	var a := Animation.new()
	var length := PERIOD if walking else IDLE_LEN
	a.length = length
	a.loop_mode = Animation.LOOP_LINEAR
	var tr := {}
	var paths := ["Skeleton/Root:position", "Skeleton/Root:rotation", "Skeleton/Root/Tail:rotation",
		"Skeleton/Root/Head:rotation", "Skeleton/Root/Head:position"]
	for L in LEGS:
		paths.append("Skeleton/Root/%s:rotation" % L.name)
		paths.append("Skeleton/Root/%s:scale" % L.name)
	for p in paths:
		var i := a.add_track(Animation.TYPE_VALUE)
		a.track_set_path(i, NodePath(p))
		a.track_set_interpolation_type(i, Animation.INTERPOLATION_LINEAR)
		a.track_set_interpolation_loop_wrap(i, true)
		a.value_track_set_update_mode(i, Animation.UPDATE_CONTINUOUS)
		tr[p] = i
	var keys := KEYS if walking else 52
	for k in keys:
		var time := length * k / keys
		var P := pose(float(k) / keys, time, 1.0 if walking else 0.0)
		a.track_insert_key(tr["Skeleton/Root:position"], time, P.root_pos)
		a.track_insert_key(tr["Skeleton/Root:rotation"], time, P.root_rot)
		a.track_insert_key(tr["Skeleton/Root/Tail:rotation"], time, P.tail_rot)
		a.track_insert_key(tr["Skeleton/Root/Head:rotation"], time, P.head_rot)
		a.track_insert_key(tr["Skeleton/Root/Head:position"], time, P.head_pos)
		for L in LEGS:
			a.track_insert_key(tr["Skeleton/Root/%s:rotation" % L.name], time, P[L.name].rot)
			a.track_insert_key(tr["Skeleton/Root/%s:scale" % L.name], time, Vector2(P[L.name].sx, 1.0))
	return a
