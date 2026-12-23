@tool
class_name CurveCat
extends Node2D
## 曲线猫: the whole cat except the head is drawn live from curves, no pose pictures.
##   shape   = control points; every pose is one set of points, in-betweens are computed
##   fill    = flat cream; outline = one strip of the approved cat's own rope outline (art/curve/rope.png)
##             laid along the curve, so moving a line never stretches the drawing
##   head    = the approved walk cat's head picture, only ever moved / turned as a whole; face = sit_face.gd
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
var fill := ROPE_FILL
var line := Color.WHITE # tint of the rope
var dots := false       # small dot eyes instead of the big ones
var crayon := false     # drawing style: false = rope outline, true = soft crayon on paper
var lid := 0.0
var yawn := 0.0
var blink := false

var _belly := PackedVector2Array()
var foot_turn := {"FN": 0.0, "FF": 0.0}
var reach := {}         # front legs: shoulder to paw, 1 = as long as when standing
var report := {}        # what was drawn this frame, for the automatic check (tools/curve/check.py)
var bad_fill := 0       # shapes that could not be filled (must stay 0)

const ROPE_FILL := Color8(253, 238, 219)
const ROPE: Texture2D = preload("res://art/curve/rope.png")
const CRAYON: Texture2D = preload("res://art/curve/crayon.png")
const CRAYON_FILL := Color("fce8cf")
const CRAYON_LINE := Color("c27230")
const CRAYON_W := 0.56                  # thinner than the rope
const HEAD: Texture2D = preload("res://art/curve/head.png")
const HEAD_AT := Vector2(430, 0)
const NECK := Vector2(690, 480)         # the head turns around this point
const NOSE := Vector2(786, 374)
const HW := 15.5                        # half height of the rope strip
const FAR := Color(0.95, 0.925, 0.895)
const TAIL_I := 5                       # the tail hangs on this point of the back line
const HEAD_SIT := Vector2(-400, -60)

# back + near hind leg, one line: neck, back, rump, heel, paw, up the shin, thigh crease
const BACK_ST: Array[Vector2] = [Vector2(480, 318), Vector2(420, 300), Vector2(350, 294), Vector2(280, 308), Vector2(200, 345), Vector2(130, 410), Vector2(95, 480), Vector2(85, 560), Vector2(92, 640), Vector2(83, 720), Vector2(78, 800), Vector2(88, 848), Vector2(130, 866), Vector2(172, 858), Vector2(187, 825), Vector2(180, 785), Vector2(180, 750), Vector2(225, 715), Vector2(270, 675), Vector2(298, 640)]
const BACK_SIT: Array[Vector2] = [Vector2(80, 352), Vector2(2, 370), Vector2(-84, 414), Vector2(-156, 496), Vector2(-200, 602), Vector2(-212, 712), Vector2(-200, 768), Vector2(-175, 808), Vector2(-130, 838), Vector2(-65, 855), Vector2(20, 864), Vector2(92, 867), Vector2(136, 868), Vector2(174, 862), Vector2(188, 837), Vector2(176, 805), Vector2(170, 775), Vector2(168, 690), Vector2(120, 612), Vector2(25, 582)]
const BACK_PAW: Array[float] = [0, 0, 0, 0, 0, 0, 0, 0.06, 0.2, 0.5, 0.85, 1, 1, 1, 1, 0.92, 0.7, 0.35, 0.1, 0]
const BELLY_ST: Array[Vector2] = [Vector2(262, 700), Vector2(320, 715), Vector2(400, 728), Vector2(480, 718), Vector2(560, 718), Vector2(640, 728), Vector2(700, 712), Vector2(770, 680), Vector2(830, 648)]
const BELLY_SIT: Array[Vector2] = [Vector2(162, 805), Vector2(179, 805), Vector2(202, 798), Vector2(224, 781), Vector2(262, 758), Vector2(298, 736), Vector2(334, 714), Vector2(362, 693), Vector2(385, 672)]
const CHEST_ST: Array[Vector2] = [Vector2(830, 648), Vector2(870, 590), Vector2(898, 550), Vector2(903, 505), Vector2(890, 470)]
const CHEST_SIT: Array[Vector2] = [Vector2(385, 672), Vector2(430, 612), Vector2(456, 560), Vector2(458, 500), Vector2(430, 445)]
const FN_ST: Array[Vector2] = [Vector2(468, 672), Vector2(478, 720), Vector2(490, 770), Vector2(498, 830), Vector2(515, 868), Vector2(560, 885), Vector2(605, 875), Vector2(625, 850), Vector2(610, 815), Vector2(612, 780), Vector2(635, 735), Vector2(658, 672)]
const FN_SIT: Array[Vector2] = [Vector2(174, 690), Vector2(177, 745), Vector2(181, 790), Vector2(188, 831), Vector2(204, 857), Vector2(246, 870), Vector2(293, 865), Vector2(314, 837), Vector2(300, 801), Vector2(293, 770), Vector2(298, 712), Vector2(310, 655)]
const FF_ST: Array[Vector2] = [Vector2(688, 640), Vector2(692, 730), Vector2(702, 780), Vector2(712, 830), Vector2(735, 862), Vector2(770, 872), Vector2(810, 864), Vector2(830, 838), Vector2(818, 805), Vector2(812, 770), Vector2(815, 710), Vector2(828, 620)]
const FF_SIT: Array[Vector2] = [Vector2(285, 665), Vector2(286, 720), Vector2(288, 770), Vector2(292, 809), Vector2(305, 842), Vector2(342, 857), Vector2(375, 850), Vector2(389, 820), Vector2(381, 798), Vector2(369, 775), Vector2(382, 725), Vector2(402, 650)]
const HF_ST: Array[Vector2] = [Vector2(265, 660), Vector2(265, 740), Vector2(266, 790), Vector2(272, 830), Vector2(290, 850), Vector2(325, 857), Vector2(365, 850), Vector2(382, 825), Vector2(370, 795), Vector2(366, 765), Vector2(370, 740), Vector2(378, 680)]
const LEG_PAW: Array[float] = [0, 0.2, 0.6, 0.95, 1, 1, 1, 1, 0.95, 0.75, 0.35, 0]
# tail, relative to the point it hangs on: upper root, over the tip, lower root
const TAIL_ST: Array[Vector2] = [Vector2(105, -55), Vector2(50, -82), Vector2(35, -110), Vector2(52, -150), Vector2(40, -195), Vector2(-15, -215), Vector2(-70, -195), Vector2(-100, -135), Vector2(-95, -75), Vector2(-60, -30), Vector2(10, 14)]
const TAIL_SIT: Array[Vector2] = [Vector2(40, 0), Vector2(-15, 40), Vector2(-52, 52), Vector2(-78, 32), Vector2(-92, -8), Vector2(-132, -28), Vector2(-176, -8), Vector2(-194, 48), Vector2(-172, 106), Vector2(-95, 134), Vector2(45, 82)]

