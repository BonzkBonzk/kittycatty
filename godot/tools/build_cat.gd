extends SceneTree
## Builds res://cat.tscn from res://art/cat.png (all coordinates = cat image pixels).
## Skeleton = real-cat layout (user's drawing, GAME_NOTES「猫动画：我的需求」), hip is the root:
##   Hip ─ Spine ─ Chest ─ Neck (neck root → head centre) ─ Head (head centre, +Face) ─ EarL / EarR
##    │              └ LegFN/LegFF (upper arm, from the shoulder) ─ Shin (forearm) ─ Paw (from the wrist)
##    ├ LegHN/LegHF (thigh, from the hip) ─ Shin (knee→hock) ─ Paw (from the hock)
##    └ Tail1 (base → middle of the curl) ─ Tail2 (→ top of the curl)
## Each leg has its own pivot right above it (near and far legs side by side, like a real cat's
## two shoulders / hips). Knees point forward, elbows back. Legs are solved with 2-bone IK so the
## paw stays planted; the paw bone does the heel lift at push-off and the wrist flick in the swing.
## Skinned Polygon2D layers: FarLegs, Body, NearLegs. AnimationPlayer: walk, idle (baked; feet stay planted).
## Run:  godot --headless --path godot --script res://tools/build_cat.gd
## NOTE: re-running overwrites cat.tscn — hand edits made in the editor would be lost.

const CELL := 12
## p = leg pivot (hip / shoulder), j1 = knee / elbow, j2 = hock / wrist, paw end = (cx, foot). Image px.
## Near legs: visible part starts below jy (their junction with the belly / thigh outline);
## far legs only below the belly line (edge), behind the body.
## curl = wrist flick in the swing (paw trails back), heel = heel lift at push-off (radians).
## phase: leg's step position = cycle + phase, so a paw touches down at cycle = 1 - phase.
## Cat walk = lateral sequence: near hind (0) → near fore (0.25) → far hind (0.5) → far fore (0.75).
var LEGS := [
	{"id": "HN", "cx": 128.0, "hw": 66.0, "foot": 863.0, "far": false, "phase": 0.0, "front": false,
		"p": Vector2(165, 490), "j1": Vector2(190, 640), "j2": Vector2(118, 755), "jy": 755.0, "jyl": 680.0, "curl": 0.15, "heel": 0.03, "lift": 24.0},
	{"id": "HF", "cx": 322.0, "hw": 67.0, "foot": 855.0, "far": true, "phase": 0.5, "front": false,
		"p": Vector2(322, 485), "j1": Vector2(362, 632), "j2": Vector2(295, 750), "edge": [260, 716, 380, 726], "split": true, "zone": [234, 398], "leg_x0": 256, "curl": 0.15, "heel": 0.03, "lift": 24.0},
	{"id": "FN", "cx": 553.0, "hw": 79.0, "foot": 883.0, "far": false, "phase": 0.75, "front": true,
		"p": Vector2(555, 545), "j1": Vector2(510, 660), "j2": Vector2(556, 795), "jy": 712.0, "jyl": 712.0, "skin_x1": 686.0, "curl": 0.5, "heel": 0.1, "lift": 12.0},
	{"id": "FF", "cx": 754.0, "hw": 84.0, "foot": 873.0, "far": true, "phase": 0.25, "front": true,
		"p": Vector2(752, 560), "j1": Vector2(709, 673), "j2": Vector2(756, 790), "edge": [665, 718, 790, 668], "split": true, "zone": [672, 845], "leg_x0": 679, "curl": 0.5, "heel": 0.1, "lift": 12.0},
]
# joints and step of the grown cat; other ages (build_kitten.gd) set their own in _init, same skeleton
var HIP_P := Vector2(233, 475)
var SPINE_P := Vector2(400, 521)
var CHEST_P := Vector2(568, 540)
var NECK_P := Vector2(735, 525)
var HEAD_P := Vector2(768, 365)
var EARL_P := Vector2(615, 160)
var EARL_TIP := Vector2(578, 40)
var EARR_P := Vector2(870, 140)
var EARR_TIP := Vector2(897, 22)
var T1_P := Vector2(165, 360)
var T2_P := Vector2(108, 300)
var T3_P := Vector2(88, 215)   # tail tip (end of Tail2)
const FACE_OFF := Vector2(28, 36)   # code face moved to where the approved drawing has its face (new medium cat, 2026-12-08)
var CROUCH_P := Vector2(700, 555)   # the body turns around the front shoulders when the rump goes down
var STRIDE := 56.0
var DUTY := 0.6
var PERIOD := 0.9
const KEYS := 36
var BOB := 5.0         # body up and down over a step
var SWAY := 1.0        # how much ears and tail trail behind the step
var HEAD_HOLD := 0.2   # part of the body's bob the head does not follow
const IDLE_LEN := 5.2

