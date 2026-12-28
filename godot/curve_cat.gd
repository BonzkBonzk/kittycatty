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
var art: GDScript = CurveArt    # whose drawing: the middle cat, or curve_art_<body>.gd (thin, fat, kitten, old). Same number of points, same actions. Set it before the cat enters the tree
## what a body may have of its own (BODY in its art file); these are the middle cat's
var mine := {
	"size": 1.0,                       # how big it stands next to the middle cat, for whoever places it
	"pace": 1.0,                       # how fast it walks
	"foot": 888.6,                     # its lowest paw
	"ankle": Vector2(160, 786),        # near hind leg
	"belly": 700.0,                    # height of the belly line at the far legs: they are in the shadow below it
	"shade": 0.62,                     # how dark that shadow is
	"crease": 0.05,                    # how softly the thigh line ends
	"melt": 90.0,                      # how far up the near front leg fades into the body
	"soft": 0.0,                       # > 0: the haunch fades into the belly over this many units (a round belly is dark there)
	"belly_in": 0.0,                   # how softly the belly line starts
	"belly_low": Vector2(0.35, 0.85),   # when, on the way down, its belly becomes the one of the stretch (a leg may have hidden part of the line)
	"gap": preload("res://art/curve/p_back_gap.png"),   # tools/curve/back_gap.py: the back line where the raised tail grows out; null = its line has no gap
	"lift_at": Vector2(250, 432),      # sitting: the back of the neck, where the body hangs from when it is picked up
	"hands": [Vector2(80, 872), Vector2(505, 682), 1.25],      # held up in two hands: where the one under its rump and the one under its chest are, how big
	"held_soft": 0.0,                  # how much rounder it gets in the hands (a small body curls up and would look thin)
	"sink": 1.0,                       # how far the shoulders sink when it dozes off (a small body: less)
	"chest_in": 0.0,                   # > 0: sitting, the chest runs into the far front leg without an edge (a round chest)
	"tail_arc": false,                 # the tail hangs down while standing: it swings up behind the cat, not through the body
	"wag": 1.0,                        # tail
	"sit_paws": {},                    # where its paws are when it sits, from the standing spot; empty = the middle cat's
	"reach": 1.0,                      # how much further its front paws go in the stretch
	"hind": -59.0,                     # and where its far hind paw steps to
	"bow_turn": 0.0,                   # how much the head is turned there
	"lid": 1.0,                        # < 1 = the eyelids always hang a little (old cat)
	"stub": false,                     # front legs too short to bend: see _stub()
	"jaw": [],                         # on the head: where the line of the jaw goes on under the chin, left to right, ending on the drawn line. Shown where the head hangs in front of the chest
	"head": Vector2(430, 215),         # middle of its head when it sits (pet.gd)
	"ears": [],                        # its own [half way, outward] heads for ear_flat, as big as its head picture; empty = the middle cat's (EARS_MID, EARS)
	"eat": {},                         # empty = it eats lying low, a picture of its own (cat_eat.gd). A small body sits and only stretches: {bowl: middle of the bowl's foot, bowl_size, nose: its nose when sitting, x: over the bowl, dy: heights of eat.gd -> its own, peek: how high the nose is when it looks up, tuck: far front paw, round: last points of the belly line when that paw is pulled back, pace, back: first points of the back line at hunch 1, chin: line under the head}
	"low": 1.0,                        # how far it sinks before it lies down (short legs: less, or the belly covers them)
	"bed": "",                         # its own picture for sleeping curled up (cat_sleep.gd POSES) and its scene (tools/build_sleep.gd)
	"bed_scene": null,
	"face": {}}                        # what cat_face.gd draws differently
var garden := false      # 后面是庭院、不是奶油色的纸：头的软边后面先垫一层毛色，不然会透出草地（尤其晚上）
var close_up := false    # 镜头贴得很近（木头猫小游戏）：下巴底、胸口跟远侧前脚交接的小角补干净。平常的大小看不到，所以预设不开，画法跟以前一样
const FAR_SHADE := Color("e6c5a7")
var arch := Vector2.ZERO  # a hand on its back: [where (x), how far] the back comes up to meet it. The length of the back stays
var body_fat := 1.0     # belly / back thickness (variant test)
var fill := Color("fdf0e0")
var lid := 0.0
var yawn := 0.0
var blink := false
var look := Vector2.ZERO # eyes
var shut := 0.0         # blink, 0..1
var ear_l := 0.0        # flick
var ear_r := 0.0
var ear_flat := 0.0      # the ears turn outward (sitting only), three drawings: up, half way, outward
var hold := 0.0          # 1 = the body keeps its resting outline, only the head moves (being petted)
var lean := 0.0          # weight to one side: the whole cat tips a very little over its paws, they stay where they are
var fluff := 0.0         # 0..1 the tail puffs up
var hunch := 0.0         # 0..1 head stretched forward and down to a bowl (sitting): the back rounds up instead of being dragged down by the head. mine.eat.back = where its first points go
var sunk := 0.0          # crouching behind something: the whole cat is this much lower, and cut off at the floor. set with sink()
var hang := 0.0          # 0..1 held up in two hands (sitting only): the rump comes forward under the body, the head stays
var hang_wag := 0.0      # radians: the body lags behind when it is carried about, the lower the more
var mud: Array[float] = []      # a dirty cat: how much of every patch of MUD is left, 1..0; empty = clean. The whole coat is duller too, the less is left the less. Not part of the drawing: any cat can wear it
var leaf := 0.0          # the leaf on its head: 1 = lies there, on the way to 0 it slips off
var carried := Transform2D.IDENTITY      # lifted off its place and turned around the neck, on top of where the stage put it. set with carry()
var headless := false    # somebody else draws the head (cat_eat.gd: it is between the back and the front of the bowl)
var swat := 0.0          # > 0.5: the far front paw is lifted to bat (sitting only); the near one stays on the floor, so the body keeps its outline
var arms := {}           # front legs in the air while it sits: {"FF" / "FN": {k: 0 = still as it stands .. 1 = stretched out, at: middle of the paw, bend: elbow}} (bodies without PAW_UP)
var arm := 0.0           # the lifted front leg, radians: 0 = as drawn, > 0 = lower (at most 0.65)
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
# the far front leg lifted to bat, palm to the front: a drawing without the cat (tools/curve/prep_paw.py), it lies exactly on the sitting body
const PAW_UP: Texture2D = preload("res://art/curve/paw_up.png")
const PAW_UP_AT := Rect2(420, 380, 310, 290)
const ARM_FOOT := Vector2(478, 580)     # it turns around the shoulder
const ARM_DIR := Vector2(0.89, -0.455)
# a front leg stretched out: even thickness, round end (a standing leg is wide at the top, turned over it looks like a wedge)
const FN_OUT: Array[Vector2] = [Vector2(558.5, 659), Vector2(556.5, 719), Vector2(554.5, 774), Vector2(555.5, 826), Vector2(572.5, 868), Vector2(614.5, 889), Vector2(656.5, 872), Vector2(675.5, 832), Vector2(673.5, 794), Vector2(670.5, 759), Vector2(669.5, 719), Vector2(669.5, 659)]
const FF_OUT: Array[Vector2] = [Vector2(719, 617), Vector2(718, 697), Vector2(717, 754), Vector2(718, 806), Vector2(736, 848), Vector2(778, 869), Vector2(820, 852), Vector2(839, 812), Vector2(837, 774), Vector2(834, 739), Vector2(833, 697), Vector2(833, 617)]
const SHOULDER := {"FN": Vector2(601, 560), "FF": Vector2(773, 557)}


