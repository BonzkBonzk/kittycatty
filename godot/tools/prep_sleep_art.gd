extends SceneTree
## One-off: Canva export (white background, 3200x1800) -> res://art/cat_sleep.png
## (transparent background, scaled so the head is the same size as the walking cat's).
## Run: godot --headless --path godot --script res://tools/prep_sleep_art.gd [-- <src png> <out res path> <scale>]
## (no args = the curled sleeping cat)

var SRC := "D:/Kitty/art_masters/cream_sleep_v1.png"
var OUT := "res://art/cat_sleep.png"
var SCALE := 0.48
const MARGIN := 16

func is_bg(c: Color) -> bool:
	return min(c.r, min(c.g, c.b)) > 0.93

func _init() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() >= 3:
		SRC = a[0]
		OUT = a[1]
		SCALE = float(a[2])
	var img := Image.load_from_file(SRC)
	img.convert(Image.FORMAT_RGBA8)
	img.resize(int(img.get_width() * SCALE), int(img.get_height() * SCALE), Image.INTERPOLATE_LANCZOS)
	var W := img.get_width()
	var H := img.get_height()
	# flood the white background in from the borders; the outline stops it
	var bg := PackedByteArray()
	bg.resize(W * H)
	var stack: Array[int] = []
	for x in W:
		stack.append(x)
		stack.append((H - 1) * W + x)
	for y in H:
		stack.append(y * W)
		stack.append(y * W + W - 1)
	while not stack.is_empty():
		var i: int = stack.pop_back()
		if bg[i] == 1:
			continue
		var x := i % W
		var y := i / W
		if not is_bg(img.get_pixel(x, y)):
			continue
		bg[i] = 1
		if x > 0: stack.append(i - 1)
		if x < W - 1: stack.append(i + 1)
		if y > 0: stack.append(i - W)
		if y < H - 1: stack.append(i + W)
	# background -> transparent; pixels touching it fade out by how white they are
	var x0 := W
	var y0 := H
	var x1 := 0
	var y1 := 0
	for y in H:
		for x in W:
			var i := y * W + x
			if bg[i] == 1:
				img.set_pixel(x, y, Color(1, 1, 1, 0))
				continue
			var near := false
			for d in [[-1, 0], [1, 0], [0, -1], [0, 1], [-2, 0], [2, 0], [0, -2], [0, 2]]:
				var xx: int = x + d[0]
				var yy: int = y + d[1]
				if xx >= 0 and yy >= 0 and xx < W and yy < H and bg[yy * W + xx] == 1:
					near = true
					break
			if near:
				var c := img.get_pixel(x, y)
				var m: float = min(c.r, min(c.g, c.b))
				c.a = clamp((1.0 - m) / 0.2, 0.0, 1.0)
				img.set_pixel(x, y, c)
			x0 = min(x0, x)
			y0 = min(y0, y)
			x1 = max(x1, x)
			y1 = max(y1, y)
	var r := Rect2i(max(0, x0 - MARGIN), max(0, y0 - MARGIN), 0, 0)
	r.end = Vector2i(min(W, x1 + MARGIN + 1), min(H, y1 + MARGIN + 1))
	var out := img.get_region(r)
	var err := out.save_png(OUT)
	print("saved err=%d size=%dx%d crop=%s" % [err, out.get_width(), out.get_height(), r])
	quit()
