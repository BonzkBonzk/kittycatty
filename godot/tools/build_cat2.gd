extends SceneTree
## Builds res://cat2.tscn: the approved walking cat (art/cat.png, the round short-legged one),
## cut into parts so it can do big actions (stretch, bow, sit) without its body being dragged:
##   body  = cat.png with the four legs taken off below the belly line; where a near leg was, a new
##           belly outline is painted (the cat's own stroke, copied from its real belly line) and the
##           leg outlines that ran up into the body are filled with fur
##   legs  = four own pictures. Near legs (in front of the body): their top blends into the body and
##           is pinned to the hip / chest, so the junction never opens. Far legs (behind the body):
##           their top is drawn extra long, hidden behind the belly.
## Head, ears and tail are skinned in the body mesh like in the walk rig. Face = sit_face.gd (the
## walk cat's face with lid / yawn / tear expressions), at the walk cat's nose.
## Coordinates = cat.png pixels. Layers back to front: far legs - body - near legs - face.
## Run: godot --headless --path godot --script res://tools/build_cat2.gd

const CELL := 12
const SRC := "res://art/cat.png"
const OUT_DIR := "res://art/cat2/"
## same skeleton as the walk rig (build_cat.gd): p = hip / shoulder, j1 = knee / elbow, j2 = hock / wrist,
## paw end = (cx, foot). zone = columns of the picture that belong to this leg below the belly line.
const LEGS := [
	{"id": "HF", "far": true, "front": false, "cx": 322.0, "foot": 856.0,
		"p": Vector2(322, 485), "j1": Vector2(362, 632), "j2": Vector2(295, 750), "zone": [258, 462]},
	{"id": "FF", "far": true, "front": true, "cx": 754.0, "foot": 873.0,
		"p": Vector2(752, 560), "j1": Vector2(709, 673), "j2": Vector2(756, 790), "zone": [658, 850]},
	{"id": "HN", "far": false, "front": false, "cx": 128.0, "foot": 863.0,
		"p": Vector2(165, 490), "j1": Vector2(190, 640), "j2": Vector2(118, 755), "zone": [30, 258],
		"paint": [76.0, 262.0]},
	{"id": "FN", "far": false, "front": true, "cx": 553.0, "foot": 883.0,
		"p": Vector2(555, 545), "j1": Vector2(510, 660), "j2": Vector2(556, 795), "zone": [462, 658],
		"paint": [470.0, 650.0]},
]
## new medium cat (2026-12-08), same numbers as tools/build_cat.gd
const HIP_P := Vector2(233, 475)
const SPINE_P := Vector2(400, 521)
const CHEST_P := Vector2(568, 540)
const NECK_P := Vector2(735, 525)
const HEAD_P := Vector2(768, 365)
const NOSE_P := Vector2(786, 374)
const EARL_P := Vector2(615, 160)
const EARL_TIP := Vector2(578, 40)
const EARR_P := Vector2(870, 140)
const EARR_TIP := Vector2(897, 22)
const T1_P := Vector2(165, 360)
const T2_P := Vector2(108, 300)
const T3_P := Vector2(88, 215)
const GROUND := 885.0
## the belly line (bottom of the body without legs), left to right. Over the far legs it is the
## cat's real belly line; under the near legs it is new (painted).
const BELLY := [Vector2(20, 705), Vector2(76, 708), Vector2(150, 735), Vector2(240, 712), Vector2(262, 700),
	Vector2(330, 719), Vector2(400, 726), Vector2(440, 725), Vector2(470, 718), Vector2(548, 728), Vector2(624, 730),
	Vector2(680, 724), Vector2(710, 717), Vector2(740, 702), Vector2(770, 676), Vector2(800, 667), Vector2(860, 615)]
## near legs: the part above the belly line that goes with the leg (thigh / upper foreleg outlines),
## pinned to the body at the top
const THIGH := [Vector2(40, 430), Vector2(270, 430), Vector2(360, 588), Vector2(360, 660), Vector2(262, 705), Vector2(172, 765), Vector2(40, 765)]
const ARM := [Vector2(440, 610), Vector2(655, 610), Vector2(655, 765), Vector2(440, 765)]
const FEATHER_HN := [0, 1, 2]   # THIGH edges inside the body (top, front slope, front side)
const FEATHER_FN := [0, 1, 3]   # ARM edges inside the body (top, right, left)
const SAMPLE_X := [300, 445]   # stretch of the real belly line copied for the painted ones

var TAIL_POLY := PackedVector2Array([Vector2(-20, 170), Vector2(215, 170), Vector2(215, 310), Vector2(180, 345), Vector2(70, 345), Vector2(-20, 325)])
var HEAD_POLY := PackedVector2Array([Vector2(410, -20), Vector2(1010, -20), Vector2(1010, 545), Vector2(860, 548), Vector2(700, 535), Vector2(560, 522), Vector2(468, 455), Vector2(410, 335), Vector2(405, 215)])
var EARL_POLY := PackedVector2Array([Vector2(515, 175), Vector2(530, 15), Vector2(595, 5), Vector2(690, 110)])
var EARR_POLY := PackedVector2Array([Vector2(800, 100), Vector2(880, -5), Vector2(935, -5), Vector2(950, 175)])