var _face: Node2D
var _new: CatFace
var fx := []             # little effects of the action (cat_fx.gd)
var _fx: CatFx
var _paws: Node2D
var _pen: CanvasItem = self      # what _strip and _raised draw on
const CROWN := Vector2(778, 118)        # top of the head, between the ears

func _ready() -> void:
	if art != CurveArt:
		mine.gap = null
	mine.merge(art.get_script_constant_map().get("BODY", {}), true)
	_face = Node2D.new()
	_face.set_script(load("res://sit_face.gd"))
	_face.marks = false
	add_child(_face)
	_new = CatFace.new()
	for k in mine.face:
		_new.set(k, mine.face[k])
	add_child(_new)
	_paws = Node2D.new()          # a raised paw lies over the eyes and the mouth
	add_child(_paws)
	_paws.draw.connect(func() -> void:
		_pen = _paws
		for id in ["FF", "FN"]:
			if arms.has(id):
				_raised(id)
		_pen = self)
	_fx = CatFx.new()
	add_child(_fx)
	for id in ["HN", "HF", "FN", "FF"]:
		paws[id] = {"off": Vector2.ZERO, "turn": 0.0}
	_keys()

## crouching behind something in front of it: it goes down, nothing of it is drawn below the floor
var _cut: ShaderMaterial
func sink(v: float) -> void:
	position.y += (v - sunk) * scale.y
	if v > 0.0:
		if _cut == null:
			_cut = ShaderMaterial.new()
			_cut.shader = Shader.new()
			_cut.shader.code = "shader_type canvas_item; uniform float floor_y; varying float y; void vertex() { y = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).y; } void fragment() { if (y > floor_y) discard; }"
		_cut.set_shader_parameter("floor_y", (get_global_transform() * Vector2(0, mine.foot + 14.0 - 90.0 * smoothstep(60.0, 200.0, v) - v)).y)
	if (v > 0.0) != (material != null):
		material = _cut if v > 0.0 else null
		for n: CanvasItem in [_face, _new, _paws, _fx]:
			n.use_parent_material = v > 0.0
	sunk = v

## picked up: moved by `off` and turned by `turn` around the neck. The stage may keep moving the cat itself
func carry(off: Vector2, turn: float) -> void:
	var p: Vector2 = mine.lift_at
	var c := Transform2D(turn, p + off) * Transform2D(0.0, -p)
	if c != carried:
		transform = transform * carried.affine_inverse() * c
		carried = c

const BELLY_IN_HANDS := 48.0
const HANG_TURN := Vector2(-0.03, -0.30)      # a big body, a small one that curls up
## a point of the sitting body, when it is held up in two hands
func _hung(q: Vector2) -> Vector2:
	var p: Vector2 = mine.lift_at
	return p + ((q - p) * lerpf(1.0, 1.0 + 0.105 * mine.held_soft, hang * smoothstep(0.0, 260.0, q.y - p.y))).rotated((lerpf(HANG_TURN.x, HANG_TURN.y, mine.held_soft) * hang + hang_wag) * smoothstep(0.0, 260.0, q.y - p.y))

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
	_new.visible = not _face.visible and not headless
	_new.transform = _face.transform * Transform2D(0.0, Vector2(new_face.get("side", 0.0), 0.0) + new_face.get("at", Vector2.ZERO))      # 脸在头上移一点 = 转头（side 只左右，at 两个方向）
	if _new.visible:
		_new.open = new_face.open * mine.lid
		_new.joy = new_face.get("joy", 0.0)
		_new.hiss = new_face.get("hiss", 0.0)
		_new.puff = new_face.get("puff", 0.0)
		_new.brave = new_face.get("brave", 0.0)
		_new.wink = new_face.get("wink", 0.0)
		_new.worry = new_face.get("worry", 0.0)
		_new.sniff = new_face.get("sniff", 0.0)
		_new.gape = new_face.gape
		_new.drool = new_face.get("drool", 0.0)
		_new.oh = new_face.oh
		_new.meow = new_face.get("meow", 0.0)
		_new.wide = new_face.get("wide", 0.0)
		_new.slack = new_face.slack
		_fx.bubble_at = Vector2(25, 6)               # 从新鼻子的右下边冒出来，不挡嘴和眼睛
		_fx.bubble_to = Vector2(0.84, 0.54)
		_fx.bubble_r = 31.0
		_new.blush = new_face.blush
		_new.look = look
	_fx.show_fx(fx, h * NOSE, h * CROWN, breath, h.get_rotation() - art.HEAD_SIT_ROT * 0.5)
	queue_redraw()
	_paws.queue_redraw()

## is this point (in the cat's own coordinates) on the cat? With some room around it for a finger.
func hit(p: Vector2, room := 40.0) -> bool:
	if report.is_empty():
		return false
	var pts := PackedVector2Array(report.back + report.belly + report.chest)
	pts.append_array(_head_xf() * PackedVector2Array(report.head))
	for id in ["HN", "HF", "FN", "FF"]:
		pts.append_array(PackedVector2Array(report.get(id, [])))       # a paw in the air has no line here
	for big in Geometry2D.offset_polygon(Geometry2D.convex_hull(pts), room):
		if Geometry2D.is_point_in_polygon(p, big):
			return true
	return false

func _head_xf() -> Transform2D:
	var sit: Vector2 = art.HEAD_SIT_AT
	var base := Vector2(lerpf(sit.x, 0, fwd), lerpf(sit.y, 0, rise)) + (_bend(NECK) - NECK) + _res_head * _key() + head_off + Vector2(lean * (FLOOR - 430.0), 0)
	return Transform2D(head_rot + art.HEAD_SIT_ROT * (1.0 - rise) + mine.bow_turn * _key(), NECK + base) * Transform2D(0.0, -NECK)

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
			paws[id].off = (Vector2(mine.hind, 0) if id == "HF" else REST_BOW[id] * mine.reach) if k == 2 else Vector2.ZERO
		if k == 2:
			_res_head = art.HEAD_BOW_AT - (_bend(NECK) - NECK)
			var l := _lines()
			var goal := {"back": art.BACK_BOW_PTS, "belly": art.BELLY_BOW_PTS, "chest": art.CHEST_BOW_PTS, "FN": art.FN_BOW_PTS, "FF": art.FF_BOW_PTS, "HF": art.HF_BOW_PTS}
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
	var side: Vector2 = st[5] - (CurveArt.FN_PTS if id == "FN" else CurveArt.FF_PTS)[5]      # where this body has the leg, next to the middle cat's
	var root: Vector2 = SHOULDER[id] + Vector2(side.x, 0)
	var sh := _bend(root)
	var rest := root - st[5]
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
		var q := paw + mid - Vector2(0, 11.0 * lies) + (st[i].lerp(out[i] + side, lies) - st[5] - mid).rotated(turn * k)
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
	var round_ := Geometry2D.is_polygon_clockwise(p)
	for q in Geometry2D.offset_polygon(p, 0.3):
		if Geometry2D.is_polygon_clockwise(q) == round_ and not Geometry2D.triangulate_polygon(q).is_empty():
			draw_colored_polygon(q, c)
			ok = true
	if not ok:
		bad_fill += 1

