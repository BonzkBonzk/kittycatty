extends SceneTree
## Builds res://wake.tscn: the whole wake-up (doze -> wake -> stand up -> stretch -> walk off) as ONE
## timeline over several key drawings. Every key drawing gets the same kind of rig:
##   - body picture on one smooth mesh (no cut-up legs: the short legs break when cut, see GAME_NOTES)
##   - bones: Body (turns round the front shoulder), Rear (rump, turns round the hip), Neck > Head > ears,
##     one Paw bone per leg hanging off the root (a planted paw stays exactly where it is while the body
##     moves; the leg in between stretches smoothly)
##   - tail = its own mesh behind the body (swappable part, like the walk cat's)
##   - face = sit_face.gd drawn by code (lid / yawn / tear), same size on every drawing
## The drawings swap at the fastest moment of a move; each side does half the move with its bones.
## Coordinates in POSES are pixels of the master drawing (D:/Kitty/art_masters, 3200x1800); the
## builder crops + scales them to game size (head sizes matched to the walk cat) into res://art/wake/.
## Run: godot --headless --path godot --script res://tools/build_wake.gd   (twice + --import when new)

const CELL := 12
const MASTERS := "D:/Kitty/art_masters/"
const OUT := "res://art/wake/"
const GROUND := 885.0          # world floor line (same as main.gd)
const FACE_SCALE := 0.9        # one face size for every drawing (heads are matched)

