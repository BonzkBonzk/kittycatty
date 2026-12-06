extends SceneTree
## Joins two parts of a parts sheet (e.g. back and front half of the body) into one picture with
## no line between them. Both are placed (the second at the given offset); then per pixel:
##   deep inside either part's fur fill  -> fur fill (so the inner outlines disappear)
##   otherwise                            -> an outline stroke if either part has one there, else
##                                           whichever part has paint
## so the outer outline of the joined shape stays whole.
## Run: godot --headless --path godot --script res://tools/merge_body.gd -- <a png> <b png> <dx> <dy> <out png>

const INSET := 5   # how far inside a part's fill counts as "deep" (px)

func is_stroke(c: Color) -> bool:
	return c.a > 0.3 and c.r - c.b > 0.3 and c.g < 0.8

## 1 where the picture's fill is solid in a (2*INSET+1) square around the pixel
func deep_mask(img: Image) -> PackedByteArray:
	var W := img.get_width()
	var H := img.get_height()
	var solid := PackedByteArray()
	solid.resize(W * H)
	for y in H:
		for x in W:
			var c := img.get_pixel(x, y)
			solid[y * W + x] = 1 if c.a > 0.95 and not is_stroke(c) else 0
	var er := PackedByteArray()
	er.resize(W * H)
	for y in H:
		for x in W:
			var ok := 1
			for k in range(-INSET, INSET + 1):
				var xx := x + k
				if xx < 0 or xx >= W or solid[y * W + xx] == 0:
					ok = 0
					break
			er[y * W + x] = ok
	var deep := PackedByteArray()
	deep.resize(W * H)
	for y in H:
		for x in W:
			var ok := 1
			for k in range(-INSET, INSET + 1):
				var yy := y + k
				if yy < 0 or yy >= H or er[yy * W + x] == 0:
					ok = 0
					break
			deep[y * W + x] = ok
	return deep

func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var A := Image.load_from_file(a[0])
	var B := Image.load_from_file(a[1])
	A.convert(Image.FORMAT_RGBA8)
	B.convert(Image.FORMAT_RGBA8)
	var off := Vector2i(int(a[2]), int(a[3]))
	var x0: int = min(0, off.x)
	var y0: int = min(0, off.y)
	var W: int = max(A.get_width(), off.x + B.get_width()) - x0
	var H: int = max(A.get_height(), off.y + B.get_height()) - y0
	var ao := Vector2i(-x0, -y0)
	var bo := off + ao
	var da := deep_mask(A)
	var db := deep_mask(B)
	var out := Image.create(W, H, false, Image.FORMAT_RGBA8)
	var clear := Color(1, 1, 1, 0)
	for y in H:
		for x in W:
			var pa := Vector2i(x, y) - ao
			var pb := Vector2i(x, y) - bo
			var ina := pa.x >= 0 and pa.y >= 0 and pa.x < A.get_width() and pa.y < A.get_height()
			var inb := pb.x >= 0 and pb.y >= 0 and pb.x < B.get_width() and pb.y < B.get_height()
			var ca: Color = A.get_pixelv(pa) if ina else clear
			var cb: Color = B.get_pixelv(pb) if inb else clear
			var deep_a := ina and da[pa.y * A.get_width() + pa.x] == 1
			var deep_b := inb and db[pb.y * B.get_width() + pb.x] == 1
			var c: Color
			if deep_a:
				c = ca
			elif deep_b:
				c = cb
			elif is_stroke(ca) and (not is_stroke(cb) or ca.a >= cb.a):
				c = ca
			elif is_stroke(cb):
				c = cb
			else:
				c = cb if cb.a > ca.a else ca
			out.set_pixel(x, y, c)
	# leftover bits of the inner outlines (where they met the outer outline): any stroke farther
	# than NEAR px from the outside is not part of the outer outline -> fur fill
	const NEAR := 14
	var outside := PackedByteArray()
	outside.resize(W * H)
	for y in H:
		for x in W:
			outside[y * W + x] = 1 if out.get_pixel(x, y).a < 0.1 else 0
	var rowd := PackedByteArray()
	rowd.resize(W * H)
	for y in H:
		for x in W:
			var hit := 0
			for k in range(max(0, x - NEAR), min(W, x + NEAR + 1)):
				if outside[y * W + k] == 1:
					hit = 1
					break
			rowd[y * W + x] = hit
	var fill := Color(0, 0, 0, 0)
	var nfill := 0
	for y in range(0, H, 4):
		for x in range(0, W, 4):
			var c := out.get_pixel(x, y)
			if c.a > 0.99 and not is_stroke(c):
				fill += c
				nfill += 1
	fill /= float(max(1, nfill))
	var cleaned := 0
	for y in H:
		for x in W:
			if not is_stroke(out.get_pixel(x, y)):
				continue
			var near := false
			for k in range(max(0, y - NEAR), min(H, y + NEAR + 1)):
				if rowd[k * W + x] == 1:
					near = true
					break
			if not near:
				out.set_pixel(x, y, Color(fill.r, fill.g, fill.b, 1.0))
				cleaned += 1
	print("inner stroke bits cleaned: %d px" % cleaned)
	out.save_png(a[4])
	print("merged -> %s %dx%d (a at %s, b at %s)" % [a[4], W, H, ao, bo])
	quit()
