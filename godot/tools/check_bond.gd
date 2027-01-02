extends SceneTree
## 养成的检查（爱心、习惯、零食、外出、小惊喜、睡不着、邀请）：godot4 --headless --path godot --script res://tools/check_bond.gd
var bad := 0
var done := 0                    # 跑完几段；中途出错的话会不够
var S := GameSave
var B := CatBond
var T := 0

func ok(name: String, yes: bool) -> void:
	if not yes:
		bad += 1
	print("合格  " if yes else "不合格  ", name)

func near(a: float, b: float, by := 0.001) -> bool:
	return absf(a - b) < by

## 一个新庭院，当地早上 9 点。cats = {id: 存档里的样子}
func fresh(cats := {"c1": {}}) -> void:
	S.fake_now = T
	S.d = S.fresh()
	S.d.poop.list = []
	CatOuting.wet = false
	CatSurprise._pet = {"id": "", "secs": 0.0, "at": 0}
	CatRoutine._facts.clear()
	for id: String in cats:
		var c := {"name": id, "body": "mid", "love": 10.0}
		c.merge(cats[id].duplicate(true), true)
		S.d.cats[id] = c
	CatCare.open_all()
	B.open_all()

func reopen() -> void:
	S.save()
	S.load_all()
	CatCare.open_all()
	B.open_all()

## 到第 n 天的几点（第 0 天 = T 那天）
func at(day: int, hour: float) -> void:
	S.fake_now = T + day * 86400 + int((hour - 9.0) * 3600)

func bond(id := "c1") -> Dictionary:
	return S.d.cats[id].bond

func full_day() -> void:
	B.fed()
	B.cleaned()
	B.with_cat("c1", "pet", 60)

## 够熟、不想睡的猫，才测得到外出和惊喜
func grown(pts := 100) -> Dictionary:
	return {"love": 50.0, "bond": {"pts": pts, "seen": 0, "day": {"date": ""}}}

func awake() -> void:
	for id: String in S.d.cats:
		CatRoutine.touch(id)

## 开着庭院 secs 秒，每 5 秒看一次；回传发生的事
func stay(secs: int, keep_awake := true, busy := false) -> Array:
	var got := []
	for i in secs / 5:
		if keep_awake:
			awake()
		var e := CatSurprise.look(busy)
		if not e.is_empty():
			got.append(e)
		S.fake_now += 5
	return got

func whats(list: Array) -> Array:
	return list.map(func(e: Dictionary) -> String: return e.what)

