@tool
extends Node2D
## Face of the sitting, dozing cat (same look as face.gd), drawn around the nose (0,0).
## Two values are keyed by the animation:
##   lid  0 = eyes open, 1 = closed (the upper lid comes down as a flat line; past 0.88 the eye
##        becomes the sleeping ‿ curve)
##   tear 0..1 = a little yawning tear at the outer corner of each eye (grows in, then fades)
##   yawn 0..1 = mouth opening; when yawning the eyes squeeze shut (> <) and the whiskers lift

@export var lid := 0.35:
	set(v):
		lid = v
		queue_redraw()
@export var tear := 0.0:
	set(v):
		tear = v
		queue_redraw()
@export var yawn := 0.0:
	set(v):
		yawn = v
		queue_redraw()

## an awake blink: eyes shut for a moment, without the sleepy brows / mouth that come with lid
@export var marks := true   # the blue drowsy bursts beside the head
@export var blink := false:
	set(v):
		blink = v
		queue_redraw()

var look := Vector2.ZERO    # where the eyes go
var shut := 0.0             # blink
var happy := 0.0            # eyes ⌒ ⌒
var smile := 0.0            # little open mouth (from the user's picture)
var big := 0.0              # eyes wide open
## a drawn expression (face_art.gd): eyes = [left, right], "" = the plain eye with its lid; mouth = [name, how far it is open 0..1];
## empty = the plain face
var eyes := []
var mouth := []
var mouth_turn := 0.0       # an open mouth hangs straight down from the nose even when the head is tilted
var blush := 0.0
var sit := false             # the mouth of the sitting drawing
var crayon := false          # soft crayon style
const NOSE_AT := Vector2(814.5, 342)      # = CurveCat.NOSE
const EYE_DARK := Color("4a2c1a")
const IRIS := Color("9a6030")
const PUPIL := Color("2e1a10")
const BLUSH := Color(0.957, 0.655, 0.643, 0.55)
const LINE := Color("8a4a2a")
const WHISKER := Color("9a5a32")
const MOUTH := Color("b04a52")
const TONGUE := Color("f29ca2")

# ellipse, cut off above the lid line (that edge is the eyelid).
# The lid line is `top` at x = ox and slopes by `tilt` px per px (droops toward the outer corner)
func _ell(c: Vector2, rx: float, ry: float, col: Color, top := -INF, tilt := 0.0, ox := 0.0) -> void:
	if rx < 1.0 or ry < 1.0:
		return
	var pts := PackedVector2Array()
	for i in 40:
		var a := TAU * i / 40.0
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	if top == -INF:
		draw_colored_polygon(pts, col)
		return
	# real clip against the half-plane under the lid line (pushing points down onto a sloped line
	# folds the outline over itself when the line crosses the lower half, and the fill fails)
	var x0 := c.x - rx - 10.0
	var x1 := c.x + rx + 10.0
	var below := PackedVector2Array([
		Vector2(x0, top + tilt * (x0 - ox)), Vector2(x1, top + tilt * (x1 - ox)),
		Vector2(x1, c.y + ry + 10.0), Vector2(x0, c.y + ry + 10.0)])
	for poly in Geometry2D.intersect_polygons(pts, below):
		if poly.size() >= 3:
			draw_colored_polygon(poly, col)
func _quad(a: Vector2, c: Vector2, b: Vector2) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 13:
		var u := i / 12.0
		pts.append(a.lerp(c, u).lerp(c.lerp(b, u), u))
	return pts

func _pic(tex: Texture2D, at: Vector2, r: Vector2) -> void:
	draw_texture_rect(tex, Rect2(at - NOSE_AT - r, r * 2.0), false)

