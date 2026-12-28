extends SceneTree
## 共用字幕：每一句都不超出画面、最多两行、标点不在行首、字都有。跑法：godot4 --headless --path godot --script res://tools/check_subtitle.gd
func _init() -> void:
	var bad := 0
	for s: String in NailGame.SAY.values() + ["喵", "感觉小猫很不舍得走……", "它放松了，把指甲剪拖过去，放手就剪", "一二三四五六七八九十一二三四五六七八九十一二三四五六", "abc 123 金币不够，还差 20！"]:
		var l := Subtitle.lines(s, 374.0 - Subtitle.SIZE * 3.7)
		var r := Subtitle.area(s, Vector2(195, 700))
		var ok := l.size() <= 2 and r.position.x >= 8.0 and r.end.x <= 382.0
		for q in l:
			ok = ok and q != "" and not q[0] in Subtitle.STOP
		for c in s.replace("\n", ""):
			ok = ok and (Subtitle.font().has_char(c.unicode_at(0)) or Subtitle.font().fallbacks[0].has_char(c.unicode_at(0)))
		print("合格 " if ok else "不合格 ", " / ".join(l))
		bad += int(not ok)
	print("全部合格" if bad == 0 else "%d 项不合格" % bad)
	quit(int(bad > 0))
