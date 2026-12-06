extends SceneTree
## Parts sheet (Canva export, white background) -> one transparent PNG per part.
## The white background is flooded in from the borders (the outline stops it); every separate
## island of paint bigger than MIN_PX becomes a part, saved as <outdir>/part_<n>.png in reading
## order (rows top to bottom, then left to right), cropped with a margin. Each part's box on the
## (scaled) sheet is printed so parts can be named and placed.
## Run: godot --headless --path godot --script res://tools/cut_parts.gd -- <src png> <out dir> <scale>

const MARGIN := 12
const MIN_PX := 1500

func is_bg(c: Color) -> bool:
	return min(c.r, min(c.g, c.b)) > 0.93

func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var img := Image.load_from_file(a[0])
	img.convert(Image.FORMAT_RGBA8)
	var sc := float(a[2])
	img.resize(int(img.get_width() * sc), int(img.get_height() * sc), Image.INTERPOLATE_LANCZOS)
	DirAccess.make_dir_recursive_absolute(a[1])
	var W := img.get_width()
	var H := img.get_height()
	# 1 = background (reached from the border through near-white pixels)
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
	for y in H:
		for x in W:
			var i := y * W + x
			if bg[i] == 1:
				img.set_pixel(x, y, Color(1, 1, 1, 0))
				continue
			for d in [[-1, 0], [1, 0], [0, -1], [0, 1], [-2, 0], [2, 0], [0, -2], [0, 2]]:
				var xx: int = x + d[0]
				var yy: int = y + d[1]
				if xx >= 0 and yy >= 0 and xx < W and yy < H and bg[yy * W + xx] == 1:
					var c := img.get_pixel(x, y)
					c.a = clamp((1.0 - min(c.r, min(c.g, c.b))) / 0.2, 0.0, 1.0)
					img.set_pixel(x, y, c)
					break
	# islands of paint
	var label := PackedInt32Array()
	label.resize(W * H)
	var parts := []
	var next := 1
	for start in W * H:
		if bg[start] == 1 or label[start] != 0:
			continue
		var box := Rect2i(start % W, start / W, 1, 1)
		var count := 0
		var st: Array[int] = [start]
		label[start] = next
		var pix: Array[int] = []
		while not st.is_empty():
			var i: int = st.pop_back()
			pix.append(i)
			count += 1
			var x := i % W
			var y := i / W
			box = box.expand(Vector2i(x, y)).expand(Vector2i(x + 1, y + 1))
			for n in [i - 1, i + 1, i - W, i + W]:
				if n < 0 or n >= W * H:
					continue
				if abs((n % W) - x) > 1:
					continue
				if bg[n] == 0 and label[n] == 0:
					label[n] = next
					st.append(n)
		if count >= MIN_PX:
			parts.append({"id": next, "box": box, "count": count})
		next += 1
	# reading order: by row band (top), then left to right
	parts.sort_custom(func(p, q):
		var rp := int(p.box.position.y / 300)
		var rq := int(q.box.position.y / 300)
		return p.box.position.x < q.box.position.x if rp == rq else rp < rq)
	var k := 0
	for p in parts:
		var r: Rect2i = p.box.grow(MARGIN).intersection(Rect2i(0, 0, W, H))
		var out := Image.create(r.size.x, r.size.y, false, Image.FORMAT_RGBA8)
		for y in r.size.y:
			for x in r.size.x:
				var i := (r.position.y + y) * W + (r.position.x + x)
				if label[i] == p.id:
					out.set_pixel(x, y, img.get_pixel(r.position.x + x, r.position.y + y))
		var path := "%s/part_%d.png" % [a[1], k]
		out.save_png(path)
		print("part_%d box=%s px=%d" % [k, r, p.count])
		k += 1
	quit()
