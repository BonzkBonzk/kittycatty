extends SceneTree
## 把四格图画风的站立猫拆成三张图（尾巴 / 远侧两腿 / 身体＋近侧腿＋头），给走路骨架用：art/soft/*.png
## 要有画面才能跑（Linux: xvfb-run）：godot --path godot --script res://tools/render_soft_layers.gd ，再 --import，再 build_cat_soft.gd

const ORIGIN := Vector2(60, 90)       # picture pixel (0,0) = cat coordinate -ORIGIN
const SIZE := Vector2(1200, 1050)
const SCALE := 1.5

class Layer extends CurveCat:
	var only := ""
	func _draw() -> void:
		var ln := _lines()
		var back: PackedVector2Array = ln.back
		var bel: PackedVector2Array = ln.belly
		var chest: PackedVector2Array = ln.chest
		if only == "tail":
			var tl := PackedVector2Array(CurveArt.TAIL_PTS)
			# the root goes on under the body, so a turned tail never shows a gap
			var root := PackedVector2Array([tl[0], tl[0] + Vector2(35, 45), tl[11] + Vector2(55, 5), tl[11]])
			_fill(root, fill)
			_fill(_smooth(tl), fill)
			_strip(tl, CurveArt.TAIL, CurveArt.TAIL_U, CurveArt.TAIL_IN, 0.03, 0.02)
		elif only == "far":
			_leg(ln.HF, "HF", true)
			_leg(ln.FF, "FF", true)
		else:
			var bl := _smooth(bel)
			var trunk := _smooth(back.slice(0, 10))
			trunk.append_array(bl)
			trunk.append_array(_smooth(chest).slice(1))
			_fill(trunk, fill)
			_strip(bel, CurveArt.BELLY, CurveArt.BELLY_U, CurveArt.BELLY_IN)
			_strip(chest, CurveArt.CHEST, CurveArt.CHEST_U, CurveArt.CHEST_IN, 0.0, 0.15)
			_fill(_smooth(back), fill)
			_strip(back, CurveArt.BACK, CurveArt.BACK_U, CurveArt.BACK_IN, 0.0, 0.05)
			_leg(ln.FN, "FN", false)
			draw_set_transform_matrix(_head_xf())
			_head()
			draw_set_transform_matrix(Transform2D.IDENTITY)

func _initialize() -> void:
	_run()

func _run() -> void:
	DirAccess.make_dir_recursive_absolute("res://art/soft")
	for name in ["tail", "far", "body"]:
		var vp := SubViewport.new()
		vp.size = Vector2i(SIZE * SCALE)
		vp.transparent_bg = true
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		get_root().add_child(vp)
		var c := Layer.new()
		c.only = name
		c.position = ORIGIN * SCALE
		c.scale = Vector2.ONE * SCALE
		vp.add_child(c)
		await process_frame
		c.fwd = 1.0
		c.rise = 1.0
		c.tail_p = 1.0
		c.new_face = CatAction.rest("stand").face          # the head without the old nose and whiskers: soft_face.gd draws the face
		c.refresh()
		c._new.visible = false
		for i in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		var img := vp.get_texture().get_image()
		img.convert(Image.FORMAT_RGBA8)
		# drawn onto nothing = colours are multiplied with alpha: undo that, or the edges get dark
		for y in img.get_height():
			for x in img.get_width():
				var q := img.get_pixel(x, y)
				if q.a > 0.0 and q.a < 1.0:
					img.set_pixel(x, y, Color(minf(q.r / q.a, 1.0), minf(q.g / q.a, 1.0), minf(q.b / q.a, 1.0), q.a))
		if name == "body":          # a crumb of another line, left over beside the near hind paw
			for y in range(1316, 1344):
				for x in range(458, 480):
					if img.get_pixel(x, y).a < 0.6:
						img.set_pixel(x, y, Color(0, 0, 0, 0))
		img.save_png("res://art/soft/%s.png" % name)
		print("saved ", name, " ", img.get_used_rect())
		vp.queue_free()
	quit()
