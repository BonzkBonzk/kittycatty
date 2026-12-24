@tool
class_name CurveCat
extends Node2D
## 曲线猫: the whole cat except the head is drawn live from curves, no pose pictures.
##   shape   = control points; every pose is one set of points, in-betweens are computed
##   fill    = flat cream; outline, hairs, light and shadow = strips peeled off the user's own
##             picture (tools/curve/peel.py -> curve_art.gd), laid along the skeleton's lines
##   head    = cut out of the same picture, moved / turned as a whole; face = sit_face.gd
##   paws    = drive the legs: a planted paw stays where it is, the leg above follows
## Coordinates = cat.png pixels (the approved walking cat stands exactly on its own drawing).
## Layers back to front: tail - far legs - trunk - near hind leg (one line with the back) - near front leg - head.

# ---- values set by the controller every frame ----
var fwd := 0.0          # 0 = sitting .. 1 = standing: how far the body has moved forward
var rise := 0.0         # 0 = sitting .. 1 = standing: how far the rump is up
var bow := 0.0          # 0 = standing .. 1 = chest on the floor, rump up
var tail_bow := 0.0     # the tail goes up on its own time
var tear := 0.0
var tail_p := 0.0       # same for the tail (runs a little late)
var tail_wag := 0.0     # radians at the tip
var bob := 0.0          # body up / down
var belly := 0.0        # belly sag, lags the body
var hip_y := 0.0        # rump / shoulder rise and fall with the leg they carry
var chest_y := 0.0
var breath := 0.0       # 0..1
var head_off := Vector2.ZERO
var head_rot := 0.0
var paws := {}          # id -> {off: Vector2 from the standing spot, turn: radians}
var body_fat := 1.0     # belly / back thickness (variant test)
var fill := Color("fdf0e0")
var lid := 0.0
var yawn := 0.0
var blink := false
var look := Vector2.ZERO # eyes
var shut := 0.0         # blink, 0..1
var ear_l := 0.0        # flick
var ear_r := 0.0
var ear_flat := 0.0      # 0..1 both ears lie flat to the sides (sitting only); the triangle stays a triangle
var hold := 0.0          # 1 = the body keeps its resting outline, only the head moves (being petted)
var lean := 0.0          # weight to one side: the whole cat tips a very little over its paws, they stay where they are
var swat := 0.0          # 0..1 the near front paw is lifted to bat (sitting only)
var happy := 0.0        # eyes ⌒ ⌒
var smile := 0.0        # little open mouth
var big := 0.0          # eyes wide open
var eyes := []          # drawn expressions from FaceArt.FACES: eyes [left, right], mouth [name, open 0..1]; empty = the plain face
var mouth := []
var blush := 0.0        # rosy cheeks
var new_face := {}      # cat_face.gd: {open, slack, gape, oh, blush}; empty = the old face
var deep := 0.0         # breathing of a sleeping cat: bigger

var _belly := PackedVector2Array()
var foot_turn := {"FN": 0.0, "FF": 0.0}
var reach := {}         # front legs: shoulder to paw, 1 = as long as when standing
var report := {}        # what was drawn this frame, for the automatic check (tools/curve/check.py)
var bad_fill := 0       # shapes that could not be filled (must stay 0)

const SHADE := Color("e0ba99")
# the heads without nose, whiskers, blush (tools/curve/clean_head.py): cat_face.gd draws them
const BLANK := {CurveArt.HEAD: preload("res://art/curve/c_head_blank.png"), CurveArt.HEAD_SIT: preload("res://art/curve/c_head_sit_blank.png"), CurveArt.HEAD_BOW: preload("res://art/curve/c_head_bow_blank.png")}
const NECK := Vector2(690, 480)         # the head turns around this point
const NOSE := Vector2(814.5, 342)
const FAR := Color(0.965, 0.935, 0.90)
const TAIL_I := 5                       # the tail hangs on this point of the back line

# The outlines of the three key poses are the user's own drawing (curve_art.gd): _PTS = standing, _SIT_PTS, _BOW_PTS.
# back + near hind leg, one line: neck, back, rump, heel, paw, up the shin, thigh crease
const BACK_PAW: Array[float] = [0, 0, 0, 0, 0, 0, 0, 0.06, 0.2, 0.5, 0.85, 1, 1, 1, 1, 0.92, 0.7, 0.35, 0.1, 0]
const REST_BOW := {"HN": Vector2.ZERO, "HF": Vector2(-59, 0), "FN": Vector2(274, 0), "FF": Vector2(256, 0)}      # where the paws are in the stretch
const LEG_PAW: Array[float] = [0, 0.2, 0.6, 0.95, 1, 1, 1, 1, 0.95, 0.75, 0.35, 0]
# tail, relative to the point it hangs on: upper root, over the tip, lower root