func sstep(a: float, b: float, v: float) -> float:
	var t: float = clamp((v - a) / (b - a), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)

func is_stroke(c: Color) -> bool:
	return c.a > 0.3 and c.r - c.b > 0.3 and c.g < 0.8

## far legs: cut right under the real belly outline (found in the picture), so the whole stroke stays
## on the body and none of it moves with the leg
var far_cut := {}

func find_far_cut(img: Image) -> void:
	for L in LEGS:
		if not L.far:
			continue
		var raw := {}
		for x in range(L.zone[0], L.zone[1]):
			var by := line_y(x)
			var bottom := -1
			for y in range(int(by) - 14, int(by) + 22):
				if is_stroke(img.get_pixel(x, y)):
					bottom = y
				elif bottom >= 0 and y - bottom > 3:
					break
			raw[x] = bottom if bottom >= 0 else int(by)
		for x in raw.keys():
			var win := []
			for k in range(x - 4, x + 5):
				if raw.has(k):
					win.append(raw[k])
			win.sort()
			far_cut[x] = float(win[win.size() / 2]) + 2.0

func belly_y(x: float) -> float:
	if far_cut.has(int(x)):
		return far_cut[int(x)]
	return line_y(x)

func line_y(x: float) -> float:
	for i in BELLY.size() - 1:
		if x <= BELLY[i + 1].x:
			var a: Vector2 = BELLY[i]
			var b: Vector2 = BELLY[i + 1]
			return lerp(a.y, b.y, clamp((x - a.x) / (b.x - a.x), 0.0, 1.0))
	return BELLY[BELLY.size() - 1].y

func region_w(poly: PackedVector2Array, p: Vector2, band: float) -> float:
	if Geometry2D.is_point_in_polygon(p, poly):
		return 1.0
	var d := 1e9
	for i in poly.size():
		d = min(d, p.distance_to(Geometry2D.get_closest_point_to_segment(p, poly[i], poly[(i + 1) % poly.size()])))
	return 1.0 - sstep(0.0, band, d)

func leg_of(x: float) -> Dictionary:
	for L in LEGS:
		if x >= L.zone[0] and x < L.zone[1]:
			return L
	return {}

func top_poly(L: Dictionary) -> PackedVector2Array:
	return PackedVector2Array(THIGH if L.id == "HN" else ARM)

# ---------------- textures ----------------
## per column of the sample: centre of the belly stroke
func sample_strip(img: Image) -> Dictionary:
	var cy := {}
	for x in range(SAMPLE_X[0], SAMPLE_X[1]):
		var s := 0.0
		var n := 0.0
		var by := line_y(x)
		for y in range(int(by) - 22, int(by) + 22):
			if is_stroke(img.get_pixel(x, y)):
				s += y
				n += 1.0
		cy[x] = s / n if n > 0.0 else by
	return cy

## fills the masked pixels from the fur around them (grows in from the edge of the hole, then
## smooths), so the fill keeps the fur's gentle shading instead of a flat patch
func inpaint(img: Image, mask: Array[Vector2i]) -> void:
	var hole := {}
	for q in mask:
		hole[q] = true
	var todo := mask.duplicate()
	while not todo.is_empty():
		var done := {}
		var left: Array[Vector2i] = []
		for q in todo:
			var s := Color(0, 0, 0, 0)
			var n := 0
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					var r: Vector2i = q + Vector2i(dx, dy)
					if (dx != 0 or dy != 0) and not hole.has(r):
						var c := img.get_pixelv(r)
						if c.a > 0.99:
							s += c
							n += 1
			if n > 0:
				done[q] = s / float(n)
			else:
				left.append(q)
		if done.is_empty():
			break
		for q in done.keys():
			img.set_pixelv(q, done[q])
			hole.erase(q)
		todo = left
	for _pass in 4:
		var nc := {}
		for q in mask:
			var s := Color(0, 0, 0, 0)
			for dy in range(-2, 3):
				for dx in range(-2, 3):
					s += img.get_pixelv(q + Vector2i(dx, dy))
			nc[q] = s / 25.0
		for q in mask:
			var c: Color = nc[q]
			c.a = 1.0
			img.set_pixelv(q, c)

## clear pixels next to paint take the paint's colour (still clear), so smooth scaling doesn't mix
## black into the edges (thin grey lines along every cut)
func bleed(img: Image) -> void:
	var W := img.get_width()
	var H := img.get_height()
	for _pass in 2:
		var src := img.duplicate() as Image
		for y in H:
			for x in W:
				if src.get_pixel(x, y).a > 0.0:
					continue
				var s := Color(0, 0, 0, 0)
				var n := 0.0
				for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					var q: Vector2i = Vector2i(x, y) + d
					if q.x < 0 or q.y < 0 or q.x >= W or q.y >= H:
						continue
					var c := src.get_pixelv(q)
					if c.a > 0.0:
						s += Color(c.r, c.g, c.b, 1.0)
						n += 1.0
				if n > 0.0:
					img.set_pixel(x, y, Color(s.r / n, s.g / n, s.b / n, 0.0))
		# mark this ring as painted for the next pass (alpha stays 0 in the end)
		for y in H:
			for x in W:
				var c := img.get_pixel(x, y)
				if c.a == 0.0 and (c.r > 0.0 or c.g > 0.0 or c.b > 0.0) and src.get_pixel(x, y).a == 0.0:
					img.set_pixel(x, y, Color(c.r, c.g, c.b, 1.0 / 255.0))
	for y in H:
		for x in W:
			var c := img.get_pixel(x, y)
			if c.a <= 1.5 / 255.0 and c.a > 0.0:
				img.set_pixel(x, y, Color(c.r, c.g, c.b, 0.0))