const POSES := [
	{"name": "sit", "src": "cream_sit6_side_v2.png", "scale": 0.465, "crop": [700, 60, 2400, 1760],
	 "ground": 1713.0, "anchor": Vector2(1890, 1713),
	 "body": Vector2(1850, 1150), "rear": Vector2(1650, 1550), "split": [1150.0, 1550.0],
	 "neck": Vector2(1780, 1000), "head_c": Vector2(1820, 700), "head_r": 540.0, "head_floor": 1060.0,
	 "nose": Vector2(2019, 844),
	 "ears": [
		{"name": "EarL", "base": Vector2(1553, 387), "tip": Vector2(1513, 120),
		 "poly": [Vector2(1380, 430), Vector2(1440, 100), Vector2(1600, 100), Vector2(1700, 260), Vector2(1640, 420)]},
		{"name": "EarR", "base": Vector2(2140, 360), "tip": Vector2(2200, 127),
		 "poly": [Vector2(1980, 300), Vector2(2150, 100), Vector2(2260, 110), Vector2(2280, 420), Vector2(2150, 420)]}],
	 "tail": {"base": Vector2(1000, 1350), "tip": Vector2(790, 1250),
		 "poly": [Vector2(740, 1110), Vector2(1030, 1110), Vector2(1005, 1200), Vector2(990, 1300), Vector2(988, 1440), Vector2(950, 1475), Vector2(740, 1475)]},
	 "legs": [
		{"id": "FN", "x": [1793.0, 1995.0], "top": 1360.0},
		{"id": "HN", "x": [1600.0, 1793.0], "top": 1560.0}]},
	{"name": "crouch", "src": "cream_crouch_v2_fixed_fm.png", "scale": 0.452, "crop": [560, 60, 2600, 1730],
	 "ground": 1688.0, "anchor": Vector2(2010, 1688),
	 "body": Vector2(1920, 1350), "rear": Vector2(1300, 1540), "split": [1100.0, 1550.0],
	 "neck": Vector2(1900, 1170), "head_c": Vector2(1960, 700), "head_r": 580.0, "head_floor": 1210.0,
	 "nose": Vector2(1985, 875),
	 "ears": [
		{"name": "EarL", "base": Vector2(1640, 440), "tip": Vector2(1590, 150),
		 "poly": [Vector2(1450, 520), Vector2(1520, 120), Vector2(1660, 120), Vector2(1800, 330), Vector2(1690, 520)]},
		{"name": "EarR", "base": Vector2(2270, 420), "tip": Vector2(2310, 110),
		 "poly": [Vector2(2080, 370), Vector2(2290, 80), Vector2(2400, 90), Vector2(2440, 520), Vector2(2270, 500)]}],
	 "tail": {"base": Vector2(910, 1250), "tip": Vector2(700, 1180),
		 "poly": [Vector2(600, 1020), Vector2(900, 1020), Vector2(930, 1150), Vector2(915, 1250), Vector2(905, 1330), Vector2(600, 1330)]},
	 "legs": [
		{"id": "HN", "x": [880.0, 1214.0], "top": 1490.0},
		{"id": "HF", "x": [1214.0, 1550.0], "top": 1520.0},
		{"id": "FF", "x": [1550.0, 1872.0], "top": 1416.0},
		{"id": "FN", "x": [1872.0, 2180.0], "top": 1466.0}]},
	{"name": "halfup", "src": "cream_halfup_v4_fixed_fm.png", "scale": 0.452, "crop": [480, 60, 2460, 1730],
	 "ground": 1697.0, "anchor": Vector2(1927, 1697),
	 "body": Vector2(1850, 1350), "rear": Vector2(1450, 1550), "split": [1050.0, 1500.0],
	 "neck": Vector2(1780, 1150), "head_c": Vector2(1830, 680), "head_r": 580.0, "head_floor": 1200.0,
	 "nose": Vector2(1875, 883),
	 "ears": [
		{"name": "EarL", "base": Vector2(1532, 447), "tip": Vector2(1468, 149),
		 "poly": [Vector2(1340, 520), Vector2(1400, 110), Vector2(1540, 110), Vector2(1690, 330), Vector2(1560, 520)]},
		{"name": "EarR", "base": Vector2(2145, 399), "tip": Vector2(2202, 100),
		 "poly": [Vector2(1960, 370), Vector2(2180, 80), Vector2(2290, 90), Vector2(2330, 520), Vector2(2160, 500)]}],
	 "tail": {"base": Vector2(790, 1000), "tip": Vector2(560, 880),
		 "poly": [Vector2(500, 700), Vector2(850, 700), Vector2(860, 880), Vector2(800, 940), Vector2(760, 1000), Vector2(740, 1080), Vector2(720, 1140), Vector2(500, 1140)]},
	 "legs": [
		{"id": "HN", "x": [790.0, 1105.0], "top": 1400.0},
		{"id": "HF", "x": [1105.0, 1428.0], "top": 1480.0},
		{"id": "FF", "x": [1428.0, 1766.0], "top": 1390.0},
		{"id": "FN", "x": [1766.0, 2085.0], "top": 1430.0}]},
	{"name": "rise", "src": "cream_rise_v1_fixed_fm.png", "scale": 0.46, "crop": [600, 80, 2700, 1740],
	 "ground": 1693.0, "anchor": Vector2(1910, 1693),
	 "body": Vector2(1850, 1300), "rear": Vector2(1250, 1250), "split": [1000.0, 1500.0],
	 "neck": Vector2(1950, 1100), "head_c": Vector2(2075, 680), "head_r": 590.0, "head_floor": 1210.0,
	 "nose": Vector2(2190, 820),
	 "ears": [
		{"name": "EarL", "base": Vector2(1826, 451), "tip": Vector2(1785, 145),
		 "poly": [Vector2(1700, 480), Vector2(1740, 120), Vector2(1840, 110), Vector2(1960, 290), Vector2(1880, 470)]},
		{"name": "EarR", "base": Vector2(2374, 435), "tip": Vector2(2406, 120),
		 "poly": [Vector2(2230, 330), Vector2(2380, 100), Vector2(2460, 110), Vector2(2470, 470), Vector2(2350, 470)]}],
	 "tail": {"base": Vector2(900, 960), "tip": Vector2(700, 700),
		 "poly": [Vector2(660, 520), Vector2(1060, 520), Vector2(1060, 830), Vector2(1000, 870), Vector2(960, 905), Vector2(900, 955), Vector2(850, 1000), Vector2(820, 1060), Vector2(660, 1060)]},
	 "legs": [
		{"id": "HN", "x": [620.0, 918.0], "top": 1470.0},
		{"id": "HF", "x": [918.0, 1318.0], "top": 1500.0},
		{"id": "FF", "x": [1318.0, 1757.0], "top": 1380.0},
		{"id": "FN", "x": [1757.0, 2080.0], "top": 1500.0}]},
	{"name": "walkpose", "src": "cream_walk_mid_fixed.png", "scale": 0.6, "crop": [760, 120, 2500, 1660],
	 "ground": 1600.0, "anchor": Vector2(1690, 1600),
	 "body": Vector2(1850, 1150), "rear": Vector2(1300, 1100), "split": [1100.0, 1500.0],
	 "neck": Vector2(1900, 900), "head_c": Vector2(2000, 560), "head_r": 470.0, "head_floor": 950.0,
	 "nose": Vector2(2080, 755),
	 "ears": [
		{"name": "EarL", "base": Vector2(1760, 420), "tip": Vector2(1720, 200),
		 "poly": [Vector2(1640, 450), Vector2(1680, 180), Vector2(1800, 180), Vector2(1900, 330), Vector2(1820, 450)]},
		{"name": "EarR", "base": Vector2(2200, 400), "tip": Vector2(2240, 190),
		 "poly": [Vector2(2080, 330), Vector2(2230, 170), Vector2(2330, 180), Vector2(2350, 460), Vector2(2200, 450)]}],
	 "tail": {"base": Vector2(1000, 780), "tip": Vector2(830, 600),
		 "poly": [Vector2(780, 440), Vector2(1100, 440), Vector2(1100, 640), Vector2(1060, 700), Vector2(1010, 760), Vector2(960, 820), Vector2(900, 860), Vector2(780, 860)]},
	 "legs": [
		{"id": "HN", "x": [870.0, 1100.0], "top": 1400.0},
		{"id": "HF", "x": [1185.0, 1420.0], "top": 1370.0},
		{"id": "FN", "x": [1545.0, 1835.0], "top": 1350.0},
		{"id": "FF", "x": [1885.0, 2175.0], "top": 1330.0}]},
]