# ---- skeleton ----
# Lines are not pulled from pose to pose any more: that made the back 35 % longer and the shoulders 20 % thinner.
# The standing outline hangs on a spine of fixed length; every outline point keeps its place along the spine and its
# distance from it. An action can only bend / turn the spine, so the body can't get longer, thinner or fatter.
const HIP := Vector2(215, 540)
const SPINE := 425.0                    # hip -> shoulder
const BOW_HIP := 0.43                   # radians the spine points down at the hip / at the shoulder in a full bow
const BOW_CHEST := 0.365
const BOW_SHIFT := Vector2(-12, -44)     # the weight goes back
const FLOOR := 862.0
const HIND_BEND: Array[float] = [1, 1, 1, 1, 1, 1, 1, 0.85, 0.55, 0.25, 0, 0, 0, 0, 0, 0, 0.1, 0.3, 0.5, 0.7]
const PAW_LIES := 1.08
# the near front leg lifted to bat, same order as FN_SIT_PTS: underside from the shoulder over the elbow to the heel of the paw, toes, back of the paw, upper side
const FN_SWAT: Array[Vector2] = [Vector2(340, 632), Vector2(430, 658), Vector2(528, 646), Vector2(590, 602), Vector2(624, 568), Vector2(674, 560), Vector2(722, 524), Vector2(730, 474), Vector2(690, 434), Vector2(624, 436), Vector2(545, 528), Vector2(425, 562)]
const PADS := [[Vector2(700, 522), Vector2(13, 22), 0.35], [Vector2(716, 484), Vector2(7, 11), 0.05], [Vector2(706, 463), Vector2(7, 11), -0.45], [Vector2(688, 450), Vector2(7, 10), -0.9]]      # seen from the side: the palm looks at the finger
# a front leg stretched out: even thickness, round end (a standing leg is wide at the top, turned over it looks like a wedge)
const FN_OUT: Array[Vector2] = [Vector2(558.5, 659), Vector2(556.5, 719), Vector2(554.5, 774), Vector2(555.5, 826), Vector2(572.5, 868), Vector2(614.5, 889), Vector2(656.5, 872), Vector2(675.5, 832), Vector2(673.5, 794), Vector2(670.5, 759), Vector2(669.5, 719), Vector2(669.5, 659)]
const FF_OUT: Array[Vector2] = [Vector2(719, 617), Vector2(718, 697), Vector2(717, 754), Vector2(718, 806), Vector2(736, 848), Vector2(778, 869), Vector2(820, 852), Vector2(839, 812), Vector2(837, 774), Vector2(834, 739), Vector2(833, 697), Vector2(833, 617)]
const SHOULDER := {"FN": Vector2(601, 560), "FF": Vector2(773, 557)}


var _face: Node2D
var _new: CatFace
var fx := []             # little effects of the action (cat_fx.gd)
var _fx: CatFx
const CROWN := Vector2(778, 118)        # top of the head, between the ears

func _ready() -> void:
	_face = Node2D.new()
	_face.set_script(load("res://sit_face.gd"))
	_face.marks = false
	add_child(_face)
	_new = CatFace.new()
	add_child(_new)
	_fx = CatFx.new()
	add_child(_fx)
	for id in ["HN", "HF", "FN", "FF"]:
		paws[id] = {"off": Vector2.ZERO, "turn": 0.0}
	_keys()

func refresh() -> void:
	var h := _head_xf()
	_face.transform = h * Transform2D(0.0, NOSE)
	_face.lid = lid
	_face.yawn = yawn
	_face.blink = blink
	_face.tear = tear
	_face.crayon = true
	_face.look = look
	_face.shut = shut
	_face.happy = happy
	_face.smile = smile
	_face.big = big
	_face.eyes = eyes
	_face.mouth = mouth
	_face.mouth_turn = -0.95 * maxf(head_rot, 0.0)
	_face.blush = blush
	_face.sit = rise < 0.5
	_face.visible = new_face.is_empty()
	_new.visible = not _face.visible
	_new.transform = _face.transform
	if _new.visible:
		_new.transform = _face.transform * Transform2D(0.0, new_face.get("at", Vector2.ZERO))      # 五官在头上移一点 = 脸转过去
		_new.open = new_face.open
		_new.joy = new_face.get("joy", 0.0)
		_new.hiss = new_face.get("hiss", 0.0)
		_new.tense = new_face.get("tense", 0.0)
		_new.wince = new_face.get("wince", 0.0)
		_new.worry = new_face.get("worry", 0.0)
		_new.gape = new_face.gape
		_new.oh = new_face.oh
		_new.slack = new_face.slack
		_fx.bubble_at = Vector2(25, 6)               # 从新鼻子的右下边冒出来，不挡嘴和眼睛
		_fx.bubble_to = Vector2(0.84, 0.54)
		_fx.bubble_r = 31.0
		_new.blush = new_face.blush
		_new.look = look
	_fx.show_fx(fx, h * NOSE, h * CROWN, breath, h.get_rotation() - CurveArt.HEAD_SIT_ROT * 0.5)
	queue_redraw()

func _head_xf() -> Transform2D:
	var sit := CurveArt.HEAD_SIT_AT
	var base := Vector2(lerpf(sit.x, 0, fwd), lerpf(sit.y, 0, rise)) + (_bend(NECK) - NECK) + _res_head * _key() + head_off + Vector2(lean * (FLOOR - 430.0), 0)
	return Transform2D(head_rot + CurveArt.HEAD_SIT_ROT * (1.0 - rise), NECK + base) * Transform2D(0.0, -NECK)

# ---- the lowest point of the stretch is the drawing too ----
# The skeleton brings every line almost there; what is left (small) is added as the body goes down.
var _res := {}
var _res_head := Vector2.ZERO
var _nape: Array[Vector2] = []          # where the back / chest line goes under the head: standing, sitting, bowed
var _chin: Array[Vector2] = []