func make_textures(img: Image) -> Dictionary:
	var W := img.get_width()
	var H := img.get_height()
	var body := img.duplicate() as Image
	var legs := {}
	for L in LEGS:
		legs[L.id] = Image.create(W, H, false, Image.FORMAT_RGBA8)
	# 1. split below the belly line; near legs also take their blended top (above the line)
	for x in W:
		var L := leg_of(x)
		var by := belly_y(x)
		for y in H:
			var c := img.get_pixel(x, y)
			if c.a < 0.01:
				continue
			var p := Vector2(x, y)
			if y > by + (1.0 if not L.is_empty() and L.far else 0.0):
				body.set_pixel(x, y, Color(c.r, c.g, c.b, 0.0))
				if not L.is_empty():
					legs[L.id].set_pixel(x, y, c)
				continue
			for N in LEGS:
				if N.far or not Geometry2D.is_point_in_polygon(p, top_poly(N)):
					continue
				# fade out toward the region's edges that lie inside the body (no seam in the fur)
				var poly := top_poly(N)
				var d := INF
				for e in (FEATHER_HN if N.id == "HN" else FEATHER_FN):
					d = min(d, p.distance_to(Geometry2D.get_closest_point_to_segment(p, poly[e], poly[(e + 1) % poly.size()])))
				var k := sstep(0.0, 34.0, d)
				legs[N.id].set_pixel(x, y, Color(c.r, c.g, c.b, c.a * k))
	# 2. far legs: tops extended up behind the belly (copies of a row just under the belly line)
	for L in LEGS:
		if not L.far:
			continue
		var im: Image = legs[L.id]
		for x in range(L.zone[0], L.zone[1]):
			var by := int(belly_y(x))
			var src := im.get_pixel(x, min(by + 18, H - 1))
			if src.a < 0.5:
				continue
			# outline columns: extend with the fur beside them (the leg's top has no outline; it just goes into the body)
			var dx := 1
			while is_stroke(src) and dx < 30:
				for xx in [x - dx, x + dx]:
					var s2 := im.get_pixel(clamp(xx, 0, W - 1), min(by + 18, H - 1))
					if s2.a > 0.9 and not is_stroke(s2):
						src = s2
						break
				dx += 1
			for y in range(by - 70, by + 1):
				if body.get_pixel(x, y).a > 0.95:
					im.set_pixel(x, y, src)
	# 3. body: outlines of the near legs that ran up into the body -> fur (strokes away from the outside)
	var fill := Color(0, 0, 0, 0)
	var nf := 0
	for y in range(450, 650, 3):
		for x in range(250, 600, 3):
			var c := body.get_pixel(x, y)
			if c.a > 0.99 and not is_stroke(c):
				fill += c
				nf += 1
	fill /= float(nf)
	fill.a = 1.0
	var cleaned := 0
	var src_body := body.duplicate() as Image
	var mask: Array[Vector2i] = []
	for L in LEGS:
		if L.far:
			continue
		var poly := top_poly(L)
		for y in H:
			for x in W:
				var p := Vector2(x, y)
				if y > belly_y(x) - 13.0 or not Geometry2D.is_point_in_polygon(p, poly):
					continue
				var c := src_body.get_pixel(x, y)
				if not (c.a > 0.2 and c.r - c.b > 0.15):
					continue
				# keep the real outer outline (near the transparent outside)
				var near_out := false
				for d in [Vector2(-18, 0), Vector2(18, 0), Vector2(0, -18), Vector2(-13, -13), Vector2(13, -13)]:
					var q: Vector2 = p + d
					if q.x < 0 or q.x >= W or src_body.get_pixel(int(q.x), int(q.y)).a < 0.1:
						near_out = true
						break
				if near_out:
					continue
				mask.append(Vector2i(x, y))
	inpaint(body, mask)
	cleaned = mask.size()
	# 4. paint the new belly outline under each near leg, copying the real belly stroke
	var cy := sample_strip(img)
	var slen: int = SAMPLE_X[1] - SAMPLE_X[0]
	for L in LEGS:
		if not L.has("paint"):
			continue
		var x0: float = L.paint[0]
		var x1: float = L.paint[1]
		var s := 0.0
		var prev := Vector2(x0, belly_y(x0))
		for xi in range(int(x0), int(x1) + 1):
			var cur := Vector2(xi, belly_y(xi))
			s += cur.distance_to(prev)
			prev = cur
			var su: int = SAMPLE_X[0] + int(s) % slen
			# ends: blend into the real outline over 12 px
			var edge: float = min(sstep(x0, x0 + 12.0, xi), sstep(x1, x1 - 12.0, xi))
			for v in range(-16, 17):
				var y := int(round(cur.y)) + v
				var sc := img.get_pixel(su, int(round(cy[su])) + v)
				var bc := body.get_pixel(xi, y)
				var out := bc
				if v <= 0 and bc.a < 0.99:
					out = fill   # inside the new outline: solid fur
				if is_stroke(sc):
					var st := Color(sc.r, sc.g, sc.b, 1.0)
					out = out.lerp(st, sc.a) if out.a > 0.0 else Color(sc.r, sc.g, sc.b, sc.a)
				body.set_pixel(xi, y, bc.lerp(out, edge) if bc.a > 0.0 else out)
	bleed(body)
	for L in LEGS:
		bleed(legs[L.id])
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	body.save_png(OUT_DIR + "body.png")
	for L in LEGS:
		legs[L.id].save_png(OUT_DIR + "leg_%s.png" % L.id)
	print("textures: %d body stroke px filled" % cleaned)
	var out := {"body": body}
	for L in LEGS:
		out["leg_" + L.id] = legs[L.id]
	return out