# ---------------- helpers ----------------
func sstep(a: float, b: float, v: float) -> float:
	var t: float = clamp((v - a) / (b - a), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)

func region_w(poly: PackedVector2Array, p: Vector2, band: float) -> float:
	if Geometry2D.is_point_in_polygon(p, poly):
		return 1.0
	var d := INF
	for i in poly.size():
		d = min(d, p.distance_to(Geometry2D.get_closest_point_to_segment(p, poly[i], poly[(i + 1) % poly.size()])))
	return 1.0 - sstep(0.0, band, d)

func along(p: Vector2, base: Vector2, tip: Vector2) -> float:
	var d := tip - base
	return clamp((p - base).dot(d) / d.length_squared(), 0.0, 1.0)

## master pixel -> game pixel of this pose's texture
func G(P: Dictionary, v: Vector2) -> Vector2:
	return (v - Vector2(P.crop[0], P.crop[1])) * P.scale

func GP(P: Dictionary, a: Array) -> PackedVector2Array:
	var o := PackedVector2Array()
	for v in a:
		o.append(G(P, v))
	return o

func GX(P: Dictionary, x: float) -> float:
	return (x - P.crop[0]) * P.scale

func GY(P: Dictionary, y: float) -> float:
	return (y - P.crop[1]) * P.scale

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

## clear pixels next to paint take the paint's colour (still clear): no dark fringe when scaled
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
					img.set_pixel(x, y, Color(s.r / n, s.g / n, s.b / n, 1.0 / 255.0))
	for y in H:
		for x in W:
			var c := img.get_pixel(x, y)
			if c.a <= 1.5 / 255.0:
				img.set_pixel(x, y, Color(c.r, c.g, c.b, 0.0))

# ---------------- textures ----------------
func make_textures(P: Dictionary) -> Dictionary:
	var src := Image.load_from_file(MASTERS + P.src)
	src.convert(Image.FORMAT_RGBA8)
	var c: Array = P.crop
	var img := src.get_region(Rect2i(c[0], c[1], c[2] - c[0], c[3] - c[1]))
	img.resize(int(round((c[2] - c[0]) * P.scale)), int(round((c[3] - c[1]) * P.scale)), Image.INTERPOLATE_LANCZOS)
	var W := img.get_width()
	var H := img.get_height()
	var orig := img.duplicate() as Image
	var tail := Image.create(W, H, false, Image.FORMAT_RGBA8)
	var poly := GP(P, P.tail.poly)
	for y in H:
		for x in W:
			if Geometry2D.is_point_in_polygon(Vector2(x, y), poly):
				var col := img.get_pixel(x, y)
				tail.set_pixel(x, y, col)
				img.set_pixel(x, y, Color(col.r, col.g, col.b, 0.0))
	var out := {"tail": tail}
	DirAccess.make_dir_recursive_absolute(OUT)
	for L in P.legs:
		if L.get("far", false):
			var im := split_far_leg(P, L, orig, img)
			bleed(im)
			im.save_png(OUT + P.name + "_leg" + L.id + ".png")
			out["leg" + L.id] = im
	bleed(img)
	bleed(tail)
	img.save_png(OUT + P.name + ".png")
	tail.save_png(OUT + P.name + "_tail.png")
	out["body"] = img
	return out