## fill a leg even in the moment its outline crosses itself: one side of the outline is joined to the other, rung by rung
func _ladder(p: PackedVector2Array, cols: PackedColorArray) -> void:
	var idx := PackedInt32Array()
	var a := 0
	var b := p.size() - 1
	while b - a >= 2:
		idx.append_array([a, a + 1, b])
		if b - a >= 3:
			idx.append_array([a + 1, b - 1, b])
		a += 1
		b -= 1
	RenderingServer.canvas_item_add_triangle_array(_pen.get_canvas_item(), idx, p, cols)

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
	var low := INF
	if close_up:             # 线在脚尖转得很急时，里面那边会翻到脚底下，露一小块白角
		low = -INF
		for q in c:
			low = maxf(low, q.y)
	var pts := PackedVector2Array()
	var uv := PackedVector2Array()
	var col := PackedColorArray()
	var idx := PackedInt32Array()
	for i in m:
		var d := (c[mini(i + 2, m - 1)] - c[maxi(i - 2, 0)]).normalized()
		var inw := Vector2(d.y, -d.x)
		pts.append(c[i] - inw * art.OUT)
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
		if pts[-1].y > low:
			q.a = 0.0
		col.append(q)
		if i < m - 1:
			var k := i * 2
			idx.append_array([k, k + 1, k + 2, k + 1, k + 3, k + 2])
	RenderingServer.canvas_item_add_triangle_array(_pen.get_canvas_item(), idx, pts, col, uv, PackedInt32Array(), PackedFloat32Array(), tex.get_rid())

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

## the sitting head with its ears turned to the sides. Redrawn as a whole (tools/curve/prep_react.py), cheeks and chin are the same as HEAD_SIT
const EARS: Texture2D = preload("res://art/curve/c_head_ears.png")
const EARS_MID: Texture2D = preload("res://art/curve/c_head_ears_mid.png")
const EARS_AT := Rect2(325, -40, 800, 610)

## the head is the drawing itself: one for sitting / standing, one for the stretch. In between a grid moves ears, cheeks and
## whiskers of both to the same places. Eyes and mouth are drawn on top by sit_face.gd
func _head() -> void:
	if ear_flat >= 0.3 and rise <= 0.0:
		if mine.ears.is_empty():
			draw_texture_rect(EARS if ear_flat >= 0.7 else EARS_MID, EARS_AT, false)
		else:
			draw_texture_rect(mine.ears[int(ear_flat >= 0.7)], Rect2(art.HEAD_RECT), false)
		report["head"] = art.HEAD_POLY_SIT
		return
	var sit := rise < 1.0           # never sitting and bowed at once
	var m := 1.0 - smoothstep(0.0, 1.0, rise) if sit else smoothstep(0.1, 1.0, bow)
	var other: Array[Vector2] = art.HEAD_GRID_SIT if sit else art.HEAD_GRID_BOW
	var pts := PackedVector2Array()
	var uva := PackedVector2Array()
	var uvb := PackedVector2Array()
	var r: Rect2 = art.HEAD_RECT
	for i in art.HEAD_GRID.size():
		var a: Vector2 = art.HEAD_GRID[i]
		var b := other[i]
		pts.append(_ear(a, a.lerp(b, m)))
		uva.append((a - r.position) / r.size)
		uvb.append((b - r.position) / r.size)
	var idx := PackedInt32Array()
	var n: int = art.GRID + 1
	for y in n - 1:
		for x in n - 1:
			var k := y * n + x
			idx.append_array([k, k + 1, k + n, k + 1, k + n + 1, k + n])
	var w := smoothstep(0.35, 0.65, m)
	var set_: Array = [[art.HEAD, uva, minf(1.0, 2.0 - 2.0 * w)], [art.HEAD_SIT if sit else art.HEAD_BOW, uvb, minf(1.0, 2.0 * w)]]
	if ear_flat >= 0.3 and bow <= 0.0 and not mine.ears.is_empty():      # standing with its ears back: the sitting head with those ears, its grid laid on the standing one
		for i in art.HEAD_GRID.size():
			uvb[i] = (art.HEAD_GRID_SIT[i] - r.position) / r.size
		set_ = [[mine.ears[int(ear_flat >= 0.7)], uvb, 1.0]]
	for q in set_:
		if q[2] > 0.0:
			var tex: Texture2D = q[0] if new_face.is_empty() else BLANK.get(q[0], q[0])
			var col := PackedColorArray()
			col.resize(pts.size())
			col.fill(Color(1, 1, 1, q[2]))
			RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), idx, pts, col, q[1], PackedInt32Array(), PackedFloat32Array(), tex.get_rid())
	report["head"] = art.HEAD_POLY if m < 0.5 else (art.HEAD_POLY_SIT if sit else art.HEAD_POLY_BOW)

func _leg(p: PackedVector2Array, id: String, far: bool) -> void:
	var c := _smooth(p)
	var skin := c.duplicate()
	if not far:
		var on := maxf(_w_sit_fn(), 0.0 if mine.stub else smoothstep(0.6, 1.0, bow))
		var lo := 0.0 if mine.stub else 0.95 * smoothstep(0.0, 0.2, bow)      # bending down, its first bit lies on the belly line
		if on > 0.0 or lo > 0.0:             # sitting and stretched out the leg is part of the body: fill only the paw end, the shadows of the body stay
			var cut := Vector2(2.9, 9.6) if rise < 1.0 else Vector2(2.0, 9.2)
			skin = _smooth_part(p, lerpf(lo, cut.x, on), lerpf(11.0, cut.y, on))
		if on < 1.0 and mine.melt >= 90.0:             # the top of the leg melts into the body: no edge on the belly's shadow
			var up := Vector2(0, -mine.melt)
			var a := skin[0]
			var b := skin[skin.size() - 1]
			var m := a.lerp(b, 0.4)
			for q in [PackedVector2Array([a, m, m + up]), PackedVector2Array([m, b, m + up])]:
				if not Geometry2D.triangulate_polygon(q).is_empty():
					draw_polygon(q, PackedColorArray([Color(fill, 0.0 if q[0] == a else 1.0 - on), Color(fill, 1.0 - on if q[0] == a else 0.0), Color(fill, 0.0)]))
	if not far and mine.melt < 90.0:      # no edge at all: a round belly is dark there
		var top := minf(skin[0].y, skin[skin.size() - 1].y)
		var fades := PackedColorArray()
		for q in skin:
			fades.append(Color(fill, maxf(smoothstep(top, top + mine.melt, q.y), smoothstep(0.3, 0.6, bow))))      # stretched out, the leg lies in front of the other one
		if Geometry2D.triangulate_polygon(skin).is_empty():
			_ladder(skin, fades)
		else:
			draw_polygon(skin, fades)
	elif far and art != CurveArt and skin.size() == c.size() and Geometry2D.triangulate_polygon(skin).is_empty():
		var flat := PackedColorArray()
		flat.resize(skin.size())
		flat.fill(fill * FAR)
		_ladder(skin, flat)
	else:
		_fill(skin, fill * FAR if far else fill)
	if far:          # in the shadow of the body, darkest at the top
		var cols := PackedColorArray()
		for i in c.size():
			var dark := clampf(mine.shade - (c[i].y - mine.belly) / 260.0, 0.0, 1.0)
			if mine.chest_in > 0.0 and id == "FF":
				dark *= 1.0 - _w_sit() * smoothstep(0.55, 0.8, i / (c.size() - 1.0))
			cols.append(Color(SHADE, dark))
		if not Geometry2D.triangulate_polygon(c).is_empty():
			draw_polygon(c, cols)
		elif art != CurveArt:
			_ladder(c, cols)
	match id:
		"FN": _pose_strip(p, [art.FN, art.FN_U, art.FN_IN], [art.FN_SIT, art.FN_SIT_U, art.FN_SIT_IN], [art.FN_BOW, art.FN_BOW_U, art.FN_BOW_IN], _w_sit_fn(), _w_low(), lerpf(0.1, 0.05, smoothstep(0.0, 0.2, bow)), 0.08)
		"FF": _pose_strip(p, [art.FF, art.FF_U, art.FF_IN], [art.FF_SIT, art.FF_SIT_U, art.FF_SIT_IN], [art.FF_BOW, art.FF_BOW_U, art.FF_BOW_IN], _w_sit(), _w_low())
		"HF": _strip(p, art.HF, art.HF_U, art.HF_IN)
	# where the paw stands = the middle of the paw, its lowest point (the outline itself may roll)
	var x := 0.0
	var y := -INF
	for i in range(3, 9):
		x += p[i].x / 6.0
		y = maxf(y, p[i].y)
	report[id] = [p[0], p[11], Vector2(x, y)]