func _key() -> float:
	return smoothstep(0.0, 1.0, bow)

func _keys() -> void:
	var keep := [fwd, rise, bow, paws.duplicate(true)]
	for k in 3:
		fwd = 0.0 if k == 1 else 1.0
		rise = fwd
		bow = 1.0 if k == 2 else 0.0
		for id in paws:
			paws[id].off = REST_BOW[id] if k == 2 else Vector2.ZERO
		if k == 2:
			_res_head = CurveArt.HEAD_BOW_AT - (_bend(NECK) - NECK)
			var l := _lines()
			var goal := {"back": CurveArt.BACK_BOW_PTS, "belly": CurveArt.BELLY_BOW_PTS, "chest": CurveArt.CHEST_BOW_PTS, "FN": CurveArt.FN_BOW_PTS, "FF": CurveArt.FF_BOW_PTS, "HF": CurveArt.HF_BOW_PTS}
			for n in goal:
				var r := PackedVector2Array()
				for i in goal[n].size():
					r.append(goal[n][i] - l[n][i])
				_res[n] = r
		var g := _lines()
		var h := _head_xf().affine_inverse()
		_nape.append(h * g.back[0])
		_chin.append(h * g.chest[4])
	fwd = keep[0]
	rise = keep[1]
	bow = keep[2]
	paws = keep[3]

# ---- shapes ----
func _mix(sit: Array[Vector2], st: Array[Vector2]) -> PackedVector2Array:
	var o := PackedVector2Array()
	for i in sit.size():
		o.append(Vector2(lerpf(sit[i].x, st[i].x, fwd), lerpf(sit[i].y, st[i].y, rise)))
	return o

## the direction of the spine at u (0 = hip, 1 = shoulder; straight on beyond both ends)
func _spine_dir(u: float) -> float:
	return bow * lerpf(BOW_HIP, BOW_CHEST, clampf(u, 0.0, 1.0))

## where a point of the standing cat goes when the spine bends
func _bend(p: Vector2) -> Vector2:
	if bow == 0.0:
		return p
	var u := (p.x - HIP.x) / SPINE
	var at := HIP + BOW_SHIFT * bow
	var n := 16
	for i in n:                         # walk along the spine: its length never changes
		var a := _spine_dir(u * (i + 0.5) / n)
		at += Vector2(cos(a), sin(a)) * (u * SPINE / n)
	return at + Vector2(0, p.y - HIP.y).rotated(_spine_dir(u))

## a front leg = shoulder + a shaft of fixed length + the paw. The shaft is measured from the paw, its top slides into the body.
func _limb(p: PackedVector2Array, st: Array[Vector2], id: String) -> PackedVector2Array:
	var paw: Vector2 = st[5] + paws[id].off
	var sh := _bend(SHOULDER[id])
	var rest: Vector2 = SHOULDER[id] - st[5]
	var turn := rest.angle_to(sh - paw)
	reach[id] = (sh - paw).length() / rest.length()
	# the whole leg turns as one piece around the middle of the paw, the paw a little further, so it lies down
	# and keeps its round end; only what would go into the floor is laid flat
	var out: Array[Vector2] = FN_OUT if id == "FN" else FF_OUT
	var lies := smoothstep(0.1, 0.8, bow)
	var mid := Vector2(9, -29).lerp(Vector2(10, -42), lies)     # the middle of the paw shape: turning never moves it
	var o := PackedVector2Array()
	foot_turn[id] = turn * PAW_LIES * smoothstep(0.0, 0.15, bow)
	for i in p.size():
		var k: float = lerpf(1.0, PAW_LIES, LEG_PAW[i])
		var q := paw + mid - Vector2(0, 11.0 * lies) + (st[i].lerp(out[i], lies) - st[5] - mid).rotated(turn * k)
		q.y = minf(q.y, paw.y)
		o.append((p[i] + paws[id].off * LEG_PAW[i]).lerp(q, smoothstep(0.0, 0.15, bow)))
	return o

## moves the paw end of a leg line to where the paw is; turn = the paw tips around the ankle
func _place(p: PackedVector2Array, w: Array[float], id: String, ankle: Vector2) -> void:
	var off: Vector2 = paws[id].off
	var turn: float = paws[id].turn
	for i in p.size():
		if w[i] > 0.0:
			var t := ankle + (p[i] - ankle).rotated(turn * w[i])
			p[i] = p[i].lerp(t, smoothstep(0.5, 1.0, w[i])) + off * w[i]

## smooth curve through the points, one point every ~STEP px
const STEP := 5.0
func _smooth(p: PackedVector2Array) -> PackedVector2Array:
	var o := PackedVector2Array()
	var n := p.size()
	for i in n - 1:
		var a := p[i - 1] if i > 0 else p[0] * 2.0 - p[1]
		var d := p[i + 2] if i + 2 < n else p[n - 1] * 2.0 - p[n - 2]
		var k := maxi(2, int(ceil(p[i].distance_to(p[i + 1]) / STEP)))
		for j in k:
			o.append(p[i].cubic_interpolate(p[i + 1], a, d, float(j) / k))
	o.append(p[n - 1])
	return o

