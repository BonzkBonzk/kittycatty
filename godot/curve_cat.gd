@tool
class_name CurveCat
extends Node2D
## 曲线猫: the whole cat except the head is drawn live from curves, no pose pictures.
##   shape   = control points; every pose is one set of points, in-betweens are computed
##   fill    = flat cream; outline = one strip of crayon strokes (art/curve/crayon.png)
##             laid along the curve, so moving a line never stretches the drawing
##   head    = lines too, moved / turned as a whole; face = sit_face.gd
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
var line := Color.WHITE # tint of the rope
var lid := 0.0
var yawn := 0.0
var blink := false

var _belly := PackedVector2Array()
var foot_turn := {"FN": 0.0, "FF": 0.0}
var reach := {}         # front legs: shoulder to paw, 1 = as long as when standing
var report := {}        # what was drawn this frame, for the automatic check (tools/curve/check.py)
var bad_fill := 0       # shapes that could not be filled (must stay 0)

const LINE_UP := Color("e0ac7e")
const LINE_LOW := Color("c98c62")
const SHADE := Color("e0ba99")
const CRAYON: Texture2D = preload("res://art/curve/crayon.png")
const NECK := Vector2(690, 480)         # the head turns around this point
const NOSE := Vector2(796, 342)
const HW := 10.0                        # half height of the crayon strip
const FAR := Color(0.965, 0.935, 0.90)
const TAIL_I := 5                       # the tail hangs on this point of the back line
const HEAD_SIT := Vector2(-385, -60)