## for check.py: the belly and chest line in front of the near leg, where the far leg does not cover it
func _open_line(edge: PackedVector2Array, up: PackedVector2Array, far: PackedVector2Array, near: PackedVector2Array) -> PackedVector2Array:
	var leg := _smooth(far)
	var from := maxf(near[0].x, near[near.size() - 1].x)
	var line := PackedVector2Array()
	for q in edge + up.slice(1):
		if q.x > from and not Geometry2D.is_point_in_polygon(q + Vector2(0, 6), leg):
			line.append(q)
	return line

## 0..1 how far the far front paw is pulled back from where it sits
func _tucked() -> float:
	return maxf(clampf((paws.FF.off.x - mine.sit_paws.FF.x) / mine.eat.tuck, 0.0, 1.0), arms.FF.k if arms.has("FF") else 0.0) if mine.eat.has("tuck") else 0.0

## a lifted front leg of the sitting cat, drawn from its own two drawings: the leg it sits on (k = 0) and the leg stretched out (k = 1).
## It turns around the shoulder; the paw keeps its size, only the shaft gets longer or shorter
const ARM_LONG := 172.0
func arm_root(id: String) -> Vector2:
	var s: Array[Vector2] = art.FN_SIT_PTS if id == "FN" else art.FF_SIT_PTS
	return (s[0] + s[11]) * 0.5 + Vector2(6 if id == "FF" else 18, -52 + bob + chest_y)

func arm_rest(id: String) -> Vector2:
	return _paw_mid(art.FN_SIT_PTS if id == "FN" else art.FF_SIT_PTS)

func _paw_mid(p: Array[Vector2]) -> Vector2:
	var c := Vector2.ZERO
	for i in range(3, 9):
		c += p[i] / 6.0
	return c

func _arm_line(id: String) -> PackedVector2Array:
	var a: Dictionary = arms[id]
	var root := arm_root(id)
	var way: Vector2 = a.at - root
	var long := clampf(way.length(), 40.0, a.get("long", ARM_LONG))
	var dir := way.normalized()
	var side := dir.orthogonal()
	var o := PackedVector2Array()
	var shapes := []
	for q in [[art.FN_SIT_PTS if id == "FN" else art.FF_SIT_PTS, root - Vector2(0, bob + chest_y)], [art.FN_BOW_PTS, (art.FN_BOW_PTS[0] + art.FN_BOW_PTS[11]) * 0.5 - Vector2(10, 0)]]:
		var c := _paw_mid(q[0])
		var ax: Vector2 = (c - q[1]).normalized()
		var l := PackedVector2Array()
		for i in 12:
			var v: Vector2 = q[0][i] - c
			var from_root: float = (q[0][i] - q[1]).dot(ax) / c.distance_to(q[1]) * long - long
			l.append(Vector2(lerpf(from_root, v.dot(ax), LEG_PAW[i]), v.dot(ax.orthogonal())))
		shapes.append(l)
	for i in 12:
		var v: Vector2 = shapes[0][i].lerp(shapes[1][i], a.k)
		var along := long + v.x
		o.append(root + dir * along + side * (v.y + a.get("bend", 0.0) * sin(PI * clampf(along / long, 0.0, 1.0))))
	return o

func _raised(id: String) -> void:
	var p := _arm_line(id)
	var c := _smooth(p)
	var root := arm_root(id)
	var dir: Vector2 = (arms[id].at - root).normalized()
	var k: float = arms[id].k
	var tone: Color = fill.lerp(fill * FAR, float(id == "FF") * lerpf(1.0, 0.35 * float(arms.has("FN")), k))      # 两只一起举：远的那只暗一点，才分得开
	if not Geometry2D.triangulate_polygon(c).is_empty():          # 手臂在胸口投下的软影子：有前后，才不像画在胸口的线
		for i in 6:
			var dark := PackedColorArray()
			for q in c:
				dark.append(Color(0.74, 0.50, 0.36, 0.075 * k * smoothstep(60.0, 130.0, (q - root).dot(dir))))
			_pen.draw_polygon(Transform2D(0.0, Vector2(0.0, 4.0) * (i + 1)) * c, dark)
	var cols := PackedColorArray()
	for q in c:
		var far := (q - root).dot(dir)
		cols.append(Color(fill.lerp(tone, smoothstep(45.0, 125.0, far)), smoothstep(8.0, 52.0, far)))          # 靠胸口那头跟身体同色，没有一块深的接缝
	if Geometry2D.triangulate_polygon(c).is_empty():
		_ladder(c, cols)
	else:
		_pen.draw_polygon(c, cols)
	var sit: Array = [art.FN_SIT, art.FN_SIT_U, art.FN_SIT_IN] if id == "FN" else [art.FF_SIT, art.FF_SIT_U, art.FF_SIT_IN]
	if k < 0.7:
		_strip(p, sit[0], sit[1], sit[2], 0.14, 0.14, minf(1.0, 2.0 - 2.6 * k))
	if k > 0.1:
		var near := lerpf(0.16, 0.03, smoothstep(0.5, 1.0, k))       # stretched out, both its sides show almost down to the shoulder
		_strip(p, art.FN, art.FN_U, art.FN_IN, near, near, minf(1.0, 2.6 * k - 0.26))
		if mine.size < 0.8 and not arms.has("FN"):          # 单举一只：上面那边的线也要往肩膀走一段，才不会跟胸口糊在一起
			var wrist: Vector2 = p[1] if p[1].y < p[10].y else p[10]
			var out := wrist - (root + dir * (wrist - root).dot(dir))
			var line := PackedVector2Array()
			for i in 5:
				line.append(root + dir * (wrist - root).dot(dir) * (1.04 - 0.14 * i) + out * (1.0 + 0.05 * i))
			_strip(line, art.BELLY, [0.35, 0.39, 0.43, 0.47, 0.51] as Array[float], 14.0, 0.12, 0.85, 0.85 * smoothstep(0.3, 0.8, k))

## sitting with the far front paw pulled back behind the near one (eat.gd): the leg that closed the chest is gone, so the chest closes itself: round (mine.eat.round, see _lines), with the furry line of a belly, down to the near leg
func _under_chest(edge: PackedVector2Array, up: PackedVector2Array, far: PackedVector2Array, near: PackedVector2Array) -> void:
	var leg := _smooth(far)
	var from := 0.5 * (near[0].x + near[near.size() - 1].x)
	if arms.has("FN"):          # both in the air: the line of the belly runs on from the haunch
		from = 335.0
	var whole := PackedVector2Array()
	for q in edge:
		if q.x > from:
			whole.append(q)
	for q in up.slice(1):          # a little way up the chest, over the soft start of its line
		if q.y > up[0].y - 26.0:
			whole.append(q)
	var line := PackedVector2Array()
	var us: Array[float] = []
	var u := 0.35
	for i in whole.size() + 1:     # only where the leg is not in front
		if i < whole.size() and (arms.has("FF") or not Geometry2D.is_point_in_polygon(whole[i] + Vector2(0, 6), leg)):
			u += whole[i].distance_to(whole[i - 1]) / 440.0 if i > 0 else 0.0
			line.append(whole[i])
			us.append(u)
		elif line.size() > 0:
			if line.size() > 2:
				_strip(line, art.BELLY, us, 40.0, 0.06, 0.12)
			line = PackedVector2Array()
			us = []

func _w_sit() -> float:
	return 1.0 - smoothstep(0.15, 0.7, rise)