var TAIL_POLY := PackedVector2Array([Vector2(-20, 170), Vector2(215, 170), Vector2(215, 310), Vector2(180, 345), Vector2(70, 345), Vector2(-20, 325)])
var HEAD_POLY := PackedVector2Array([Vector2(410, -20), Vector2(1010, -20), Vector2(1010, 545), Vector2(860, 548), Vector2(700, 535), Vector2(560, 522), Vector2(468, 455), Vector2(410, 335), Vector2(405, 215)])
var EARL_POLY := PackedVector2Array([Vector2(515, 175), Vector2(530, 15), Vector2(595, 5), Vector2(690, 110)])
var EARR_POLY := PackedVector2Array([Vector2(800, 100), Vector2(880, -5), Vector2(935, -5), Vector2(950, 175)])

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

func is_stroke(c: Color) -> bool:
	return c.a > 0.5 and c.r - c.b > 0.38 and c.g < 0.75

## any pixel of the rope outline, its light highlights included (is_stroke misses those)
func is_rope(c: Color) -> bool:
	return c.a > 0.5 and c.r - c.b > 0.3 and c.g < 0.86

## far leg zone: columns x0..x1, belly line guess from L.edge (extended linearly)
func far_zone(L: Dictionary) -> Array:
	return L.zone

## per column: y of the bottom of the belly outline over a far leg
func belly_bottom(img: Image, L: Dictionary) -> Dictionary:
	var z := far_zone(L)
	var e: Array = L.edge
	var raw := {}
	for x in range(z[0], z[1] + 1):
		var ye := int(e[1] + (e[3] - e[1]) * float(x - e[0]) / float(e[2] - e[0]))
		var y0 := -1
		for y in range(ye - 12, ye + 28):
			if is_stroke(img.get_pixel(x, y)):
				y0 = y
				break
		var y1 := ye + 8
		if y0 >= 0:
			y1 = y0
			var gap := 0
			for y in range(y0, y0 + 15):
				if is_stroke(img.get_pixel(x, y)):
					y1 = y
					gap = 0
				else:
					gap += 1
					if gap > 3:
						break
		raw[x] = y1
	var sb := {}
	for x in raw.keys():
		var win := []
		for k in range(x - 3, x + 4):
			if raw.has(k):
				win.append(raw[k])
		win.sort()
		sb[x] = win[win.size() / 2]
	# the belly line is nearly straight here: fit a line and never cut lower than it,
	# so bumps where a leg outline merges into the belly line are removed too
	var n := 0.0
	var sx := 0.0
	var sy := 0.0
	var sxx := 0.0
	var sxy := 0.0
	for x in sb.keys():
		if x < L.leg_x0 + 20:
			continue   # left end is where other lines (thigh) join: don't let it bend the fit
		n += 1.0
		sx += x
		sy += sb[x]
		sxx += x * x
		sxy += x * sb[x]
	var k := (n * sxy - sx * sy) / (n * sxx - sx * sx)
	var b0 := (sy - k * sx) / n
	for x in sb.keys():
		sb[x] = min(sb[x], int(round(k * x + b0)))
	return sb

## body texture: far-leg pixels below the belly line removed.
## far texture: each far leg extended upward (copies of a row just below the belly line, past its outline) so its top hides behind the belly whatever it does.
## tail: a guess of the back line's top edge under the tail root; the real edge is found per column
## (top of the back stroke). Left of x 105 there is no body under the tail curl.
const TAIL_X1 := 232
const TAIL_GUESS := [Vector2(0, 430), Vector2(105, 430), Vector2(125, 410), Vector2(170, 368), Vector2(212, 335), Vector2(232, 328)]
var tail_cut := {}

func poly_y(pts: Array, x: float) -> float:
	for i in pts.size() - 1:
		if x <= pts[i + 1].x:
			return lerp(pts[i].y, pts[i + 1].y, clamp((x - pts[i].x) / (pts[i + 1].x - pts[i].x), 0.0, 1.0))
	return pts[pts.size() - 1].y