# back + near hind leg, one line: neck, back, rump, heel, paw, up the shin, thigh crease
const BACK_ST: Array[Vector2] = [Vector2(454, 294), Vector2(400, 286), Vector2(334, 287), Vector2(267, 303), Vector2(200, 344), Vector2(128, 408), Vector2(94, 484), Vector2(78, 580), Vector2(74, 652), Vector2(68, 725), Vector2(68, 783), Vector2(84, 836), Vector2(149, 866), Vector2(200, 854), Vector2(226, 822), Vector2(217, 784), Vector2(222, 758), Vector2(250, 721), Vector2(274, 696), Vector2(291, 672)]
const BACK_SIT: Array[Vector2] = [Vector2(64, 321), Vector2(-2, 332), Vector2(-60, 373), Vector2(-120, 450), Vector2(-150, 526), Vector2(-167, 606), Vector2(-178, 682), Vector2(-172, 752), Vector2(-138, 816), Vector2(-70, 856), Vector2(0, 868), Vector2(92, 871), Vector2(151, 869), Vector2(206, 854), Vector2(224, 820), Vector2(200, 772), Vector2(208, 710), Vector2(191, 638), Vector2(158, 594), Vector2(111, 571)]
const BACK_PAW: Array[float] = [0, 0, 0, 0, 0, 0, 0, 0.06, 0.2, 0.5, 0.85, 1, 1, 1, 1, 0.92, 0.7, 0.35, 0.1, 0]
const BELLY_ST: Array[Vector2] = [Vector2(255, 700), Vector2(320, 722), Vector2(400, 739), Vector2(480, 744), Vector2(560, 745), Vector2(640, 740), Vector2(700, 724), Vector2(770, 692), Vector2(833, 656)]
const BELLY_SIT: Array[Vector2] = [Vector2(165, 790), Vector2(182, 795), Vector2(205, 794), Vector2(235, 785), Vector2(280, 768), Vector2(325, 745), Vector2(369, 718), Vector2(415, 690), Vector2(456, 652)]
const CHEST_ST: Array[Vector2] = [Vector2(833, 656), Vector2(880, 601), Vector2(909, 550), Vector2(915, 500), Vector2(909, 460)]
const CHEST_SIT: Array[Vector2] = [Vector2(456, 652), Vector2(486, 594), Vector2(511, 529), Vector2(513, 470), Vector2(504, 445)]
const FN_ST: Array[Vector2] = [Vector2(462, 703), Vector2(474, 750), Vector2(482, 798), Vector2(496, 846), Vector2(526, 876), Vector2(576, 889), Vector2(628, 874), Vector2(662, 838), Vector2(662, 809), Vector2(653, 783), Vector2(663, 747), Vector2(682, 681)]
const FN_SIT: Array[Vector2] = [Vector2(205, 690), Vector2(208, 745), Vector2(212, 790), Vector2(222, 836), Vector2(240, 860), Vector2(290, 871), Vector2(340, 859), Vector2(368, 827), Vector2(358, 790), Vector2(344, 765), Vector2(347, 703), Vector2(360, 652)]
const FF_ST: Array[Vector2] = [Vector2(692, 640), Vector2(688, 725), Vector2(688, 785), Vector2(697, 835), Vector2(724, 866), Vector2(768, 875), Vector2(812, 866), Vector2(843, 836), Vector2(845, 808), Vector2(826, 772), Vector2(822, 720), Vector2(836, 645)]
const FF_SIT: Array[Vector2] = [Vector2(345, 665), Vector2(346, 720), Vector2(350, 770), Vector2(358, 812), Vector2(374, 846), Vector2(402, 858), Vector2(440, 842), Vector2(460, 808), Vector2(453, 779), Vector2(435, 761), Vector2(442, 703), Vector2(460, 645)]
const HF_ST: Array[Vector2] = [Vector2(252, 660), Vector2(250, 740), Vector2(250, 785), Vector2(258, 826), Vector2(285, 850), Vector2(328, 857), Vector2(370, 852), Vector2(392, 826), Vector2(391, 800), Vector2(377, 770), Vector2(372, 735), Vector2(380, 680)]
const LEG_PAW: Array[float] = [0, 0.2, 0.6, 0.95, 1, 1, 1, 1, 0.95, 0.75, 0.35, 0]
# tail, relative to the point it hangs on: upper root, over the tip, lower root
const TAIL_ST: Array[Vector2] = [Vector2(69, -65), Vector2(39, -98), Vector2(47, -129), Vector2(87, -153), Vector2(97, -193), Vector2(68, -235), Vector2(15, -249), Vector2(-55, -228), Vector2(-97, -164), Vector2(-102, -87), Vector2(-69, -22), Vector2(-7, 9)]
const TAIL_SIT: Array[Vector2] = [Vector2(10, 108), Vector2(-33, 115), Vector2(-65, 84), Vector2(-58, 36), Vector2(-80, -11), Vector2(-127, -16), Vector2(-189, 22), Vector2(-211, 102), Vector2(-189, 167), Vector2(-142, 215), Vector2(-69, 227), Vector2(29, 196)]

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
# a front leg stretched out: even thickness, round end (a standing leg is wide at the top, turned over it looks like a wedge)
const FN_OUT: Array[Vector2] = [Vector2(520, 659), Vector2(518, 719), Vector2(516, 774), Vector2(517, 826), Vector2(534, 868), Vector2(576, 889), Vector2(618, 872), Vector2(637, 832), Vector2(635, 794), Vector2(632, 759), Vector2(631, 719), Vector2(631, 659)]
const FF_OUT: Array[Vector2] = [Vector2(711, 620), Vector2(710, 700), Vector2(709, 757), Vector2(710, 809), Vector2(728, 851), Vector2(770, 872), Vector2(812, 855), Vector2(831, 815), Vector2(829, 777), Vector2(826, 742), Vector2(825, 700), Vector2(825, 620)]
const SHOULDER := {"FN": Vector2(563, 560), "FF": Vector2(765, 560)}

const TAIL_BOW: Array[Vector2] = [Vector2(92, 15), Vector2(32, -127), Vector2(48, -180), Vector2(95, -228), Vector2(108, -279), Vector2(70, -333), Vector2(6, -348), Vector2(-89, -291), Vector2(-136, -181), Vector2(-127, -79), Vector2(-70, -16), Vector2(0, 10)]

var _face: Node2D

func _ready() -> void:
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_face = Node2D.new()
	_face.set_script(load("res://sit_face.gd"))
	_face.marks = false
	add_child(_face)
	for id in ["HN", "HF", "FN", "FF"]:
		paws[id] = {"off": Vector2.ZERO, "turn": 0.0}

