extends SceneTree
## Shortens a lying cat's body without touching the head: the columns on the body side of
## x0 are resampled to k times their width. Run:
## godot --headless --path godot --script res://tools/squash_body.gd -- <in res> <out res> <x0> <k> <side: right|left>

func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var img := Image.load_from_file(a[0])
	img.convert(Image.FORMAT_RGBA8)
	var x0 := int(a[2])
	var k := float(a[3])
	var right := a[4] == "right"
	var W := img.get_width()
	var H := img.get_height()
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