## the same curve, only from control point a to control point b
func _smooth_part(p: PackedVector2Array, a: float, b: float) -> PackedVector2Array:
	var o := PackedVector2Array()
	for i in p.size() - 1:
		var k := maxi(2, int(ceil(p[i].distance_to(p[i + 1]) / STEP)))
		for j in k:
			var u := i + float(j) / k
			if u >= a and u <= b:
				o.append(p[i].cubic_interpolate(p[i + 1], p[maxi(i - 1, 0)], p[mini(i + 2, p.size() - 1)], u - i))
	return o

func _fill(p: PackedVector2Array, c: Color) -> void:
	var t := Geometry2D.triangulate_polygon(p)
	if not t.is_empty():
		draw_colored_polygon(p, c)
		return
	# the outline crosses itself for a moment: split it into clean pieces first
	var ok := false
	for q in Geometry2D.offset_polygon(p, 0.3):
		if not Geometry2D.is_polygon_clockwise(q) and not Geometry2D.triangulate_polygon(q).is_empty():
			draw_colored_polygon(q, c)
			ok = true
	if not ok:
		bad_fill += 1

## one strip of the user's own drawing (hairs, line, light and shadow next to it), laid along a line of the skeleton.
## p = the control points (same number as in the drawing), us = where each of them is on the strip.
func _strip(p: PackedVector2Array, tex: Texture2D, us: Array[float], depth: float, fade0 := 0.0, fade1 := 0.0, alpha := 1.0) -> void:
	if alpha <= 0.0:
		return
	var c := PackedVector2Array()
	var u := PackedFloat32Array()
	var n := p.size()
	for i in n - 1:
		var a := p[i - 1] if i > 0 else p[0] * 2.0 - p[1]
		var d := p[i + 2] if i + 2 < n else p[n - 1] * 2.0 - p[n - 2]
		var k := maxi(2, int(ceil(p[i].distance_to(p[i + 1]) / STEP)))
		for j in k:
			c.append(p[i].cubic_interpolate(p[i + 1], a, d, float(j) / k))
			u.append(lerpf(us[i], us[i + 1], float(j) / k))
	c.append(p[n - 1])
	u.append(us[n - 1])
	var m := c.size()
	var pts := PackedVector2Array()
	var uv := PackedVector2Array()
	var col := PackedColorArray()
	var idx := PackedInt32Array()
	for i in m:
		var d := (c[mini(i + 2, m - 1)] - c[maxi(i - 2, 0)]).normalized()
		var inw := Vector2(d.y, -d.x)
		pts.append(c[i] - inw * CurveArt.OUT)
		pts.append(c[i] + inw * depth)
		uv.append(Vector2(u[i], 0.0))
		uv.append(Vector2(u[i], 1.0))
		var t := i / (m - 1.0)
		var a := 1.0
		if fade0 > 0.0:
			a *= smoothstep(0.0, fade0, t)
		if fade1 > 0.0:
			a *= smoothstep(0.0, fade1, 1.0 - t)
		var q := Color(1, 1, 1, a * alpha)
		col.append(q)
		col.append(q)
		if i < m - 1:
			var k := i * 2
			idx.append_array([k, k + 1, k + 2, k + 1, k + 3, k + 2])
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), idx, pts, col, uv, PackedInt32Array(), PackedFloat32Array(), tex.get_rid())

## the drawing of the pose the cat is in; on the way between two poses one line turns into the other (they lie on the same curve)
func _pose_strip(p: PackedVector2Array, st: Array, sit: Array, low: Array, w_sit: float, w_low: float, fade0 := 0.0, fade1 := 0.0) -> void:
	var w := w_sit if w_sit > 0.0 else w_low
	var b := sit if w_sit > 0.0 else low
	if w < 1.0:
		_strip(p, st[0], st[1], st[2], fade0, fade1, minf(1.0, 2.0 - 2.0 * w))
	_strip(p, b[0], b[1], b[2], fade0, fade1, minf(1.0, 2.0 * w))

## an ear flicks: the grid points of the ear turn around its foot, the tip most
func _ear(a: Vector2, p: Vector2) -> Vector2:
	var up := smoothstep(150.0, 20.0, a.y) if a.x < 660.0 else smoothstep(120.0, -10.0, a.y)
	var v := ear_l if a.x < 660.0 else -ear_r
	if v == 0.0 or up <= 0.0:
		return p
	var foot := Vector2(590, 150) if a.x < 660.0 else Vector2(845, 120)
	return foot + (p - foot).rotated(-0.17 * v * up)