func refresh() -> void:
	var h := _head_xf()
	_face.transform = h * Transform2D(0.0, NOSE)
	_face.lid = lid
	_face.yawn = yawn
	_face.blink = blink
	_face.tear = tear
	_face.crayon = true
	queue_redraw()

func _head_xf() -> Transform2D:
	var base := Vector2(lerpf(HEAD_SIT.x, 0, fwd), lerpf(HEAD_SIT.y, 0, rise)) + (_bend(NECK) - NECK) + head_off
	return Transform2D(head_rot, NECK + base) * Transform2D(0.0, -NECK)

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

## light and shadow: a band along a line, dark at the line and fading out `depth` px to its side.
## It is computed from the same curve as the outline, so the shadow moves with the body in every pose.
func _shade(c: PackedVector2Array, side: float, depth: float, k: float, from := 0.0, to := 1.0) -> void:
	const FALL: Array[float] = [1.0, 0.62, 0.3, 0.09, 0.0]
	var a := int(from * (c.size() - 1))
	var b := int(to * (c.size() - 1))
	if b - a < 3:
		return
	var pts := PackedVector2Array()
	var col := PackedColorArray()
	var idx := PackedInt32Array()
	for i in range(a, b + 1):
		var d := (c[mini(i + 5, c.size() - 1)] - c[maxi(i - 5, 0)]).normalized().orthogonal() * side
		var u := float(i - a) / (b - a)
		var e := smoothstep(0.0, 0.25, u) * smoothstep(1.0, 0.75, u)     # no hard start or end
		for r in FALL.size():
			pts.append(c[i] + d * depth * (0.35 + 0.65 * e) * r / (FALL.size() - 1.0))
			col.append(Color(SHADE, k * e * FALL[r]))
		if i < b:
			var q := (i - a) * FALL.size()
			for r in FALL.size() - 1:
				idx.append_array([q + r, q + r + 1, q + r + FALL.size(), q + r + 1, q + r + FALL.size() + 1, q + r + FALL.size()])
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), idx, pts, col)

## the crayon line: a ribbon along the curve, textured with the approved outline.
## t0 / t1 = px over which the line thins out at its start / end
func _rope(c: PackedVector2Array, t0 := 0.0, t1 := 0.0, phase := 0.0, width := 1.0, tint := Color.WHITE) -> void:
	var per := 512.0
	var n := c.size()
	var total := 0.0
	for i in n - 1:
		total += c[i].distance_to(c[i + 1])
	var pts := PackedVector2Array()
	var col := PackedColorArray()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	var s := phase
	for i in n:
		var d := (c[mini(i + 1, n - 1)] - c[maxi(i - 1, 0)]).normalized()
		var w := HW * width
		var at := s - phase
		if t0 > 0.0:
			w *= clampf(0.3 + at / t0, 0.0, 1.0)
		if t1 > 0.0:
			w *= clampf(0.3 + (total - at) / t1, 0.0, 1.0)
		pts.append(c[i] - d.orthogonal() * w)
		pts.append(c[i] + d.orthogonal() * w)
		# the drawing's outline gets darker under the paws
		var dk := LINE_UP.lerp(LINE_LOW, smoothstep(420.0, 860.0, c[i].y)) * line
		dk.a = 1.0
		dk *= tint
		if t0 > 0.0:                      # the line also fades where it thins out
			dk.a *= clampf(0.1 + 1.3 * at / t0, 0.0, 1.0)
		if t1 > 0.0:
			dk.a *= clampf(0.1 + 1.3 * (total - at) / t1, 0.0, 1.0)
		col.append(dk)
		col.append(dk)
		uv.append(Vector2(s / per, 0.02))
		uv.append(Vector2(s / per, 0.98))
		if i < n - 1:
			s += c[i].distance_to(c[i + 1])
			var k := i * 2
			idx.append_array([k, k + 1, k + 2, k + 1, k + 3, k + 2])
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), idx, pts, col, uv, PackedInt32Array(), PackedFloat32Array(), CRAYON.get_rid())