func is_stroke(c: Color) -> bool:
	return c.a > 0.3 and c.r - c.b > 0.3 and c.g < 0.8

func line_y(line: PackedVector2Array, x: float) -> float:
	if x <= line[0].x:
		return line[0].y
	for i in line.size() - 1:
		if x <= line[i + 1].x:
			return lerp(line[i].y, line[i + 1].y, (x - line[i].x) / (line[i + 1].x - line[i].x))
	return line[line.size() - 1].y

## A far leg (behind the body) gets its own picture: everything in its columns under the cut line.
## Its top is drawn on upward (hidden behind the body), so no gap opens when it steps. The body loses
## those pixels (body_x columns); with "paint" a belly outline is drawn along the cut, copied from the
## cat's own belly stroke (pose "sample"), so the body has a bottom edge where the leg was.
func split_far_leg(P: Dictionary, L: Dictionary, orig: Image, body: Image) -> Image:
	var W := body.get_width()
	var H := body.get_height()
	var im := Image.create(W, H, false, Image.FORMAT_RGBA8)
	var line := GP(P, L.cut)
	var x0 := int(GX(P, L.x[0]))
	var x1 := int(GX(P, L.x[1]))
	var bxr: Array = L.get("body_x", L.x)
	var b0 := int(GX(P, bxr[0]))
	var b1 := int(GX(P, bxr[1]))
	for x in range(x0, x1 + 1):
		var cy := int(round(line_y(line, x)))
		for y in range(cy, H):
			im.set_pixel(x, y, orig.get_pixel(x, y))
		# fur above the cut, copied upward (behind the body)
		var src := orig.get_pixel(x, min(cy + 8, H - 1))
		var dx := 1
		while (is_stroke(src) or src.a < 0.9) and dx < 25:
			for xx in [x - dx, x + dx]:
				var s2 := orig.get_pixel(clamp(xx, 0, W - 1), min(cy + 8, H - 1))
				if s2.a > 0.9 and not is_stroke(s2):
					src = s2
					break
			dx += 1
		for y in range(cy - 40, cy):
			if orig.get_pixel(x, y).a > 0.9:
				im.set_pixel(x, y, Color(src.r, src.g, src.b, 1.0))
	for x in range(b0, b1 + 1):
		var cy := int(round(line_y(line, x)))
		for y in range(cy, H):
			var c := body.get_pixel(x, y)
			body.set_pixel(x, y, Color(c.r, c.g, c.b, 0.0))
	if L.get("paint", false):
		paint_belly(P, orig, body, line, b0, b1)
	return im

## per column of the sample: centre of the belly stroke
func paint_belly(P: Dictionary, orig: Image, body: Image, line: PackedVector2Array, b0: int, b1: int) -> void:
	var sl := GP(P, P.sample.line)
	var s0 := int(GX(P, P.sample.x[0]))
	var s1 := int(GX(P, P.sample.x[1]))
	var cy := {}
	for x in range(s0, s1):
		var s := 0.0
		var n := 0.0
		var by := line_y(sl, x)
		for y in range(int(by) - 14, int(by) + 14):
			if is_stroke(orig.get_pixel(x, y)):
				s += y
				n += 1.0
		cy[x] = s / n if n > 0.0 else by
	var slen := s1 - s0
	var half := 7   # stroke centre sits this far above the cut: the stroke is the body's bottom edge
	for x in range(b0, b1 + 1):
		var su: int = s0 + (x - b0) % slen
		var edge: float = min(sstep(b0, b0 + 8.0, x), sstep(b1, b1 - 8.0, x))
		var c0 := int(round(line_y(line, x))) - half
		for v in range(-10, 11):
			var y := c0 + v
			var sc := orig.get_pixel(su, int(round(cy[su])) + v)
			var bc := body.get_pixel(x, y)
			var outc := bc
			if is_stroke(sc):
				var st := Color(sc.r, sc.g, sc.b, 1.0)
				outc = bc.lerp(st, sc.a) if bc.a > 0.0 else Color(sc.r, sc.g, sc.b, sc.a)
			body.set_pixel(x, y, bc.lerp(outc, edge) if bc.a > 0.0 else outc)