## the near front leg has no line of its own on the haunch's side while it stands against it; that ends with its first step
func _w_sit_fn() -> float:
	return _w_sit() * (1.0 - smoothstep(8.0, 60.0, paws.FN.off.x - (art.FN_SIT_PTS[5] - art.FN_PTS[5]).x))

func _w_low() -> float:
	return smoothstep(0.35, 0.85, bow)

## all outlines for the state the cat is in
func _lines() -> Dictionary:
	var back := _mix(art.BACK_SIT_PTS, art.BACK_PTS)
	var bel := _mix(art.BELLY_SIT_PTS, art.BELLY_PTS)
	var chest := _mix(art.CHEST_SIT_PTS, art.CHEST_PTS)
	var br := breath * maxf(mine.sink, 0.7) * lerpf(5.0, 3.0, rise) * (1.0 + 1.6 * deep)
	for i in 10:
		var k := 1.0 - BACK_PAW[i]
		var front := clampf(1.0 - i / 5.0, 0.0, 1.0)
		back[i].y += (bob + lerpf(hip_y, chest_y, front)) * k
		var up := clampf(1.0 - absf(i - 2.5) / 4.0, 0.0, 1.0)
		back[i].y -= (br + 34.0 * (body_fat - 1.0)) * up
	if arch.y != 0.0:
		for i in 9:
			back[i].y -= arch.y * exp(-pow((back[i].x - arch.x) / 95.0, 2.0)) * (1.0 - BACK_PAW[i]) * smoothstep(0.0, 1.0, i)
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
	_place(back, BACK_PAW, "HN", mine.ankle)
	if art != CurveArt:             # the belly line starts behind the thigh, also half way between two poses
		for i in range(14, mini(21, back.size() - 1)):
			var a := back[i]
			var b := back[i + 1]
			if (bel[0].y - a.y) * (bel[0].y - b.y) <= 0.0 and a.y != b.y:
				bel[0].x = minf(bel[0].x, lerpf(a.x, b.x, (bel[0].y - a.y) / (b.y - a.y)) - 8.0)
	_belly = _smooth(bel)
	var hf := PackedVector2Array()
	var knee := minf(mine.belly, (art.HF_PTS[0].y + art.HF_PTS[5].y) / 2.0)      # above it the leg moves with the body, below it the paw stays on the floor
	for p in art.HF_PTS:
		var top := 1.0 if p.y < knee else 0.0
		hf.append(p.lerp(_bend(p), 0.6 * top) + Vector2(0, (bob + hip_y) * top))
	# behind the haunch while sitting: its top follows its own paw, so the leg never folds
	for i in hf.size():
		hf[i].x += paws.HF.off.x * (1.0 - LEG_PAW[i]) * 0.8
	var ff := _front(art.FF_SIT_PTS, art.FF_PTS, "FF")
	var fn := _front(art.FN_SIT_PTS, art.FN_PTS, "FN")
	for q in [[hf, "HF"], [ff, "FF"], [fn, "FN"]]:
		var l: PackedVector2Array = q[0]
		_place(l, LEG_PAW, q[1], (l[3] + l[8]) / 2.0)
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
			var rest: Array[Vector2] = art.FN_PTS if id == "FN" else art.FF_PTS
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
		if mine.stub:
			o.FN = _stub(art.FN_PTS, art.FN_BOW_PTS, "FN")
			o.FF = _stub(art.FF_PTS, art.FF_BOW_PTS, "FF")
		# the near front leg's line leaves the belly line without a corner
		var bl := _smooth(o.belly)
		var f: PackedVector2Array = o.FN
		for i in 2:
			for j in bl.size() - 1:
				if f[i].x >= bl[j].x and f[i].x < bl[j + 1].x:
					f[i].y = minf(f[i].y, bl[j].y + 4.0 * i)
					break
		o.FN = f
	if bow > 0.0 and not mine.jaw.is_empty() and not mine.stub:      # paws out in front, chest going down: it stays behind the chin, no tuft between chin and leg
		var out := smoothstep(0.6, 0.8, paws.FN.off.x / (REST_BOW.FN.x * mine.reach)) * (1.0 - smoothstep(0.8, 0.97, bow)) * (1.0 - smoothstep(0.6, 0.75, paws.FF.off.x / (REST_BOW.FF.x * mine.reach)))
		var chin_x: float = (_head_xf() * Vector2(mine.jaw[mine.jaw.size() - 2])).x - 25.0
		for i in range(1, 5):
			o.chest[i].x = lerpf(o.chest[i].x, minf(o.chest[i].x, chin_x), out)
	if mine.chest_in > 0.0 and bow > 0.0:      # a round chest: getting up, the top of the far front leg stays behind the chest until the paw reaches out in front of the head
		var cl := _smooth(o.chest)
		var f: PackedVector2Array = o.FF
		for i in [0, 11]:
			for j in cl.size() - 1:
				if (f[i].y - cl[j].y) * (f[i].y - cl[j + 1].y) <= 0.0:
					f[i].x = minf(f[i].x, lerpf(cl[j].x - 14.0, f[i].x, smoothstep(0.45, 0.85, bow)))
					break
		o.FF = f
	if arms.has("FN"):          # the near front leg is up: the belly behind it is seen, a little above the floor
		for i in range(1, 6):
			o.belly[i].y -= 21.0 * smoothstep(0.0, 0.2, arms.FN.k) * sin(PI * i / 6.0)
	if mine.eat.has("round") and _tucked() > 0.0:      # far front paw pulled back: the chest comes round, it does not run straight from the paw to its front
		var k := smoothstep(0.1, 0.65, _tucked()) * _w_sit()
		for i in 3:
			o.belly[6 + i] = o.belly[6 + i].lerp(mine.eat.round[i] + Vector2(0, bob), k)
		o.chest[0] = o.chest[0].lerp(mine.eat.round[2] + Vector2(1, -2 + bob), k)
	if lean != 0.0:
		for n in o:
			var l: PackedVector2Array = o[n]
			for i in l.size():
				l[i].x += lean * maxf(FLOOR - l[i].y, 0.0)
			o[n] = l
	if hang > 0.0:
		for n in o:
			var l: PackedVector2Array = o[n]
			for i in l.size():
				l[i] = _hung(l[i])
				if n == "belly":          # curled up, its belly is behind the paws: a bit of the belly line hanging out below looks like a smudge
					l[i].y -= BELLY_IN_HANDS * hang * mine.held_soft * smoothstep(-0.7, 2.0, i) * (1.0 - smoothstep(2.5, 7.0, i))
			o[n] = l
	# the head may move by itself: back and chest line stay under it
	if _nape.size() == 3:
		var h := _head_xf()
		var k := _key()
		var nape: Vector2 = h * _nape[1].lerp(_nape[0], rise).lerp(_nape[2], k) - o.back[0]
		var chin: Vector2 = h * _chin[1].lerp(_chin[0], rise).lerp(_chin[2], k) - o.chest[4]
		if art != CurveArt:         # half way between two poses the line's end is just outside the head: a little further in
			nape += h.basis_xform(Vector2(1, 0)) * 40.0 * rise * (1.0 - rise)
		o.back[0] += nape
		o.back[1] += nape * 0.45 * (1.0 - hold)
		for i in mine.eat.back.size() if hunch > 0.0 else 0:
			o.back[i] = o.back[i].lerp(mine.eat.back[i] + Vector2(0, bob - 5.0 * breath), hunch)
		o.chest[4] += chin
		if not mine.ears.is_empty():          # its cheek is rubbed and the chin goes up: the chest line follows it further in, or there is a hole between the two
			o.chest[4] += h.basis_xform(Vector2(0, -56)) * clampf(-head_rot / 0.09, 0.0, 1.0) * _w_sit()
		o.chest[3] += chin * 0.4 * (1.0 - hold)
		if bow <= 0.0:           # head hanging low: the line stops under the head instead of curling back (the fill would break)
			o.chest[3].y = minf(o.chest[3].y, o.chest[2].y - 14.0)
			o.chest[4].y = minf(o.chest[4].y, o.chest[3].y - 12.0)
	return o