# ---------------- skeleton & skin ----------------
func leg_pts(L: Dictionary) -> Array:
	return [L.p, L.j1, L.j2, Vector2(L.cx, L.foot)]

func leg_parent(L: Dictionary) -> String:
	return "Hip/Spine/Chest" if L.front else "Hip"

func seg_path(L: Dictionary, s: int) -> String:
	var b := "%s/Leg%s" % [leg_parent(L), L.id]
	if s >= 1:
		b += "/Shin" + L.id
	if s >= 2:
		b += "/Paw" + L.id
	return b

const HEAD_PATH := "Hip/Spine/Chest/Neck/Head"

func body_weights(p: Vector2) -> Dictionary:
	var w := {}
	var tail := region_w(TAIL_POLY, p, 30.0)
	var t2 := sstep(325.0, 290.0, p.y)
	w["Hip/Tail1/Tail2"] = tail * t2
	w["Hip/Tail1"] = tail * (1.0 - t2)
	var head := region_w(HEAD_POLY, p, 60.0) * (1.0 - tail)
	var el := region_w(EARL_POLY, p, 30.0)
	var er := region_w(EARR_POLY, p, 30.0)
	w[HEAD_PATH + "/EarL"] = head * el
	w[HEAD_PATH + "/EarR"] = head * er * (1.0 - el)
	w[HEAD_PATH] = head * (1.0 - el) * (1.0 - er)
	var rest: float = max(0.0, 1.0 - tail - head)
	var cs := sstep(290.0, 380.0, p.x)
	var cc := sstep(460.0, 560.0, p.x)
	w["Hip"] = rest * (1.0 - cs)
	w["Hip/Spine"] = rest * (cs - cc)
	w["Hip/Spine/Chest"] = rest * cc
	return w

## leg weights: shin / paw below the knee / elbow; a near leg's top is pinned to the body bones
func leg_weights(p: Vector2, L: Dictionary) -> Dictionary:
	var w := {}
	var wp := sstep(L.j2.y - 25.0, L.j2.y + 25.0, p.y)
	var leg: float = 1.0
	if not L.far:
		var by := belly_y(p.x)
		# hind: the whole haunch turns with the thigh, pinned only at the top; fore: from the belly line
		leg = sstep(470.0, 640.0, p.y) if L.id == "HN" else sstep(by - 45.0, by + 25.0, p.y)
		var bw := body_weights(p)
		for k in bw.keys():
			w[k] = bw[k] * (1.0 - leg)
	var up: float = 1.0 - sstep(L.j1.y - 10.0, L.j1.y + 40.0, p.y)
	w[seg_path(L, 0)] = leg * up * (1.0 - wp)
	w[seg_path(L, 1)] = leg * (1.0 - up) * (1.0 - wp)
	w[seg_path(L, 2)] = leg * wp
	return w

func bone(name: String, pos: Vector2, length: float, angle: float) -> Bone2D:
	var b := Bone2D.new()
	b.name = name
	b.position = pos
	b.set_autocalculate_length_and_angle(false)
	b.set_length(max(length, 4.0))
	b.set_bone_angle(angle)
	b.rest = b.transform
	return b

func attach(parent: Node, child: Node, root: Node) -> void:
	parent.add_child(child)
	child.owner = root

var all_paths: Array = []