func find_tail_cut(img: Image) -> void:
	var raw := {}
	for x in TAIL_X1:
		var g := poly_y(TAIL_GUESS, x)
		var top := -1
		if x >= 105:
			# up through the body's fur to the back stroke, then up through the stroke
			var y := int(g) + 22
			while y > g - 30 and not is_rope(img.get_pixel(x, y)):
				y -= 1
			while y > g - 40 and is_rope(img.get_pixel(x, y)):
				top = y
				y -= 1
		raw[x] = top if top >= 0 else int(g)
	for x in raw.keys():
		var win := []
		for k in range(x - 6, x + 7):
			if raw.has(k):
				win.append(raw[k])
		win.sort()
		tail_cut[x] = float(win[win.size() / 2])
	# then a running mean, so the back line's top edge is a smooth curve (no steps)
	var med := tail_cut.duplicate()
	for x in med.keys():
		var s := 0.0
		var n := 0.0
		for k in range(x - 6, x + 7):
			if med.has(k):
				s += med[k]
				n += 1.0
		tail_cut[x] = s / n

## tail: its own picture and mesh, behind the body (swap the tail = swap this picture). Its root is
## drawn 30 px longer, hidden behind the back line, so a turned tail never shows a gap.
func tail_weights(p: Vector2) -> Dictionary:
	var t2 := sstep(325.0, 290.0, p.y)
	return {"Hip/Tail1/Tail2": t2, "Hip/Tail1": 1.0 - t2}

func make_textures(img: Image) -> Dictionary:
	var body := img.duplicate() as Image
	find_tail_cut(img)
	var tail := Image.create(img.get_width(), img.get_height(), false, Image.FORMAT_RGBA8)
	for x in TAIL_X1:
		for y in int(tail_cut[x]):
			var c := img.get_pixel(x, y)
			if c.a > 0.0:
				tail.set_pixel(x, y, c)
				body.set_pixel(x, y, Color(c.r, c.g, c.b, 0.0))
		var tc := int(tail_cut[x])
		var src := img.get_pixel(x, tc - 2)
		if src.a > 0.5:
			for y in range(tc, tc + 30):
				if body.get_pixel(x, y).a > 0.95:
					tail.set_pixel(x, y, src)
	tail.save_png("res://art/cat_tail.png")
	var far := Image.create(img.get_width(), img.get_height(), false, Image.FORMAT_RGBA8)
	var sbs := {}
	for L in LEGS:
		if not L.far or not L.split:
			continue
		var sb := belly_bottom(img, L)
		sbs[L.id] = sb
		for x in sb.keys():
			var b: int = sb[x]
			# the rest of the belly stroke below the cut (the line fit can cut through a thick stroke):
			# it stays on the body, and the far leg gets plain fur there, so no piece of the belly
			# line rides along on the moving leg. A long run is a leg outline, not belly: left alone.
			var bot := b
			var gap := 0
			for y in range(b + 1, min(b + 40, img.get_height())):
				if is_rope(img.get_pixel(x, y)):
					bot = y
					gap = 0
				else:
					gap += 1
					if gap > 4:
						break
			if bot - b > 26:
				# a leg outline runs into the belly line here: the corner (one belly-stroke width) stays on the body
				bot = b + 14
			var fill := img.get_pixel(x, min(bot + 8, img.get_height() - 1))
			for y in range(b + 1, img.get_height()):
				var c := img.get_pixel(x, y)
				if x >= L.leg_x0:   # left of this is not part of the far leg (near leg / thigh line)
					far.set_pixel(x, y, fill if y <= bot else c)
				var keep := 0.5 if y == b + 1 else 0.0
				if y <= bot:
					keep = 1.0
				keep = max(keep, sstep(float(L.leg_x0), float(L.zone[0]), float(x)))   # fade the cut out at its left end (only gap / soft glow there)
				body.set_pixel(x, y, Color(c.r, c.g, c.b, c.a * keep))
			if x < L.leg_x0:
				continue
			var src := img.get_pixel(x, min(max(b + 16, bot + 8), img.get_height() - 1))
			if src.a < 0.9:
				continue   # soft edge of the leg: repeating it upward makes thin streaks that show when the leg swings
			for y in range(b - 64, max(b + 12, bot + 1)):
				# extend the leg upward only where the body covers it (never sticks out past the chest outline)
				if y > b or body.get_pixel(x, y).a > 0.95:
					far.set_pixel(x, y, src)
	body.save_png("res://art/cat_body.png")
	far.save_png("res://art/cat_far.png")
	return sbs

