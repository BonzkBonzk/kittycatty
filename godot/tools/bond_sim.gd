extends SceneTree
## 模拟一年：几种玩家从领养那天玩起，看爱心、习惯、外出、惊喜、零食走成怎样，顺便检查规则有没有破。
##   godot4 --headless --path godot --script res://tools/bond_sim.gd
## 每次打开都从存档读，关掉就存，跟真的一样；喂、铲、摸、买都走游戏自己的函数。当作画面全部接好了。

const YEAR := 365
var bad := 4                                                # 四种玩家，跑完一种扣一；中途出错就会剩下
var S := GameSave
var T := 0

func ok(name: String, yes: bool) -> void:
	if not yes:
		bad += 1
	print("  合格  " if yes else "  不合格  ", name)

## times = 这一天几点打开、各待几分钟 [[9.0, 8], …]，空的 = 没来。how = 每次来摸 pet 秒、玩 play 秒、喂 treat 份零食
func run(name: String, times: Callable, how: Dictionary, seed_: int) -> void:
	seed(seed_)
	CatBond.rng.seed = seed_
	CatRoutine.rng.seed = seed_
	S.key = "kittycatty_bond_sim"
	for k in ["", "_bak", "_bad"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://kittycatty_bond_sim%s.json" % k))
	S.fake_now = T
	S.load_all()
	S.d.cats = {"c1": {"name": "测试", "body": "mid", "love": 10.0}}
	YardGrow._open().bowl = T - (GrowTable.BOWL_HOURS + 1) * 3600        # 跟 yard.gd 一样，一开始盆是空的
	S.save()
	var n := {"来的日子": 0, "惊喜": 0, "外出": 0, "叼东西回来": 0, "睡不着": 0, "邀请": 0, "两样都没有的日子": 0}
	var on := {}
	var last := {}
	var most := 0
	var again := true
	var home := true
	var never_down := true
	var pts := 0
	var treat_paid := 0
	var bare := 0
	var longest := 0
	var ways := {}
	var back := []                                            # 隔了 3 天以上回来那天，几秒后碰到一个
	var came := -1
	for day in YEAR:
		var visits: Array = times.call(day)
		if visits.is_empty():
			continue
		n["来的日子"] += 1
		var today := 0
		var hit := false
		var away := came >= 0 and day - came >= BondTable.BACK_DAYS
		for i in visits.size():
			S.fake_now = T + day * 86400 + int((visits[i][0] - 9.0) * 3600)
			S.load_all()
			CatCare.open_all()
			CatBond.open_all()
			YardGrow.open()
			YardGrow.login()
			never_down = never_down and S.d.cats.c1.bond.pts >= pts
			var steps := int(visits[i][1] * 12)
			for k in steps:
				var e := CatSurprise.look()
				if i == 0 and k == 0:
					home = home and not CatOuting.away("c1")
				match e.get("what", ""):
					"surprise":
						n["惊喜"] += 1
						today += 1
						hit = true
						again = again and (not last.has(e.id) or day - last[e.id] >= BondTable.AGAIN)
						last[e.id] = day
						if away:
							back.append(k * 5)
							away = false
					"out":
						n["外出"] += 1
						today += 1
						hit = true
						CatOuting.call_home()
					"back":
						n["叼东西回来"] += 1
						hit = true
					"night":
						n["睡不着"] += 1
						today += 1
						CatBond.with_cat("c1", "pet", 30.0)
					"invite":
						n["邀请"] += 1
				if k == 3:
					_chores()
				if k == 6 and not CatOuting.away("c1"):
					treat_paid += _play(how)
				S.fake_now += 5
			CatRoutine.done("c1")
			S.save()
			pts = S.d.cats.c1.bond.pts
			if not on.has(CatBond.hearts("c1")):
				for h in range(1, CatBond.hearts("c1") + 1):
					if not on.has(h):
						on[h] = day + 1
		if away:
			back.append(9999)
		came = day
		most = maxi(most, today)
		bare = 0 if hit else bare + 1
		longest = maxi(longest, bare)
		n["两样都没有的日子"] += 0 if hit else 1
		if day >= 60 and ways.is_empty():
			ways = CatBond.ways("c1")
	print("\n== ", name)
	print("  ", n, "；连续最多 %d 个来的日子没有惊喜和外出" % longest)
	print("  爱心第几天亮：", range(1, 11).map(func(h: int) -> String: return str(on.get(h, "还没"))), "；累计 %d 点" % pts)
	print("  两个月后的习惯：活泼 %.2f、黏人 %.2f、独立 %.2f" % [ways.play, ways.pet, ways.alone], "；收集册 %d / 20 样；零食花了 %d 金币，一年后有 %d 金币" % [CatOuting.things().filter(func(x: Dictionary) -> bool: return x.n > 0).size(), treat_paid, S.d.coins])
	ok("爱心没有掉过；当天第一次打开，猫都在", never_down and home)
	ok("一天最多 %d 件；7 天内没有重复的惊喜" % most, most <= BondTable.DAY_MOST and again)
	if not back.is_empty():
		ok("隔几天回来 %d 次，每次都碰到一个，%d 次一打开就有，最久等 %d 秒" % [back.size(), back.count(0), back.max()], back.max() <= 10)
	bad -= 1

func _chores() -> void:
	var got := CatBowl.fill(CatBowl.price()) if CatBowl.empty() else {"ok": false}
	if got.ok:
		CatCare.feed("c1")
		CatBond.fed()
	for q: Dictionary in S.d.poop.list.duplicate():
		S.earn_poop(q.what)
		S.d.poop.list.erase(q)
	if S.cleaned():
		CatBond.cleaned()
		YardGrow.did("clean")
		YardGrow.tend(true, [{"fed": true, "fit": true}])

func _play(how: Dictionary) -> int:
	if how.pet > 0:
		CatCare.pet("c1", "head", how.pet)
		CatBond.with_cat("c1", "pet", how.pet)
	if how.play > 0:
		CatCare.play("c1", how.play)
		CatBond.with_cat("c1", "play", how.play)
	var paid := 0
	for i in how.treat:
		var t: Dictionary = BondTable.TREATS[randi() % BondTable.TREATS.size()]
		if CatTreat.left("c1") > 0 and CatTreat.buy(t.id, t.price) == "" and CatTreat.give("c1", t.id).ok:
			paid += t.price
	return paid

func _init() -> void:
	BondTable.all_ready = true
	T = 1798000000
	while S.day_of(T) == S.day_of(T - 60):
		T += 60 - T % 60 if T % 60 else 60
	T += 9 * 3600
	var both := func(_day: int) -> Array: return [[8.0, 6], [20.5, 8]]
	run("每天来两次，摸和玩都有，一天一份零食", both, {"pet": 40.0, "play": 30.0, "treat": 1}, 1)
	run("每天晚上来一次，只照顾，不互动", func(_day: int) -> Array: return [[20.5, 6]], {"pet": 0.0, "play": 0.0, "treat": 0}, 2)
	run("只有周末来，一天两次，陪它玩", func(day: int) -> Array: return [[11.0, 10], [17.5, 10]] if day == 0 or day % 7 >= 5 else [], {"pet": 20.0, "play": 60.0, "treat": 2}, 3)
	run("每天来 30 天，离开一个月，再回来，一直这样", func(day: int) -> Array: return both.call(day) if day / 30 % 2 == 0 else [], {"pet": 60.0, "play": 0.0, "treat": 1}, 4)
	print("\n全部合格" if bad == 0 else "\n%d 项不合格" % bad)
	quit(bad)