func make_mesh(root: Node, skel: Skeleton2D, name: String, img: Image, wfn: Callable, modulate: Color, tex_path: String) -> void:
	# the imported picture (run the build, --import, then the build again); a stand-in on the first run
	var tex: Texture2D = load(tex_path) if ResourceLoader.exists(tex_path) else ImageTexture.create_from_image(img)
	var W := img.get_width()
	var H := img.get_height()
	var nx := int(ceil(float(W) / CELL))
	var ny := int(ceil(float(H) / CELL))
	var vid := {}
	var verts := PackedVector2Array()
	var wts := []
	var tris := []
	for j in ny:
		for i in nx:
			var found := false
			for y in range(max(0, j * CELL - 2), min(H, j * CELL + CELL + 2), 2):
				for x in range(max(0, i * CELL - 2), min(W, i * CELL + CELL + 2), 2):
					if img.get_pixel(x, y).a > 0.02:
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
					var v := Vector2(c[0] * CELL, c[1] * CELL)
					verts.append(v)
					wts.append(wfn.call(v))
				ids.append(vid[key])
			tris.append(PackedInt32Array([ids[0], ids[1], ids[2]]))
			tris.append(PackedInt32Array([ids[1], ids[3], ids[2]]))
	var poly := Polygon2D.new()
	poly.name = name
	poly.texture = tex
	poly.polygon = verts
	poly.uv = verts
	poly.polygons = tris
	poly.color = modulate
	attach(root, poly, root)
	poly.skeleton = poly.get_path_to(skel)
	for path in all_paths:
		var arr := PackedFloat32Array()
		for w in wts:
			arr.append(w.get(path, 0.0))
		poly.add_bone(NodePath(path), arr)

# ---------------- posing ----------------
## A key: hip = Vector2 offset of the hip bone (or fs = where the near front shoulder goes, the hip is
## then worked out from the body turns), hr / sr / cr = hip / spine / chest turn, nr neck, hd head,
## t1 t2 tail, el er ears, lid / yawn / tear face, shake = trembling 0..1,
## legs: {id: [Vector2 paw offset (y up = lift), paw turn]}. Missing = rest.
const NUM_KEYS := ["hr", "sr", "cr", "nr", "hd", "t1", "t2", "el", "er", "lid", "yawn", "tear", "shake"]
const FACE_REST := {"lid": 0.0}

## hip offset that puts the near front shoulder at rest + fs, with these body turns
func hip_for(K: Dictionary) -> Vector2:
	var hr: float = K.get("hr", 0.0)
	var sr: float = K.get("sr", 0.0)
	var cr: float = K.get("cr", 0.0)
	var fn: Dictionary = LEGS[3]
	var rel: Vector2 = (SPINE_P - HIP_P).rotated(hr) + (CHEST_P - SPINE_P).rotated(hr + sr) + (fn.p - CHEST_P).rotated(hr + sr + cr)
	return fn.p + K.fs - rel - HIP_P

## keys carry on: each key keeps every value of the key before it unless it sets it again (so a planted
## paw stays where it was put); "rest": true starts again from the plain standing pose
func resolve(seq: Array) -> Array:
	var out := []
	var prev := {}
	for k in seq:
		var C: Dictionary = k[1]
		var K: Dictionary = {} if C.get("rest", false) else prev.duplicate(true)
		for f in C.keys():
			if f == "legs":
				var lg: Dictionary = K.get("legs", {}).duplicate()
				for id in C.legs.keys():
					lg[id] = C.legs[id]
				K["legs"] = lg
			elif f != "rest":
				K[f] = C[f]
		if C.has("hip"):
			K.erase("fs")
		if K.has("fs"):
			K["hip"] = hip_for(K)
		out.append([k[0], K])
		prev = K
	return out

func key_at(seq: Array, t: float) -> Dictionary:
	var a: Array = seq[0]
	var b: Array = seq[seq.size() - 1]
	for i in seq.size() - 1:
		if t >= seq[i][0] and t <= seq[i + 1][0]:
			a = seq[i]
			b = seq[i + 1]
			break
	var u := sstep(a[0], b[0], t) if b[0] > a[0] else 1.0
	var A: Dictionary = a[1]
	var B: Dictionary = b[1]
	var o := {}
	for k in NUM_KEYS:
		var r: float = FACE_REST.get(k, 0.0)
		o[k] = lerp(float(A.get(k, r)), float(B.get(k, r)), u)
	o["hip"] = (A.get("hip", Vector2.ZERO) as Vector2).lerp(B.get("hip", Vector2.ZERO), u)
	var legs := {}
	for L in LEGS:
		var la: Array = A.get("legs", {}).get(L.id, [Vector2.ZERO, 0.0])
		var lb: Array = B.get("legs", {}).get(L.id, [Vector2.ZERO, 0.0])
		legs[L.id] = [(la[0] as Vector2).lerp(lb[0], u), lerp(float(la[1]), float(lb[1]), u)]
	o["legs"] = legs
	return o

var ik_miss := {}
var ik_at := {}