func leg_parent(L: Dictionary) -> String:
	return "Hip/Spine/Chest" if L.front else "Hip"

## bone path of a leg segment: 0 = upper (thigh / upper arm), 1 = shin / forearm, 2 = paw
func seg_path(L: Dictionary, s: int) -> String:
	var b := "%s/Leg%s" % [leg_parent(L), L.id]
	if s >= 1:
		b += "/Shin" + L.id
	if s >= 2:
		b += "/Paw" + L.id
	return b

## near legs: a helper bone at the leg's junction with the body. It only slides (never turns) to
## where the leg's top really is, and the body skin around it follows less and less, so the belly
## line next to the leg stretches gently instead of being tilted by the hidden upper leg.
func skin_path(L: Dictionary) -> String:
	return "Skin" + L.id   # directly under the Skeleton, gizmo hidden: a helper, not part of the skeleton

func junction(L: Dictionary) -> Vector2:
	return Vector2(L.cx, (L.jy + L.jyl) / 2.0 + 22.0)

## visible leg (weight r) → shin + paw; skin around its top (weight up) → the sliding skin bone.
## The thigh / upper arm is hidden in the body and carries no skin.
func leg_split(w: Dictionary, L: Dictionary, y: float, r: float, up: float = 0.0) -> void:
	var wb: float = L.get("wrist_band", 25.0)
	var wp := sstep(L.j2.y - wb, L.j2.y + wb, y)
	w[seg_path(L, 2)] = r * wp
	w[seg_path(L, 1)] = r * (1.0 - wp)
	w[seg_path(L, 0)] = 0.0
	if not L.far:
		w[skin_path(L)] = max(0.0, up - r)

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
		var side: float = clamp((p.x - (L.cx - L.hw)) / (2.0 * L.hw), 0.0, 1.0)
		var jx: float = lerp(float(L.jyl), float(L.jy), side)
		# bandl (optional): a longer bend on the left edge only
		var band: float = L.get("band", 45.0)
		var r: float = col * sstep(jx, jx + lerp(float(L.get("bandl", band)), band, side), p.y)
		# skin around the leg top: full over the leg, fading out over 110px sideways and up to the hip / shoulder
		var colw: float = 1.0 - sstep(0.0, 110.0, dx)
		if L.has("skin_x1"):
			# the skin slide stops before the far leg next to it: its corner with the belly line must move with the body, or the line breaks there
			colw *= 1.0 - sstep(L.skin_x1 - 45.0, L.skin_x1, p.x)
		var up: float = max(r, colw * sstep(L.p.y, jx + 10.0, p.y))
		leg_split(w, L, p.y, r, up)
		near += up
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
		# far hind leg has its own mesh + texture (split); far front stays here: its right edge is the chest outline
		var vis: float = 0.0 if L.split else c * sstep(ye + 8.0, ye + 34.0, p.y) * (1.0 - near)
		leg_split(w, L, p.y, vis)
		used += vis
		farw += vis
		if vis > 0.5 and group == "body":
			group = "far"
	# the tail is its own mesh (tail_weights): nothing of the body turns with it
	var tail := 0.0
	w["Hip/Tail1/Tail2"] = 0.0
	w["Hip/Tail1"] = 0.0
	var head := region_w(HEAD_POLY, p, 60.0) * (1.0 - tail) * (1.0 - used)
	var el := region_w(EARL_POLY, p, 30.0)
	var er := region_w(EARR_POLY, p, 30.0)
	var hp := "Hip/Spine/Chest/Neck/Head"
	w[hp + "/EarL"] = head * el
	w[hp + "/EarR"] = head * er * (1.0 - el)
	w[hp] = head * (1.0 - el) * (1.0 - er)
	var rest: float = max(0.0, 1.0 - used - tail - head)
	var cs := sstep(290.0, 380.0, p.x)
	var cc := sstep(460.0, 560.0, p.x)
	w["Hip"] = rest * (1.0 - cs)
	w["Hip/Spine"] = rest * (cs - cc)
	w["Hip/Spine/Chest"] = rest * cc
	w["_far"] = farw
	w["_group"] = group
	return w

## foot offset from rest, plus swing amount (0 in stance) for the paw curl
func foot(L: Dictionary, ph: float) -> Array:
	if ph < DUTY:
		return [Vector2(STRIDE / 2.0 - STRIDE * (ph / DUTY), 0.0), 0.0]
	var u := (ph - DUTY) / (1.0 - DUTY)
	var e := 2.0 * u * u if u < 0.5 else 1.0 - 2.0 * (1.0 - u) * (1.0 - u)
	return [Vector2(-STRIDE / 2.0 + STRIDE * e, L.lift * sin(PI * u)), sin(PI * u)]