# ---- skeleton ----
# Lines are not pulled from pose to pose any more: that made the back 35 % longer and the shoulders 20 % thinner.
# The standing outline hangs on a spine of fixed length; every outline point keeps its place along the spine and its
# distance from it. An action can only bend / turn the spine, so the body can't get longer, thinner or fatter.
const HIP := Vector2(215, 540)
const SPINE := 425.0                    # hip -> shoulder
const BOW_HIP := 0.36                   # radians the spine points down at the hip / at the shoulder in a full bow
const BOW_CHEST := 0.36
const BOW_SHIFT := Vector2(-34, -40)     # the weight goes back
const FLOOR := 862.0
const HIND_BEND: Array[float] = [1, 1, 1, 1, 1, 1, 1, 0.85, 0.55, 0.25, 0, 0, 0, 0, 0, 0, 0.1, 0.3, 0.5, 0.7]
const PAW_LIES := 1.08
# a front leg stretched out: even thickness, round end (a standing leg is wide at the top, turned over it looks like a wedge)
const FN_OUT: Array[Vector2] = [Vector2(504, 655), Vector2(502, 715), Vector2(500, 770), Vector2(501, 822), Vector2(518, 864), Vector2(560, 885), Vector2(602, 868), Vector2(621, 828), Vector2(619, 790), Vector2(616, 755), Vector2(615, 715), Vector2(615, 655)]
const FF_OUT: Array[Vector2] = [Vector2(711, 620), Vector2(710, 700), Vector2(709, 757), Vector2(710, 809), Vector2(728, 851), Vector2(770, 872), Vector2(812, 855), Vector2(831, 815), Vector2(829, 777), Vector2(826, 742), Vector2(825, 700), Vector2(825, 620)]
const SHOULDER := {"FN": Vector2(563, 560), "FF": Vector2(765, 560)}

const TAIL_BOW: Array[Vector2] = [Vector2(100, 2), Vector2(38, -92), Vector2(28, -140), Vector2(30, -190), Vector2(16, -240), Vector2(-28, -262), Vector2(-70, -240), Vector2(-84, -185), Vector2(-78, -120), Vector2(-52, -58), Vector2(8, 6)]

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
	_face.crayon = crayon
	_face.dots = dots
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