func pose(K: Dictionary, t: float) -> Dictionary:
	var breath := -2.5 * sin(TAU * t / 2.6)
	var shake: float = K.shake * 0.012 * sin(TAU * t * 7.0)
	var hp: Vector2 = HIP_P + K.hip + Vector2(0, breath)
	var hr: float = K.hr + shake
	var hip := Transform2D(hr, hp)
	var spine := hip * Transform2D(K.sr, SPINE_P - HIP_P)
	var chest := spine * Transform2D(K.cr, CHEST_P - SPINE_P)
	var o := {"Hip:position": hp, "Hip:rotation": hr, "Hip/Spine:rotation": K.sr, "Hip/Spine/Chest:rotation": K.cr}
	for L in LEGS:
		var par: Transform2D = chest if L.front else hip
		var parent_p: Vector2 = CHEST_P if L.front else HIP_P
		var P := leg_pts(L)
		var rest := [(P[1] - P[0]).angle(), (P[2] - P[1]).angle(), (P[3] - P[2]).angle()]
		var l1: float = (P[1] - P[0]).length()
		var l2: float = (P[2] - P[1]).length()
		var l3: float = (P[3] - P[2]).length()
		var lg: Array = K.legs[L.id]
		# a turned paw rolls on its sole: lift the end so the toes / heel don't sink into the floor
		var end: Vector2 = P[3] + Vector2(lg[0].x, -lg[0].y - 25.0 * sin(min(abs(lg[1]), 1.2)))
		var a3: float = rest[2] + lg[1]
		var j2 := end - Vector2(l3, 0).rotated(a3)
		var pw: Vector2 = par * (P[0] - parent_p)
		var dv := j2 - pw
		var d := dv.length()
		if d - (l1 + l2) > ik_miss.get(L.id, -INF):
			ik_miss[L.id] = d - (l1 + l2)
			ik_at[L.id] = t
		d = clamp(d, abs(l1 - l2) + 0.5, l1 + l2 - 0.01)
		var bend: float = sign(wrapf(rest[0] - (P[2] - P[0]).angle(), -PI, PI))
		var a1: float = dv.angle() + bend * acos(clamp((l1 * l1 + d * d - l2 * l2) / (2.0 * l1 * d), -1.0, 1.0))
		var j1 := pw + Vector2(l1, 0).rotated(a1)
		var a2: float = (j2 - j1).angle()
		var pr: float = par.get_rotation()
		o[seg_path(L, 0) + ":rotation"] = rest[0] + wrapf(a1 - pr - rest[0], -PI, PI)
		o[seg_path(L, 1) + ":rotation"] = (rest[1] - rest[0]) + wrapf(a2 - a1 - (rest[1] - rest[0]), -PI, PI)
		o[seg_path(L, 2) + ":rotation"] = (rest[2] - rest[1]) + wrapf(a3 - a2 - (rest[2] - rest[1]), -PI, PI)
	o["Hip/Spine/Chest/Neck:rotation"] = K.nr
	o[HEAD_PATH + ":rotation"] = K.hd + 0.01 * sin(TAU * t / 5.2) + shake * 0.5
	o[HEAD_PATH + "/EarL:rotation"] = K.el
	o[HEAD_PATH + "/EarR:rotation"] = K.er
	var sway := 0.04 * sin(TAU * t / 3.1)
	o["Hip/Tail1:rotation"] = K.t1 + sway * 0.6
	o["Hip/Tail1/Tail2:rotation"] = K.t2 + sway
	o[HEAD_PATH + "/Face:lid"] = K.lid
	o[HEAD_PATH + "/Face:yawn"] = K.yawn
	o[HEAD_PATH + "/Face:tear"] = K.tear
	return o

func bake(seq_in: Array, loop: bool) -> Animation:
	var seq := resolve(seq_in)
	var a := Animation.new()
	a.length = seq[seq.size() - 1][0]
	a.loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
	var tr := {}
	for k in int(a.length * 20.0) + 1:
		var time := k / 20.0
		var P := pose(key_at(seq, time), time)
		for prop in P.keys():
			if not tr.has(prop):
				var i := a.add_track(Animation.TYPE_VALUE)
				a.track_set_path(i, NodePath("Skeleton/" + prop))
				a.track_set_interpolation_type(i, Animation.INTERPOLATION_LINEAR)
				tr[prop] = i
			a.track_insert_key(tr[prop], time, P[prop])
	return a

const REST_SEQ := [[0.0, {}], [5.2, {}]]
# rig test: bow (front paws forward, chest down), back, hind-leg stretch, back
const SIT := {"rest": true, "fs": Vector2(0, -10), "hr": -0.45, "cr": -0.05, "nr": 0.3, "hd": 0.15, "t1": -0.9, "t2": -0.3,
	"legs": {"HN": [Vector2(140, 0), -1.4], "HF": [Vector2(140, 0), -1.4]}, "lid": 1.0}
const BOW := {"rest": true, "fs": Vector2(-20, 150), "hr": 0.45, "nr": -0.35, "hd": -0.05, "t1": 0.3, "t2": 0.2,
	"legs": {"FN": [Vector2(170, 0), -1.5], "FF": [Vector2(170, 0), -1.5]}, "lid": 0.6}
const REACH := {"rest": true, "fs": Vector2(110, -10), "hr": -0.08, "nr": -0.1, "hd": -0.15,
	"legs": {"FN": [Vector2(100, 0), 0.0], "FF": [Vector2(100, 0), 0.0], "HN": [Vector2(-60, 50), 0.9]}, "lid": 0.55}