## tufts of fur: short strokes that leave the outline and stick out a little, like in the drawing
func _tufts(c: PackedVector2Array, at: Array[float], side: float, size := 1.0) -> void:
	for f in at:
		var i := int(f * (c.size() - 1))
		var j := mini(i + int(44.0 * size / STEP), c.size() - 1)
		var d := (c[j] - c[i]).normalized()
		var out := d.orthogonal() * side * 17.0 * size
		_rope(_smooth(PackedVector2Array([c[i], (c[i] + c[j]) / 2.0 + out * 0.3, c[j] + out])), 0.0, 16.0, f * 700.0, 0.85)

# the head: traced from the picture the user approved (2026-12-24)
const EAR_L: Array[Vector2] = [Vector2(496, 198), Vector2(496, 139), Vector2(513, 81), Vector2(531, 41), Vector2(556, 27), Vector2(589, 41), Vector2(625, 65), Vector2(658, 96)]
const EAR_R: Array[Vector2] = [Vector2(771, 78), Vector2(807, 45), Vector2(844, 17), Vector2(873, 7), Vector2(896, 23), Vector2(916, 74), Vector2(929, 125), Vector2(938, 169)]
const FUR_TOP := [[Vector2(658, 94), Vector2(684, 80), Vector2(709, 70)], [Vector2(698, 86), Vector2(733, 75), Vector2(767, 64)], [Vector2(748, 84), Vector2(762, 80), Vector2(773, 78)]]
const FUR_L := [[Vector2(496, 198), Vector2(480, 219), Vector2(449, 240)], [Vector2(491, 235), Vector2(465, 256), Vector2(438, 282)], [Vector2(476, 281), Vector2(454, 314), Vector2(436, 344)], [Vector2(481, 337), Vector2(465, 372), Vector2(462, 404)], [Vector2(491, 384), Vector2(500, 410), Vector2(511, 445)], [Vector2(514, 420), Vector2(530, 446), Vector2(556, 466)], [Vector2(545, 441), Vector2(575, 470), Vector2(612, 486)]]
const FUR_R := [[Vector2(938, 169), Vector2(964, 201), Vector2(987, 239)], [Vector2(956, 223), Vector2(978, 259), Vector2(1014, 288)], [Vector2(985, 299), Vector2(998, 322), Vector2(1004, 350)], [Vector2(989, 379), Vector2(978, 423), Vector2(956, 448)], [Vector2(956, 423), Vector2(931, 463), Vector2(880, 490)]]
const CHIN: Array[Vector2] = [Vector2(480, 408), Vector2(520, 452), Vector2(590, 490), Vector2(680, 512), Vector2(780, 517), Vector2(850, 506), Vector2(890, 484)]
const SOFT_L := [1.0, 1.0, 1.0, 1.0, 0.45, 0.4, 0.25]      # the fur fades out where the head sits on the body

