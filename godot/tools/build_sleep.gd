extends SceneTree
## Builds one scene per sleeping pose (res://sleep*.tscn) from the pose pictures in res://art/.
## Same recipe for every pose, only the landmarks differ (POSES below, in each picture's pixels):
##  - breathing: the body rises from the floor line up (floor line never moves), head rides a little
##  - parts (ears, paws, tail) bend from a fixed base: weight 0 at the base, 1 near the tip,
##    so the line where a part meets the body never kinks
##  - closed-eye face + bubble drawn in code under the Head bone (rotated to the head's angle),
##    Zzz drawn upright above the head
## Run: godot --headless --path godot --script res://tools/build_sleep.gd

const CELL := 12
const BREATH := 2.6      # s per breath (sleeping cat ~23/min)
const LOOP := BREATH * 6.0
const FPS := 20
const RISE := 18.0       # px the top of the body rises on an in-breath (~6 px on a phone)

# events: [start s, duration s, amount]; amount = radians for "rot", px for "slide"
const POSES := [
	{
		"name": "sleep", "tex": "res://art/cat_sleep.png",
		"back_y": 150.0, "body_x": [-INF, INF],
		"head_c": Vector2(785, 370), "head_r": 262.0, "neck": Vector2(560, 575),
		"face": Vector2(792, 400), "face_rot": 0.0, "zzz": Vector2(812, 30),
		"parts": [
			{"name": "EarL", "parent": "Head", "base": Vector2(662, 170), "tip": Vector2(625, 25),
			 "poly": [Vector2(560, 210), Vector2(600, 0), Vector2(660, 0), Vector2(760, 160)],
			 "ev": [[4.5, 0.34, -0.15], [12.2, 0.32, -0.15], [12.55, 0.3, -0.105]]},
			{"name": "EarR", "parent": "Head", "base": Vector2(948, 172), "tip": Vector2(1000, 48),
			 "poly": [Vector2(860, 150), Vector2(990, 20), Vector2(1045, 30), Vector2(1045, 230)],
			 "ev": [[1.6, 0.32, 0.17], [1.95, 0.3, 0.12], [7.3, 0.34, 0.17]]},
			# tail end lies across the front: it slides back along the floor instead of lifting
			{"name": "Tail", "parent": "Base", "base": Vector2(440, 640), "tip": Vector2(590, 640),
			 "poly": [Vector2(430, 585), Vector2(560, 600), Vector2(640, 630), Vector2(640, 730), Vector2(430, 730)],
			 "band": 30.0, "along": [0.0, 1.0], "type": "slide", "dir": Vector2(-1, 0),
			 "ev": [[9.0, 0.8, 10.0], [9.9, 0.7, 6.0]]},
		],
	},
	{
		"name": "sleep_belly", "tex": "res://art/cat_belly.png",
		"back_y": 120.0, "body_x": [700.0, INF],
		"head_c": Vector2(450, 400), "head_r": 285.0, "neck": Vector2(700, 600),
		"face": Vector2(500, 400), "face_rot": -PI / 2.0, "zzz": Vector2(470, 40),
		"parts": [
			{"name": "EarT", "parent": "Head", "base": Vector2(240, 205), "tip": Vector2(110, 125),
			 "poly": [Vector2(90, 100), Vector2(280, 90), Vector2(290, 250), Vector2(170, 270)],
			 "ev": [[3.1, 0.34, -0.15], [10.6, 0.32, -0.15]]},
			{"name": "EarB", "parent": "Head", "base": Vector2(260, 565), "tip": Vector2(25, 600),
			 "poly": [Vector2(0, 600), Vector2(220, 460), Vector2(350, 560), Vector2(350, 690), Vector2(60, 660)],
			 "ev": [[6.4, 0.34, 0.15], [6.75, 0.3, 0.1]]},
			{"name": "PawF", "parent": "Breath", "base": Vector2(760, 250), "tip": Vector2(860, 50),
			 "poly": [Vector2(720, 260), Vector2(740, 40), Vector2(960, 30), Vector2(960, 230)],
			 "ev": [[2.0, 0.6, 0.12], [8.3, 0.5, 0.1]]},
			{"name": "PawH", "parent": "Breath", "base": Vector2(1190, 200), "tip": Vector2(1195, 25),
			 "poly": [Vector2(1120, 200), Vector2(1120, 10), Vector2(1270, 10), Vector2(1270, 200)],
			 "ev": [[5.2, 0.5, 0.14], [13.4, 0.6, 0.12]]},
			{"name": "Tail", "parent": "Base", "base": Vector2(1380, 640), "tip": Vector2(1600, 650),
			 "poly": [Vector2(1330, 540), Vector2(1610, 540), Vector2(1610, 730), Vector2(1330, 730)],
			 "ev": [[9.0, 0.9, -0.08], [11.2, 0.8, -0.06]]},
		],
	},
	{
		"name": "sleep_side", "tex": "res://art/cat_side.png",
		"back_y": 180.0, "body_x": [650.0, INF],
		"head_c": Vector2(405, 430), "head_r": 275.0, "neck": Vector2(640, 600),
		"face": Vector2(430, 470), "face_rot": -0.66, "zzz": Vector2(580, 130),
		"parts": [
			{"name": "EarT", "parent": "Head", "base": Vector2(410, 165), "tip": Vector2(370, 20),
			 "poly": [Vector2(320, 180), Vector2(340, 0), Vector2(420, 0), Vector2(520, 170)],
			 "ev": [[1.6, 0.32, 0.17], [1.95, 0.3, 0.12], [7.3, 0.34, 0.17]]},
			{"name": "EarL", "parent": "Head", "base": Vector2(180, 335), "tip": Vector2(20, 295),
			 "poly": [Vector2(0, 270), Vector2(200, 270), Vector2(190, 420), Vector2(130, 500), Vector2(0, 330)],
			 "ev": [[4.5, 0.34, -0.15], [12.2, 0.32, -0.15]]},
			{"name": "PawH", "parent": "Base", "base": Vector2(1090, 600), "tip": Vector2(1130, 730),
			 "poly": [Vector2(1060, 590), Vector2(1180, 590), Vector2(1180, 750), Vector2(1060, 750)],
			 "ev": [[5.6, 0.5, -0.12], [13.6, 0.5, -0.1]]},
			{"name": "Tail", "parent": "Base", "base": Vector2(1150, 590), "tip": Vector2(1330, 610),
			 "poly": [Vector2(1140, 480), Vector2(1340, 480), Vector2(1340, 700), Vector2(1140, 700)],
			 "ev": [[9.0, 0.9, -0.09], [11.0, 0.8, -0.06]]},
		],
	},
	{
		"name": "sleep_flat", "tex": "res://art/cat_flat.png",
		"back_y": 175.0, "body_x": [560.0, INF],
		"head_c": Vector2(310, 400), "head_r": 265.0, "neck": Vector2(560, 560),
		"face": Vector2(330, 440), "face_rot": -0.35, "zzz": Vector2(540, 140),
		"parts": [
			{"name": "EarT", "parent": "Head", "base": Vector2(400, 158), "tip": Vector2(370, 20),
			 "poly": [Vector2(310, 170), Vector2(340, 0), Vector2(420, 0), Vector2(530, 180)],
			 "ev": [[1.6, 0.32, 0.17], [1.95, 0.3, 0.12], [7.3, 0.34, 0.17]]},
			{"name": "EarL", "parent": "Head", "base": Vector2(150, 245), "tip": Vector2(25, 190),
			 "poly": [Vector2(0, 170), Vector2(180, 170), Vector2(180, 300), Vector2(60, 360), Vector2(0, 260)],
			 "ev": [[4.5, 0.34, -0.15], [12.2, 0.32, -0.15]]},
			{"name": "Tail", "parent": "Base", "base": Vector2(1000, 470), "tip": Vector2(1160, 470),
			 "poly": [Vector2(990, 360), Vector2(1194, 360), Vector2(1194, 600), Vector2(990, 600)],
			 "ev": [[9.0, 0.9, -0.07], [11.0, 0.8, -0.05]]},
		],
	},
	{
		"name": "sleep_paws", "tex": "res://art/cat_paws.png",
		"back_y": 170.0, "body_x": [-INF, 690.0],
		"head_c": Vector2(940, 350), "head_r": 280.0, "neck": Vector2(700, 520),
		"face": Vector2(950, 410), "face_rot": 0.0, "zzz": Vector2(960, 60),
		"parts": [
			{"name": "EarL", "parent": "Head", "base": Vector2(810, 160), "tip": Vector2(780, 20),
			 "poly": [Vector2(700, 230), Vector2(740, 0), Vector2(830, 0), Vector2(910, 150)],
			 "ev": [[4.5, 0.34, -0.15], [12.2, 0.32, -0.15], [12.55, 0.3, -0.105]]},
			{"name": "EarR", "parent": "Head", "base": Vector2(1120, 185), "tip": Vector2(1180, 60),
			 "poly": [Vector2(1040, 150), Vector2(1170, 40), Vector2(1230, 50), Vector2(1230, 270)],
			 "ev": [[1.6, 0.32, 0.17], [1.95, 0.3, 0.12], [7.3, 0.34, 0.17]]},
			{"name": "Tail", "parent": "Base", "base": Vector2(250, 560), "tip": Vector2(20, 560),
			 "poly": [Vector2(0, 450), Vector2(260, 450), Vector2(260, 640), Vector2(0, 640)],
			 "ev": [[9.0, 0.9, 0.08], [11.0, 0.8, 0.06]]},
		],
	},
]