## half-crouch test (2026-12-08): rump down 16 deg around the near front shoulder, head kept level, paws planted
const CROUCH := {"rest": true, "fs": Vector2(0, 0), "hr": -0.28, "nr": 0.28}
const CROUCH_SEQ := [[0.0, {"rest": true, "fs": Vector2(0, 0)}], [1.0, CROUCH], [2.0, CROUCH], [3.0, {"rest": true, "fs": Vector2(0, 0)}]]
const TEST_SEQ := [
	[0.0, SIT], [1.0, SIT], [1.01, BOW], [2.0, BOW], [2.01, REACH], [3.0, REACH],
]
## The whole stretch, like a real cat after a nap (keys carry on, see resolve). Paws only move in
## steps (lift - swing - set down); a planted paw never slides. Ends standing 110 px further on.
const STEP := 110.0
const STRETCH_SEQ := [
	# dozing while sitting: head droops, nods, jerks awake
	[0.0, {"rest": true, "fs": Vector2(0, 0), "hr": -0.45, "cr": 0.32, "nr": 0.05, "hd": 0.22, "t1": -0.9, "t2": -0.3,
		"el": -0.12, "er": 0.12, "legs": {"HN": [Vector2(140, 0), -1.3], "HF": [Vector2(140, 0), -1.3], "FF": [Vector2(-25, 0), 0.0]}, "lid": 1.0}],
	[1.3, {"hd": 0.3, "nr": 0.28}],
	[1.75, {"hd": 0.34}],
	[2.0, {"hd": 0.06, "nr": 0.16, "lid": 0.55, "el": 0.0, "er": 0.0}],
	[2.3, {"lid": 0.95}],
	[2.45, {"lid": 0.4}],
	[2.9, {"hd": -0.02}],
	# stands up: rump rises, then the hind paws step back under the hips one by one
	[3.7, {"hr": -0.2, "cr": 0.18, "nr": 0.0, "t1": -0.4, "t2": 0.0,
		"legs": {"HN": [Vector2(140, 0), -0.6], "HF": [Vector2(140, 0), -0.6]}}],
	[3.95, {"legs": {"HN": [Vector2(75, 38), 0.3]}}],
	[4.2, {"legs": {"HN": [Vector2(0, 0), 0.0]}, "hr": -0.1}],
	[4.45, {"legs": {"HF": [Vector2(75, 38), 0.3]}}],
	[4.7, {"legs": {"HF": [Vector2(0, 0), 0.0]}, "hr": 0.0, "cr": 0.0, "nr": 0.0, "hd": 0.0, "t1": 0.0}],
	# front paws walk out one by one while the chest starts to go down
	[5.0, {"legs": {"FN": [Vector2(STEP * 0.5, 40), 0.4]}, "fs": Vector2(-5, 25), "hr": 0.08}],
	[5.3, {"legs": {"FN": [Vector2(STEP, 0), -0.6]}, "fs": Vector2(-10, 50), "hr": 0.15}],
	[5.6, {"legs": {"FF": [Vector2(STEP * 0.5, 40), 0.4]}}],
	[5.9, {"legs": {"FF": [Vector2(STEP, 0), -0.6]}, "fs": Vector2(-20, 80), "hr": 0.25, "nr": -0.15}],
	# play bow: chest down, bottom up, tail high, eyes heavy
	[7.0, {"fs": Vector2(-40, 125), "hr": 0.4, "nr": -0.35, "hd": -0.05, "t1": 0.3, "t2": 0.2, "lid": 0.6,
		"legs": {"FN": [Vector2(STEP, 0), -0.9], "FF": [Vector2(STEP, 10), -0.4]}, "el": 0.1, "er": -0.1}],
	# big yawn with a tremble, chin up, ears back
	[7.5, {"yawn": 0.0, "hd": -0.05}],
	[8.1, {"yawn": 1.0, "hd": -0.22, "shake": 1.0, "el": 0.25, "er": -0.25}],
	[8.8, {"yawn": 1.0, "tear": 1.0, "shake": 1.0}],
	[9.3, {"yawn": 0.0, "hd": -0.05, "shake": 0.0, "el": 0.0, "er": 0.0, "lid": 0.5}],
	[9.7, {"tear": 0.0}],
	# body rolls forward over the planted front paws; hind legs end up stretched out behind
	[10.8, {"fs": Vector2(STEP, -6), "hr": -0.08, "nr": -0.1, "hd": -0.1, "t1": -0.2, "t2": -0.1, "lid": 0.5,
		"legs": {"FN": [Vector2(STEP, 0), 0.0], "FF": [Vector2(STEP, 0), 0.0]}}],
	# near hind leg pushes back and up, toes pointed, trembles, then sets down
	[11.4, {"legs": {"HN": [Vector2(-60, 55), 0.9]}, "lid": 0.5, "hd": -0.18}],
	[11.7, {"shake": 1.0}],
	[12.6, {"shake": 1.0, "lid": 0.52}],
	[12.9, {"shake": 0.0, "legs": {"HN": [Vector2(-5, 0), 0.0]}, "lid": 0.3, "hd": -0.05}],
	# steps off: far hind, then near hind come forward; standing again, awake
	[13.15, {"legs": {"HF": [Vector2(STEP * 0.5, 30), 0.3]}}],
	[13.4, {"legs": {"HF": [Vector2(STEP, 0), 0.0]}}],
	[13.7, {"legs": {"HN": [Vector2(STEP * 0.4, 32), 0.3]}}],
	[14.0, {"legs": {"HN": [Vector2(STEP, 0), 0.0]}, "fs": Vector2(STEP, 0), "hr": 0.0, "nr": 0.0, "hd": 0.0, "t1": 0.0, "t2": 0.0, "lid": 0.0}],
	[14.6, {}],
]