## paw bone turn (world, radians) over the step: + = toes trail back (swing), - = heel lifts (push-off)
func paw_turn(L: Dictionary, ph: float) -> float:
	if ph < DUTY:
		return -L.heel * sstep(DUTY - 0.22, DUTY, ph)
	var u := (ph - DUTY) / (1.0 - DUTY)
	return L.curl * sin(PI * u) - L.heel * (1.0 - u) * (1.0 - u)

## rest-pose angles of a leg: [upper, shin, paw] (world)
func leg_rest(L: Dictionary) -> Array:
	return [(L.j1 - L.p).angle(), (L.j2 - L.j1).angle(), (Vector2(L.cx, L.foot) - L.j2).angle()]

var ik_miss := 0.0   # worst distance a paw could not reach (px), printed after baking

## Bone values for one moment. walk=1: cyc = 0..1 of the cycle. walk=0: idle, t = seconds.
## crouch (radians, < 0 = rump down): the whole body turns around the shoulder, legs stay planted (IK), head stays level
func pose(cyc: float, t: float, walk: float, crouch: float = 0.0) -> Dictionary:
	var it := 1.0 - walk
	var bob := -BOB * walk * cos(4.0 * PI * (cyc - 0.1)) - it * 2.5 * sin(TAU * t / 2.6)
	var pitch := walk * 0.012 * sin(TAU * (cyc - 0.3))
	var chest_rot := walk * -0.018 * sin(TAU * (cyc - 0.05)) + it * 0.006 * sin(TAU * t / 2.6)
	var hip_p := CROUCH_P + (HIP_P - CROUCH_P).rotated(crouch) + Vector2(0, bob)
	var hip := Transform2D(pitch + crouch, hip_p)
	var spine := hip * Transform2D(chest_rot * 0.5, SPINE_P - HIP_P)
	var chest := spine * Transform2D(chest_rot * 0.5, CHEST_P - SPINE_P)
	var o := {"Hip:position": hip_p, "Hip:rotation": pitch + crouch,
		"Hip/Spine:rotation": chest_rot * 0.5, "Hip/Spine/Chest:rotation": chest_rot * 0.5}
	for L in LEGS:
		var ph := fposmod(cyc + L.phase, 1.0)
		var f: Array = foot(L, ph)
		var off: Vector2 = f[0] * walk
		var par: Transform2D = chest if L.front else hip
		var parent_p: Vector2 = CHEST_P if L.front else HIP_P
		var rest := leg_rest(L)
		var l1: float = (L.j1 - L.p).length()
		var l2: float = (L.j2 - L.j1).length()
		var l3: float = (Vector2(L.cx, L.foot) - L.j2).length()
		# paw end planted on the ground; paw bone turned (heel lift / flick) → hock / wrist position
		var end := Vector2(L.cx + off.x, L.foot - off.y)
		var a3: float = rest[2] + paw_turn(L, ph) * walk
		var j2 := end - Vector2(l3, 0).rotated(a3)
		if ph >= DUTY:
			# swing: the hock / wrist leads along the step path, the paw just hangs behind it
			var u := (ph - DUTY) / (1.0 - DUTY)
			j2 = j2.lerp(L.j2 + Vector2(off.x, -off.y), sstep(0.0, 0.35, u) * walk)
		# 2-bone IK from the hip / shoulder to the hock / wrist, bending the same way as at rest
		var pw: Vector2 = par * (L.p - parent_p)
		var dv := j2 - pw
		var d := dv.length()
		ik_miss = max(ik_miss, d - (l1 + l2))
		d = clamp(d, abs(l1 - l2) + 0.5, l1 + l2 - 0.01)
		var bend: float = sign(wrapf(rest[0] - (L.j2 - L.p).angle(), -PI, PI))
		var a1: float = dv.angle() + bend * acos(clamp((l1 * l1 + d * d - l2 * l2) / (2.0 * l1 * d), -1.0, 1.0))
		var j1 := pw + Vector2(l1, 0).rotated(a1)
		var a2: float = (j2 - j1).angle()
		var pr: float = par.get_rotation()
		if not L.far:
			var jp := junction(L)
			var top: Vector2 = j1 + (jp - L.j1).rotated(a2 - rest[1])
			o[skin_path(L) + ":position"] = top
		if OS.get_environment("CAT_DEBUG") == "path" and walk > 0.5:
			var tip: Vector2 = j2 + Vector2(l3, 0).rotated(a3)
			print("%s ph=%.2f hock=(%.0f,%.0f) tip=(%.0f,%.0f) knee=(%.0f,%.0f)" % [L.id, ph, j2.x - L.j2.x, j2.y - L.j2.y,
				tip.x - L.cx, tip.y - L.foot, j1.x - L.j1.x, j1.y - L.j1.y])
		if OS.get_environment("CAT_DEBUG") == "1" and walk > 0.5:
			print("%s ph=%.2f up=%+.2f shin=%+.2f paw=%+.2f (deg, change from rest)" % [L.id, ph,
				rad_to_deg(wrapf(a1 - pr - rest[0], -PI, PI)), rad_to_deg(wrapf(a2 - a1 - rest[1] + rest[0], -PI, PI)),
				rad_to_deg(wrapf(a3 - a2 - rest[2] + rest[1], -PI, PI))])
		o[seg_path(L, 0) + ":rotation"] = rest[0] + wrapf(a1 - pr - rest[0], -PI, PI)
		o[seg_path(L, 1) + ":rotation"] = (rest[1] - rest[0]) + wrapf(a2 - a1 - (rest[1] - rest[0]), -PI, PI)
		o[seg_path(L, 2) + ":rotation"] = (rest[2] - rest[1]) + wrapf(a3 - a2 - (rest[2] - rest[1]), -PI, PI)
	var lag := TAU * cyc * 2.0
	var tt := TAU * t / IDLE_LEN
	o["Hip/Tail1:rotation"] = walk * 0.06 * SWAY * sin(lag) + it * 0.04 * sin(tt)
	o["Hip/Tail1/Tail2:rotation"] = walk * 0.08 * SWAY * sin(lag - 0.9) + it * 0.05 * sin(tt - 0.7)
	o["Hip/Spine/Chest/Neck:rotation"] = walk * 0.005 * sin(TAU * (cyc * 2.0 - 0.25)) - chest_rot * 0.3 - crouch
	o["Hip/Spine/Chest/Neck/Head:rotation"] = walk * 0.006 * sin(TAU * (cyc * 2.0 - 0.15)) + it * 0.02 * sin(tt + 1.0)
	o["Hip/Spine/Chest/Neck/Head:position"] = HEAD_P - NECK_P + Vector2(0, -bob * HEAD_HOLD)
	# ears: lag a little behind the head bob; idle = a quick twitch now and then
	var tw := 0.0
	var ph := fmod(t, IDLE_LEN)
	if ph > 3.4 and ph < 3.8:
		tw = sin(PI * (ph - 3.4) / 0.4)
	o["Hip/Spine/Chest/Neck/Head/EarL:rotation"] = walk * 0.03 * SWAY * sin(TAU * (cyc * 2.0 - 0.35)) - it * 0.12 * tw
	o["Hip/Spine/Chest/Neck/Head/EarR:rotation"] = walk * 0.03 * SWAY * sin(TAU * (cyc * 2.0 - 0.45)) + it * 0.04 * tw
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
	build()

