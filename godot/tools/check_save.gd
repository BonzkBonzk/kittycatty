extends SceneTree
## 存档和金币的检查：godot4 --headless --path godot --script res://tools/check_save.gd
var bad := 0
func ok(name: String, yes: bool) -> void:
	if not yes:
		bad += 1
	print("合格  " if yes else "不合格  ", name)

func _init() -> void:
	var S := GameSave
	S.key = "kittycatty_test"
	for k in ["", "_bak", "_bad"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://kittycatty_test%s.json" % k))
	var T := 1798000000
	S.fake_now = T
	S.load_all()
	ok("新存档：0 金币、1 坨、藏 10 金币、主人是？？？", S.d.coins == 0 and S.d.poop.list.size() == 1 and S.d.poop.list[0].hide == "coin10" and S.cat_name(S.d.poop.list[0].cat) == "？？？")
	S.fake_now = T + 90000
	S.settle()
	ok("还没领养：不会多", S.d.poop.list.size() == 1)
	S.d.cats = {"c1": {"name": "奶油", "body": "mid", "love": 10.0}}
	S.d.poop.list = []
	S.d.extra = {"future": 7}
	S.d.own = {"box": 1, "litter": 0}
	S.d.yard = {"v": 1, "things": [{"id": 3, "kind": "rock", "x": 5.5}]}
	S.save()
	for days in [1, 3, 30]:
		S.load_all()
		S.d.poop.list = []
		var t0: int = S.fake_now
		S.d.poop.last = t0
		S.d.poop.clean = t0
		S.fake_now += days * 86400
		S.settle()
		var l: Array = S.d.poop.list
		ok("离开 %d 天：%d 坨" % [days, l.size()], l.size() >= 5 and l.size() <= 6 + 5 and S.count("lawn") <= [0, 2, 0, 5][mini(days, 3)])
		var ats := l.map(func(q: Dictionary) -> int: return q.at)
		var uniq := {}
		for a: int in ats:
			uniq[a / 60] = 1
		ok("  时间不在未来、不早于离开、不同一分钟", ats.max() <= S.fake_now and ats.min() > t0 and uniq.size() == l.size())
		var near := 999.0
		for i in l.size():
			for j in i:
				if l[i].where == l[j].where:
					near = minf(near, (ScoopLayer.where(l[i]) - ScoopLayer.where(l[j])).length())
		ok("  不叠在一起（最近 %.0f 点）" % near, near > 34.0)
		S.save()
		var before := str(l.map(func(q: Dictionary) -> Array: return [q.cat, int(q.at)]))
		S.load_all()
		ok("  再打开时间不变", str(S.d.poop.list.map(func(q: Dictionary) -> Array: return [q.cat, int(q.at)])) == before)
	var once := 0
	S.d.poop.list = []
	S.d.poop.last = S.fake_now
	S.d.poop.clean = S.fake_now
	S.d.own.box = 4                   # 放得下，每一坨都看得到
	for i in 96:                      # 一天开 96 次跟开一次一样多
		S.fake_now += 900
		S.settle()
	ok("一天开很多次也是 6 坨（%d）" % S.d.poop.list.size(), S.d.poop.list.size() == 6)
	ok("别人的格子原样留着", S.d.extra.future == 7 and S.d.yard.things[0].x == 5.5)
	var was: int = S.fake_now
	S.fake_now = was - 500000
	S.settle()
	ok("手机时间调回去：不爆、写刚刚", S.d.poop.list.size() == 6 and S.when(was) == "刚刚")
	S.fake_now = was
	S.d.erase("grow")
	for body in ["thin", "mid", "fat"]:
		S.d.cats.c1.body = body
		for b in 5:
			S.d.own.box = b
			S.d.frac = 0.0
			var sum := 0
			for i in S.PER_DAY[body] * 10:                  # 三坨里一坨大便、两团尿
				sum += S.earn_poop(GrowTable.DROPS[i % 3])
			ok("%s 盆%d 十天金币 %d" % [body, b, sum], absf(sum - GrowTable.POOP[b] * 60.0) <= 3.0)
	S.d.cats.c1.body = "mid"
	S.d.own = {"box": 2, "litter": 1}
	S.d.coins = 780
	S.d.poop.list = []
	S.d.poop.clean = 5
	S.d.poop.left = {"lawn": [[100.5, 600.0, 0.8], "乱写", [1, 2]], "box": 3}
	ok("没洗完的：读得回来，乱写的不要，还不算清干净", S.left("lawn").size() == 1 and S.left("box").is_empty() and not S.tidy() and not S.cleaned() and S.d.poop.clean == 5)
	S.leave("lawn", [])
	S.d.poop.erase("left")
	S.add_poop("c1", S.fake_now)
	ok("还没清完：不算，没有好感", not S.cleaned() and S.d.poop.clean == 5 and not S.d.day.clean)
	S.d.poop.list = []
	S.d.day.date = ""
	var love: float = S.d.cats.c1.love
	S.cleaned()
	S.cleaned()
	ok("好感一天只加一次", is_equal_approx(S.d.cats.c1.love, love + ShopItems.BOX_LOVE[2]) and S.d.poop.clean == S.fake_now)
	old_ones()
	S.save()
	S.load_all()
	S._write(S.key, "{坏掉")
	S.load_all()
	ok("存档坏了：用上一次的，坏的那份留着", S.broken and S.d.coins == 780 and S._read(S.key + "_bad") == "{坏掉")
	S._write(S.key, JSON.stringify({"v": 1, "coins": "很多", "own": 3, "poop": {"last": 5, "list": [1, {"at": 5}, {"at": 7, "u": 0.5, "v": 9, "kind": "x"}]}}))
	S.load_all()
	ok("乱写的格子换回预设", S.d.coins == 0 and S.d.own.box == 0 and S.d.poop.list.size() == 1 and S.d.poop.list[0].v == 1.0)
	print("全部合格" if bad == 0 else "%d 项不合格" % bad)
	quit(bad)

## 旧存档：盆和砂是买的，便便没有写是什么、在哪里，也没有 grow、clean、turn
func old_ones() -> void:
	var S := GameSave
	var keep: Dictionary = S.d.duplicate(true)
	var t := S.now()
	for box in [0, 3]:
		S._write(S.key, JSON.stringify({"v": 1, "coins": 432, "frac": 0.4, "own": {"box": box, "litter": mini(box, 2)}, "cats": {"c1": {"name": "小白", "body": "mid", "love": 33.0}},
			"poop": {"last": t - 100, "list": [{"cat": "c1", "at": t - 9000, "u": 0.2, "v": 0.3, "kind": 2, "hide": "bell"}, {"cat": "c1", "at": t - 5000, "u": 0.8, "v": 0.6, "kind": 1, "hide": ""}]},
			"day": {"date": "", "clean": false, "pet": false, "feed": false}, "found": {"sock": 2}, "yard": {}}))
		S.load_all()
		YardGrow.open()
		CatCare.open_all()
		CatRoutine.open_all()
		var l: Array = S.d.poop.list
		ok("旧存档（盆 %d）：金币、盆、猫、惊喜、便便都还在" % box, S.d.coins == 432 and S.d.own.box == box and S.d.own.litter == mini(box, 2) and S.d.cats.c1.name == "小白" and S.d.cats.c1.love == 33.0
			and S.d.found.sock == 2 and l.size() == 2 and l[0].hide == "bell" and l.all(func(p: Dictionary) -> bool: return p.what == "poop" and p.where == ("box" if box else "lawn")))
	S.d = keep