## ears flat: everything above the ear's base line moves with the tip, so straight edges stay straight
const EAR_FLAT := [[Vector2(500, 194), Vector2(660, 98), Vector2(555, 30), Vector2(464, 156)], [Vector2(779, 82), Vector2(932, 156), Vector2(872, 0), Vector2(988, 124)]]      # base, base, tip, tip lying flat
func _flat(p: Vector2) -> Vector2:
	for e in EAR_FLAT:
		var d: Vector2 = e[1] - e[0]
		var h: float = d.cross(p - e[0]) / d.cross(e[2] - e[0])
		var along: float = (p - e[0]).dot(d) / d.length_squared()
		if h > 0.0 and along > -0.6 and along < 1.35:
			var k: float = along - h * (e[2] - e[0]).dot(d) / d.length_squared()      # 0..1 along the base, without the height
			var off_edge := maxf(1.0 - h - k, 0.0) if e[0].x < 600.0 else maxf(k, 0.0)      # how far below the upper edge
			var edge := 1.0 - smoothstep(0.0, 0.30, off_edge)
			return p + (e[3] - e[2]) * h * ear_flat * smoothstep(1.35, 1.0, along) + Vector2(0, 13.0 * sin(PI * clampf(h / 0.42, 0.0, 1.0)) - 13.0 * sin(PI * clampf((h - 0.36) / 0.64, 0.0, 1.0))) * edge * ear_flat * ear_flat * smoothstep(1.35, 1.0, along)      # a small fold at the foot, then the edge stays a little round
	return p

## the head is the drawing itself: one for sitting / standing, one for the stretch. In between a grid moves ears, cheeks and
## whiskers of both to the same places. Eyes and mouth are drawn on top by sit_face.gd
func _head() -> void:
	var sit := rise < 1.0           # never sitting and bowed at once
	var m := 1.0 - smoothstep(0.0, 1.0, rise) if sit else smoothstep(0.1, 1.0, bow)
	var other := CurveArt.HEAD_GRID_SIT if sit else CurveArt.HEAD_GRID_BOW
	var pts := PackedVector2Array()
	var uva := PackedVector2Array()
	var uvb := PackedVector2Array()
	var r := CurveArt.HEAD_RECT
	for i in CurveArt.HEAD_GRID.size():
		var a := CurveArt.HEAD_GRID[i]
		var b := other[i]
		pts.append(_ear(a, a.lerp(b, m)))
		uva.append((a - r.position) / r.size)
		uvb.append((b - r.position) / r.size)
	var idx := PackedInt32Array()
	var n := CurveArt.GRID + 1
	if ear_flat > 0.0:          # finer grid, so the fold at the foot of the ear is clean
		const K := 4
		var fine := []
		for l in [pts, uva, uvb]:
			var o := PackedVector2Array()
			for y in CurveArt.GRID * K + 1:
				for x in CurveArt.GRID * K + 1:
					var cx := mini(x / K, CurveArt.GRID - 1)
					var cy := mini(y / K, CurveArt.GRID - 1)
					var u := float(x) / K - cx
					var i := cy * n + cx
					o.append(l[i].lerp(l[i + 1], u).lerp(l[i + n].lerp(l[i + n + 1], u), float(y) / K - cy))
			fine.append(o)
		pts = fine[0]
		for i in pts.size():
			pts[i] = _flat(pts[i])
		uva = fine[1]
		uvb = fine[2]
		n = CurveArt.GRID * K + 1
	for y in n - 1:
		for x in n - 1:
			var k := y * n + x
			idx.append_array([k, k + 1, k + n, k + 1, k + n + 1, k + n])
	var w := smoothstep(0.35, 0.65, m)
	for q in [[CurveArt.HEAD, uva, minf(1.0, 2.0 - 2.0 * w)], [CurveArt.HEAD_SIT if sit else CurveArt.HEAD_BOW, uvb, minf(1.0, 2.0 * w)]]:
		if q[2] > 0.0:
			var tex: Texture2D = q[0] if new_face.is_empty() else BLANK[q[0]]
			var col := PackedColorArray()
			col.resize(pts.size())
			col.fill(Color(1, 1, 1, q[2]))
			RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), idx, pts, col, q[1], PackedInt32Array(), PackedFloat32Array(), tex.get_rid())
	if ear_flat > 0.0:         # lying flat the upper edge gets thin: draw it again as thick as the other lines
		for e in [[Vector2(661, 101), Vector2(612, 61), Vector2(558, 32), Vector2(541, 42)], [Vector2(780, 85), Vector2(824, 40), Vector2(872, 4), Vector2(884, 12)]]:
			var l := PackedVector2Array()
			for i in 41:
				var u := i / 40.0
				l.append(_flat(e[0].lerp(e[1], u).lerp(e[1].lerp(e[2], u), u)) + Vector2(0, 0.9 * sin(i * 0.8) * sin(i * 0.23)))
			draw_polyline(l, Color(Color("d3a078"), 0.9 * ear_flat), 7.5, true)
	report["head"] = CurveArt.HEAD_POLY if m < 0.5 else (CurveArt.HEAD_POLY_SIT if sit else CurveArt.HEAD_POLY_BOW)