# ---------------- weights ----------------
func head_path(P: Dictionary) -> String:
	return "Root/Body/Neck/Head"

func body_weights(p: Vector2, P: Dictionary) -> Dictionary:
	var w := {}
	# head (round), nothing under the chin line follows it
	var hr: float = P.head_r * P.scale
	var head: float = 1.0 - sstep(hr - 50.0, hr + 15.0, p.distance_to(G(P, P.head_c)))
	head *= 1.0 - sstep(GY(P, P.head_floor) - 30.0, GY(P, P.head_floor) + 30.0, p.y)
	var on_ear := 0.0
	for E in P.ears:
		var e := region_w(GP(P, E.poly), p, 25.0) * sstep(0.1, 0.55, along(p, G(P, E.base), G(P, E.tip)))
		head = max(head, region_w(GP(P, E.poly), p, 60.0))
		w[head_path(P) + "/" + E.name] = e
		on_ear += e
	for E in P.ears:
		w[head_path(P) + "/" + E.name] *= head
	w[head_path(P)] = max(0.0, head - on_ear * head)
	var rest: float = max(0.0, 1.0 - head)
	# legs: the paw end stays with its Paw bone (planted), the top goes with the body
	var on_leg := 0.0
	for L in P.legs:
		if L.get("far", false):
			continue
		var inx := sstep(GX(P, L.x[0]) - 10.0, GX(P, L.x[0]) + 10.0, p.x) * (1.0 - sstep(GX(P, L.x[1]) - 10.0, GX(P, L.x[1]) + 10.0, p.x))
		var top := GY(P, L.top)
		var g := GY(P, P.ground)
		var lw: float = rest * inx * sstep(top, top + (g - top) * 0.8, p.y)
		w["Root/Paw" + L.id] = lw
		on_leg += lw
	rest = max(0.0, rest - on_leg)
	var r: float = 1.0 - sstep(GX(P, P.split[0]), GX(P, P.split[1]), p.x)
	w["Root/Body/Rear"] = rest * r
	w["Root/Body"] = rest * (1.0 - r)
	return w

## far leg picture: paw end with its Paw bone, top with the body
func far_weights(p: Vector2, P: Dictionary, L: Dictionary) -> Dictionary:
	var top := GY(P, L.top)
	var g := GY(P, P.ground)
	var lw := sstep(top, top + (g - top) * 0.8, p.y)
	var r: float = 1.0 - sstep(GX(P, P.split[0]), GX(P, P.split[1]), p.x)
	return {"Root/Paw" + L.id: lw, "Root/Body/Rear": (1.0 - lw) * r, "Root/Body": (1.0 - lw) * (1.0 - r)}

func tail_weights(p: Vector2, P: Dictionary) -> Dictionary:
	var u := along(p, G(P, P.tail.base), G(P, P.tail.tip))
	var t2 := sstep(0.35, 0.75, u)
	return {"Root/Body/Rear/Tail1": 1.0 - t2, "Root/Body/Rear/Tail1/Tail2": t2}

var all_paths: Array = []

func make_mesh(root: Node, skel: Skeleton2D, name: String, img: Image, wfn: Callable, tex_path: String) -> Polygon2D:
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
	attach(root, poly, root.owner if root.owner else root)
	poly.skeleton = poly.get_path_to(skel)
	for path in all_paths:
		var arr := PackedFloat32Array()
		for w in wts:
			var total := 0.0
			for k in w.keys():
				total += w[k]
			arr.append(w.get(path, 0.0) / max(total, 0.0001))
		poly.add_bone(NodePath(path), arr)
	return poly