func make_skeleton(root: Node2D) -> Skeleton2D:
	# ---- skeleton ----
	var skel := Skeleton2D.new()
	skel.name = "Skeleton"
	attach(root, skel, root)
	var hip := bone("Hip", HIP_P, 0.0, (SPINE_P - HIP_P).length(), (SPINE_P - HIP_P).angle())
	attach(skel, hip, root)
	var spine := bone("Spine", SPINE_P - HIP_P, 0.0, (CHEST_P - SPINE_P).length(), (CHEST_P - SPINE_P).angle())
	attach(hip, spine, root)
	var chest := bone("Chest", CHEST_P - SPINE_P, 0.0, (NECK_P - CHEST_P).length(), (NECK_P - CHEST_P).angle())
	attach(spine, chest, root)
	# as drawn: shoulder → neck root → head centre, ears hang off the head centre
	var neck := bone("Neck", NECK_P - CHEST_P, 0.0, (HEAD_P - NECK_P).length(), (HEAD_P - NECK_P).angle())
	attach(chest, neck, root)
	var head := bone("Head", HEAD_P - NECK_P, 0.0, 60.0, -PI / 2.0)
	attach(neck, head, root)
	attach(head, bone("EarL", EARL_P - HEAD_P, 0.0, (EARL_TIP - EARL_P).length(), (EARL_TIP - EARL_P).angle()), root)
	attach(head, bone("EarR", EARR_P - HEAD_P, 0.0, (EARR_TIP - EARR_P).length(), (EARR_TIP - EARR_P).angle()), root)
	var t1 := bone("Tail1", T1_P - HIP_P, 0.0, (T2_P - T1_P).length(), (T2_P - T1_P).angle())
	attach(hip, t1, root)
	attach(t1, bone("Tail2", T2_P - T1_P, 0.0, (T3_P - T2_P).length(), (T3_P - T2_P).angle()), root)
	for L in LEGS:
		var par: Bone2D = chest if L.front else hip
		var parent_p: Vector2 = CHEST_P if L.front else HIP_P
		var r := leg_rest(L)
		var l1: float = (L.j1 - L.p).length()
		var l2: float = (L.j2 - L.j1).length()
		var l3: float = (Vector2(L.cx, L.foot) - L.j2).length()
		var up := bone("Leg" + L.id, L.p - parent_p, r[0], l1, 0.0)
		attach(par, up, root)
		var shin := bone("Shin" + L.id, Vector2(l1, 0), r[1] - r[0], l2, 0.0)
		attach(up, shin, root)
		attach(shin, bone("Paw" + L.id, Vector2(l2, 0), r[2] - r[1], l3, 0.0), root)
		if not L.far:
			var sk := bone("Skin" + L.id, junction(L), 0.0, 30.0, -PI / 2.0)
			sk.set("editor_settings/show_bone_gizmo", false)
			attach(skel, sk, root)
	return skel

