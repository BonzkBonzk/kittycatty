extends SceneTree
## Builds res://sleep.tscn from res://art/cat_sleep.png (curled-up sleeping cat, side view).
## Small, real-cat sleeping motion only: slow breathing (back rises, ground line stays put),
## head rides a little on the breath, one ear flick, one tail-tip twitch per loop.
## Run: godot --headless --path godot --script res://tools/build_sleep.gd

const CELL := 12
# landmarks in cat_sleep.png pixels
const GROUND_Y := 742.0          # lowest outline row (belly on the floor)
const BACK_Y := 150.0            # top of the back
const HEAD_C := Vector2(785, 370)
const HEAD_R := 262.0
const NECK_P := Vector2(560, 575)   # head pivot (where the head rests on the body)
const EARL_P := Vector2(662, 170)
const EARL_TIP := Vector2(625, 25)
const EARR_P := Vector2(948, 172)
const EARR_TIP := Vector2(1000, 48)
const TAIL_P := Vector2(420, 640)   # tail end pivot (the tail lobe lying in front of the body)
const TAIL_TIP := Vector2(612, 665)
var EARL_POLY := PackedVector2Array([Vector2(560, 210), Vector2(600, 0), Vector2(660, 0), Vector2(760, 160)])
var EARR_POLY := PackedVector2Array([Vector2(860, 150), Vector2(990, 20), Vector2(1045, 30), Vector2(1045, 230)])
var TAIL_POLY := PackedVector2Array([Vector2(430, 585), Vector2(560, 600), Vector2(640, 630), Vector2(640, 730), Vector2(430, 730)])

const BREATH := 2.6      # s per breath (sleeping cat ~23/min)
const LOOP := BREATH * 6.0
const FPS := 20
const RISE := 18.0       # px the top of the back rises on an in-breath (~6 px on a phone, clearly visible)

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

# 0 at/below the ear base, rising to 1 two-thirds of the way up to the tip
func along(p: Vector2, base: Vector2, tip: Vector2) -> float:
	var d := tip - base
	return sstep(0.12, 0.7, (p - base).dot(d) / d.length_squared())

func weights(p: Vector2) -> Dictionary:
	# ears bend from the base: the base (where the ear line meets the head line) never moves,
	# the tip moves most, so a flick bends the ear softly instead of twisting the head outline
	var ear_l := region_w(EARL_POLY, p, 20.0) * along(p, EARL_P, EARL_TIP)
	var ear_r := region_w(EARR_POLY, p, 20.0) * along(p, EARR_P, EARR_TIP)
	var head: float = 1.0 - sstep(HEAD_R - 40.0, HEAD_R + 10.0, p.distance_to(HEAD_C))
	head = max(head, max(ear_l, ear_r))
	# tail end slides along the floor (tip moves most): lines stay straight, nothing lifts off the ground
	var tail := region_w(TAIL_POLY, p, 30.0) * sstep(440.0, 590.0, p.x) * (1.0 - head)
	var rest: float = 1.0 - head - tail
	var lift := sstep(GROUND_Y, BACK_Y, p.y)
	return {
		"Base": rest * (1.0 - lift),
		"Base/Breath": rest * lift,
		"Base/Head": head - ear_l - ear_r if head > ear_l + ear_r else 0.0,
		"Base/Head/EarL": ear_l,
		"Base/Head/EarR": ear_r,
		"Base/Tail": tail,
	}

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

func pose(t: float) -> Dictionary:
	var b := breath(t)
	var o := {}
	o["Base/Breath:position"] = Vector2(0, -RISE * b)
	# the head rests on the paws: it rides only a little on the breath and nods a hair
	o["Base/Head:position"] = NECK_P + Vector2(0, -RISE * 0.3 * b)
	o["Base/Head:rotation"] = -0.006 * b
	# ear flicks every few seconds, not on a beat: right double, left, right, left double
	o["Base/Head/EarR:rotation"] = 0.17 * (twitch(t, 1.6, 0.32) + 0.7 * twitch(t, 1.95, 0.3) + twitch(t, 7.3, 0.34))
	o["Base/Head/EarL:rotation"] = -0.15 * (twitch(t, 4.5, 0.34) + twitch(t, 12.2, 0.32) + 0.7 * twitch(t, 12.55, 0.3))
	# tail tip: curls back a little along the floor and slides out again, twice (a sleepy twitch)
	o["Base/Tail:position"] = TAIL_P + Vector2(-10.0 * twitch(t, 9.0, 0.8) - 6.0 * twitch(t, 9.9, 0.7), 0)
	return o

func _init() -> void:
	var img := Image.load_from_file("res://art/cat_sleep.png")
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
			tris.append(PackedInt32Array([ids[0], ids[1], ids[2]]))
			tris.append(PackedInt32Array([ids[1], ids[3], ids[2]]))
	var root := Node2D.new()
	root.name = "SleepCat"
	var skel := Skeleton2D.new()
	skel.name = "Skeleton"
	attach(root, skel, root)
	var base := bone("Base", Vector2.ZERO, 100.0, 0.0)
	attach(skel, base, root)
	attach(base, bone("Breath", Vector2.ZERO, 40.0, -PI / 2.0), root)
	var head := bone("Head", NECK_P, (HEAD_C - NECK_P).length(), (HEAD_C - NECK_P).angle())
	attach(base, head, root)
	attach(head, bone("EarL", EARL_P - NECK_P, (EARL_TIP - EARL_P).length(), (EARL_TIP - EARL_P).angle()), root)
	attach(head, bone("EarR", EARR_P - NECK_P, (EARR_TIP - EARR_P).length(), (EARR_TIP - EARR_P).angle()), root)
	attach(base, bone("Tail", TAIL_P, (TAIL_TIP - TAIL_P).length(), (TAIL_TIP - TAIL_P).angle()), root)
	var poly := Polygon2D.new()
	poly.name = "Body"
	poly.texture = load("res://art/cat_sleep.png")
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
	face.position = -NECK_P
	face.z_index = 1
	attach(head, face, root)
	# ---- animation ----
	var a := Animation.new()
	a.length = LOOP
	a.loop_mode = Animation.LOOP_LINEAR
	var tr := {}
	var keys := int(LOOP * FPS)
	for k in keys:
		var time := LOOP * k / keys
		var P := pose(time)
		for prop in P.keys():
			if not tr.has(prop):
				var i := a.add_track(Animation.TYPE_VALUE)
				a.track_set_path(i, NodePath("Skeleton/" + prop))
				a.track_set_interpolation_type(i, Animation.INTERPOLATION_LINEAR)
				a.track_set_interpolation_loop_wrap(i, true)
				tr[prop] = i
			a.track_insert_key(tr[prop], time, P[prop])
	var lib := AnimationLibrary.new()
	lib.add_animation("sleep", a)
	var ap := AnimationPlayer.new()
	ap.name = "Anim"
	attach(root, ap, root)
	ap.add_animation_library("", lib)
	ap.autoplay = "sleep"
	var ps := PackedScene.new()
	ps.pack(root)
	var err := ResourceSaver.save(ps, "res://sleep.tscn")
	print("sleep.tscn saved err=%d size=%dx%d verts=%d tris=%d" % [err, W, H, verts.size(), tris.size()])
	quit()