func _init() -> void:
	var img := Image.load_from_file(SRC)
	img.convert(Image.FORMAT_RGBA8)
	find_far_cut(img)
	var tex := make_textures(img)
	var root := Node2D.new()
	root.name = "Cat2"
	var skel := Skeleton2D.new()
	skel.name = "Skeleton"
	attach(root, skel, root)
	var hip := bone("Hip", HIP_P, (SPINE_P - HIP_P).length(), (SPINE_P - HIP_P).angle())
	attach(skel, hip, root)
	var spine := bone("Spine", SPINE_P - HIP_P, (CHEST_P - SPINE_P).length(), (CHEST_P - SPINE_P).angle())
	attach(hip, spine, root)
	var chest := bone("Chest", CHEST_P - SPINE_P, (NECK_P - CHEST_P).length(), (NECK_P - CHEST_P).angle())
	attach(spine, chest, root)
	var neck := bone("Neck", NECK_P - CHEST_P, (HEAD_P - NECK_P).length(), (HEAD_P - NECK_P).angle())
	attach(chest, neck, root)
	var head := bone("Head", HEAD_P - NECK_P, 60.0, -PI / 2.0)
	attach(neck, head, root)
	attach(head, bone("EarL", EARL_P - HEAD_P, (EARL_TIP - EARL_P).length(), (EARL_TIP - EARL_P).angle()), root)
	attach(head, bone("EarR", EARR_P - HEAD_P, (EARR_TIP - EARR_P).length(), (EARR_TIP - EARR_P).angle()), root)
	var t1 := bone("Tail1", T1_P - HIP_P, (T2_P - T1_P).length(), (T2_P - T1_P).angle())
	attach(hip, t1, root)
	attach(t1, bone("Tail2", T2_P - T1_P, (T3_P - T2_P).length(), (T3_P - T2_P).angle()), root)
	for L in LEGS:
		var par: Bone2D = chest if L.front else hip
		var parent_p: Vector2 = CHEST_P if L.front else HIP_P
		var P := leg_pts(L)
		var up := bone("Leg" + L.id, P[0] - parent_p, (P[1] - P[0]).length(), 0.0)
		up.rotation = (P[1] - P[0]).angle()
		up.rest = up.transform
		attach(par, up, root)
		var shin := bone("Shin" + L.id, Vector2((P[1] - P[0]).length(), 0), (P[2] - P[1]).length(), 0.0)
		shin.rotation = (P[2] - P[1]).angle() - (P[1] - P[0]).angle()
		shin.rest = shin.transform
		attach(up, shin, root)
		var paw := bone("Paw" + L.id, Vector2((P[2] - P[1]).length(), 0), (P[3] - P[2]).length(), 0.0)
		paw.rotation = (P[3] - P[2]).angle() - (P[2] - P[1]).angle()
		paw.rest = paw.transform
		attach(shin, paw, root)
	all_paths = ["Hip", "Hip/Spine", "Hip/Spine/Chest", "Hip/Spine/Chest/Neck", HEAD_PATH, HEAD_PATH + "/EarL", HEAD_PATH + "/EarR", "Hip/Tail1", "Hip/Tail1/Tail2"]
	for L in LEGS:
		for s in 3:
			all_paths.append(seg_path(L, s))
	var far := Color(0.946, 0.91, 0.874)   # same shade as the walk rig's far legs (hand-over looks the same)
	for L in LEGS:
		if L.far:
			make_mesh(root, skel, "Leg" + L.id, tex["leg_" + L.id], leg_weights.bind(L), far, OUT_DIR + "leg_%s.png" % L.id)
	make_mesh(root, skel, "Body", tex.body, body_weights, Color.WHITE, OUT_DIR + "body.png")
	for L in LEGS:
		if not L.far:
			make_mesh(root, skel, "Leg" + L.id, tex["leg_" + L.id], leg_weights.bind(L), Color.WHITE, OUT_DIR + "leg_%s.png" % L.id)
	var face := Node2D.new()
	face.name = "Face"
	face.set_script(load("res://sit_face.gd"))
	face.position = NOSE_P - HEAD_P
	face.z_index = 1
	attach(head, face, root)
	var lib := AnimationLibrary.new()
	lib.add_animation("rest", bake(REST_SEQ, true))
	lib.add_animation("test", bake(TEST_SEQ, false))
	lib.add_animation("crouch_test", bake(CROUCH_SEQ, false))
	ik_miss = {}
	lib.add_animation("stretch", bake(STRETCH_SEQ, false))
	var ap := AnimationPlayer.new()
	ap.name = "Anim"
	attach(root, ap, root)
	ap.add_animation_library("", lib)
	ap.autoplay = "rest"
	root.set_meta("ground", GROUND)
	root.set_meta("width", 990.0)
	var ps := PackedScene.new()
	ps.pack(root)
	var err := ResourceSaver.save(ps, "res://cat2.tscn")
	print("cat2.tscn saved err=%d ik_miss=%s at %s" % [err, ik_miss, ik_at])
	quit()