# ---------------- one rig per drawing ----------------
func build_rig(P: Dictionary, scene_root: Node) -> Node2D:
	var tex := make_textures(P)
	var rig := Node2D.new()
	rig.name = P.name
	attach(scene_root, rig, scene_root)
	var skel := Skeleton2D.new()
	skel.name = "Skeleton"
	attach(rig, skel, scene_root)
	var root := bone("Root", Vector2.ZERO, 40.0, 0.0)
	attach(skel, root, scene_root)
	var bp := G(P, P.body)
	var body := bone("Body", bp, 60.0, PI)
	attach(root, body, scene_root)
	var rp := G(P, P.rear)
	var rear := bone("Rear", rp - bp, (bp - rp).length(), PI)
	attach(body, rear, scene_root)
	var tb := G(P, P.tail.base)
	var tt := G(P, P.tail.tip)
	var tm := tb.lerp(tt, 0.5)
	var t1 := bone("Tail1", tb - rp, (tm - tb).length(), (tm - tb).angle())
	attach(rear, t1, scene_root)
	attach(t1, bone("Tail2", tm - tb, (tt - tm).length(), (tt - tm).angle()), scene_root)
	var np := G(P, P.neck)
	var neck := bone("Neck", np - bp, 50.0, -PI / 2.0)
	attach(body, neck, scene_root)
	var hp := G(P, P.head_c)
	var head := bone("Head", hp - np, 60.0, -PI / 2.0)
	attach(neck, head, scene_root)
	for E in P.ears:
		var eb := G(P, E.base)
		var et := G(P, E.tip)
		attach(head, bone(E.name, eb - hp, (et - eb).length(), (et - eb).angle()), scene_root)
	for L in P.legs:
		var fp := Vector2(GX(P, (L.x[0] + L.x[1]) / 2.0), GY(P, P.ground))
		attach(root, bone("Paw" + L.id, fp, 30.0, 0.0), scene_root)
	all_paths = ["Root/Body", "Root/Body/Rear", "Root/Body/Rear/Tail1", "Root/Body/Rear/Tail1/Tail2",
		"Root/Body/Neck", "Root/Body/Neck/Head"]
	for E in P.ears:
		all_paths.append("Root/Body/Neck/Head/" + E.name)
	for L in P.legs:
		all_paths.append("Root/Paw" + L.id)
	make_mesh(rig, skel, "Tail", tex.tail, tail_weights.bind(P), OUT + P.name + "_tail.png")
	for L in P.legs:
		if L.get("far", false):
			make_mesh(rig, skel, "Leg" + L.id, tex["leg" + L.id], far_weights.bind(P, L), OUT + P.name + "_leg" + L.id + ".png")
	make_mesh(rig, skel, "Body", tex.body, body_weights.bind(P), OUT + P.name + ".png")
	var face := Node2D.new()
	face.name = "Face"
	face.set_script(load("res://sit_face.gd"))
	face.position = G(P, P.nose) - hp
	face.scale = Vector2(FACE_SCALE, FACE_SCALE)
	face.z_index = 1
	attach(head, face, scene_root)
	# placement: the anchor (near front paw on the floor) sits at world x = 0 + key "x", floor = GROUND
	var a := G(P, P.anchor)
	rig.set_meta("anchor", a)
	rig.position = Vector2(-a.x, GROUND - a.y)
	return rig

# ---------------- timeline ----------------
## A key (per drawing): x = world x of the anchor (near front paw), b = body turn, bx / by = body
## shift, r = rump turn, n = neck, h = head, el / er = ears, t1 / t2 = tail, lid / yawn / tear,
## shake 0..1, paws: {id: [Vector2 offset (y up = lift), turn]}. Keys carry on (see resolve).
const NUM := ["x", "b", "bx", "by", "r", "rx", "ry", "n", "nx", "ny", "h", "el", "er", "t1", "t2", "lid", "yawn", "tear", "shake", "fx", "fy", "sq"]

func resolve(seq: Array) -> Array:
	var out := []
	var prev := {}
	for k in seq:
		var C: Dictionary = k[1]
		var K: Dictionary = prev.duplicate(true)
		for f in C.keys():
			if f == "paws":
				var pw: Dictionary = K.get("paws", {}).duplicate()
				for id in C.paws.keys():
					pw[id] = C.paws[id]
				K["paws"] = pw
			else:
				K[f] = C[f]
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
	for k in NUM:
		o[k] = lerp(float(A.get(k, 0.0)), float(B.get(k, 0.0)), u)
	var paws := {}
	var ids := {}
	for id in A.get("paws", {}).keys():
		ids[id] = true
	for id in B.get("paws", {}).keys():
		ids[id] = true
	for id in ids.keys():
		var pa: Array = A.get("paws", {}).get(id, [Vector2.ZERO, 0.0])
		var pb: Array = B.get("paws", {}).get(id, [Vector2.ZERO, 0.0])
		paws[id] = [(pa[0] as Vector2).lerp(pb[0], u), lerp(float(pa[1]), float(pb[1]), u)]
	o["paws"] = paws
	return o