func _head() -> void:
	var el := _smooth(PackedVector2Array(EAR_L))
	var er := _smooth(PackedVector2Array(EAR_R))
	var skin := el.duplicate()
	for f in FUR_TOP:
		skin.append(f[1])
	skin.append_array(er)
	for f in FUR_R:
		skin.append_array(PackedVector2Array(f.slice(0, 2)))
	for i in range(CHIN.size() - 1, -1, -1):
		skin.append(CHIN[i])
	for i in range(3, -1, -1):
		skin.append(FUR_L[i][1])
		skin.append(FUR_L[i][0])
	_fill(skin, fill)
	_shade(_smooth(PackedVector2Array(CHIN)), 1.0, 46.0, 0.36)
	_shade(_smooth(PackedVector2Array([Vector2(1008, 270), Vector2(1000, 370), Vector2(955, 440), Vector2(890, 484)])), -1.0, 55.0, 0.35)
	report["head"] = Array(skin)
	var pink := Color("fbc3b4")
	_fill(_smooth(PackedVector2Array([Vector2(560, 70), Vector2(590, 88), Vector2(612, 122), Vector2(585, 136), Vector2(566, 164), Vector2(545, 180), Vector2(540, 138), Vector2(546, 96), Vector2(560, 70)])), pink)
	_fill(_smooth(PackedVector2Array([Vector2(874, 46), Vector2(850, 70), Vector2(836, 104), Vector2(862, 114), Vector2(880, 124), Vector2(902, 140), Vector2(898, 98), Vector2(888, 64), Vector2(874, 46)])), pink)
	_rope(_smooth(PackedVector2Array([Vector2(566, 72), Vector2(594, 92), Vector2(614, 126)])), 0.0, 14.0, 50.0, 0.45, Color(1.05, 1.1, 1.2, 0.8))
	_rope(_smooth(PackedVector2Array([Vector2(868, 48), Vector2(848, 72), Vector2(834, 106)])), 0.0, 14.0, 90.0, 0.45, Color(1.05, 1.1, 1.2, 0.8))
	_rope(el)
	_rope(er, 0.0, 0.0, 300.0)
	var ph := 0.0
	for g in [FUR_TOP, FUR_L, FUR_R]:
		for i in g.size():
			ph += 97.0
			var a: float = SOFT_L[i] if g == FUR_L else 1.0
			_rope(_smooth(PackedVector2Array(g[i])), 10.0, 40.0 if a < 1.0 or (g == FUR_R and i == 4) else 12.0, ph, 0.88, Color(1, 1, 1, a))
			if i + 1 < g.size() and a == 1.0 and g != FUR_TOP:      # back in, to where the next tuft starts
				_rope(PackedVector2Array([g[i][2], g[i][2].lerp(g[i + 1][0], 0.5), g[i + 1][0]]), 12.0, 12.0, ph + 40.0, 0.7)

func _toes(c: Vector2, turn: float) -> void:
	for dx in [-6.0, 38.0]:
		var q := PackedVector2Array([Vector2(dx, -32), Vector2(dx + 7, -21), Vector2(dx + 4, -6)])
		for i in 3:
			q[i] = c + q[i].rotated(turn)
		_rope(_smooth(q), 0.0, 0.0, 90.0, 0.5)

func _leg(p: PackedVector2Array, id: String, far: bool) -> void:
	_place(p, LEG_PAW, id, (p[3] + p[8]) / 2.0)
	var c := _smooth(p)
	var skin := c.duplicate()
	if not far:
		var up := ((p[0] + p[11]) / 2.0 - (p[2] + p[9]) / 2.0).normalized() * 105.0
		skin.append_array(PackedVector2Array([p[11] + up * 0.5 + (p[0] - p[11]) * 0.08, p[11] + up + (p[0] - p[11]) * 0.25, p[0] + up + (p[11] - p[0]) * 0.25, p[0] + up * 0.5 + (p[11] - p[0]) * 0.08]))
	_fill(skin, fill * FAR if far else fill)
	if far:
		var cols := PackedColorArray()
		for q in c:
			cols.append(Color(SHADE, clampf(0.62 - (q.y - 700.0) / 260.0, 0.0, 1.0)))
		if not Geometry2D.triangulate_polygon(c).is_empty():
			draw_polygon(c, cols)
	else:
		_shade(c, 1.0, 42.0, 0.42, 0.0, 0.55)
		_shade(c, 1.0, 46.0, 0.6, 0.5, 1.0)
	_rope(c, 0.0 if far else lerpf(55.0, 190.0, smoothstep(0.1, 0.8, bow)), 0.0 if far else 55.0, float(id.hash() % 180))
	_toes(p[5], paws[id].turn + foot_turn.get(id, 0.0))
	# where the paw stands = the middle of the paw, its lowest point (the outline itself may roll)
	var x := 0.0
	var y := -INF
	for i in range(3, 9):
		x += p[i].x / 6.0
		y = maxf(y, p[i].y)
	report[id] = [p[0], p[11], Vector2(x, y)]