## patches of mud. on: which part wears it (it moves with that part and never shows outside it).
## head: at = on the head itself. The others: where it is on the sitting and on the standing cat; it keeps its place next to the outline points `by`.
const MUD: Array[Dictionary] = [
	{"on": "head", "at": Vector2(696, 420), "size": Vector2(56, 33), "turn": 0.26},                 # cheek
	{"on": "head", "at": Vector2(938, 386), "size": Vector2(36, 24), "turn": -0.40},                # the other cheek
	{"on": "head", "at": Vector2(674, 192), "size": Vector2(66, 40), "turn": -0.46},                # forehead
	{"on": "back", "by": [5, 6, 17], "sit": Vector2(172, 600), "stand": Vector2(318, 515), "size": Vector2(100, 64), "turn": 0.15},      # rump
	{"on": "back", "by": [11, 12, 13], "sit": Vector2(318, 690), "stand": Vector2(300, 690), "size": Vector2(62, 34), "turn": 0.0},      # hind paw
	{"on": "FN", "by": [4, 5, 6, 7], "sit": Vector2(428, 682), "stand": Vector2(604, 680), "size": Vector2(66, 54), "turn": 0.0},
	{"on": "FF", "by": [4, 5, 6, 7], "sit": Vector2(546, 680), "stand": Vector2(796, 684), "size": Vector2(62, 46), "turn": 0.0},
	{"on": "tail", "by": [5, 6, 7], "sit": Vector2(72, 436), "stand": Vector2(248, 226), "size": Vector2(52, 44), "turn": 0.0}]
const MUD_COLOR := Color(0.49, 0.42, 0.34)
const DULL := Color(0.885, 0.865, 0.845)
const LEAF_AT := Vector2(806, 142)
var leaf_at := LEAF_AT          # 叶子放在头上哪里
static var MUD_TEX: Array[Texture2D] = []

func muddy() -> float:
	return mud.reduce(func(a: float, b: float) -> float: return a + b, 0.0) / MUD.size() if mud.size() == MUD.size() else 0.0

## where patch i is now, in the cat's own coordinates (the finger that washes it has to come here)
func mud_at(i: int) -> Vector2:
	var m := MUD[i]
	if m.on == "head":
		return _head_xf() * (m.at as Vector2)
	return _mud_mid(m, _tail_now if m.on == "tail" else _lines()[m.on])

var _tail_now := PackedVector2Array()
var _head_shape := PackedVector2Array()
func _mud_mid(m: Dictionary, line: PackedVector2Array) -> Vector2:
	var at := Vector2.ZERO
	var sit: Array[Vector2] = art.get_script_constant_map()[{"back": "BACK", "FN": "FN", "FF": "FF", "tail": "TAIL"}[m.on] + "_SIT_PTS"]
	var st: Array[Vector2] = art.get_script_constant_map()[{"back": "BACK", "FN": "FN", "FF": "FF", "tail": "TAIL"}[m.on] + "_PTS"]
	var off: Vector2 = (m.sit as Vector2).lerp(m.stand, fwd)
	for i in m.by:
		at += line[i] / m.by.size()
		off -= sit[i].lerp(st[i], fwd) / m.by.size()
	return at + off.rotated(HANG_TURN.y * mine.held_soft * hang)

func _wear(on: String, line: PackedVector2Array, shape: PackedVector2Array) -> void:
	if mud.size() != MUD.size():
		return
	if MUD_TEX.is_empty():
		for i in 3:
			MUD_TEX.append(load("res://art/mud/mud%d.png" % i))
	for i in MUD.size():
		var m := MUD[i]
		if m.on != on or mud[i] <= 0.01:
			continue
		var x := Transform2D(m.turn, m.at if on == "head" else _mud_mid(m, line))
		var s: Vector2 = m.size * 1.5
		var back := x.affine_inverse()
		for q in Geometry2D.intersect_polygons(shape, x * PackedVector2Array([-s, Vector2(s.x, -s.y), s, Vector2(-s.x, s.y)])):
			if Geometry2D.triangulate_polygon(q).is_empty():
				continue
			var uv := PackedVector2Array()
			for p in q:
				uv.append((back * p / s + Vector2.ONE) / 2.0)
			draw_colored_polygon(q, Color(MUD_COLOR, 0.86 * mud[i]), uv, MUD_TEX[i % 3])

const LEAF := Color(0.63, 0.73, 0.46)
const LEAF_INK := Color(0.44, 0.52, 0.32)
func _leaf() -> void:
	var gone := 1.0 - leaf
	draw_set_transform_matrix(_head_xf() * Transform2D(-0.50 - 1.3 * gone, leaf_at + Vector2(-330.0 * gone, -70.0 * sin(PI * minf(gone * 1.6, 1.0)) + 90.0 * gone * gone)))
	var a := smoothstep(0.25, 0.7, leaf)
	var p := PackedVector2Array()
	for i in 24:
		var g := PI * i / 23.0
		p.append(Vector2(-52.0 * cos(g), -27.0 * pow(sin(g), 1.3)))
	for i in range(1, 23):
		var g := PI * i / 23.0
		p.append(Vector2(52.0 * cos(g), 22.0 * pow(sin(g), 1.3)))
	draw_colored_polygon(p, Color(LEAF, a))
	p.append(p[0])
	draw_polyline(p, Color(LEAF_INK, a), 5.0, true)
	for q in [[Vector2(-50, 0), Vector2(-76, 8), 6.0], [Vector2(-50, 0), Vector2(34, 0), 3.5], [Vector2(-18, 0), Vector2(-6, -13), 3.0], [Vector2(-4, 0), Vector2(8, 11), 3.0], [Vector2(12, 0), Vector2(22, -11), 3.0]]:
		draw_line(q[0], q[1], Color(LEAF_INK, a), q[2], true)
	draw_set_transform_matrix(Transform2D.IDENTITY)

