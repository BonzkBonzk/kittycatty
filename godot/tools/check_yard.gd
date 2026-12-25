extends SceneTree
## 庭院里的猫会不会卡住、穿过东西、瞬移：快转几个小时来查。
## godot --headless --path godot --script res://tools/check_yard.gd --fixed-fps 30
const MINUTES := 60
func _initialize() -> void:
	var yard: Node = load("res://yard.tscn").instantiate()
	root.add_child(yard)
	await process_frame
	var cat: YardCat = yard.cat
	cat.rng.seed = maxi(1, OS.get_environment("YARD_SEED").to_int())
	var bad := {}
	var done := {}
	var spots := {}
	var last := cat.position
	var last_now := ""
	var since := 0.0
	var longest := 0.0
	var seen := Rect2(cat.position, Vector2.ZERO)
	for i in MINUTES * 60 * 30:
		cat.live(1.0 / 30.0)
		var now := cat.player.now
		if now != last_now:
			done[now] = done.get(now, 0) + 1
			longest = maxf(longest, since)
			since = 0.0
			if now == "sit" and not cat.hide_in.is_empty():
				spots[cat.hide_in.kind] = spots.get(cat.hide_in.kind, 0) + 1
			last_now = now
		since += 1.0 / 30.0
		var gap := cat.position - last
		if gap.length() > 3.0 or absf(gap.y) > absf(gap.x) + 0.01:
			bad["瞬移或直直往上走"] = bad.get("瞬移或直直往上走", 0) + 1
		if cat.player.walking() and cat.hide_in.is_empty():
			for it in yard.items:
				if it.data.has("block") and absf(cat.position.x - it.foot.x) < it.data.block[0] and cat.position.y > it.foot.y - it.data.block[1] * 0.5 and cat.position.y < it.foot.y + (it.data.block[2] if it.data.block.size() > 2 else 0) * 0.8:
					bad["穿过 " + it.kind] = bad.get("穿过 " + it.kind, 0) + 1
		last = cat.position
		seen = seen.expand(cat.position)
	if longest > 60.0:
		bad["一个动作停了 %.0f 秒" % longest] = 1
	print("%d 分钟：动作 %s\n躲过 %s\n走过的范围 %s，最长一个动作 %.0f 秒" % [MINUTES, done, spots, seen, longest])
	print("合格" if bad.is_empty() else "不合格 %s" % bad)
	quit(0 if bad.is_empty() else 1)