func _draw() -> void:
	# ---- body lines with the body dynamics on top ----
	var back := _mix(BACK_SIT, BACK_ST)
	var bel := _mix(BELLY_SIT, BELLY_ST)
	var chest := _mix(CHEST_SIT, CHEST_ST)
	var br := breath * lerpf(5.0, 3.0, rise)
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
	# the lines always start inside what they come out of, so no gap can open:
	# back and chest under the head, belly behind the thigh
	var h := _head_xf()
	var nape := h * Vector2(lerpf(490.0, 486.0, rise), lerpf(403.0, 300.0, rise) - 44.0 * bow) - back[0]
	var chin := h * Vector2(lerpf(892.0, 909.0, fwd), 470.0) - chest[4]
	back[0] += nape
	back[1] += nape * lerpf(0.45, 0.45, bow)
	back[2] += nape * 0.1 * bow
	chest[4] += chin
	chest[3] += chin * 0.4
	bel[0].x = minf(bel[0].x, back[17].x - 45.0)
	var hang := back[TAIL_I]
	_place(back, BACK_PAW, "HN", Vector2(130, 790))

	_belly = _smooth(bel)
	report = {"back": Array(_smooth(back)), "rump": Array(_smooth(back.slice(0, 10))), "belly": Array(_smooth(bel)), "chest": Array(_smooth(chest)), "HN": [back[12]],
		"nape": h.affine_inverse() * back[0], "chin": h.affine_inverse() * chest[4]}

	# ---- tail: bends more toward the tip ----
	var tl := PackedVector2Array()
	for i in TAIL_ST.size():
		var p := TAIL_SIT[i].lerp(TAIL_ST[i], tail_p).lerp(TAIL_BOW[i], tail_bow)
		var tip := sin(PI * i / (TAIL_ST.size() - 1.0))
		tl.append(hang + p.rotated(tail_wag * tip * tip))
	var tc := _smooth(tl)
	_fill(tc, fill)
	_shade(tc, 1.0, 60.0, 0.5, 0.0, 0.45)
	_shade(tc, 1.0, 75.0, 0.55, 0.5, 1.0)
	_rope(tc)

	# ---- far legs ----
	var hf := PackedVector2Array()
	for p in HF_ST:
		hf.append(p.lerp(_bend(p), 0.6 if p.y < 700.0 else 0.0) + Vector2(0, bob + hip_y) * (1.0 if p.y < 700.0 else 0.0))
	# behind the haunch while sitting: its top follows its own paw, so the leg never folds
	for i in hf.size():
		hf[i].x += paws.HF.off.x * (1.0 - LEG_PAW[i]) * 0.8
	_leg(hf, "HF", true)
	_leg(_front(FF_SIT, FF_ST, "FF"), "FF", true)

	# ---- trunk ----
	var bc := _smooth(back)
	var bl := _smooth(bel)
	var cc := _smooth(chest)
	var trunk := _smooth(back.slice(0, 10))
	trunk.append_array(bl)
	trunk.append_array(cc.slice(1))
	_fill(trunk, fill)
	_shade(bl, 1.0, 95.0, 0.75)
	_shade(cc, 1.0, 100.0, 0.6, 0.0, 0.8)
	_rope(bl, 0.0, 0.0, 30.0)
	_rope(cc, 0.0, 0.0, 120.0)
	var cr := cc.duplicate()
	cr.reverse()
	_tufts(cr, [0.05, 0.2, 0.36, 0.52, 0.68], 1.0, 0.8)
	_fill(bc, fill)
	_shade(bc, 1.0, 60.0, 0.4, 0.12, 0.62)
	_shade(bc, 1.0, 55.0, 0.7, 0.55, 1.0)
	_rope(bc, 0.0, 50.0)
	_tufts(_smooth(back.slice(0, 10)), [0.1, 0.24, 0.4, 0.52, 0.62, 0.7, 0.78, 0.86], -1.0, 0.8)
	var toe := back[12] + Vector2(lerpf(18.0, 0.0, fwd), 0)
	_toes(toe, paws.HN.turn)

	# ---- near front leg, head ----
	_leg(_front(FN_SIT, FN_ST, "FN"), "FN", false)
	draw_set_transform_matrix(_head_xf())
	_shade(_smooth(PackedVector2Array(CHIN)), -1.0, 58.0, 0.36)      # the head's shadow on the body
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