func _init() -> void:
	S.key = "kittycatty_bond_test"
	for k in ["", "_bak", "_bad"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://kittycatty_bond_test%s.json" % k))
	T = 1798000000
	while S.day_of(T) == S.day_of(T - 60):
		T += 60 - T % 60 if T % 60 else 60
	T += 9 * 3600
	seed(1)
	B.rng.seed = 1
	CatRoutine.rng.seed = 1
	var parts: Array[Callable] = [table, hearts, old_saves, broken, clocks, habits, treats, not_ready, outing, surprise, stray, night_and_invite, apart]
	for part in parts:
		BondTable.all_ready = parts.find(part) > parts.find(not_ready)
		part.call()
	ok("每一段都跑完", done == parts.size())
	print("全部合格" if bad == 0 else "%d 项不合格" % bad)
	quit(bad)

func table() -> void:
	var up := true
	for i in range(1, BondTable.HEARTS.size()):
		up = up and BondTable.HEARTS[i] > BondTable.HEARTS[i - 1]
		if i > 1:
			up = up and BondTable.HEARTS[i] - BondTable.HEARTS[i - 1] >= BondTable.HEARTS[i - 1] - BondTable.HEARTS[i - 2]
	ok("爱心 10 颗，越后面的越久才满", up and BondTable.HEARTS.size() == 10)
	ok("一天最多 10 点", BondTable.DAY.values().reduce(func(a: int, b: int) -> int: return a + b) == 10)
	for list: Array in [BondTable.TREATS, BondTable.FINDS, BondTable.SURPRISES, BondTable.GAMES, BondTable.UNLOCK]:
		var ids := {}
		for r: Dictionary in list:
			ids[r.id] = 1
		ok("  名单 %d 样，没有重复" % list.size(), ids.size() == list.size())
	ok("叼回来的有 20 样，零食 4 种", BondTable.FINDS.size() == 20 and BondTable.TREATS.size() == 4)
	var known := true
	for way: String in BondTable.WAY_ACTS:
		for act: String in BondTable.WAY_ACTS[way]:
			known = known and not CatRoutine.act_row(act).is_empty()
	ok("习惯改的动作，作息表里都有", known and BondTable.WAY_ACTS.keys() == B.WAYS)
	ok("外出的时间放得进白天，睡不着在晚上", BondTable.OUT_FROM < BondTable.OUT_TO and BondTable.NIGHT_FROM < BondTable.NIGHT_TO)
	done += 1

func hearts() -> void:
	fresh()
	ok("今天才领养的猫：0 颗", B.hearts("c1") == 0 and bond().pts == 0)
	B.with_cat("c1", "pet", 1.0)
	ok("碰到一下不算互动", bond().pts == 0)
	for i in 100:
		B.with_cat("c1", "pet", 1.0)
		B.with_cat("c1", "play", 1.0)
		B.fed()
		B.cleaned()
	ok("一天做很多次也只有 10 点，亮 1 颗，日记冒叹号", bond().pts == 10 and B.hearts("c1") == 1 and B.new_hearts("c1") == 1)
	B.saw("c1")
	reopen()
	ok("翻过日记，叹号不会再来；存了再开一样", B.new_hearts("c1") == 0 and B.hearts("c1") == 1 and bond().pts == 10)
	ok("不给金币、经验，不改好感和饱肚", S.d.coins == 0 and near(S.d.cats.c1.love, 10) and near(S.d.cats.c1.care.full, 70) and not S.d.has("grow"))
	for how: Array in [["两样都有", true, 75], ["只照顾，不互动", false, 125]]:
		fresh()
		var on := {}
		for day in range(1, 200):
			B.fed()
			B.cleaned()
			if how[1]:
				B.played("c1")
			if not on.has(B.hearts("c1")):
				on[B.hearts("c1")] = day
			S.fake_now += 86400
		ok("%s：第 %d 天满 10 颗（每颗第几天 %s）" % [how[0], on[10], str(range(1, 11).map(func(h: int) -> int: return on[h]))], on[10] == how[2])
	fresh({"c1": {}, "c2": {}})
	B.fed()
	B.played("c2")
	ok("每只猫各算各的：喂是一起，玩只算那一只", bond("c1").pts == 3 and bond("c2").pts == 7)
	var was: int = bond("c1").pts
	S.fake_now += 400 * 86400
	reopen()
	ok("400 天没来：一点都不扣，也不补发", bond("c1").pts == was)
	S.d.cats.c1.love = 0.0
	ok("好感掉到 0，爱心不变", bond("c1").pts == was)
	ok("乱叫不出错", B.hearts("没有") == 0 and not B.can("没有", "jump") and not B.can("c1", "没有") and B.often("没有", "sun") == 1.0)
	for x: float in [NAN, INF, -5.0]:
		B.with_cat("c1", "pet", x)
	B.with_cat("c1", "fly", 60)
	ok("  秒数、名字乱传：不理", not bond("c1").day.play)
	done += 1

func old_saves() -> void:
	var last := -1
	var up := true
	for love in range(10, 101, 5):
		fresh({"c1": {"love": float(love), "care": {"came": "2026-12-01", "at": T}}})
		up = up and bond().pts >= last and B.hearts("c1") >= 1
		last = bond().pts
	ok("旧存档：好感越高爱心越多，最少 1 颗", up)
	ok("  好感 100 → 6 颗", last == 210 and B.hearts("c1") == 6)
	fresh({"c1": {"love": 100.0, "care": {"came": "2026-12-01", "at": T - 60 * 86400, "full": 100.0}}})
	ok("  隔两个月才更新：好感掉了 10，爱心照掉之前的算", near(S.d.cats.c1.love, 90) and B.hearts("c1") == 6)
	reopen()
	S.d.cats.c1.love = 20.0
	reopen()
	ok("  只换一次", B.hearts("c1") == 6)
	S.d.cats.c1.bond.future = {"x": 1}
	S.d.other = 5
	reopen()
	ok("不认识的格子原样留着", bond().future.x == 1 and S.d.other == 5)
	done += 1

func broken() -> void:
	var fine := true
	for junk: Variant in ["坏", null, [], {}, true, -7, 1.0e30, INF, NAN, "2026-99-99", "2026-02-3x"]:
		fresh({"c1": {"love": 50.0, "care": {"came": "2026-12-01", "at": T}, "bond": junk}, "c2": {"bond": {"pts": junk, "seen": junk, "day": junk, "ways": junk, "treat": junk}},
			"c3": {"bond": {"pts": 33, "seen": 1, "day": {"date": junk, "feed": junk, "clean": junk, "play": junk, "pet_secs": junk, "play_secs": junk}, "ways": {"play": junk, "pet": junk, "alone": junk},
				"treat": {"fav": junk, "tried": [junk], "date": junk, "n": junk}}}})
		S.d.treats = {"fish": junk, "chicken": 2}
		S.d.outing = {"due": junk, "tries": junk, "last": junk, "trip": {"cat": "c1", "item": junk, "from": junk, "to": junk}, "back": {"cat": junk, "item": "leaf"}, "things": {"leaf": junk, "shell": {"n": junk}}}
		S.d.surprise = {"visit": {"seen": junk, "from": junk, "day": junk}, "day": {"date": junk, "id": junk, "did": junk, "last": junk, "wait": junk, "invite": junk}, "log": {"shadow": junk}, "strays": junk, "night": junk, "game": junk}
		for round in 2:
			BondTable.all_ready = round == 1
			full_day()
			stay(400)
			CatTreat.give("c1", "chicken")
			CatOuting.call_home()
			CatOuting.things()
		BondTable.all_ready = false
		fine = fine and bond("c3").pts == 33 + 6 and B.hearts("c1") >= 3 and bond("c2").pts >= 6 and CatTreat.left("c1") <= 3 and S.d.coins == 0
		reopen()
	ok("每一格都换成乱七八糟的东西：不出错，好的部分留着", fine)
	fresh({"c1": {"bond": {"pts": "坏", "seen": 7}}})
	ok("点数坏了，但看过 7 颗：还是 7 颗", B.hearts("c1") == 7)
	fresh()
	S.d.cats.c9 = "坏掉的猫"
	BondTable.all_ready = true
	full_day()
	stay(300)
	BondTable.all_ready = false
	ok("有一只猫整只坏掉：其他照常", bond().pts == 10)
	done += 1

func clocks() -> void:
	fresh()
	full_day()
	S.fake_now -= 40 * 86400
	full_day()
	ok("时间调回 40 天前：今天算过了，不会多 10 点", bond().pts == 10)
	S.fake_now += 86400
	full_day()
	ok("  隔天照常算，不会卡 40 天", bond().pts == 20)
	fresh()
	S.fake_now += 3650 * 86400
	full_day()
	S.fake_now = T + 3600
	full_day()
	ok("时间错跳 10 年再调回来：爱心不掉", bond().pts == 10)
	S.fake_now += 86400
	full_day()
	ok("  隔天照常", bond().pts == 20)
	at(0, 23.9)
	fresh()
	at(0, 23.9)
	full_day()
	S.fake_now += 1200
	full_day()
	ok("跨过半夜：算新的一天", bond().pts == 20)
	done += 1

func habits() -> void:
	var w := {}
	for how: Array in [["常玩", "play", 60.0], ["常摸", "pet", 60.0], ["只照顾", "", 0.0]]:
		fresh()
		for day in 30:
			B.fed()
			if how[1] != "":
				B.with_cat("c1", how[1], how[2])
			S.fake_now += 86400
			if day == 0:
				ok("%s：过一天只变一点" % how[0], B.ways("c1").values().max() < 0.1)
		w[how[0]] = B.ways("c1")
	print("      30 天后：", w)
	ok("常陪它玩 → 更活泼", w["常玩"].play > 0.85 and w["常玩"].pet < 0.01 and w["常玩"].alone < 0.01)
	ok("常摸它 → 更黏人", w["常摸"].pet > 0.85 and w["常摸"].play < 0.01)
	ok("没有互动 → 独立一点，自己晒太阳", w["只照顾"].alone > 0.85 and B.often("c1", "sun") > 1.6 and B.often("c1", "come") < 0.7)
	fresh()
	for day in 20:
		B.with_cat("c1", "play", 60)
		S.fake_now += 86400
	var many := {}
	S.fake_now += 9 * 86400
	S.save()
	B.open_all()
	var once := B.ways("c1")
	S.load_all()
	S.fake_now -= 9 * 86400
	S.d.cats.c1.bond.day.date = S.day_of(S.fake_now - 86400)
	for i in 9 * 24:
		S.fake_now += 3600
		B.open_all()
		if i % 20 == 0:
			reopen()
	many = B.ways("c1")
	ok("不在的 9 天，开一次跟开很多次算出来差不多（%.2f、%.2f）" % [once.alone, many.alone], near(once.alone, many.alone, 0.06) and once.play < many.play + 0.06)
	S.fake_now += 300 * 86400
	ok("很久没来：独立，不会超过 1", B.ways("c1").alone > 0.99 and B.ways("c1").alone <= 1.0)
	for day in 28:
		B.with_cat("c1", "pet", 60)
		S.fake_now += 86400
	ok("回来再常摸，会慢慢变回黏人", B.ways("c1").pet > 0.8 and B.ways("c1").alone < 0.2)
	ok("没写到的动作不变", B.often("c1", "eat") == 1.0)
	done += 1

func treats() -> void:
	fresh({"c1": {}, "c2": {}, "c3": {}, "c4": {}, "c5": {}})
	var favs := {}
	for id: String in S.d.cats:
		CatTreat.left(id)
		favs[bond(id).treat.fav] = 1
	ok("前 4 只猫的最爱都不同", favs.size() == 4)
	var fav: String = bond().treat.fav
	reopen()
	ok("最爱不会变", bond().treat.fav == fav)
	ok("没有钱、没有这种、价钱变了：买不到", CatTreat.buy(fav, BondTable.TREATS[0].price) == "coins" and CatTreat.buy("cake", 3) == "none" and CatTreat.buy(fav, 1) == "price")
	S.d.coins = 1000
	YardGrow.login()
	var coins: int = S.d.coins
	var before: int = YardGrow.week().total
	for t in BondTable.TREATS:
		for i in 2:
			ok("买 %s" % t.name, CatTreat.buy(t.id, t.price) == "")
	var paid: int = coins - int(S.d.coins)
	ok("扣的钱对（%d），签到小总结不受影响" % paid, paid == BondTable.TREATS.reduce(func(a: int, t: Dictionary) -> int: return a + 2 * t.price, 0) and YardGrow.week().total == before)
	coins = S.d.coins
	var other: String = BondTable.TREATS.filter(func(t: Dictionary) -> bool: return t.id != fav)[0].id
	ok("一开始日记不知道最爱", CatTreat.diary("c1").fav == "")
	var was := [S.d.cats.c1.love, S.d.cats.c1.care.full, S.d.cats.c1.care.day.fed, S.d.cats.c1.care.lean, bond().pts]
	var got := CatTreat.give("c1", other)
	ok("喂错了也吃，反应普通，日记记得试过", got.ok and not got.love and CatTreat.diary("c1") == {"fav": "", "plain": [other]})
	got = CatTreat.give("c1", fav)
	ok("喂对了跳爱心，第一次发现", got.ok and got.love and got.first and CatTreat.diary("c1").fav == fav)
	got = CatTreat.give("c1", fav)
	ok("再喂一样是最爱，但不是第一次", got.ok and got.love and not got.first)
	S.d.treats[fav] = 5
	ok("一天最多 3 份，第 4 份不吃也不扣", not CatTreat.give("c1", fav).ok and S.d.treats[fav] == 5 and CatTreat.left("c1") == 0)
	ok("  别的猫还可以", CatTreat.left("c2") == 3)
	ok("不算正餐、不会胖、不加好感、不加爱心、不给金币", was == [S.d.cats.c1.love, S.d.cats.c1.care.full, S.d.cats.c1.care.day.fed, S.d.cats.c1.care.lean, bond().pts] and S.d.coins == coins)
	reopen()
	ok("存了再开：袋子、今天几份都在", CatTreat.left("c1") == 0 and S.d.treats[fav] == 5)
	S.fake_now -= 86400
	ok("时间调回昨天：不会多 3 份", CatTreat.left("c1") == 0)
	S.fake_now += 2 * 86400
	ok("隔天又有 3 份", CatTreat.left("c1") == 3)
	S.d.treats[fav] = BondTable.TREAT_BAG
	ok("袋子满了：不扣钱", CatTreat.buy(fav, BondTable.TREATS[0].price) == "full" and S.d.coins == coins)
	BondTable.all_ready = true
	ok("零食全部 3 金币", BondTable.TREATS.all(func(t: Dictionary) -> bool: return t.price == 3))
	bond("c5").pts = 99
	ok("3 颗爱心、没试过：日记还不写最爱", CatTreat.diary("c5").fav == "")
	bond("c5").pts = 100
	ok("  第 4 颗：日记写得出最爱", CatTreat.diary("c5").fav == bond("c5").treat.fav)
	BondTable.all_ready = false
	done += 1

func not_ready() -> void:
	fresh({"c1": grown(750), "c2": grown(750)})
	var none := true
	for day in 20:
		at(day, 9.0)
		none = none and stay(600).is_empty()
		at(day, 20.5)
		none = none and stay(600).is_empty()
	ok("画面还没接好：20 天什么都不会发生，10 颗也没开放动作", none and not B.can("c1", "jump") and B.hearts("c1") == 10)
	done += 1

func outing() -> void:
	fresh({"c1": grown(20)})
	var got := []
	for day in 10:
		at(day, 9.0)
		got += stay(600)
		at(day, 12.0)
		got += stay(60)
	ok("不到 2 颗不外出", not whats(got).has("out") and not whats(got).has("back"))
	fresh({"c1": grown()})
	got = stay(200)
	ok("第一天第一次打开，猫在", not CatOuting.away("c1") and not whats(got).has("out"))
	at(0, 13.0)
	var e := CatSurprise.look()
	ok("关掉再开：外出了", e.get("what") == "out" and not e.seen and CatOuting.away("c1"))
	var trip: Dictionary = S.d.outing.trip.duplicate()
	ok("  时间在关掉之后、现在之前，会在 2 小时内回来", trip.from > T + 200 and trip.from <= S.fake_now and trip.to > S.fake_now and trip.to - trip.from <= 7200)
	reopen()
	ok("  存了再开还在外面，不会再说一次", CatOuting.away("c1") and CatSurprise.look().is_empty())
	ok("  不能摇到别只", CatOuting.call_home("c7") == -1)
	ok("摇铃：10 秒跑回来", CatOuting.call_home() == 10)
	S.fake_now += 6
	ok("  连摇不会变慢", CatOuting.call_home("c1") == 4)
	S.fake_now += 5
	e = CatSurprise.look(true)
	ok("  正在忙：先不演", e.is_empty())
	e = CatSurprise.look()
	ok("  回来了，叼着第一次拿到的东西", e.get("what") == "back" and e.first and not CatOuting.away("c1") and CatOuting.things().filter(func(x: Dictionary) -> bool: return x.n == 1).size() == 1)
	ok("  没有猫在外面，摇铃照平常", CatOuting.call_home() == -1)
	ok("  不给金币", S.d.coins == 0)
	at(0, 16.0)
	ok("同一天不会再出门", not whats(stay(400)).has("out"))
	# 没去叫它，关掉，隔天才来
	fresh({"c1": grown()})
	stay(60)
	at(0, 13.0)
	CatSurprise.look()
	reopen()
	at(1, 8.0)
	e = CatSurprise.look()
	ok("没叫它也没关系：隔天第一次打开已经在家，带着东西", e.get("what") == "back" and not CatOuting.away("c1"))
	# 时间调回去
	fresh({"c1": grown()})
	stay(60)
	at(0, 13.0)
	CatSurprise.look()
	at(-30, 13.0)
	CatSurprise.look()
	ok("外出时把时间调回 30 天前：马上回来，不会不见一个月", not CatOuting.away("c1"))
	fresh({"c1": grown()})
	stay(60)
	at(0, 13.0)
	CatSurprise.look()
	S.fake_now += 3000 * 86400
	ok("时间跳到 8 年后：在家", whats([CatSurprise.look()]) == ["back"] and not CatOuting.away("c1"))
	at(0, 14.0)
	CatSurprise.look()
	var days := 0
	for day in range(1, 8):
		at(day, 9.0)
		stay(20)
		at(day, 13.0)
		days += 1 if whats(stay(20)).has("out") else 0
	ok("  调回来以后，一个星期内照样会外出", days >= 1)
	# 晚上、下雨
	var late := 0
	for i in 40:
		fresh({"c1": grown()})
		at(0, 18.0)
		stay(20)
		at(0, 21.0 + i * 0.05)
		CatSurprise.look()
		if CatOuting.away("c1"):
			late = maxi(late, S.d.outing.trip.to)
	at(0, 22.0)
	ok("晚上出门的，10 点以前一定回来", late > 0 and late <= S.fake_now)
	fresh({"c1": grown()})
	at(0, 18.0)
	stay(20)
	at(0, 22.5)
	ok("10 点后不出门", not whats(stay(400)).has("out"))
	fresh({"c1": grown()})
	stay(20)
	at(0, 13.0)
	CatOuting.wet = true
	ok("下雨不出门", not whats(stay(400)).has("out"))
	CatOuting.wet = false
	at(0, 15.0)
	ok("  天晴了再开就会", whats(stay(5)) == ["out"])
	CatOuting.wet = true
	ok("  在外面下雨了：自己回来", whats(stay(5)) == ["back"])
	CatOuting.wet = false
	# 一天只开一次的人
	fresh({"c1": grown()})
	var seen := {}
	for day in 14:
		at(day, 9.0)
		for x: Dictionary in stay(420):
			if x.what == "out":
				seen[day] = x.seen
	ok("一天只开一次、玩 7 分钟：两星期看到它当面出门 %d 次" % seen.size(), seen.size() >= 3 and seen.values().all(func(x: bool) -> bool: return x))
	fresh({"c1": grown()})
	var gifts := 0
	for day in 30:
		at(day, 9.0)
		for x: Dictionary in stay(60):
			gifts += 1 if x.what == "back" else 0
			ok("  只开一分钟：不会不见", x.what != "out")
	ok("每次只开一分钟：一个月也会叼 %d 样回来" % gifts, gifts >= 4)
	# 几只猫
	fresh({"c1": grown(), "c2": grown(), "c3": grown()})
	var who := {}
	for day in 20:
		at(day, 9.0)
		stay(20)
		at(day, 13.0)
		stay(20)
		if not S.d.outing.trip.is_empty():
			who[S.d.outing.trip.cat] = 1
			ok("  一次只有一只不在", S.d.cats.keys().filter(CatOuting.away).size() == 1)
			S.d.cats.erase("没有")
	ok("三只猫轮流去", who.size() == 3)
	at(30, 9.0)
	stay(20)
	S.d.outing.due = ""
	at(30, 13.0)
	stay(5)
	S.d.cats.erase(S.d.outing.trip.get("cat", ""))
	ok("在外面的那只不在名单里了：不出错", CatOuting.call_home() == -1 and CatSurprise.look() != null)
	done += 1

func surprise() -> void:
	fresh({"c1": grown(0), "c2": grown(0)})
	var log := {}
	var most := 0
	var again := true
	var count := 0
	for day in 365:
		at(day, 9.0)
		S.d.poop.list = [{"cat": "c1", "at": S.fake_now - 999, "u": 0.5, "v": 0.5, "kind": 1, "hide": "", "what": "poop", "where": "box"}]
		S.d.own.box = 1
		var today := 0
		var got := stay(240).filter(func(x: Dictionary) -> bool: return x.what == "surprise").map(func(x: Dictionary) -> String: return x.id)
		for i in 30:
			if CatSurprise.petting("c1", 1.0) != "":
				got.append("jealous")
		for id: String in got:
			today += 1
			count += 1
			again = again and (not log.has(id) or day - log[id] >= 7)
			log[id] = day
		most = maxi(most, today)
	ok("一年 %d 次小惊喜（平均 %.1f 天一次），一天最多 %d 个" % [count, 365.0 / count, most], most == 1 and count > 150)
	ok("  7 天内没有重复，7 种都出现过", again and log.size() == 7)
	var here := 0
	for i in 40:
		fresh({"c1": grown(0)})
		stay(60)
		at(4, i * 0.6)
		here += 1 if whats(stay(15, false)).has("surprise") else 0
	ok("几天没来：回来马上碰到一个，几点打开、猫有没有在睡都一样（40 次有 %d 次）" % here, here == 40)
	fresh({"c1": grown(0)})
	S.d.surprise = {"day": {"date": S.day_of(T), "id": "bowl_sit", "wait": 4}, "visit": {"day": S.day_of(T)}}
	S.d.grow = {"bowl": T - 30 * 3600}
	ok("盆空着才会坐进去", stay(20).any(func(x: Dictionary) -> bool: return x.get("id") == "bowl_sit" and x.cat == "c1"))
	fresh({"c1": grown(0)})
	S.d.surprise = {"day": {"date": S.day_of(T), "id": "bowl_sit", "wait": 4}, "visit": {"day": S.day_of(T)}}
	S.d.grow = {"bowl": T, "meal_day": S.day_of(T), "meals": 1}
	var ids := stay(200).filter(func(x: Dictionary) -> bool: return x.what == "surprise").map(func(x: Dictionary) -> String: return x.id)
	ok("  盆刚补满：换一个，不会硬来（%s）" % str(ids), not ids.has("bowl_sit") and ids.size() == 1)
	fresh({"c1": grown(0)})
	at(0, 1.0)
	S.d.surprise = {"day": {"date": S.day_of(S.fake_now), "id": "leaf_head", "wait": 4}, "visit": {"day": S.day_of(S.fake_now)}}
	S.d.cats.c1.nap = {"seen": S.fake_now - 3000, "at": S.fake_now - 3000}
	while not CatRoutine.asleep("c1"):
		S.fake_now += 60
	ok("半夜它在睡：不会硬把它叫起来做傻事", CatRoutine.asleep("c1") and stay(5, false).is_empty() and S.d.surprise.day.id == "leaf_head")
	done += 1

func stray() -> void:
	var U := BondTable.STRAY
	for where: String in ["lawn", "box"]:
		fresh({"c1": grown(0)})
		S.d.own.box = 1
		for i in 4:
			S.add_poop("c1", T - 100 * i, "poop" if i < 2 else "pee", "box" if i > 0 else where)
		var hide: Array = S.d.poop.list.map(func(q: Dictionary) -> String: return q.hide)
		var at_: Array = S.d.poop.list.map(func(q: Dictionary) -> int: return int(q.at))
		S.d.surprise = {"day": {"date": S.day_of(T), "id": U, "meet": false, "wait": 0}, "visit": {"day": S.day_of(T)}}
		var e := CatSurprise.look()
		var mine: Array = S.d.poop.list.filter(func(q: Dictionary) -> bool: return q.cat == U)
		var hide2: Array = S.d.poop.list.map(func(q: Dictionary) -> String: return q.hide)
		var at2: Array = S.d.poop.list.map(func(q: Dictionary) -> int: return int(q.at))
		for a: Array in [hide, hide2, at_, at2]:
			a.sort()
		ok("野生猫猫留下的（本来在 %s）：草坪上刚好一坨是它的，总数、藏的东西、时间都不变" % where, e.get("id") == U and not e.meet and mine.size() == 1 and mine[0].where == "lawn" and S.d.poop.list.size() == 4 and hide == hide2 and at_ == at2)
		reopen()
		ok("  存了再开还是它的，也不会变成第二只猫", S.d.poop.list.any(func(q: Dictionary) -> bool: return q.cat == U) and S.d.cats.size() == 1)
		ok("  铲了金币照给", S.earn_poop("poop") + S.earn_poop("poop") > 0)
	var soft := []
	fresh({"c1": grown(0)})
	for i in 5:
		at(i * 8, 9.0)
		S.d.grow = {"bowl": S.fake_now, "meal_day": S.day_of(S.fake_now), "meals": 1}
		S.d.surprise = {"strays": S.d.get("surprise", {}).get("strays", 0), "day": {"date": S.day_of(S.fake_now), "id": U, "meet": true, "wait": 0}, "visit": {"day": S.day_of(S.fake_now)}}
		var e := CatSurprise.look()
		soft.append(e.meet and e.soft)
	ok("碰见第 4 次开始小声哈气", soft == [false, false, false, true, true])
	fresh({"c1": grown(0)})
	S.d.grow = {"bowl": T - 30 * 3600}
	S.d.surprise = {"day": {"date": S.day_of(T), "id": U, "meet": true, "wait": 0}, "visit": {"day": S.day_of(T)}}
	ok("盆空、也没有大便：看不出它来过，就换别的", not stay(10).any(func(x: Dictionary) -> bool: return x.get("id") == U))
	done += 1

func night_and_invite() -> void:
	fresh({"c1": grown(0)})
	var nights := []
	var asks := 0
	var games := {}
	var both := false
	var early := true
	for day in 60:
		var got := []
		for h: float in [9.0, 20.5]:
			at(day, h)
			var part := stay(600)
			early = early and (h > 20.0 or not whats(part).has("night"))
			got += part
		var w := whats(got)
		both = both or w.count("invite") > 1 or w.count("night") > 1
		if w.has("night"):
			nights.append(day)
		for x: Dictionary in got:
			if x.what == "invite":
				asks += 1
				games[x.game] = 1
				both = both or x.secs != 40
	ok("睡不着：60 天 %d 次，只在晚上" % nights.size(), nights.size() >= 14 and nights.size() <= 30 and early)
	ok("邀请：60 天 %d 次，一天最多一次，玩过 %d 种（击掌要 4 颗才有）" % [asks, games.size()], asks >= 40 and asks <= 60 and not both and games.size() == 4)
	ok("没理它：不扣好感、金币、爱心", S.d.coins == 0 and bond().pts == 0)
	fresh({"c1": grown(0)})
	at(5, 23.5)
	ok("11 点后不会来找你玩，也不会睡不着", not whats(stay(900)).any(func(x: String) -> bool: return x in ["invite", "night"]))
	done += 1

func apart() -> void:
	fresh({"c1": grown(), "c2": grown()})
	var close := 99999
	var most := 0
	for day in 120:
		var last := 0
		var n := 0
		for h: float in [9.0, 13.0, 20.5]:
			at(day, h)
			for i in 180:
				awake()
				var e := CatSurprise.look()
				if not e.is_empty():
					if e.what != "back":
						if last > 0:
							close = mini(close, S.fake_now - last)
						last = S.fake_now
						n += 1 if e.what != "invite" else 0
				S.fake_now += 5
			CatOuting.call_home()
		most = maxi(most, n)
	ok("惊喜、外出、睡不着加起来一天最多 %d 件；两件事最近隔 %d 秒" % [most, close], most == 2 and close >= BondTable.APART)
	done += 1