## the rope: a ribbon along the curve, textured with the approved outline.
## t0 / t1 = px over which the line thins out at its start / end
func _rope(c: PackedVector2Array, t0 := 0.0, t1 := 0.0, phase := 0.0, width := 1.0, tint := Color.WHITE) -> void:
	if crayon:
		width *= CRAYON_W
	var per := 700.0 if crayon else 180.0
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
		var dk := line * lerpf(1.0, 0.93 if crayon else 0.68, smoothstep(815.0, 868.0, c[i].y))
		dk.a = 1.0
		dk *= tint
		col.append(dk)
		col.append(dk)
		uv.append(Vector2(s / per, 0.02))
		uv.append(Vector2(s / per, 0.98))
		if i < n - 1:
			s += c[i].distance_to(c[i + 1])
			var k := i * 2
			idx.append_array([k, k + 1, k + 2, k + 1, k + 3, k + 2])
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), idx, pts, col, uv, PackedInt32Array(), PackedFloat32Array(), (CRAYON if crayon else ROPE).get_rid())
	if crayon and tint.a == 1.0:          # round ends, like a crayon
		if t0 == 0.0:
			draw_circle(c[0], HW * width * 0.72, CRAYON_LINE, true, -1.0, true)
		if t1 == 0.0:
			draw_circle(c[n - 1], HW * width * 0.72, CRAYON_LINE, true, -1.0, true)

## tufts of fur: short strokes that leave the outline and stick out a little, like in the drawing
func _tufts(c: PackedVector2Array, at: Array[float], side: float, size := 1.0) -> void:
	for f in at:
		var i := int(f * (c.size() - 1))
		var j := mini(i + int(44.0 * size / STEP), c.size() - 1)
		var d := (c[j] - c[i]).normalized()
		var out := d.orthogonal() * side * 17.0 * size
		_rope(_smooth(PackedVector2Array([c[i], (c[i] + c[j]) / 2.0 + out * 0.3, c[j] + out])), 0.0, 16.0, f * 700.0, 0.85)

const HAIR := Color(1.25, 1.55, 2.6, 0.42)
## soft crayon strokes inside an outline: several thin passes that start and stop at different places
func _shade(c: PackedVector2Array, side: float) -> void:
	var n := c.size()
	for k in 6:
		var a := int(n * fmod(0.07 + k * 0.137, 0.35))
		var b := int(n * (1.0 - fmod(0.05 + k * 0.171, 0.35)))
		var o := PackedVector2Array()
		for i in range(a, b, 2):
			var d := (c[mini(i + 2, n - 1)] - c[maxi(i - 2, 0)]).normalized()
			o.append(c[i] - d.orthogonal() * side * (13.0 + k * 6.5))
		if o.size() > 3:
			_rope(o, 90.0, 90.0, k * 130.0, 0.85, Color(1.24, 1.5, 2.4, 0.34 - k * 0.04))

# the head as lines (crayon style), traced from art/curve/head.png
const EAR_L: Array[Vector2] = [Vector2(523, 216), Vector2(527, 150), Vector2(543, 95), Vector2(561, 54), Vector2(579, 39), Vector2(602, 49), Vector2(642, 88), Vector2(679, 126)]
const EAR_R: Array[Vector2] = [Vector2(808, 108), Vector2(840, 75), Vector2(870, 46), Vector2(894, 30), Vector2(911, 40), Vector2(925, 82), Vector2(934, 135), Vector2(936, 204)]
const FUR_TOP := [[Vector2(679, 126), Vector2(706, 110), Vector2(736, 84)], [Vector2(730, 109), Vector2(750, 100), Vector2(774, 94)], [Vector2(762, 113), Vector2(786, 108), Vector2(808, 108)]]
const FUR_L := [[Vector2(523, 216), Vector2(504, 232), Vector2(480, 243)], [Vector2(506, 252), Vector2(486, 274), Vector2(466, 294)], [Vector2(497, 296), Vector2(477, 324), Vector2(459, 352)], [Vector2(494, 354), Vector2(482, 384), Vector2(480, 412)], [Vector2(506, 404), Vector2(508, 432), Vector2(520, 458)], [Vector2(532, 442), Vector2(552, 470), Vector2(592, 494)]]
const FUR_R := [[Vector2(936, 204), Vector2(956, 224), Vector2(978, 242)], [Vector2(952, 254), Vector2(974, 284), Vector2(996, 314)], [Vector2(968, 322), Vector2(980, 350), Vector2(986, 380)], [Vector2(962, 376), Vector2(960, 412), Vector2(946, 444)], [Vector2(935, 428), Vector2(902, 468), Vector2(845, 499)]]

