extends SceneTree
## 四个时间段：慢慢变、不会跳；歌都在；晚上猫、饭盆、猫砂盆跟草地分得出来。
## godot4 --headless --path godot --script res://tools/check_sky.gd
var bad := 0
func ok(name: String, yes: bool) -> void:
	bad += int(not yes)
	print("合格  " if yes else "不合格  ", name)

func _initialize() -> void:
	var most := 0.0
	for m in 24 * 60:
		var a: Color = YardSky.at(m / 60.0).tint
		var b: Color = YardSky.at(fmod((m + 1) / 60.0, 24.0)).tint
		most = maxf(most, maxf(absf(a.r - b.r), maxf(absf(a.g - b.g), absf(a.b - b.b))))
	ok("一整天每分钟的颜色最多差 %.3f，看不出跳" % most, most < 0.01)
	ok("8 点早上、14 点白天、18 点傍晚、21 点晚上、2 点半半夜，都是完整的样子", [[8.0, "morning"], [14.0, "day"], [18.0, "evening"], [21.0, "night"], [2.5, "late"]].all(func(q: Array) -> bool: return YardSky.part(q[0]) == q[1] and YardSky.at(q[0]).hash() == YardSky.LOOK[q[1]].hash()))
	ok("白天跟原本一模一样", YardSky.LOOK.day.tint == Color.WHITE and YardSky.LOOK.day.warm.a == 0.0)
	ok("每一段都有歌", YardSky.PARTS.all(func(p: Array) -> bool: return FileAccess.file_exists("res://music/" + YardMusic.SONGS.get(p[0], "?"))))
	# 真的日期（UTC）：2024-01-11 新月、2024-01-25 满月、2025-03-14 满月、2025-03-29 新月、2026-08-12 新月、2026-08-28 满月
	ok("月亮照真的日期圆缺", [[1704974220, 0], [1706205240, 4], [1741935300, 4], [1743245880, 0], [1786556220, 0], [1787890680, 4]].all(func(q: Array) -> bool: return YardSky.phase(q[0]) == q[1]))
	var seen := {}
	for i in 30:
		seen[YardSky.phase(1704974220 + i * 86400)] = true
	ok("一个月里 8 种都看得到", seen.size() == 8)
	for id: String in YardSky.LOOK:
		var k: Dictionary = YardSky.LOOK[id]
		var lawn: Color = Color("e2e7bd") * k.tint
		var least := INF
		for q: Array in [[Color("fdf3e4"), 1.0], [Color("f0a58f"), 1.0], [Color("e3bb93"), 0.75]]:          # 猫、饭盆、猫砂盆
			var c: Color = q[0] * k.tint
			c = Color(c.r * lerpf(1.0, 1.0 / k.tint.r, k.cat * q[1]), c.g * lerpf(1.0, 1.0 / k.tint.g, k.cat * q[1]), c.b * lerpf(1.0, 1.0 / k.tint.b, k.cat * q[1]))
			least = minf(least, Vector3(c.r - lawn.r, c.g - lawn.g, c.b - lawn.b).length())
		ok("%s：草地亮度 %.2f，猫、盆跟草地最少差 %.2f" % [id, lawn.get_luminance(), least], lawn.get_luminance() > 0.4 and least > 0.14)
	_order.call_deferred()

## 月亮、光晕、星星要被远处的树、围栏挡住
func _order() -> void:
	OS.set_environment("YARD_SAVE", "kittycatty_test_sky")
	var yard: Node2D = load("res://yard.tscn").instantiate()
	root.add_child(yard)
	await process_frame
	var trees := 0
	var wrong := 0
	for it: Dictionary in yard.items:
		if it.kind.begins_with("back_") or it.kind == "fence":
			trees += 1
			var n: Node = it.nodes[-1]
			wrong += int(n.get_parent() == yard.ground and n.get_index() < yard.sky._far.get_index())
			if it.kind != "fence":
				wrong += int(n.get_child(0).material != yard.sky._pale)
	ok("月亮和星星在 %d 样远处的树、围栏后面" % trees, trees >= 12 and wrong == 0)
	yard.queue_free()
	await process_frame
	print("全部合格" if bad == 0 else "%d 项不合格" % bad)
	quit(int(bad > 0))
