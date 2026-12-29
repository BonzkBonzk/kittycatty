extends SceneTree
## 小聊天框里的图示不能碰到框线：四边都要留空，还要在正中。往左往右冒都量。
## godot4 --headless --path godot --script res://tools/check_talk.gd
const ROOM := 5.0            # 离框线至少几点
const OFF := 3.0             # 离正中最多几点
const FINE := 2.0            # 1 点量几格

func _initialize() -> void:
	var bad := 0
	for b in ["food", "box", "lawn", "job leaves"]:
		for flipped in [false, true]:
			var parts := YardTalk.bubble_parts(b, flipped)
			var white := _dots(parts[0], func(c: Color) -> bool: return c.a > 0.8 and minf(c.r, minf(c.g, c.b)) > 0.78)
			var icon := {}
			for i in range(1, parts.size()):
				icon.merge(_dots(parts[i], func(c: Color) -> bool: return c.a > 0.15))
			var least := INF                             # 图示的每一格往八个方向走，最近走多远就碰到线
			for p: Vector2i in icon:
				for k in 8:
					var dir := Vector2.from_angle(TAU * k / 8.0)
					var far := 0.0
					while far < least and white.has(Vector2i((Vector2(p) + dir * far * FINE).round())):
						far += 0.5
					least = minf(least, far)
			var box := _around(icon)
			var off := (box.get_center() - YardTalk.BUBBLE_MID * Vector2(-1 if flipped else 1, 1)).abs()
			var yes := least >= ROOM and maxf(off.x, off.y) <= OFF
			bad += int(not yes)
			print("%s  %s%s：图示 %d x %d 点，离框线最近 %.1f 点，离正中 %.1f、%.1f" % ["合格" if yes else "不合格", b, "（往左）" if flipped else "", box.size.x, box.size.y, least, off.x, off.y])
	print("全部合格" if bad == 0 else "%d 项不合格" % bad)
	quit(int(bad > 0))

## 一张图里合条件的像素，落在画面的哪几格
func _dots(part: Array, want: Callable) -> Dictionary:
	var img: Image = part[0].get_image()
	if img.is_compressed():
		img.decompress()
	var put: Transform2D = part[1]
	var back := put.affine_inverse()
	var r := put * Rect2(Vector2.ZERO, img.get_size())
	var out := {}
	for y in range(floori(r.position.y * FINE), ceili(r.end.y * FINE)):
		for x in range(floori(r.position.x * FINE), ceili(r.end.x * FINE)):
			var q := Vector2i((back * (Vector2(x, y) / FINE)).floor())
			if Rect2i(Vector2i.ZERO, img.get_size()).has_point(q) and want.call(img.get_pixelv(q)):
				out[Vector2i(x, y)] = true
	return out

func _around(dots: Dictionary) -> Rect2:
	var low := Vector2.INF
	var high := -Vector2.INF
	for p: Vector2i in dots:
		low = low.min(p)
		high = high.max(p)
	return Rect2(low / FINE, (high - low) / FINE)