func sstep(a: float, b: float, v: float) -> float:
	var t: float = clamp((v - a) / (b - a), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)

func region_w(poly: PackedVector2Array, p: Vector2, band: float) -> float:
	if Geometry2D.is_point_in_polygon(p, poly):
		return 1.0
	var d := INF
	for i in poly.size():
		var q := Geometry2D.get_closest_point_to_segment(p, poly[i], poly[(i + 1) % poly.size()])
		d = min(d, p.distance_to(q))
	return 1.0 - sstep(0.0, band, d)

# 0 at/behind the part's base, rising to 1 two-thirds of the way to its tip
func along(p: Vector2, base: Vector2, tip: Vector2, r: Array) -> float:
	var d := tip - base
	return sstep(r[0], r[1], (p - base).dot(d) / d.length_squared())

func part_path(P: Dictionary, part: Dictionary) -> String:
	return {"Head": "Base/Head/", "Breath": "Base/Breath/", "Base": "Base/"}[part.parent] + part.name

func weights(P: Dictionary, p: Vector2, ground: float) -> Dictionary:
	var w := {}
	var head: float = 1.0 - sstep(P.head_r - 40.0, P.head_r + 10.0, p.distance_to(P.head_c))
	var on_head := 0.0
	var on_body := 0.0
	for part in P.parts:
		var pw := region_w(PackedVector2Array(part.poly), p, part.get("band", 20.0)) * along(p, part.base, part.tip, part.get("along", [0.12, 0.7]))
		w[part_path(P, part)] = pw
		if part.parent == "Head":
			on_head += pw
			head = max(head, pw)
	for part in P.parts:
		if part.parent != "Head":
			w[part_path(P, part)] *= (1.0 - head)
			on_body += w[part_path(P, part)]
	var rest: float = max(0.0, 1.0 - head - on_body)
	var in_body := 1.0
	if P.body_x[0] > -INF:
		in_body *= sstep(P.body_x[0] - 60.0, P.body_x[0] + 60.0, p.x)
	if P.body_x[1] < INF:
		in_body *= 1.0 - sstep(P.body_x[1] - 60.0, P.body_x[1] + 60.0, p.x)
	var lift: float = sstep(ground, P.back_y, p.y) * in_body
	w["Base"] = rest * (1.0 - lift)
	w["Base/Breath"] = rest * lift
	w["Base/Head"] = max(0.0, head - on_head)
	return w