## The user's pictures only know two eyes: the whole button eye and the closed line. An eye that is cut by a lid (half a pupil,
## lash corners) looks scary, so it is never drawn: up to HALF the eye stays whole, then for one frame it is
## a thin soft crescent without iris or sparkle, then the line. Sleepiness comes from timing (long blinks, head), not from a half eye.
const HALF := 0.5
const LINE_AT := 0.8
func _button_eye(left: bool, ink: Color) -> void:
	var shut_at: Vector2 = (CurveArt.SHUT_L_AT if left else CurveArt.SHUT_R_AT) - NOSE_AT
	var shut_r: Vector2 = CurveArt.SHUT_L_R if left else CurveArt.SHUT_R_R
	var shut_pic: Texture2D = CurveArt.SHUT_L if left else CurveArt.SHUT_R
	if yawn > 0.35:
		_pic(CurveArt.TIGHT_L if left else CurveArt.TIGHT_R, CurveArt.TIGHT_L_AT if left else CurveArt.TIGHT_R_AT, CurveArt.TIGHT_L_R if left else CurveArt.TIGHT_R_R)
		return
	var smiling := happy >= maxf(lid, shut)
	var k := happy if smiling else maxf(lid, shut)
	if k > LINE_AT:
		if smiling:          # turned by half a turn, not mirrored: so it keeps the tilt of the face
			draw_set_transform(shut_at + Vector2(0, -5), PI, Vector2(1, 1.25))
			draw_texture_rect(shut_pic, Rect2(-shut_r, shut_r * 2.0), false)
			draw_set_transform(Vector2.ZERO)
		else:
			draw_texture_rect(shut_pic, Rect2(shut_at - shut_r, shut_r * 2.0), false)
		return
	var r: Vector2 = (CurveArt.EYE_L_R if left else CurveArt.EYE_R_R) * (1.0 + 0.13 * big)
	var c: Vector2 = (CurveArt.EYE_L_AT if left else CurveArt.EYE_R_AT) - NOSE_AT + look
	if k < HALF:
		draw_texture_rect(CurveArt.EYE_L if left else CurveArt.EYE_R, Rect2(c - r, r * 2.0), false)
		return
	_crescent(c, r, shut_at, shut_r, lerpf(0.9, 1.0, (k - HALF) / (LINE_AT - HALF)), -1.0 if smiling else 1.0, ink)

## one part (l, r, m) of a drawn expression; open = how far a mouth is open (it grows down from the nose)
func _drawn(name_: String, part: String, open := 1.0) -> void:
	var a: Array = FaceArt.FACES[name_][part]
	var r: Rect2 = a[1]
	if part != "m":
		r.position += look
	elif open < 1.0:
		var k := Vector2(lerpf(0.4, 1.0, open), open)
		r = Rect2(r.position.x * k.x, r.position.y * lerpf(0.6, 1.0, open), r.size.x * k.x, r.size.y * k.y)
	draw_texture_rect(a[0], r, false)

## between the whole eye and the closed line: both edges of the eye run together into the line. sag 1 = ‿, -1 = ⌒
const EYE_SLOPE := -0.095
func _crescent(c: Vector2, r: Vector2, at: Vector2, shut_r: Vector2, k: float, sag: float, ink: Color) -> void:
	var top := PackedVector2Array()
	var low := PackedVector2Array()
	const N := 20
	var w := lerpf(r.x, shut_r.x * 0.72, k)
	var x := lerpf(c.x, at.x, k)
	for i in N + 1:
		var u := -1.0 + 2.0 * i / N
		var round_ := sqrt(maxf(0.0, 1.0 - u * u))
		var line := at.y + sag * 8.0 * (1.0 - 2.0 * u * u) + EYE_SLOPE * u * w
		var px := x + u * w
		top.append(Vector2(px, lerpf(c.y - r.y * round_, line - 5.0 * round_, k)))
		low.append(Vector2(px, lerpf(c.y + r.y * round_, line + 5.0 * round_, k)))
	low.reverse()
	var shape := top + low.slice(1, N)
	draw_colored_polygon(shape, ink)
	shape.append(shape[0])
	draw_polyline(shape, ink, 2.5, true)          # soft edge