func _leg(p: PackedVector2Array, id: String, far: bool) -> void:
	var c := _smooth(p)
	var skin := c.duplicate()
	if not far:
		var on := maxf(_w_sit_fn(), smoothstep(0.6, 1.0, bow))
		var lo := 0.95 * smoothstep(0.0, 0.2, bow)      # bending down, its first bit lies on the belly line
		if on > 0.0 or lo > 0.0:             # sitting and stretched out the leg is part of the body: fill only the paw end, the shadows of the body stay
			var cut := Vector2(2.9, 9.6) if rise < 1.0 else Vector2(2.0, 9.2)
			skin = _smooth_part(p, lerpf(lo, cut.x, on), lerpf(11.0, cut.y, on))
		if on < 1.0 and swat <= 0.0:             # the top of the leg melts into the body: no edge on the belly's shadow
			var up := Vector2(0, -90)
			var a := skin[0]
			var b := skin[skin.size() - 1]
			var m := a.lerp(b, 0.4)
			for q in [PackedVector2Array([a, m, m + up]), PackedVector2Array([m, b, m + up])]:
				if not Geometry2D.triangulate_polygon(q).is_empty():
					draw_polygon(q, PackedColorArray([Color(fill, 0.0 if q[0] == a else 1.0 - on), Color(fill, 1.0 - on if q[0] == a else 0.0), Color(fill, 0.0)]))
	if id == "FN" and swat > 0.0:          # the arm melts into the shoulder: no edge on the shadows of the chest
		var n := 28
		var pts := PackedVector2Array()
		var col := PackedColorArray()
		var idx := PackedInt32Array()
		for i in n + 1:
			var u := 5.8 * i / n
			for v in [u, 11.0 - u * 5.2 / 5.8]:
				var k := mini(int(v), 10)
				pts.append(p[k].cubic_interpolate(p[k + 1], p[maxi(k - 1, 0)], p[mini(k + 2, 11)], v - k))
				col.append(Color(fill, smoothstep(0.0, 1.0, u)))
			if i < n:
				idx.append_array([i * 2, i * 2 + 1, i * 2 + 2, i * 2 + 1, i * 2 + 3, i * 2 + 2])
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), idx, pts, col)
	else:
		_fill(skin, fill * FAR if far else fill)
	if far:          # in the shadow of the body, darkest at the top
		var cols := PackedColorArray()
		for q in c:
			cols.append(Color(SHADE, clampf(0.62 - (q.y - 700.0) / 260.0, 0.0, 1.0)))
		if not Geometry2D.triangulate_polygon(c).is_empty():
			draw_polygon(c, cols)
	match id:
		"FN": _pose_strip(p, [CurveArt.FN, CurveArt.FN_U, CurveArt.FN_IN], [CurveArt.FN_SIT, CurveArt.FN_SIT_U, CurveArt.FN_SIT_IN], [CurveArt.FN_BOW, CurveArt.FN_BOW_U, CurveArt.FN_BOW_IN], _w_sit_fn(), _w_low(), lerpf(0.1, 0.05, smoothstep(0.0, 0.2, bow)), 0.08)
		"FF": _pose_strip(p, [CurveArt.FF, CurveArt.FF_U, CurveArt.FF_IN], [CurveArt.FF_SIT, CurveArt.FF_SIT_U, CurveArt.FF_SIT_IN], [CurveArt.FF_BOW, CurveArt.FF_BOW_U, CurveArt.FF_BOW_IN], _w_sit(), _w_low())
		"HF": _strip(p, CurveArt.HF, CurveArt.HF_U, CurveArt.HF_IN)
	if id == "FN" and swat > 0.5:
		var l := PackedVector2Array()          # the drawing's line stops at the top of the leg: carry the upper side on into the shoulder
		var lc := PackedColorArray()
		for i in 31:
			var v := lerpf(11.0, 9.3, i / 30.0)
			var k := mini(int(v), 10)
			l.append(p[k].cubic_interpolate(p[k + 1], p[k - 1], p[mini(k + 2, 11)], v - k))
			lc.append(Color(Color("cf9a72"), smoothstep(0.0, 0.45, i / 30.0) * (1.0 - smoothstep(0.75, 1.0, i / 30.0))))
		draw_polyline_colors(l, lc, 8.0, true)
		for q in PADS:
			var e := PackedVector2Array()
			for i in 24:
				e.append(q[0] + (Vector2.from_angle(TAU * i / 24.0) * q[1]).rotated(q[2]))
			draw_colored_polygon(e, Color("f3b5a6"))
	# where the paw stands = the middle of the paw, its lowest point (the outline itself may roll)
	var x := 0.0
	var y := -INF
	for i in range(3, 9):
		x += p[i].x / 6.0
		y = maxf(y, p[i].y)
	report[id] = [p[0], p[11], Vector2(x, y)]

func _w_sit() -> float:
	return 1.0 - smoothstep(0.15, 0.7, rise)

## the near front leg has no line of its own on the haunch's side while it stands against it; that ends with its first step
func _w_sit_fn() -> float:
	return _w_sit() * (1.0 - smoothstep(0.0, 0.3, swat)) * (1.0 - smoothstep(8.0, 60.0, paws.FN.off.x - (CurveArt.FN_SIT_PTS[5] - CurveArt.FN_PTS[5]).x))

func _w_low() -> float:
	return smoothstep(0.35, 0.85, bow)