func _draw() -> void:
	var ln := _lines()
	var back: PackedVector2Array = ln.back
	var bel: PackedVector2Array = ln.belly
	var chest: PackedVector2Array = ln.chest
	var h := _head_xf()
	var hang := back[TAIL_I]
	report = {"face": new_face, "eyes": "" if eyes.is_empty() else eyes[0] if eyes[0] == eyes[1] else "peek", "back": Array(_smooth(back)), "rump": Array(_smooth(back.slice(0, 10))), "belly": Array(_smooth(bel)), "chest": Array(_smooth(chest)), "HN": [back[12]],
		"nape": h.affine_inverse() * back[0], "chin": h.affine_inverse() * chest[4], "head_at": [h.origin.x, h.origin.y, h.get_rotation()]}

	for id in arms:             # its place on the floor while it is in the air
		report[id] = [ln[id][0], ln[id][11], _paw_mid(Array(Array(ln[id]), TYPE_VECTOR2, "", null))]
	report["under"] = Array(_open_line(_smooth(bel), _smooth(chest), ln.FF, ln.FN))
	# ---- tail: bends more toward the tip ----
	var tl := PackedVector2Array()
	var swing := _tail_turns() if mine.tail_arc else Vector2.ZERO
	for i in art.TAIL_PTS.size():
		var p: Vector2 = art.TAIL_SIT_PTS[i] - art.BACK_SIT_PTS[TAIL_I]
		var st: Vector2 = art.TAIL_PTS[i] - art.BACK_PTS[TAIL_I]
		var up: Vector2 = art.TAIL_BOW_PTS[i] - art.BACK_BOW_PTS[TAIL_I]
		p = _sweep(p, st, swing.x, tail_p) if mine.tail_arc else p.lerp(st, tail_p)
		p = _sweep(p, up, swing.y, tail_bow) if mine.tail_arc else p.lerp(up, tail_bow)
		var tip := sin(PI * i / (art.TAIL_PTS.size() - 1.0))
		tl.append(hang + p.rotated(tail_wag * mine.wag * tip * tip))
	if mine.tail_arc:          # on its way up or down the tail's lower line still ends inside the body
		var way := minf(1.0, 6.0 * maxf(tail_bow * (1.0 - tail_bow), tail_p * (1.0 - tail_p)))
		var n := tl.size() - 1
		var to_root := (hang + Vector2(45, 95) - tl[n]) * way
		if tl[n].x < hang.x + 45.0:
			tl[n] += to_root
			tl[n - 1] += to_root * 0.35
	elif art != CurveArt:      # wherever the tail swings, both its lines end inside the body
		var rump := _smooth(back)
		var mid := Vector2.ZERO
		for q in rump:
			mid += q / rump.size()
		var root := hang + (mid - hang).normalized() * 90.0
		for e in [[0, 1], [tl.size() - 1, tl.size() - 2]]:
			var was := tl[e[0]]
			for i in 10:
				if Geometry2D.is_point_in_polygon(tl[e[0]] + (tl[e[0]] - root).normalized() * 12.0, rump):
					break
				tl[e[0]] = was.lerp(root, (i + 1) / 10.0)
			tl[e[1]] += (tl[e[0]] - was) * 0.3
	if fluff > 0.0:
		var thin := tl.duplicate()
		for i in tl.size():
			tl[i] += (thin[i] - thin[tl.size() - 1 - i]) * 0.17 * fluff * sin(PI * i / (tl.size() - 1.0))
	var tc := _smooth(tl)
	report["tail"] = Array(tc)
	_fill(tc, fill)
	_pose_strip(tl, [art.TAIL, art.TAIL_U, art.TAIL_IN], [art.TAIL_SIT, art.TAIL_SIT_U, art.TAIL_SIT_IN], [art.TAIL_BOW, art.TAIL_BOW_U, art.TAIL_BOW_IN], 1.0 - (smoothstep(0.8, 1.0, tail_p) if mine.tail_arc else smoothstep(0.15, 0.85, tail_p)), smoothstep(0.0, 0.2, tail_bow) if mine.tail_arc else smoothstep(0.15, 0.85, tail_bow), 0.03, 0.02)      # a hanging tail's line is open at the root: only for when it hangs

	_tail_now = tl
	_wear("tail", tl, tc)

	# ---- far legs ----
	_leg(ln.HF, "HF", true)
	if close_up and bow > 0.5 and not arms.has("FF"):          # 伸懒腰时下巴、两只前脚中间的小三角
		_fill(Geometry2D.convex_hull(PackedVector2Array([ln.FF[0], ln.FF[2], ln.FF[11], ln.FF[9], ln.FN[1], ln.FN[2]])).slice(1), FAR_SHADE)
	if swat <= 0.5 and not arms.has("FF"):
		_leg(ln.FF, "FF", true)
		_wear("FF", ln.FF, _smooth(ln.FF))

	# ---- trunk ----
	var bc := _smooth(back)
	var bl := _smooth(bel)
	var cc := _smooth(chest)
	var trunk := _smooth(back.slice(0, 10))
	trunk.append_array(bl)
	trunk.append_array(cc.slice(1))
	var floor_: float = mine.foot - (24.0 if close_up and _w_sit() > 0.5 else 12.0)
	if garden:                  # 坐着时肚子的底比脚低一点点，奶油色的纸上看不出来，草地上会露出一小块白
		for q in Geometry2D.intersect_polygons(trunk, PackedVector2Array([Vector2(-600, -600), Vector2(2000, -600), Vector2(2000, floor_), Vector2(-600, floor_)])):
			_fill(q, fill)
	else:
		_fill(trunk, fill)
	if mine.chest_in > 0.0 and _w_sit() > 0.0 and not arms.has("FF"):      # sitting, a round chest runs into the far front leg: its colour fades out over the leg, no edge
		var inner := Geometry2D.offset_polygon(_smooth(ln.FF), -9.0)      # not over its line
		var leg: PackedVector2Array = inner[0] if inner.size() else PackedVector2Array()
		for i in bl.size() - 1:
			var a := bl[i]
			var b := bl[i + 1]
			if b.x <= a.x:
				continue
			var w := Color(fill, _w_sit())
			var none := Color(fill, 0.0)
			var low := Vector2(0, 80)
			for q in Geometry2D.intersect_polygons(PackedVector2Array([a, b, b + low, a + low]), leg):
				var cols := PackedColorArray()
				for v in q:
					var edge := lerpf(a.y, b.y, clampf((v.x - a.x) / (b.x - a.x), 0.0, 1.0))
					cols.append(w.lerp(none, clampf((v.y - edge) / low.y, 0.0, 1.0)))
				if not Geometry2D.triangulate_polygon(q).is_empty():
					draw_polygon(q, cols)
	_pose_strip(bel, [art.BELLY, art.BELLY_U, art.BELLY_IN], [art.BELLY_SIT, art.BELLY_SIT_U, art.BELLY_SIT_IN], [art.BELLY_BOW, art.BELLY_BOW_U, art.BELLY_BOW_IN], _w_sit_fn(), smoothstep(mine.belly_low.x, mine.belly_low.y, bow), mine.belly_in if art == CurveArt else maxf(maxf(mine.belly_in, 0.1 * _w_low()), 0.5 * _w_sit_fn() * float(close_up)))
	_pose_strip(chest, [art.CHEST, art.CHEST_U, art.CHEST_IN], [art.CHEST_SIT, art.CHEST_SIT_U, art.CHEST_SIT_IN], [art.CHEST_BOW, art.CHEST_BOW_U, art.CHEST_BOW_IN], _w_sit(), _w_low() if art == CurveArt else smoothstep(0.97, 1.0, bow), mine.chest_in * _w_sit(), 0.15 if art == CurveArt or bow <= 0.0 else 0.03)
	if close_up and rise <= 0.0 and not arms.has("FF"):          # 远侧前脚靠外的那条线，从胸口接下来
		_strip(ln.FF.slice(8), art.FF_SIT, art.FF_SIT_U.slice(8), art.FF_SIT_IN, 0.25, 0.12)
	if (_tucked() > 0.04 or arms.has("FN")) and _w_sit() > 0.0:
		_under_chest(bl, cc, ln.FF, ln.FN)
	_fill(bc, fill)
	if mine.soft > 0.0:
		var a := bc[bc.size() - 1]
		var b := a + (bc[0] - a).normalized() * 150.0
		var out := Vector2(mine.soft, 0)
		draw_polygon(PackedVector2Array([a, b, b + out, a + out]), PackedColorArray([fill, Color(fill, 0.6), Color(fill, 0.0), Color(fill, 0.0)]))
	_pose_strip(back, [art.BACK, art.BACK_U, art.BACK_IN], [art.BACK_SIT, art.BACK_SIT_U, art.BACK_SIT_IN], [art.BACK_BOW, art.BACK_BOW_U, art.BACK_BOW_IN], _w_sit(), _w_low(), 0.0 if new_face.is_empty() else 0.05, mine.crease)
	if mine.gap:       # the line is open where the raised tail grows out: close it when the tail hangs
		_strip(back, mine.gap, art.BACK_U, art.BACK_IN, 0.0, 0.0, minf(1.0, 2.0 - 2.0 * maxf(_w_sit(), _w_low())) * maxf(1.0 - smoothstep(0.95 if mine.tail_arc else 0.8, 1.0, tail_p), smoothstep(0.0, 0.02, tail_bow) if mine.tail_arc else 0.0))

	_wear("back", back, bc)

	# ---- near front leg, head ----
	if not arms.has("FN"):
		_leg(ln.FN, "FN", false)
	_wear("FN", ln.FN, _smooth(ln.FN))
	if swat > 0.5:
		_arm()
	var jaw := _jaw(h, trunk)
	if headless:
		report["head"] = art.HEAD_POLY_SIT
		return
	draw_set_transform_matrix(h)
	if jaw.size() > 1:          # no gap between the head's soft lower edge and the line
		var under := jaw.duplicate()
		for i in range(jaw.size() - 1, -1, -1):
			under.append(jaw[i] - Vector2(0, 40))
		_fill(under, fill)
	if (self_modulate != Color.WHITE or self.hang > 0.0 or garden) and not mine.jaw.is_empty() and (bow <= 0.0 or muddy() > 0.0 or garden):      # wet fur is darker than the page: the soft edge must not let it through
		var under := _smooth(PackedVector2Array([Vector2(700, 478)] + mine.jaw + [Vector2(888, 455), Vector2(914, 430)]))
		for i in range(under.size() - 1, -1, -1):
			under.append(under[i] - Vector2(0, 70))
			if close_up:
				under[i].y -= _chin_in(under[i].x)
		_fill(under, fill)
	if muddy() > 0.0 or self.hang * mine.held_soft > 0.0 or garden:          # the same all round the head: a dull coat, or the garden behind a lifted cat, shows every see-through hair
		for q in Geometry2D.offset_polygon(_head_shape, -7.0):
			if garden and self.hang <= 0.0:          # 只垫脸，不垫耳朵：耳朵正在动，会从旁边露出来
				for r in Geometry2D.intersect_polygons(q, PackedVector2Array([Vector2(0, 190), Vector2(1400, 190), Vector2(1400, 900), Vector2(0, 900)])):
					_fill(r, fill)
			else:
				_fill(q, fill)
		if not mine.jaw.is_empty():      # and the corner between the back of its head and its back
			_fill(PackedVector2Array([Vector2(477, 338), Vector2(484, 372), Vector2(499, 402), Vector2(524, 428), Vector2(560, 446), Vector2(600, 400), Vector2(520, 320)]), fill)
	_head()
	_head_shape = PackedVector2Array(report.head)
	if ear_flat >= 0.3:         # the ears are somewhere else now: only the skull
		var skull := Geometry2D.intersect_polygons(_head_shape, PackedVector2Array([Vector2(0, 172), Vector2(1400, 172), Vector2(1400, 900), Vector2(0, 900)]))
		_head_shape = skull[0] if not skull.is_empty() else _head_shape
	_wear("head", PackedVector2Array(), PackedVector2Array(report.head))
	if jaw.size() > 1:
		var us: Array[float] = []
		for i in jaw.size():
			us.append(0.6 - (jaw.size() - 1.0 - i) * JAW_STEP / 600.0)
		_strip(jaw, art.BELLY, us, 40.0, 0.15, 0.05)
	draw_set_transform_matrix(Transform2D.IDENTITY)
	if leaf > 0.0:
		_leaf()