func _eye(c: Vector2, rx: float, ry: float, side: float) -> void:
	var d := Color("6b4a36") if crayon else EYE_DARK
	if crayon:
		_button_eye(side > 0.0, d)
		return
	if yawn > 0.35:
		# squeezed shut: ">" for the left eye, "<" for the right
		var w := rx * 0.9
		var tip := c + Vector2(w * 0.55 * side, 0)
		var a := c + Vector2(-w * 0.55 * side, -ry * 0.42)
		var b := c + Vector2(-w * 0.55 * side, ry * 0.42)
		draw_polyline(PackedVector2Array([a, tip, b]), d, 8.0 if crayon else 7.0, true)
		for q in [a, tip, b]:
			draw_circle(q, 4.0 if crayon else 3.5, d)
		return
	if lid > 0.8 or blink:
		var l := c + Vector2(-rx, ry * 0.35)
		var r := c + Vector2(rx, ry * 0.35)
		draw_polyline(_quad(l, c + Vector2(0, ry * 0.35 + 18), r), d, 8.0 if crayon else 7.0, true)
		draw_circle(l, 4.0 if crayon else 3.5, d)
		draw_circle(r, 4.0 if crayon else 3.5, d)
		return
	# tired: the two eyes don't close evenly, and the lids droop toward the outer corners
	var sleepy := smoothstep(0.3, 0.6, lid)
	var l: float = clamp(lid + (0.06 if side < 0.0 else -0.06) * sleepy, 0.0, 0.72)
	var tilt := -0.32 * side * sleepy
	var top := c.y - ry + 2.0 * ry * l
	_ell(c, rx, ry, EYE_DARK, top, tilt, c.x)
	_ell(c + Vector2(0, ry * 0.18), rx * 0.72, ry * 0.62, IRIS, top + 5.0, tilt, c.x)
	_ell(c + Vector2(0, ry * 0.25), rx * 0.42, ry * 0.42, PUPIL, top + 5.0, tilt, c.x)
	# sparkle dims as the eyes get heavy (bright big highlights read as wide awake)
	var dim := 1.0 - 0.55 * sleepy
	var h1 := c + Vector2(-rx * 0.3, -ry * 0.38 + ry * 0.5 * sleepy)
	if h1.y - rx * 0.36 * dim > top + tilt * (h1.x - c.x) + 4.0:
		_ell(h1, rx * 0.36 * dim, rx * 0.36 * dim, Color.WHITE)
	var h2 := c + Vector2(rx * 0.32, ry * 0.38)
	if h2.y - rx * 0.15 > top + tilt * (h2.x - c.x):
		_ell(h2, rx * 0.15 * dim, rx * 0.15 * dim, Color.WHITE)
	if l > 0.05:
		# heavy upper lid: a dark line along the drooping lid, a little past the eye at both ends
		var half: float = rx * sqrt(max(0.0, 1.0 - pow((top - c.y) / ry, 2.0))) + 4.0
		var a := Vector2(c.x - half, top + 2.0 + tilt * -half)
		var b := Vector2(c.x + half, top + 2.0 + tilt * half)
		draw_polyline(_quad(a, Vector2(c.x, top - 3.0), b), EYE_DARK, 7.0, true)
	# tired brows: inner end raised, outer end low (cartoon worry lines above the eyes)
	if sleepy > 0.02:
		var col := Color(LINE, sleepy)
		var o := c + Vector2(-side * rx * 0.95, -ry - 14.0)
		var i := c + Vector2(side * rx * 0.55, -ry - 32.0)
		draw_polyline(_quad(o, (o + i) / 2.0 + Vector2(0, -3), i), col, 5.0, true)

# cat yawn: the ω upper lip stays on top (two little sags under the nose), the jaw drops below it
# as a rounded bowl; rosy inside, domed tongue at the bottom, two tiny fangs at the lip dips
func _yawn_mouth() -> void:
	var w := 16.0 + 20.0 * yawn          # half width
	var h := 10.0 + 56.0 * yawn          # how far the jaw drops
	var top := 16.0
	var C := Vector2(0, 13)
	var R := Vector2(w, top)
	var L := Vector2(-w, top)
	# lip sags never hang below the opening jaw (the outline would cross itself while it starts to open)
	var sag: float = min(12.0, h * 0.5)
	var cr := Vector2(w * 0.45, top + sag)
	var cl := Vector2(-w * 0.45, top + sag)
	var shape := _quad(C, cr, R)
	for i in range(1, 24):
		var a := PI * i / 24.0
		shape.append(Vector2(w * cos(a), top + h * sin(a)))
	shape.append_array(_quad(L, cl, C))
	draw_colored_polygon(shape, Color("cb7a6b") if crayon else MOUTH)
	# tongue: the part of the bowl below a domed line
	var tongue := PackedVector2Array()
	for i in range(0, 25):
		var a := PI * i / 24.0
		var p := Vector2(w * 0.92 * cos(a), top + h * 0.95 * sin(a))
		var dome: float = top + h * (0.62 - 0.12 * (1.0 - pow(p.x / w, 2.0)))
		if p.y < dome:
			continue   # above the tongue's top: skip (clamping would stack points and break the fill)
		tongue.append(p)
	# close it with the domed top, right to left
	if tongue.size() > 2:
		var a0 := tongue[tongue.size() - 1]
		var b0 := tongue[0]
		for i in range(1, 12):
			var x: float = lerp(a0.x, b0.x, i / 12.0)
			tongue.append(Vector2(x, top + h * (0.62 - 0.12 * (1.0 - pow(x / w, 2.0)))))
		draw_colored_polygon(tongue, Color("f4a398") if crayon else TONGUE)
	# fangs hang from the middle of each lip sag
	var s := 3.0 + 5.0 * yawn
	for x in [w * 0.47, -w * 0.47]:
		draw_colored_polygon(PackedVector2Array([Vector2(x - s * 0.8, top + 3.0), Vector2(x + s * 0.8, top + 3.0), Vector2(x, top + 6.0 + 2.0 * s)]), Color.WHITE)
	shape.append(shape[0])
	draw_polyline(shape, Color("9a5f45") if crayon else LINE, 5.0 if crayon else 4.0, true)
	draw_line(Vector2(0, 6), C, Color("9a5f45") if crayon else LINE, 4.0, true)