func bone(name: String, pos: Vector2, length: float, angle: float) -> Bone2D:
	var b := Bone2D.new()
	b.name = name
	b.position = pos
	b.set_autocalculate_length_and_angle(false)
	b.set_length(length)
	b.set_bone_angle(angle)
	b.rest = b.transform
	return b

func attach(parent: Node, child: Node, owner_node: Node) -> void:
	parent.add_child(child)
	child.owner = owner_node

# breath 0..1: quicker in-breath, slower out-breath, short pause at the bottom
func breath(t: float) -> float:
	var u := fposmod(t, BREATH) / BREATH
	if u < 0.38:
		return 0.5 - 0.5 * cos(PI * u / 0.38)
	if u < 0.88:
		return 0.5 + 0.5 * cos(PI * (u - 0.38) / 0.5)
	return 0.0

# quick twitch: out fast, back slower (0 outside [t0, t0+dur])
func twitch(t: float, t0: float, dur: float) -> float:
	var u := (t - t0) / dur
	if u <= 0.0 or u >= 1.0:
		return 0.0
	if u < 0.2:
		return sin(PI * 0.5 * u / 0.2)
	return 0.5 + 0.5 * cos(PI * (u - 0.2) / 0.8)

func pose(P: Dictionary, t: float) -> Dictionary:
	var b := breath(t)
	var o := {}
	o["Base/Breath:position"] = Vector2(0, -RISE * b)
	o["Base/Head:position"] = P.neck + Vector2(0, -RISE * 0.3 * b)
	o["Base/Head:rotation"] = -0.006 * b
	for part in P.parts:
		var s := 0.0
		for e in part.ev:
			s += e[2] * twitch(t, e[0], e[1])
		var rel: Vector2 = part.base - (P.neck if part.parent == "Head" else Vector2.ZERO)
		if part.get("type", "rot") == "slide":
			o[part_path(P, part) + ":position"] = rel + part.dir * s
		else:
			o[part_path(P, part) + ":rotation"] = s
	return o