## all outlines for the state the cat is in
func _lines() -> Dictionary:
	var back := _mix(CurveArt.BACK_SIT_PTS, CurveArt.BACK_PTS)
	var bel := _mix(CurveArt.BELLY_SIT_PTS, CurveArt.BELLY_PTS)
	var chest := _mix(CurveArt.CHEST_SIT_PTS, CurveArt.CHEST_PTS)
	var br := breath * lerpf(5.0, 3.0, rise) * (1.0 + 1.6 * deep)
	for i in 10:
		var k := 1.0 - BACK_PAW[i]
		var front := clampf(1.0 - i / 5.0, 0.0, 1.0)
		back[i].y += (bob + lerpf(hip_y, chest_y, front)) * k
		var up := clampf(1.0 - absf(i - 2.5) / 4.0, 0.0, 1.0)
		back[i].y -= (br + 34.0 * (body_fat - 1.0)) * up
	for i in range(15, 20):
		back[i].y += (bob + hip_y) * (1.0 - BACK_PAW[i])
	for i in bel.size():
		var mid := sin(PI * i / (bel.size() - 1.0))
		bel[i].y += bob + lerpf(hip_y, chest_y, i / 8.0) + (belly + br + 60.0 * (body_fat - 1.0)) * mid
	for i in chest.size():
		chest[i] += Vector2(br * 0.8 * sin(PI * i / 4.0), bob + chest_y)
	for i in back.size():
		back[i] = back[i].lerp(_bend(back[i]), HIND_BEND[i])
	for l in [bel, chest]:
		for i in l.size():
			l[i] = _bend(l[i])
			if bow > 0.0:       # what touches the floor lies on it
				l[i].y = minf(l[i].y, FLOOR)
	_belly = _smooth(bel)
	_place(back, BACK_PAW, "HN", Vector2(160, 786))
	var hf := PackedVector2Array()
	for p in CurveArt.HF_PTS:
		var top := 1.0 if p.y < 700.0 else 0.0
		hf.append(p.lerp(_bend(p), 0.6 * top) + Vector2(0, (bob + hip_y) * top))
	# behind the haunch while sitting: its top follows its own paw, so the leg never folds
	for i in hf.size():
		hf[i].x += paws.HF.off.x * (1.0 - LEG_PAW[i]) * 0.8
	var ff := _front(CurveArt.FF_SIT_PTS, CurveArt.FF_PTS, "FF")
	var fn := _front(CurveArt.FN_SIT_PTS, CurveArt.FN_PTS, "FN")
	for q in [[hf, "HF"], [ff, "FF"], [fn, "FN"]]:
		var l: PackedVector2Array = q[0]
		_place(l, LEG_PAW, q[1], (l[3] + l[8]) / 2.0)
	if swat > 0.0:
		for i in bel.size():       # nothing stands in front of the belly any more: it lifts off the floor
			var free := lerpf(824.0, 700.0, clampf((bel[i].x - 225.0) / 140.0, 0.0, 1.0)) + 26.0 * sin(PI * clampf((bel[i].x - 225.0) / 140.0, 0.0, 1.0))
			bel[i].y = lerpf(bel[i].y, minf(bel[i].y, free), smoothstep(0.0, 0.8, swat))
	if swat > 0.0:             # a lifted paw is its own shape: elbow, wrist, palm to the front
		for i in fn.size():
			fn[i] = fn[i].lerp(FN_SWAT[i], swat)
	var o := {"back": back, "belly": bel, "chest": chest, "HF": hf, "FF": ff, "FN": fn}
	if bow > 0.0:
		for n in _res:
			var l: PackedVector2Array = o[n]
			for i in l.size():
				l[i] += _res[n][i] * _key()
			o[n] = l
		# a paw that stands does not creep while the leg changes its shape: the middle of the paw stays where the action put it
		for id in ["FN", "FF"]:
			var g: PackedVector2Array = o[id]
			var rest: Array[Vector2] = CurveArt.FN_PTS if id == "FN" else CurveArt.FF_PTS
			var e: float = paws[id].off.x
			var low_r := -INF      # nor does it sink into the floor
			var low_g := -INF
			for i in range(3, 9):
				e += (rest[i].x - g[i].x) / 6.0
				low_r = maxf(low_r, rest[i].y)
				low_g = maxf(low_g, g[i].y)
			for i in g.size():
				g[i] += Vector2(e, (low_r + paws[id].off.y - low_g) * smoothstep(0.0, 0.1, bow)) * LEG_PAW[i]
			o[id] = g
		# the near front leg's line leaves the belly line without a corner
		var bl := _smooth(o.belly)
		var f: PackedVector2Array = o.FN
		for i in 2:
			for j in bl.size() - 1:
				if f[i].x >= bl[j].x and f[i].x < bl[j + 1].x:
					f[i].y = minf(f[i].y, bl[j].y + 4.0 * i)
					break
		o.FN = f
	if lean != 0.0:
		for n in o:
			var l: PackedVector2Array = o[n]
			for i in l.size():
				l[i].x += lean * maxf(FLOOR - l[i].y, 0.0)
			o[n] = l
	# the head may move by itself: back and chest line stay under it
	if _nape.size() == 3:
		var h := _head_xf()
		var k := _key()
		var nape: Vector2 = h * _nape[1].lerp(_nape[0], rise).lerp(_nape[2], k) - o.back[0]
		var chin: Vector2 = h * _chin[1].lerp(_chin[0], rise).lerp(_chin[2], k) - o.chest[4]
		o.back[0] += nape
		o.back[1] += nape * 0.45 * (1.0 - hold)
		o.chest[4] += chin
		o.chest[3] += chin * 0.4 * (1.0 - hold)
		if bow <= 0.0:           # head hanging low: the line stops under the head instead of curling back (the fill would break)
			o.chest[3].y = minf(o.chest[3].y, o.chest[2].y - 14.0)
			o.chest[4].y = minf(o.chest[4].y, o.chest[3].y - 12.0)
	return o

