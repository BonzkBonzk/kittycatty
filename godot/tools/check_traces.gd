extends SceneTree
## 「你不在的时候」：几时说、说的是不是真的、会不会每天一样、痕迹有没有摆在看不到或走不到的地方（game/away.gd、yard_traces.gd）。
## godot4 --headless --path godot --fixed-fps 30 --script res://tools/check_traces.gd
const BASE := 1798300800 + 8 * 3600          # 某天的 0 点（UTC）
var yard: Node2D
var bad := 0

func ok(what: String, yes: bool) -> void:
	print("%s %s" % ["合格  " if yes else "不合格  ", what])
	bad += int(not yes)

func _initialize() -> void:
	OS.set_environment("YARD_SAVE", "kittycatty_test_away")
	for k in ["", "_bak", "_bad"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://kittycatty_test_away%s.json" % k))
	CatAway.rng.seed = 5
	seed(CatAway.rng.seed)
	_go.call_deferred()

func at(day: int, h: float) -> void:
	GameSave.fake_now = BASE + day * 86400 + int(h * 3600)

## 时间到了，像真的开着一样过几秒。回传这次新出来的 {id…}，没有 = {}
func look() -> Dictionary:
	var a := CatAway._open()
	var before: int = a.now.get("at", 0)
	yard.traces._tick = 9.0
	yard.traces.live(0.1)
	return a.now if a.now.get("at", 0) != before else {}

func _go() -> void:
	CatRoutine.fake_zone = int(Time.get_time_zone_from_system().bias)
	at(0, 12)
	yard = load("res://yard.tscn").instantiate()
	root.add_child(yard)
	await process_frame
	ok("第一次玩：不说", CatAway.now().is_empty() and yard.traces.bits.is_empty())
	at(0, 15)
	ok("离开 3 小时：不说", look().is_empty())
	at(0, 19.5)
	var worth := [GameSave.d.coins, YardGrow._open().xp, YardGrow._open().lv]
	var first := look()
	ok("离开 4 个半小时：说「%s」" % (CatAway.words(first) if not first.is_empty() else ""), not first.is_empty() and not yard.traces.bits.is_empty())
	ok("没有金币、经验", worth == [GameSave.d.coins, YardGrow._open().xp, YardGrow._open().lv])
	at(0, 23.9)
	ok("同一天再离开 4 小时：不再说", look().is_empty())
	at(0, 23.95)
	ok("痕迹还在", not yard.traces.bits.is_empty())
	at(1, 3.6)
	look()
	ok("过了 8 小时，淡掉", yard.traces.bits.is_empty())
	# 存起来、重新打开还是同一样，不会再说
	at(2, 12)
	var q := look().duplicate()
	var had: Array = yard.traces.bits.map(func(b: Dictionary) -> String: return b.pic)
	GameSave.save()
	GameSave.load_all()
	yard.traces.q = {}
	ok("重新打开：同一样，不重复说", look().is_empty() and str(CatAway.now().id) == str(q.id) and yard.traces.bits.any(func(b: Dictionary) -> bool: return b.pic == had[0]))
	# 玩家做过的事先说
	var g := YardGrow._open()
	g.own.append("cushion")
	yard.goods.put("cushion")
	look()
	at(3, 12)
	ok("刚买软坐垫，隔天就说它", look().get("id", "") == "new_cushion" and CatAway._open().first.has("cushion"))
	at(4, 12)
	ok("第二次不说同一句", look().get("id", "") != "new_cushion")
	YardMove._saved()["bush3#1"] = [1500.0, 700.0]
	for it: Dictionary in yard.items:
		if it.get("name", "") == "bush3#1":
			yard.mover.shift(it, Vector2(1500, 700) - it.foot)
	look()
	at(5, 12)
	var m := look()
	ok("搬了草丛：「%s」" % (CatAway.words(m) if not m.is_empty() else ""), m.get("id", "") == "moved")
	for job: String in CatAway.JOBS:
		g = YardGrow._open()
		g.day.jobs = [job]
		g.day.done = 0
		g.day.last = ""
		look()
		YardGrow.job_done(job)
		look()
		at(6 + CatAway.JOBS.find(job), 12)
		for i in 300:                                 # 今天刚好又抽到同一件的话，故意不说，所以先换掉
			if not YardGrow.jobs().any(func(x: Dictionary) -> bool: return x.id == job):
				break
			YardGrow._open().day.jobs = []
		var j := look()
		var closed: bool = job == "pond" and YardWeeds.closed(YardTraces.POND) or job == "fence" and YardWeeds.closed(YardTraces.FENCE + Vector2(0, 80))
		ok("做完「%s」：%s" % [job, "地还没开，说别的" if closed else CatAway.words(j)], CatAway.LINES[j.id].get("did", "") == job or closed and CatAway.LINES[j.id].get("did", "") != job)
	# 两个月，每天来一次：新玩家的小庭院，和全部开了的
	for all in [false, true]:
		if all:
			YardWeeds.open_all()
			yard._opened()
			for id: String in YardGoods.SPOTS:
				if not g.own.has(id):
					YardGrow._open().own.append(id)
					yard.goods.put(id)
		var from := 20 + int(all) * 100
		var seen := {}
		var last := {}
		var early := []
		var same := 0
		var before := ""
		var hidden := []
		var mixed := []
		var empty := 0
		var pair := 0
		for i in 60:
			at(from + i, [7.0, 8.5, 13.0, 18.5, 21.0, 23.0][i % 6])
			var x := look()
			if x.is_empty():
				empty += 1
				continue
			var key: String = x.id + ":" + x.thing
			seen[key] = 1
			same += int(key == before)
			before = key
			if last.has(key) and i - last[key] < 14:
				early.append("%s 隔 %d 天" % [key, i - last[key]])
			last[key] = i
			if yard.traces.bits.is_empty():
				hidden.append(key + " 没画")
			for w: Dictionary in YardGrow.jobs():
				if YardTraces.LIKE.get(w.id, []).has(x.id):
					mixed.append("%s 跟今天的 %s" % [x.id, w.id])
			for w: String in yard.errand.chores.shown():      # 像真的一样，小事接着冒出来
				yard.errand.chores.hide(w)
			yard.errand._at.clear()
			for n in yard.errand.chores.get_children():
				if n is ChoreSpot:
					n.free()
			yard.errand._next = 0.0
			for k in 2:
				yard.errand._refresh()
			yard.traces._give_way()
			for b: Dictionary in yard.traces.bits:
				if b.pic == "paw" and yard.errand.on_it(b.at) and not yard.traces.bits.all(func(c: Dictionary) -> bool: return yard.errand.on_it(c.at)):
					mixed.append("%s %s 压在小事上" % [key, b.pic])
			for w: String in yard.errand._at:
				if not w in YardErrand.FIXED:
					pair += 1
					if yard.traces.on(Rect2(yard.errand._at[w] - YardErrand.SIZE / 2.0, YardErrand.SIZE)):
						mixed.append("%s 摆在 %s 上" % [w, key])
			for b: Dictionary in yard.traces.bits:
				if YardWeeds.closed(b.at):
					hidden.append("%s %s 在杂草里" % [key, b.pic])
				elif b.pic in ["dent", "ball", "twig", "puddle", "kibble"] and yard.traces._behind(b.at):
					hidden.append("%s %s 被挡住 %s" % [key, b.pic, b.at.round()])
		ok("%s 60 天：说了 %d 种，没有两天一样；14 天内重复的 %d 次" % ["整个庭院" if all else "新玩家", seen.size(), early.size()], same == 0 and empty == 0 and early.is_empty())
		if not early.is_empty():
			print("      ", early.slice(0, 8))
		ok("跟小事不撞（冒出来 %d 件）%s" % [pair, mixed.slice(0, 4)], mixed.is_empty() and pair > 20)
		ok("痕迹都看得到 %s" % [hidden.slice(0, 6)], hidden.is_empty())
	ok("池塘开了，池塘边画得出来", yard.traces._pond_side(false) != Vector2.INF)
	at(300, 12)
	ok("很久没来：「%s」" % CatAway.words(look()), CatAway.LINES[CatAway.now().id].rank == 0)
	# 字
	var long_ := []
	for id: String in CatAway.LINES:
		var s: String = str(CatAway.LINES[id].say).replace("{物}", "水果木箱")
		if Subtitle.lines(s, 374.0 - 74.0).size() > 2 or Subtitle.lines(s, 300.0).size() == 2 and Array(Subtitle.lines(s, 300.0)).any(func(l: String) -> bool: return Subtitle.width(l) > 300.0):
			long_.append(id)
	ok("每一句最多两行 %s" % [long_], long_.is_empty())
	var names := []
	for it: Dictionary in yard.items:
		if it.has("name") and yard.mover.can(it) and CatAway.words({"id": "moved", "thing": it.name}).begins_with("它"):
			names.append(it.name)
	ok("搬得动又会说的都有名字", names.filter(func(n: String) -> bool: return n.get_slice("#", 0) in YardTraces.FIXED).is_empty())
	ok("池塘、会歪的木板跟小纸条那边同一个位置", YardTraces.POND == ChoreSpot.POND and YardTraces.FENCE == ChoreSpot.FENCE)
	# 点一点
	var t: YardTraces = yard.traces
	for id: String in ["rub", "dew", "yarn", "twigs", "dawn"]:
		t._put({"id": id, "thing": "", "seed": 3, "at": GameSave.now()})
		var b: Dictionary = t.bits[0]
		ok("点「%s」会动" % id, t.tap(b.at) and b.t == 0.0)
		for i in 45:
			t.live(0.033)
	ok("旁边空地点了没事", not t.tap(Vector2(1400, 480)))
	# 坏掉的存档、时间往回调
	for broken: Variant in [5, {"seen": "x", "said": 3, "now": {"id": "没有"}, "did": {"fed": "y"}}, {"now": {"id": "rub"}}]:
		GameSave.d.away = broken
		at(301, 12)
		look()
	at(299, 1)
	look()
	ok("坏掉的存档、时间调回去：不会坏", CatAway._open().seen == GameSave.now())
	print("全部合格" if bad == 0 else "%d 项不合格" % bad)
	quit(int(bad > 0))