func build(P: Dictionary) -> void:
	var img := Image.load_from_file(P.tex)
	var W := img.get_width()
	var H := img.get_height()
	# floor line = lowest row with paint
	var ground := 0.0
	for y in range(H - 1, 0, -1):
		var hit := false
		for x in range(0, W, 3):
			if img.get_pixel(x, y).a > 0.5:
				hit = true
				break
		if hit:
			ground = y
			break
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
					wts.append(weights(P, p, ground))
				ids.append(vid[key])
			tris.append(PackedInt32Array([ids[0], ids[1], ids[2]]))
			tris.append(PackedInt32Array([ids[1], ids[3], ids[2]]))
	var root := Node2D.new()
	root.name = "SleepCat"
	root.set_meta("ground", ground)
	root.set_meta("width", W)
	var skel := Skeleton2D.new()
	skel.name = "Skeleton"
	attach(root, skel, root)
	var base := bone("Base", Vector2.ZERO, 100.0, 0.0)
	attach(skel, base, root)
	attach(base, bone("Breath", Vector2.ZERO, 40.0, -PI / 2.0), root)
	var head := bone("Head", P.neck, (P.head_c - P.neck).length(), (P.head_c - P.neck).angle())
	attach(base, head, root)
	for part in P.parts:
		var par: Node = head if part.parent == "Head" else (base.get_node("Breath") if part.parent == "Breath" else base)
		var rel: Vector2 = part.base - (P.neck if part.parent == "Head" else Vector2.ZERO)
		attach(par, bone(part.name, rel, (part.tip - part.base).length(), (part.tip - part.base).angle()), root)
	var poly := Polygon2D.new()
	poly.name = "Body"
	poly.texture = load(P.tex)
	poly.polygon = verts
	poly.uv = verts
	poly.polygons = tris
	attach(root, poly, root)
	poly.skeleton = poly.get_path_to(skel)
	for path in wts[0].keys():
		var arr := PackedFloat32Array()
		for w in wts:
			arr.append(w[path])
		poly.add_bone(NodePath(path), arr)
	var face := Node2D.new()
	face.name = "Face"
	face.set_script(load("res://sleep_face.gd"))
	face.position = P.face - P.neck
	face.rotation = P.face_rot
	face.z_index = 1
	attach(head, face, root)
	var zzz := Node2D.new()
	zzz.name = "Zzz"
	zzz.set_script(load("res://sleep_zzz.gd"))
	zzz.position = P.zzz
	zzz.z_index = 1
	attach(root, zzz, root)
	# ---- animation ----
	var a := Animation.new()
	a.length = LOOP
	a.loop_mode = Animation.LOOP_LINEAR
	var tr := {}
	var keys := int(LOOP * FPS)
	for k in keys:
		var time := LOOP * k / keys
		var Q := pose(P, time)
		for prop in Q.keys():
			if not tr.has(prop):
				var i := a.add_track(Animation.TYPE_VALUE)
				a.track_set_path(i, NodePath("Skeleton/" + prop))
				a.track_set_interpolation_type(i, Animation.INTERPOLATION_LINEAR)
				a.track_set_interpolation_loop_wrap(i, true)
				tr[prop] = i
			a.track_insert_key(tr[prop], time, Q[prop])
	var lib := AnimationLibrary.new()
	lib.add_animation("sleep", a)
	var ap := AnimationPlayer.new()
	ap.name = "Anim"
	attach(root, ap, root)
	ap.add_animation_library("", lib)
	ap.autoplay = "sleep"
	var ps := PackedScene.new()
	ps.pack(root)
	var err := ResourceSaver.save(ps, "res://%s.tscn" % P.name)
	print("%s.tscn saved err=%d size=%dx%d ground=%d verts=%d" % [P.name, err, W, H, ground, verts.size()])

func _init() -> void:
	for P in POSES:
		build(P)
	quit()