## 下巴底下垫的颜色往里收多少，才不会从胸口前面凸出一个小角
static func _chin_in(x: float) -> float:
	return lerpf(17.0, 2.0, smoothstep(790.0, 868.0, x))

## the part of the jaw line that is not in front of the body, in the head's own places. Empty while the chest reaches the drawn line
const JAW_STEP := 8.0
func _jaw(h: Transform2D, trunk: PackedVector2Array) -> PackedVector2Array:
	var r := PackedVector2Array()
	if mine.jaw.is_empty() or bow > 0.0:      # bent down, the leg is under the chin
		return r
	var c := _smooth(PackedVector2Array(mine.jaw))
	var past := 0.0            # it runs on a little over the chest, fading
	var at := c[c.size() - 1]
	r.append(at)
	for i in range(c.size() - 2, -1, -1):
		while at.distance_to(c[i]) >= JAW_STEP:
			at = at.move_toward(c[i], JAW_STEP)
			r.append(at)
			if Geometry2D.is_point_in_polygon(h * at, trunk):
				past += JAW_STEP
			if past >= 2.0 * JAW_STEP:
				break
		if past >= 2.0 * JAW_STEP:
			break
	if r.size() < 7:           # the chest is right there
		return PackedVector2Array()
	r.reverse()
	return r

## a leg too short to bend (fat cat): between standing and stretched out its drawn outline turns straight from one into the other,
## around the paw, so the paw keeps its round shape and its size
func _stub(st: Array[Vector2], low: Array[Vector2], id: String) -> PackedVector2Array:
	var at: Array[Vector2] = []
	for l in [st, low]:
		var c := Vector2(0, -INF)
		for i in range(3, 9):
			c = Vector2(c.x + l[i].x / 6.0, maxf(c.y, l[i].y))
		at.append(c)
	var r := PackedVector2Array()
	for i in st.size():
		var p := (st[i] - at[0]).lerp(low[i] - at[1], _key())
		var root := paws[id].off.limit_length(100.0) * (1.0 - LEG_PAW[i]) * (1.0 - _key()) as Vector2      # its top stays with the body: the leg slants towards the paw
		r.append(at[0] + paws[id].off - root + p.rotated(paws[id].turn * 0.2 * LEG_PAW[i]))
	return r

## from one tail to the other, turning by `turn` on the way
func _sweep(a: Vector2, b: Vector2, turn: float, k: float) -> Vector2:
	return a.rotated(turn * k).lerp(b.rotated(-turn * (1.0 - k)), k)

## how far the tail turns from sitting to standing and from standing to the stretch; always over the outside, behind the cat
func _tail_turns() -> Vector2:
	var way: Array[float] = []
	for q in [[art.TAIL_SIT_PTS, art.BACK_SIT_PTS], [art.TAIL_PTS, art.BACK_PTS], [art.TAIL_BOW_PTS, art.BACK_BOW_PTS]]:
		var tip: Vector2 = (q[0][6] + q[0][7]) / 2.0 - (q[0][0] + q[0][11]) / 2.0
		way.append(fposmod(tip.angle(), TAU))          # right 0, down, left PI, up
	return Vector2(way[1] - way[0], way[2] - way[1])

## the lifted front leg: its drawing bends at the shoulder, the root stays in the body.
## It tears if it hangs lower than about 0.65: below that show the real leg (FF)
func _arm() -> void:
	const N := 14
	var pts := PackedVector2Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	for y in N + 1:
		for x in N + 1:
			var u := Vector2(x, y) / N
			var q := PAW_UP_AT.position + u * PAW_UP_AT.size - ARM_FOOT
			var far := smoothstep(-20.0, 95.0, q.dot(ARM_DIR))
			q -= ARM_DIR * maxf(q.dot(ARM_DIR), 0.0) * 0.16 * smoothstep(0.3, 0.6, arm)      # still short when it takes over from the real leg
			pts.append(ARM_FOOT + q.rotated(arm * far) + Vector2(0, bob + chest_y))
			uv.append(u)
			if x < N and y < N:
				var k := y * (N + 1) + x
				idx.append_array([k, k + 1, k + N + 1, k + 1, k + N + 2, k + N + 1])
	var col := PackedColorArray()
	col.resize(pts.size())
	col.fill(Color.WHITE)
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), idx, pts, col, uv, PackedInt32Array(), PackedFloat32Array(), PAW_UP.get_rid())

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
