extends SceneTree
## Shortens a lying cat's body without touching the head: the columns on the body side of
## x0 are resampled to k times their width. Run:
## godot --headless --path godot --script res://tools/squash_body.gd -- <in res> <out res> <x0> <k> <side: right|left|down>
## (down: x0 is a row; the rows under it are squashed, for the sitting cat's body below the chin)

func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var img := Image.load_from_file(a[0])
	img.convert(Image.FORMAT_RGBA8)
	var x0 := int(a[2])
	var k := float(a[3])
	var right := a[4] == "right"
	var W := img.get_width()
	var H := img.get_height()
	if a[4] == "down":
		# sitting cat: rows below x0 (here a y: just under the chin) are resampled to k times their height
		var top := img.get_region(Rect2i(0, 0, W, x0))
		var low := img.get_region(Rect2i(0, x0, W, H - x0))
		low.resize(W, max(1, int(low.get_height() * k)), Image.INTERPOLATE_LANCZOS)
		var o := Image.create(W, x0 + low.get_height(), false, Image.FORMAT_RGBA8)
		o.blit_rect(top, Rect2i(Vector2i.ZERO, top.get_size()), Vector2i.ZERO)
		o.blit_rect(low, Rect2i(Vector2i.ZERO, low.get_size()), Vector2i(0, x0))
		o.save_png(a[1])
		print("squashed %s -> %dx%d" % [a[1], o.get_width(), o.get_height()])
		quit()
		return
	var keep: Image
	var body: Image
	if right:
		keep = img.get_region(Rect2i(0, 0, x0, H))
		body = img.get_region(Rect2i(x0, 0, W - x0, H))
	else:
		keep = img.get_region(Rect2i(x0, 0, W - x0, H))
		body = img.get_region(Rect2i(0, 0, x0, H))
	body.resize(max(1, int(body.get_width() * k)), H, Image.INTERPOLATE_LANCZOS)
	var out := Image.create(keep.get_width() + body.get_width(), H, false, Image.FORMAT_RGBA8)
	if right:
		out.blit_rect(keep, Rect2i(Vector2i.ZERO, keep.get_size()), Vector2i.ZERO)
		out.blit_rect(body, Rect2i(Vector2i.ZERO, body.get_size()), Vector2i(keep.get_width(), 0))
	else:
		out.blit_rect(body, Rect2i(Vector2i.ZERO, body.get_size()), Vector2i.ZERO)
		out.blit_rect(keep, Rect2i(Vector2i.ZERO, keep.get_size()), Vector2i(body.get_width(), 0))
	out.save_png(a[1])
	print("squashed %s -> %dx%d" % [a[1], out.get_width(), out.get_height()])
	quit()