func pose_props(P: Dictionary, K: Dictionary, t: float) -> Dictionary:
	var breath := sin(TAU * t / 2.6)
	var shake: float = K.shake * 0.012 * sin(TAU * t * 7.0)
	var o := {}
	var bp := G(P, P.body)
	o["Skeleton/Root/Body:position"] = bp + Vector2(K.bx, -K.by + breath * 1.5)
	o["Skeleton/Root/Body:rotation"] = K.b + shake
	o["Skeleton/Root/Body/Rear:rotation"] = K.r
	o["Skeleton/Root/Body/Rear:position"] = G(P, P.rear) - bp + Vector2(K.rx, -K.ry)
	o["Skeleton/Root/Body/Neck:rotation"] = K.n
	o["Skeleton/Root/Body/Neck:position"] = G(P, P.neck) - bp + Vector2(K.nx, -K.ny)
	o["Skeleton/Root/Body/Neck/Head:rotation"] = K.h + 0.01 * sin(TAU * t / 5.2) + shake * 0.5
	for E in P.ears:
		o["Skeleton/Root/Body/Neck/Head/" + E.name + ":rotation"] = K.el if E.name == "EarL" else K.er
	var sway := 0.04 * sin(TAU * t / 3.1)
	o["Skeleton/Root/Body/Rear/Tail1:rotation"] = K.t1 + sway * 0.6
	o["Skeleton/Root/Body/Rear/Tail1/Tail2:rotation"] = K.t2 + sway
	for L in P.legs:
		var fp := Vector2(GX(P, (L.x[0] + L.x[1]) / 2.0), GY(P, P.ground))
		var pw: Array = K.paws.get(L.id, [Vector2.ZERO, 0.0])
		o["Skeleton/Root/Paw" + L.id + ":position"] = fp + Vector2(pw[0].x, -pw[0].y)
		o["Skeleton/Root/Paw" + L.id + ":rotation"] = pw[1]
	o["Skeleton/Root/Body/Neck/Head/Face:lid"] = K.lid
	o["Skeleton/Root/Body/Neck/Head/Face:yawn"] = K.yawn
	o["Skeleton/Root/Body/Neck/Head/Face:tear"] = K.tear
	o["Skeleton/Root/Body/Neck/Head/Face:position"] = G(P, P.nose) - G(P, P.head_c) + Vector2(K.fx, K.fy)
	# squash (sq > 0) / stretch (sq < 0) around the anchor paw on the ground
	var a := G(P, P.anchor)
	var sc := Vector2(1.0 + K.sq * 0.6, 1.0 - K.sq)
	o[":scale"] = sc
	o[":position"] = Vector2(K.x, GROUND) - a * sc
	return o