func _process(_d: float) -> void:
	if daze() > 0.0:
		queue_redraw()

func _t() -> float:
	var ap: AnimationPlayer = owner.get_node_or_null("Anim") if owner else null
	return ap.current_animation_position if ap and ap.is_playing() else Time.get_ticks_msec() / 1000.0

# drowsy marks (blue little bursts beside the head, like a sleepy-baby picture): show while the
# lids are heavy, not while yawning or wide awake
func daze() -> float:
	return smoothstep(0.55, 0.85, lid) * (1.0 - smoothstep(0.05, 0.3, yawn))

func _burst(c: Vector2, k: float, t: float) -> void:
	if k <= 0.01:
		return
	var col := Color(0.42, 0.68, 0.9, k)
	var s := 1.0 + 0.12 * sin(t * 5.0)
	for i in 7:
		var a := TAU * i / 7.0 + 0.2
		var d := Vector2(cos(a), sin(a))
		draw_line(c + d * 12.0 * s, c + d * (12.0 + 13.0 * k) * s, col, 5.0, true)
		draw_circle(c + d * 12.0 * s, 2.5, col)
		draw_circle(c + d * (12.0 + 13.0 * k) * s, 2.5, col)

# a tear is a teardrop: round bottom, pointed top, light blue with a white glint
## blush: fades out to nothing
func _soft_dot(c: Vector2, r: float, col: Color) -> void:
	for i in 24:
		var a := c + Vector2.from_angle(TAU * i / 24.0) * r
		var b := c + Vector2.from_angle(TAU * (i + 1) / 24.0) * r
		draw_polygon(PackedVector2Array([c, a, b]), PackedColorArray([col, Color(col, 0.0), Color(col, 0.0)]))

func _tear(c: Vector2, r: float) -> void:
	if r < 1.0:
		return
	var pts := PackedVector2Array()
	for i in 21:
		var a := PI * i / 20.0 - PI   # top half: narrows to a point
		pts.append(c + Vector2(cos(a) * r * (1.0 + sin(a) * 0.55), sin(a) * r * 1.7))
	for i in range(1, 20):
		var a := PI * i / 20.0        # bottom half: round
		pts.append(c + Vector2(cos(a) * r, sin(a) * r))
	draw_colored_polygon(pts, Color(0.72, 0.88, 1.0, 0.9))
	pts.append(pts[0])
	draw_polyline(pts, Color(0.45, 0.65, 0.9), 2.5, true)
	draw_circle(c + Vector2(-r * 0.35, -r * 0.2), r * 0.28, Color(1, 1, 1, 0.95))