func _draw() -> void:
	var ln := _lines()
	var back: PackedVector2Array = ln.back
	var bel: PackedVector2Array = ln.belly
	var chest: PackedVector2Array = ln.chest
	var h := _head_xf()
	var hang := back[TAIL_I]
	report = {"face": new_face, "eyes": "" if eyes.is_empty() else eyes[0] if eyes[0] == eyes[1] else "peek", "back": Array(_smooth(back)), "rump": Array(_smooth(back.slice(0, 10))), "belly": Array(_smooth(bel)), "chest": Array(_smooth(chest)), "HN": [back[12]],
		"nape": h.affine_inverse() * back[0], "chin": h.affine_inverse() * chest[4]}

	# ---- tail: bends more toward the tip ----
	var tl := PackedVector2Array()
	for i in CurveArt.TAIL_PTS.size():
		var p := (CurveArt.TAIL_SIT_PTS[i] - CurveArt.BACK_SIT_PTS[TAIL_I]).lerp(CurveArt.TAIL_PTS[i] - CurveArt.BACK_PTS[TAIL_I], tail_p).lerp(CurveArt.TAIL_BOW_PTS[i] - CurveArt.BACK_BOW_PTS[TAIL_I], tail_bow)
		var tip := sin(PI * i / (CurveArt.TAIL_PTS.size() - 1.0))
		tl.append(hang + p.rotated(tail_wag * tip * tip))
	var tc := _smooth(tl)
	_fill(tc, fill)
	_pose_strip(tl, [CurveArt.TAIL, CurveArt.TAIL_U, CurveArt.TAIL_IN], [CurveArt.TAIL_SIT, CurveArt.TAIL_SIT_U, CurveArt.TAIL_SIT_IN], [CurveArt.TAIL_BOW, CurveArt.TAIL_BOW_U, CurveArt.TAIL_BOW_IN], 1.0 - smoothstep(0.15, 0.85, tail_p), smoothstep(0.15, 0.85, tail_bow), 0.03, 0.02)

	# ---- far legs ----
	_leg(ln.HF, "HF", true)
	_leg(ln.FF, "FF", true)

	# ---- trunk ----
	var bc := _smooth(back)
	var bl := _smooth(bel)
	var cc := _smooth(chest)
	var trunk := _smooth(back.slice(0, 10))
	trunk.append_array(bl)
	trunk.append_array(cc.slice(1))
	_fill(trunk, fill)
	_pose_strip(bel, [CurveArt.BELLY, CurveArt.BELLY_U, CurveArt.BELLY_IN], [CurveArt.BELLY_SIT, CurveArt.BELLY_SIT_U, CurveArt.BELLY_SIT_IN], [CurveArt.BELLY_BOW, CurveArt.BELLY_BOW_U, CurveArt.BELLY_BOW_IN], _w_sit_fn(), _w_low())
	_pose_strip(chest, [CurveArt.CHEST, CurveArt.CHEST_U, CurveArt.CHEST_IN], [CurveArt.CHEST_SIT, CurveArt.CHEST_SIT_U, CurveArt.CHEST_SIT_IN], [CurveArt.CHEST_BOW, CurveArt.CHEST_BOW_U, CurveArt.CHEST_BOW_IN], _w_sit(), _w_low(), 0.0, 0.15)
	_fill(bc, fill)
	_pose_strip(back, [CurveArt.BACK, CurveArt.BACK_U, CurveArt.BACK_IN], [CurveArt.BACK_SIT, CurveArt.BACK_SIT_U, CurveArt.BACK_SIT_IN], [CurveArt.BACK_BOW, CurveArt.BACK_BOW_U, CurveArt.BACK_BOW_IN], _w_sit(), _w_low(), 0.0 if new_face.is_empty() else 0.05, 0.05)

	# ---- near front leg, head ----
	_leg(ln.FN, "FN", false)
	draw_set_transform_matrix(_head_xf())
	_head()
	draw_set_transform_matrix(Transform2D.IDENTITY)

## front legs: the top moves with the chest, the paw is placed by the controller (from the standing spot)
func _front(sit: Array[Vector2], st: Array[Vector2], id: String) -> PackedVector2Array:
	var p := _mix(sit, st)
	var at := p[5]
	for i in p.size():
		p[i] += (st[5] - at) * LEG_PAW[i] + Vector2(0, bob + chest_y) * (1.0 - LEG_PAW[i])
	if bow <= 0.0:
		reach[id] = 1.0
		foot_turn[id] = 0.0
		return p
	var w := _limb(p, st, id)
	if id == "FN":             # the underside grows out of the belly line, it never starts below it
		for i in 3:
			for j in _belly.size() - 1:
				if w[i].x >= _belly[j].x and w[i].x < _belly[j + 1].x:
					w[i].y = lerpf(minf(w[i].y, _belly[j].y + 5.0 * i), _belly[j].y - 3.0 + 3.0 * i, smoothstep(0.1, 0.5, bow) * (1.0 - 0.5 * i))
					break
		w[0] = w[0].lerp(w[1] + Vector2(-16, -5), smoothstep(0.1, 0.4, bow))     # hardly any double line
	for i in p.size():         # _place() adds the paw offset later
		w[i] -= paws[id].off * LEG_PAW[i]
	return w