## TIMELINE: [start, end, pose name, keys (times inside [start, end], absolute)]
## Each drawing is shown from start to end; its keys drive its bones meanwhile.
const TIMELINE := [
	# dozing while sitting: head droops, nods, jerks awake; then the rump starts to rise
	[0.0, 4.3, "sit", [
		[0.0, {"x": 850.0, "lid": 1.0, "h": 0.06, "n": 0.0}],
		[1.3, {"h": 0.14, "n": 0.05}],
		[1.75, {"h": 0.17}],
		[2.0, {"h": 0.0, "n": 0.0, "lid": 0.55, "el": -0.08, "er": 0.08}],
		[2.3, {"lid": 0.95}],
		[2.45, {"lid": 0.4}],
		[2.9, {"el": 0.0, "er": 0.0}],
		[3.8, {"lid": 0.45}],
		[4.3, {"ry": 60.0, "r": 0.0, "rx": -30.0, "nx": -10.0, "ny": -10.0, "fx": -18.0, "fy": 8.0, "t1": 0.1, "t2": 0.05, "sq": 0.1}]]],
	# rump lifting: crouch drawing (hind legs bent), then half-up (hind legs straight); each swap at a matching moment
	[4.3, 4.8, "crouch", [
		[4.3, {"x": 850.0, "r": 0.05, "ry": 50.0, "rx": 15.0, "by": 0.0, "nx": 10.0, "ny": 10.0, "fx": 18.0, "fy": -8.0, "t1": -0.45, "t2": -0.1, "lid": 0.45, "sq": 0.1}],
		[4.4, {"sq": -0.04}],
		[4.5, {"sq": 0.0}],
		[4.55, {"r": 0.0, "rx": 0.0, "nx": 0.0, "ny": 0.0, "fx": 0.0, "fy": 0.0}],
		[4.8, {"ry": 95.0, "t1": 0.5}]]],
	[4.8, 8.0, "halfup", [
		[4.8, {"x": 850.0, "ry": -45.0, "rx": 0.0, "by": 0.0, "nx": 10.0, "ny": -4.0, "t1": -0.3, "t2": 0.0, "lid": 0.45}],
		[5.15, {"ry": 0.0, "nx": 0.0, "ny": 0.0, "t1": 0.0, "t2": 0.0}],
		# front paws step out one by one
		[5.4, {}],
		[5.65, {"paws": {"FN": [Vector2(35, 28), 0.3]}, "bx": 8.0}],
		[5.9, {"paws": {"FN": [Vector2(70, 0), 0.0]}, "bx": 20.0}],
		[6.3, {"paws": {"FF": [Vector2(35, 28), 0.3]}, "bx": 28.0}],
		[6.55, {"paws": {"FF": [Vector2(70, 0), 0.0]}, "bx": 40.0}],
		[8.0, {}]]],
]
func bake_all(scene_root: Node, rigs: Dictionary) -> Animation:
	var a := Animation.new()
	var length: float = TIMELINE[TIMELINE.size() - 1][1]
	a.length = length
	a.loop_mode = Animation.LOOP_NONE
	var tracks := {}
	for seg in TIMELINE:
		var name: String = seg[2]
		var vis_path := NodePath(name + ":visible")
		if not tracks.has(vis_path):
			var vi := a.add_track(Animation.TYPE_VALUE)
			a.track_set_path(vi, vis_path)
			a.value_track_set_update_mode(vi, Animation.UPDATE_DISCRETE)
			a.track_insert_key(vi, 0.0, false)
			tracks[vis_path] = vi
	for seg in TIMELINE:
		var name: String = seg[2]
		var P: Dictionary = poses_by_name[name]
		var vi: int = tracks[NodePath(name + ":visible")]
		a.track_insert_key(vi, seg[0], true)
		if seg[1] < length:
			a.track_insert_key(vi, seg[1], false)
		var seq := resolve(seg[3])
		var t: float = seg[0]
		while t <= seg[1] + 0.0001:
			var props := pose_props(P, key_at(seq, t), t)
			for prop in props.keys():
				var path := NodePath(name + prop if prop.begins_with(":") else name + "/" + prop)
				if not tracks.has(path):
					var i := a.add_track(Animation.TYPE_VALUE)
					a.track_set_path(i, path)
					a.track_set_interpolation_type(i, Animation.INTERPOLATION_LINEAR)
					tracks[path] = i
				a.track_insert_key(tracks[path], t, props[prop])
			t += 1.0 / 30.0
	return a

var poses_by_name := {}

func _init() -> void:
	var only := OS.get_environment("WAKE_ONLY")
	var scene_root := Node2D.new()
	scene_root.name = "Wake"
	var rigs := {}
	for P in POSES:
		poses_by_name[P.name] = P
		var r := build_rig(P, scene_root)
		r.visible = false
		rigs[P.name] = r
		print("rig %s done" % P.name)
	var lib := AnimationLibrary.new()
	lib.add_animation("wake", bake_all(scene_root, rigs))
	var ap := AnimationPlayer.new()
	ap.name = "Anim"
	attach(scene_root, ap, scene_root)
	ap.add_animation_library("", lib)
	ap.autoplay = "wake"
	scene_root.set_meta("ground", GROUND)
	scene_root.set_meta("width", 1200.0)
	var ps := PackedScene.new()
	ps.pack(scene_root)
	print("wake.tscn saved err=%d" % ResourceSaver.save(ps, "res://wake.tscn"))
	quit()