func _draw() -> void:
	var ink := Color("b9764f") if crayon else LINE
	if crayon:
		if blush > 0.0:
			_soft_dot(Vector2(-168, 26), 40.0, Color(0.97, 0.62, 0.6, 0.5 * blush))
			_soft_dot(Vector2(122, -14), 36.0, Color(0.97, 0.62, 0.6, 0.5 * blush))
		if eyes.is_empty() or eyes[0] == "":
			_eye(Vector2(-115, -26), 35, 41, 1.0)
		else:
			_drawn(eyes[0], "l")
		if eyes.is_empty() or eyes[1] == "":
			_eye(Vector2(80, -42), 33, 39, -1.0)
		else:
			_drawn(eyes[1], "r")
	else:
		_ell(Vector2(-158, 14), 34, 17, BLUSH)
		_ell(Vector2(147, 2), 30, 16, BLUSH)
		_eye(Vector2(-93, -38), 33, 40, 1.0)
		_eye(Vector2(84, -46), 31, 39, -1.0)
	# tears sit at the outer-lower corner of each eye
	if not crayon:            # the pictures have no tears
		_tear(Vector2(-129, -14), 11.0 * tear)
		_tear(Vector2(118, -20), 12.0 * tear)
	var tt := _t()
	if marks:
		_burst(Vector2(-300, -150), daze(), tt)
		_burst(Vector2(285, -170), daze(), tt + 1.3)
	if not crayon:
		var nose := _quad(Vector2(-10, 0), Vector2(0, -7), Vector2(10, 0))
		nose.append_array(_quad(Vector2(10, 0), Vector2(0, 12), Vector2(-10, 0)))
		draw_colored_polygon(nose, Color("e88e92"))
	if crayon and not mouth.is_empty():
		var slack: bool = mouth[0] == "asleep"      # the sleeping mouth: small, close under the nose
		draw_set_transform(Vector2(3, -5) if slack else Vector2.ZERO, mouth_turn if slack else 0.0)
		_drawn(mouth[0], "m", yawn if mouth[0] == "yawn" else mouth[1] * (0.84 if slack else 1.0))
		draw_set_transform(Vector2.ZERO)
	elif crayon and yawn > 0.04:          # the big tilted yawn from the user's picture; it opens downwards from the nose
		var r := CurveArt.YAWN_RECT
		var k := Vector2(lerpf(0.35, 1.0, yawn), lerpf(0.12, 1.0, yawn))
		var top := Vector2(0, r.position.y - NOSE_AT.y)
		draw_texture_rect(CurveArt.YAWN, Rect2(top + Vector2((r.position.x - NOSE_AT.x) * k.x, 0), r.size * k), false)
	elif yawn > 0.04:
		_yawn_mouth()
	elif crayon and smile > 0.05:
		var r := CurveArt.SMILE_R
		var lip := CurveArt.SMILE_AT - NOSE_AT - Vector2(0, 31)          # the middle of the upper lip stays under the nose
		var k := Vector2(lerpf(0.6, 1.0, smile), lerpf(0.3, 1.0, smile)) * 0.9
		draw_texture_rect(CurveArt.SMILE, Rect2(lip + (Vector2(0, 31) - r) * k, r * 2.0 * k), false)
	elif crayon:
		_pic(CurveArt.MOUTH_SIT if sit else CurveArt.MOUTH, CurveArt.MOUTH_SIT_AT if sit else CurveArt.MOUTH_AT, CurveArt.MOUTH_SIT_R if sit else CurveArt.MOUTH_R)
	else:
		# slack jaw while drowsy: a small open mouth under the ω, and a bit of drool when asleep
		var slack := 0.0 if crayon else smoothstep(0.5, 0.8, lid)
		if slack > 0.02:
			_ell(Vector2(0, 24), 8.0 * slack, 7.0 * slack, MOUTH)
		var drool := 0.0 if crayon else smoothstep(0.9, 1.0, lid)
		if drool > 0.02:
			_tear(Vector2(12, 30 + 6.0 * drool), 5.0 * drool)
		draw_line(Vector2(0, 6), Vector2(0, 14), ink, 5.5 if crayon else 4.0, true)
		draw_polyline(_quad(Vector2(0, 14), Vector2(-9, 24), Vector2(-18, 16)), ink, 5.5 if crayon else 4.0, true)
		draw_polyline(_quad(Vector2(0, 14), Vector2(9, 24), Vector2(18, 16)), ink, 5.5 if crayon else 4.0, true)
	var up := -14.0 * yawn
	if crayon:                    # nose, cheeks and whiskers are part of the picture
		return
	draw_line(Vector2(-146, -6), Vector2(-206, -14 + up), WHISKER, 3.0, true)
	draw_line(Vector2(-146, 6), Vector2(-204, 12 + up * 0.5), WHISKER, 3.0, true)
	draw_line(Vector2(132, -12), Vector2(184, -22 + up), WHISKER, 3.0, true)
	draw_line(Vector2(132, 0), Vector2(186, 2 + up * 0.5), WHISKER, 3.0, true)