func _head() -> void:
	var el := _smooth(PackedVector2Array(EAR_L))
	var er := _smooth(PackedVector2Array(EAR_R))
	var skin := el.duplicate()
	for f in FUR_TOP:
		skin.append_array(PackedVector2Array(f))
	skin.append_array(er)
	for f in FUR_R:
		skin.append_array(PackedVector2Array(f))
	skin.append_array(PackedVector2Array([Vector2(800, 520), Vector2(700, 530), Vector2(640, 512)]))
	for i in range(FUR_L.size() - 1, -1, -1):
		var f: Array = FUR_L[i].duplicate()
		f.reverse()
		skin.append_array(PackedVector2Array(f))
	_fill(skin, fill)
	var pink := Color("fbc0a2")
	_fill(_smooth(PackedVector2Array([Vector2(592, 88), Vector2(622, 116), Vector2(640, 148), Vector2(604, 166), Vector2(574, 188), Vector2(571, 148), Vector2(579, 112), Vector2(592, 88)])), pink)
	_fill(_smooth(PackedVector2Array([Vector2(880, 76), Vector2(858, 100), Vector2(846, 134), Vector2(872, 146), Vector2(896, 160), Vector2(901, 128), Vector2(894, 96), Vector2(880, 76)])), pink)
	_rope(_smooth(PackedVector2Array([Vector2(592, 88), Vector2(622, 116), Vector2(641, 148)])), 0.0, 0.0, 40.0, 0.9)
	_rope(_smooth(PackedVector2Array([Vector2(880, 76), Vector2(858, 100), Vector2(845, 136)])), 0.0, 0.0, 240.0, 0.9)
	_rope(el, 0.0, 0.0, 0.0)
	_rope(er, 0.0, 0.0, 300.0)
	var ph := 0.0
	for group in [FUR_TOP, FUR_L, FUR_R]:
		for i in group.size():
			ph += 97.0
			_rope(_smooth(PackedVector2Array(group[i])), 0.0, 60.0 if group != FUR_TOP and i == group.size() - 1 else 0.0, ph)
			if i + 1 < group.size():
				_rope(PackedVector2Array([group[i][2], group[i][2].lerp(group[i + 1][0], 0.5), group[i + 1][0]]), 0.0, 14.0, ph + 40.0, 0.85)
	for k in 3:                         # hairs under the chin
		var q := Vector2(640 + k * 26.0, 486 + k * 5.0)
		_rope(_smooth(PackedVector2Array([q, q + Vector2(6, 9), q + Vector2(15, 16)])), 0.0, 10.0, k * 60.0, 0.6, HAIR)

func _toes(c: Vector2, turn: float) -> void:
	for dx in [-8.0, 29.0]:
		var q := PackedVector2Array([Vector2(dx, -32), Vector2(dx + 7, -21), Vector2(dx + 4, -6)])
		for i in 3:
			q[i] = c + q[i].rotated(turn)
		_rope(_smooth(q), 0.0, 0.0, 90.0, 0.5)

func _leg(p: PackedVector2Array, id: String, far: bool) -> void:
	_place(p, LEG_PAW, id, (p[3] + p[8]) / 2.0)
	var c := _smooth(p)
	_fill(c, fill * FAR if far else fill)
	_rope(c, 0.0 if far else 40.0, 0.0 if far else 40.0, float(id.hash() % 180))
	_toes(p[5], paws[id].turn + foot_turn.get(id, 0.0))
	# where the paw stands = the middle of the paw, its lowest point (the outline itself may roll)
	var x := 0.0
	var y := -INF
	for i in range(3, 9):
		x += p[i].x / 6.0
		y = maxf(y, p[i].y)
	report[id] = [p[0], p[11], Vector2(x, y)]

func _draw() -> void:
	fill = CRAYON_FILL if crayon else ROPE_FILL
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
	var nape := h * Vector2(500, lerpf(395.0, 328.0, rise)) - back[0]
	var chin := h * Vector2(lerpf(832.0, 885.0, fwd), lerpf(478.0, 455.0, rise)) - chest[4]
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
	if crayon:
		_shade(bl, -1.0)
	_rope(bl, 0.0, 0.0, 30.0)
	_rope(cc, 0.0, 0.0, 120.0)
	var cr := cc.duplicate()
	cr.reverse()
	_tufts(cr, [0.08, 0.34, 0.6], 1.0, 0.95)
	_fill(bc, fill)
	if crayon:
		_shade(_smooth(back.slice(2, 10)), -1.0)
		for k in 3:                    # a few short hairs on the flank
			var q := back[3].lerp(bel[3], 0.42) + Vector2(k * 34.0, k * 5.0)
			_rope(_smooth(PackedVector2Array([q, q + Vector2(-3, 14), q + Vector2(-10, 27)])), 0.0, 14.0, k * 90.0, 0.6, HAIR)
	_rope(bc, 0.0, 50.0)
	_tufts(_smooth(back.slice(0, 10)), [0.07, 0.2, 0.56, 0.68, 0.8], -1.0)
	var toe := back[12] + Vector2(lerpf(18.0, 0.0, fwd), 0)
	_toes(toe, paws.HN.turn)

	# ---- near front leg, head ----
	_leg(_front(FN_SIT, FN_ST, "FN"), "FN", false)
	draw_set_transform_matrix(_head_xf())
	if crayon:
		_head()
	else:
		draw_texture(HEAD, HEAD_AT)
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
