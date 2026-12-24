extends "res://tools/build_cat.gd"
## 定版走路（walk-v1）换画风：骨架、脚步、节奏全部用 build_cat.gd 的，只换图 → res://cat_soft.tscn
## 图先用 render_soft_layers.gd 生成并 --import。

var origin := Vector2(60, 90)       # picture pixel (0,0) = cat coordinate -origin
var art_dir := "res://art/soft/"
var out_path := "res://cat_soft.tscn"
const TEX_SCALE := 1.5
## where the paws are in the new picture: [middle, half width]. The leg bones move along with them, step size and timing stay.
const PAWS := {"HN": [157.0, 106.0], "HF": [329.0, 82.0], "FN": [582.0, 132.0], "FF": [750.0, 88.0]}
const FOOT := {"HN": 861.0, "HF": 835.0, "FN": 888.0, "FF": 872.0}

func build() -> void:
	build_rig()

## the leg bones move to where the paws are in this picture
func fit_legs() -> void:
	for L in LEGS:
		var dx: float = PAWS[L.id][0] - L.cx
		L.cx = PAWS[L.id][0]
		L.hw = PAWS[L.id][1]
		L.foot = FOOT[L.id]
		L.j1.x += dx * 0.5
		L.j2.x += dx
		if L.id == "FF":
			L.curl = 0.35
			L.wrist_band = 45.0
		if L.id == "FN":
			L.jy = 695.0
			L.jyl = 695.0
			L.curl = 0.28          # the paw is a third wider than the old one: the same flick (0.5) folds its outline
			L.wrist_band = 60.0
			L.band = 120.0          # shorter, rounder legs: bend over a longer stretch, or the outline gets a step
			L.skin_x1 = 760.0

func belly_line() -> PackedVector2Array:
	return PackedVector2Array(CurveArt.BELLY_PTS)

## how much the top of a far leg stays with the body: it swings fully from 125 px below the belly line down
func far_pin(by: float, y: float) -> float:
	return 1.0 - sstep(by - 20.0, by + 125.0, y)

func build_rig() -> void:
	fit_legs()
	var root := Node2D.new()
	root.name = "Cat"
	var skel := make_skeleton(root)
	var paths := []
	for k in weights(Vector2.ZERO).keys():
		if not str(k).begins_with("_"):
			paths.append(k)
	var belly := belly_line()
	# back to front: tail, far legs, body, near legs
	_mesh(root, skel, "Tail", "tail", paths, func(p: Vector2) -> Dictionary: return tail_weights(p), "")
	for L in LEGS:
		if L.far:
			_mesh(root, skel, "Far" + L.id, "far", paths, _far_weights.bind(L, belly), L.id)
	_mesh(root, skel, "Body", "body", paths, weights, "body")
	_mesh(root, skel, "NearLegs", "body", paths, weights, "near")
	var face := Node2D.new()
	face.name = "Face"
	face.set_script(load("res://soft_face.gd"))
	face.position = CurveCat.NOSE - HEAD_P
	face.z_index = 1
	attach(skel.get_node("Hip/Spine/Chest/Neck/Head"), face, root)
	make_anims(root)
	var ps := PackedScene.new()
	ps.pack(root)
	print("%s saved err=%d ik_miss=%.2f" % [out_path, ResourceSaver.save(ps, out_path), ik_miss])
	quit()

func _far_weights(p: Vector2, L: Dictionary, belly: PackedVector2Array) -> Dictionary:
	var by := poly_y(Array(belly), p.x)
	var pin := far_pin(by, p.y)
	var w := {}
	leg_split(w, L, p.y, 1.0 - pin)
	w[leg_parent(L)] = pin
	return w

func _mesh(root: Node2D, skel: Skeleton2D, name: String, art: String, paths: Array, wf: Callable, part: String) -> void:
	var img := Image.load_from_file(art_dir + art + ".png")
	var verts := PackedVector2Array()
	var ws := []
	var tris := []
	var vid := {}
	var nx := int(ceil(img.get_width() / TEX_SCALE / CELL))
	var ny := int(ceil(img.get_height() / TEX_SCALE / CELL))
	for j in ny:
		for i in nx:
			var mid := Vector2(i + 0.5, j + 0.5) * CELL - origin
			if part in ["HF", "FF"] and (mid.x < 535.0) != (part == "HF"):
				continue
			if part in ["body", "near"] and (weights(mid)["_group"] == "near") != (part == "near"):
				continue
			var r := Rect2i(Vector2i(Vector2(i, j) * CELL * TEX_SCALE), Vector2i.ONE * int(CELL * TEX_SCALE)).grow(2).intersection(Rect2i(Vector2i.ZERO, img.get_size()))
			if img.get_region(r).get_used_rect().size == Vector2i.ZERO:
				continue
			var ids := []
			for c in [[i, j], [i + 1, j], [i, j + 1], [i + 1, j + 1]]:
				var key: int = c[1] * (nx + 1) + c[0]
				if not vid.has(key):
					vid[key] = verts.size()
					var p := Vector2(c[0], c[1]) * CELL - origin
					verts.append(p)
					ws.append(wf.call(p))
				ids.append(vid[key])
			tris.append(PackedInt32Array([ids[0], ids[1], ids[2]]))
			tris.append(PackedInt32Array([ids[1], ids[3], ids[2]]))
	var poly := Polygon2D.new()
	poly.name = name
	poly.texture = load(art_dir + art + ".png")
	poly.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	poly.polygon = verts
	var uv := PackedVector2Array()
	for p in verts:
		uv.append((p + origin) * TEX_SCALE)
	poly.uv = uv
	poly.polygons = tris
	attach(root, poly, root)
	poly.skeleton = poly.get_path_to(skel)
	for path in paths:
		var a := PackedFloat32Array()
		for w in ws:
			a.append(w.get(path, 0.0))
		poly.add_bone(NodePath(path), a)