func build() -> void:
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
	var root := Node2D.new()
	root.name = "Cat"
	var skel := make_skeleton(root)
	var head := skel.get_node("Hip/Spine/Chest/Neck/Head")
	var sbs := make_textures(img)
	if not ResourceLoader.exists("res://art/cat_body.png") or not ResourceLoader.exists("res://art/cat_far.png") or not ResourceLoader.exists("res://art/cat_tail.png"):
		print("textures written; run --import, then this script again")
		quit()
		return
	var tex_body: Texture2D = load("res://art/cat_body.png")
	var tex_far: Texture2D = load("res://art/cat_far.png")
	var far_img := Image.load_from_file("res://art/cat_far.png")
	# far legs: own vertices (not stitched to the body), rigid thigh + lower leg
	var fv := PackedVector2Array()
	var fw := []
	var ftris := []
	var fvid := {}
	for L in LEGS:
		if not L.far or not L.split:
			continue
		var z := far_zone(L)
		var top := 9999
		for x in sbs[L.id].keys():
			top = min(top, sbs[L.id][x] - 64)
		for j in range(int(top / CELL), ny):
			for i in range(int(z[0] / CELL), int(z[1] / CELL) + 1):
				var found := false
				for y in range(max(top, j * CELL - 2), min(H, j * CELL + CELL + 2), 2):
					for x in range(max(z[0], i * CELL - 2), min(z[1] + 1, i * CELL + CELL + 2), 2):
						if far_img.get_pixel(x, y).a > 0.03:
							found = true
							break
					if found:
						break
				if not found:
					continue
				var ids := []
				for cc in [[i, j], [i + 1, j], [i, j + 1], [i + 1, j + 1]]:
					var key: String = "%s:%d:%d" % [L.id, cc[0], cc[1]]
					if not fvid.has(key):
						fvid[key] = fv.size()
						var p := Vector2(cc[0] * CELL, min(cc[1] * CELL, H))
						fv.append(p)
						var w := {}
						for path in bw.keys():
							w[path] = 0.0
						# the top of the far leg (hidden under the belly, and for the front leg also its right
						# outline = the chest outline) stays pinned to the body, so it never slides out from
						# under the belly line; the leg swings fully from ~70px below the belly line down
						var by: float = sbs[L.id][clampi(int(p.x), int(z[0]), int(z[1]))]
						var pin := 1.0 - sstep(by - 10.0, by + 70.0, p.y)
						leg_split(w, L, p.y, 1.0 - pin)
						w[leg_parent(L)] = pin
						fw.append(w)
					ids.append(fvid[key])
				ftris.append(PackedInt32Array([ids[0], ids[1], ids[2]]))
				ftris.append(PackedInt32Array([ids[1], ids[3], ids[2]]))
	# tail mesh (attached first = drawn behind everything else)
	var tail_img := Image.load_from_file("res://art/cat_tail.png")
	var tv := PackedVector2Array()
	var tw := []
	var ttris := []
	var tvid := {}
	for j in ny:
		for i in int(TAIL_X1 / CELL) + 1:
			var found := false
			for y in range(max(0, j * CELL - 2), min(H, j * CELL + CELL + 2), 2):
				for x in range(max(0, i * CELL - 2), min(W, i * CELL + CELL + 2), 2):
					if tail_img.get_pixel(x, y).a > 0.02:
						found = true
						break
				if found:
					break
			if not found:
				continue
			var ids := []
			for cc in [[i, j], [i + 1, j], [i, j + 1], [i + 1, j + 1]]:
				var key: int = cc[1] * (nx + 1) + cc[0]
				if not tvid.has(key):
					tvid[key] = tv.size()
					var p := Vector2(cc[0] * CELL, min(cc[1] * CELL, H))
					tv.append(p)
					tw.append(tail_weights(p))
				ids.append(tvid[key])
			ttris.append(PackedInt32Array([ids[0], ids[1], ids[2]]))
			ttris.append(PackedInt32Array([ids[1], ids[3], ids[2]]))
	var tail_poly := Polygon2D.new()
	tail_poly.name = "Tail"
	tail_poly.texture = load("res://art/cat_tail.png")
	tail_poly.polygon = tv
	tail_poly.uv = tv
	tail_poly.polygons = ttris
	attach(root, tail_poly, root)
	tail_poly.skeleton = tail_poly.get_path_to(skel)
	for path in bw.keys():
		var arr := PackedFloat32Array()
		for w in tw:
			arr.append(w.get(path, 0.0))
		tail_poly.add_bone(NodePath(path), arr)
	var far_poly := Polygon2D.new()
	far_poly.name = "FarHind"
	far_poly.texture = tex_far
	far_poly.polygon = fv
	far_poly.uv = fv
	far_poly.color = Color(0.946, 0.91, 0.874)
	far_poly.polygons = ftris
	attach(root, far_poly, root)
	far_poly.skeleton = far_poly.get_path_to(skel)
	for path in bw.keys():
		var arr := PackedFloat32Array()
		for w in fw:
			arr.append(w[path])
		far_poly.add_bone(NodePath(path), arr)
	for g in ["far", "body", "near"]:
		var poly := Polygon2D.new()
		poly.name = {"far": "FarFront", "body": "Body", "near": "NearLegs"}[g]
		poly.texture = tex_body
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
	face.position = -HEAD_P + FACE_OFF   # face.gd draws in image px; the Head bone sits at the head centre
	face.z_index = 1
	attach(head, face, root)
	make_anims(root)
	var ps := PackedScene.new()
	ps.pack(root)
	var err := ResourceSaver.save(ps, "res://cat.tscn")
	print("cat.tscn saved err=%d verts=%d tris far=%d body=%d near=%d ik_miss=%.2f" % [err, n, tris.far.size(), tris.body.size(), tris.near.size(), ik_miss])
	quit()

func make_anims(root: Node2D) -> void:
	# ---- animations ----
	var lib := AnimationLibrary.new()
	lib.add_animation("walk", bake(true))
	lib.add_animation("idle", bake(false))
	lib.add_animation("crouch_test", bake_crouch(deg_to_rad(16.0)))
	lib.add_animation("crouch_test4", bake_crouch(deg_to_rad(4.0)))
	var ap := AnimationPlayer.new()
	ap.name = "Anim"
	attach(root, ap, root)
	ap.add_animation_library("", lib)
	ap.autoplay = "walk"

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

## test: the standing cat lowers its rump (turns around the shoulder) to `amount`, holds, comes back
func bake_crouch(amount: float) -> Animation:
	var a := Animation.new()
	a.length = 3.0
	var keys := 60
	var tr := {}
	for k in keys + 1:
		var time := a.length * k / keys
		var c := -amount * (sstep(0.0, 1.0, time) - sstep(2.0, 3.0, time))
		var P := pose(0.0, 0.0, 0.0, c)
		for prop in P.keys():
			if not tr.has(prop):
				var i := a.add_track(Animation.TYPE_VALUE)
				a.track_set_path(i, NodePath("Skeleton/" + prop))
				a.track_set_interpolation_type(i, Animation.INTERPOLATION_LINEAR)
				tr[prop] = i
			a.track_insert_key(tr[prop], time, P[prop])
	return a
