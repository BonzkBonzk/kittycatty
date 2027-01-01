extends SceneTree
## 庭院等级和装饰的检查：godot4 --headless --path godot --script res://tools/check_grow.gd
var bad := 0
var S := GameSave
var G := YardGrow
var T := 0
const D := 86400

func ok(name: String, yes: bool) -> void:
	if not yes:
		bad += 1
	print("合格  " if yes else "不合格  ", name)

func fresh(coins := 0) -> Dictionary:
	S.fake_now = T
	S.d = S.fresh()
	S.d.coins = coins
	G.open()
	return S.d.grow

func at(lv: int, coins := 0) -> Dictionary:
	var g := fresh(coins)
	g.lv = lv
	g.days = 30
	G.open()
	return g

func day_all() -> Array:
	var out := [G.did("clean"), G.did("feed")]
	while G.jobs_left() > 0 and not G.jobs().is_empty():
		out.append(G.job_done(G.jobs()[0].id))
	return out

func reopen() -> void:
	S.save()
	S.load_all()
	G.open()

func ids(list: Array) -> Array:
	return list.map(func(it: Dictionary) -> String: return it.id)

func _init() -> void:
	S.key = "kittycatty_grow_test"
	for k in ["", "_bak", "_bad"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://kittycatty_grow_test%s.json" % k))
	T = 1798000000
	while S.day_of(T) == S.day_of(T - 60):
		T += 60 - T % 60 if T % 60 else 60
	T += 9 * 3600                                        # 当地早上 9 点
	G.all_ready = true
	table()
	doing()
	play()
	clock()
	shop()
	preview()
	login()
	gifts()
	mending()
	swapping()
	summing()
	jobs()
	caring()
	bowl()
	more_cats()
	late()
	broken()
	G.all_ready = false
	print("全部合格" if bad == 0 else "%d 项不合格" % bad)
	quit(1 if bad else 0)

func table() -> void:
	var wrong := []                                       # 说得出哪一行错
	var last := 0
	var per := {}
	for it in GrowTable.LIST:
		for key: String in ["id", "name"]:
			if it.get(key, "") == "" or GrowTable.LIST.filter(func(o: Dictionary) -> bool: return o.get(key) == it.get(key)).size() > 1:
				wrong.append("%s：%s 是空的或重复" % [it.get("name"), key])
		if not it.get("at") is int or it.at < 0 or it.at == 1 or (it.at > 0 and it.at < last):
			wrong.append("%s：等级不对，或没有照等级排，或不锁的没放最后" % it.name)
		if it.at == 0 and not it.kind in ["deco", "way"]:          # way：躲猫猫一开始就能玩
			wrong.append("%s：只有装饰和玩法可以不锁等级" % it.name)
		if not it.kind in ["box", "litter", "shovel", "way", "deco", "place"] or G.sells(it) != it.has("price") or not it.get("price", 0) is int:
			wrong.append("%s：kind 不认识，或该有价钱的没有" % it.name)
		if not it.get("on", "neck") in ["neck", "head", "face", "body"]:
			wrong.append("%s：on 不认识" % it.name)
		last = it.at if it.at > 0 else 999
		if it.at > 0:
			per[it.at] = per.get(it.at, 0) + 1
	ok("表：没有重复、照等级排、种类都认识" + ("" if wrong.is_empty() else " → " + "；".join(wrong)), wrong.is_empty())
	var fine := true
	var stops: Array = per.keys()
	stops.sort()
	ok("表：最多隔 4 级就有新东西", range(1, stops.size()).all(func(i: int) -> bool: return stops[i] - stops[i - 1] <= 4))
	ok("表：每次解锁 1 到 2 样", per.values().all(func(n: int) -> bool: return n <= 2))
	ok("表：要卖的都有价钱，盆免费、300、600、1000，其他没有", GrowTable.LIST.all(func(it: Dictionary) -> bool: return (GrowTable.price(it) > 0) == G.sells(it)) and GrowTable.BOX_MORE.map(GrowTable.price) == [300, 600, 1000])
	var goods := GrowTable.LIST.filter(G.sells)
	ok("表：100 样，77 样不锁等级，23 样锁；戴的穿的全部不锁", goods.size() == 100 and goods.filter(func(it: Dictionary) -> bool: return it.at == 0).size() == 77 and goods.all(func(it: Dictionary) -> bool: return it.at == 0 or not it.has("on")))
	var talk := RegEx.create_from_string("好感|喜欢你|第.*级|建议")
	ok("表：每样都有小备注，不重复，24 个字以内，没写到好感和等级", goods.all(func(it: Dictionary) -> bool: return it.get("note", "") != "" and it.note.length() <= 24 and talk.search(it.note) == null and goods.filter(func(o: Dictionary) -> bool: return o.get("note") == it.note).size() == 1))
	var rising := func(list: Array) -> bool: return range(1, list.size()).all(func(i: int) -> bool: return GrowTable.price(list[i]) >= GrowTable.price(list[i - 1]))
	ok("表：锁等级的，猫会用的、摆着看的都是越后面越贵", [true, false].all(func(a: bool) -> bool: return rising.call(goods.filter(func(it: Dictionary) -> bool: return it.at > 0 and it.kind == "deco" and it.get("act", false) == a))))
	ok("表：收集册不看等级，不在表里", G.item("album").is_empty())
	ok("表：要卖的都有一句说明，而且没写到好感", GrowTable.LIST.all(func(it: Dictionary) -> bool: return not G.sells(it) or (it.get("say", "") != "" and not "好感" in it.say)))
	var fine2 := true
	for kind in ["box", "litter"]:
		var own := (GrowTable.LIST + GrowTable.BOX_MORE).filter(func(it: Dictionary) -> bool: return it.kind == kind)
		fine2 = fine2 and own.size() == (ShopItems.LITTER.size() if kind == "litter" else GrowTable.BOX_PRICE.size()) - 1
		for i in own.size():
			fine2 = fine2 and own[i].id == kind + str(i + 1) and (kind == "box" or own[i].name == ShopItems.LITTER[i + 1].name)
	ok("表：盆和砂的名字、数目跟铲屎的一样", fine2)
	fine = true
	for lv in range(1, 60):
		at(lv)
		fine = fine and S.d.own.litter <= S.d.own.box
	ok("每一级：砂都不会比盆高级", fine)
	fine = true
	for i in range(3, GrowTable.NEED.size()):
		fine = fine and GrowTable.need(i + 1) >= GrowTable.need(i)
	ok("升级越后面越慢，之后一样", fine and GrowTable.need(500) == GrowTable.NEED_LAST)

func doing() -> void:
	var g := fresh()
	var r := day_all()
	ok("第 1 天：全部做完到 3 级", G.level() == 3)
	ok("第 1 天：升 2 级那次有旧纸箱和木箱", r.any(func(x: Dictionary) -> bool: return x.ups.any(func(u: Dictionary) -> bool: return u.level == 2 and ids(u.items) == ["box1", "crate"] and u.gift == 0)))
	ok("第 1 天：旧纸箱自动换上", S.d.own.box == 1 and S.d.own.litter == 0)
	ok("没有解锁的等级送金币", r.any(func(x: Dictionary) -> bool: return x.ups.any(func(u: Dictionary) -> bool: return u.level == 3 and u.items.is_empty() and u.gift == GrowTable.GIFT)))
	ok("第 1 天：金币 = 一天任务加礼物", S.d.coins == GrowTable.JOB_MAX * GrowTable.JOB_COINS + GrowTable.GIFT)
	var was := JSON.stringify(S.d)
	for i in 50:
		S.fake_now = T + i * 600
		day_all()
	ok("同一天再做 50 次：什么都不会多", JSON.stringify(S.d) == was)
	ok("不认识的事：什么都不给", ["pet", "play", "fly", ""].all(func(w: String) -> bool: return G.did(w) == G._nothing()) and JSON.stringify(S.d) == was)
	var days := {1: G.level()}
	for d in range(2, 171):
		S.fake_now = T + (d - 1) * D
		var before := G.level()
		day_all()
		if G.level() - before > 1:
			ok("第 %d 天一天升超过 1 级" % d, false)
		days[d] = G.level()
	ok("第 7 天 7 级、第 14 天约 10 级", days[7] == 7 and days[13] <= 10 and days[15] >= 10)
	ok("20 级在第 44 到 48 天，50 级在第 155 到 165 天", days[43] < 20 and days[48] >= 20 and days[154] < 50 and days[165] >= 50)
	_room(4)
	S.d.coins = 5000
	while G.buy_box():
		pass
	ok("50 级：盆升完，盆和砂都最好", S.d.own.box == 4 and S.d.own.litter == 4)
	g = at(300)
	g.xp = GrowTable.NEED_LAST - 1
	G.did("clean")
	ok("300 级照样能升，没有上限", G.level() == 301)
	g = at(20)
	g.xp = GrowTable.NEED_LAST * 5
	G.did("clean")
	ok("经验存很多：第一天以后一天只升 1 级", G.level() == 21)
	G.job_done(G.jobs()[0].id)
	ok("  同一天再做也不升", G.level() == 21 and G.part() == 1.0)
	S.fake_now = T + D
	G.did("clean")
	ok("  隔天接着升", G.level() == 22)
	var sums := []
	for ready in [false, true]:
		G.all_ready = ready
		fresh()
		sums.append(day_all().reduce(func(n: int, r2: Dictionary) -> int: return n + r2.xp, 0))
	ok("任务做好了没有，每天的经验总数一样", sums[0] == sums[1] and sums[1] == 20 + GrowTable.JOB_MAX * GrowTable.PLAY.job[0] + GrowTable.EXTRA[0])
	# 好感和体型不影响
	var out := []
	for cat in [{"love": 0.0, "body": "thin"}, {"love": 100.0, "body": "fat"}]:
		fresh()
		S.d.cats = {"c1": {"name": "测试", "body": cat.body, "love": cat.love}}
		day_all()
		G.tend(true, [{"fed": true, "fit": true, "love": cat.love}])
		S.fake_now += D
		day_all()
		S.d.coins += roundi(100 * G.poop_worth("poop") * G.poop_day())
		out.append([S.d.grow.lv, S.d.grow.xp, S.d.coins, S.d.cats.c1.love == cat.love])
	ok("好感 0 和 100、照顾一样：等级、金币、加成都一样，好感没被改", out[0] == out[1] and out[0][3])

## 玩什么都有经验：重复玩越来越少，一天有上限，旧存档的等级不倒退
func play() -> void:
	var g := at(30)
	ok("玩：第一次多，再玩少一点，之后没有", range(5).map(func(_i: int) -> int: return G.played("statue").xp) == [3, 1, 1, 0, 0])
	ok("玩：没有金币，不认识的不给", S.d.coins == 0 and G.played("fly").xp == 0 and G.played("").xp == 0)
	reopen()
	ok("玩：重开还记得今天玩过几次", G.plays("statue") == 5 and G.played("statue").xp == 0)
	for i in 50:
		for what: String in GrowTable.PLAY:
			G.played(what)
	ok("玩：全部一直刷，一天最多 %d" % GrowTable.PLAY_MAX, S.d.grow.day.play_xp == GrowTable.PLAY_MAX and S.d.grow.xp == GrowTable.PLAY_MAX)
	ok("玩：给满了，剪指甲和铲杂草照样有", G.played("nails").xp == 5 and G.played("land").xp == 10)
	ok("玩：给满了，任务还是有金币", G.job_done(G.jobs()[0].id).coins == GrowTable.JOB_COINS)
	S.fake_now += D
	ok("玩：隔天又有", G.played("statue").xp == 3)
	ok("玩：只有玩没有清理，不算来了一天", S.d.grow.days == 30)
	ok("每一样玩的，第一次都有经验", GrowTable.PLAY.values().all(func(l: Array) -> bool: return l[0] > 0 and range(1, l.size()).all(func(i: int) -> bool: return l[i] <= l[i - 1])))
	g = fresh()
	g.day.found = 1                                       # 以前的格子，不理它
	ok("喂：今天第一次才有", G.did("feed").xp == 5 and G.did("feed").xp == 0 and g.days == 0)
	# 三种玩家
	var when := {}
	for who: String in ["只照顾", "普通", "一直刷"]:
		fresh()
		when[who] = {}
		for d in 400:
			S.fake_now = T + d * D
			var had := G.level()
			G.did("feed")
			G.did("clean")
			if who == "普通":
				G.played("pet")
				G.played("hide")
				G.job_done(G.jobs()[0].id)
			elif who == "一直刷":
				for i in 30:
					for what: String in GrowTable.PLAY:
						G.played(what)
			for lv in range(had + 1, G.level() + 1):
				when[who][lv] = d + 1
		print("    ", who, "：", [2, 3, 4, 5, 6, 7, 10, 12, 14, 19, 20, 26, 30, 33, 50, 65].map(func(lv: int) -> String: return "%d级 第%s天" % [lv, when[who].get(lv, "?")]))
	ok("三种玩家：头 3 天一样到 5 级，刷的不会快很多，只照顾的不会慢很多", when["只照顾"][5] <= 4 and when["一直刷"][5] >= 3 and when["普通"][50] / float(when["一直刷"][50]) < 1.35 and when["只照顾"][50] / float(when["普通"][50]) < 1.4)
	ok("普通玩：6 级约第 5 天、7 级约第 7 天（正式领养、长大）", absi(when["普通"][6] - 5) <= 1 and absi(when["普通"][7] - 7) <= 1)
	# 旧存档
	var same := true
	for lv in range(1, 40):
		var old: int = GrowTable.NEED_OLD[mini(lv, GrowTable.NEED_OLD.size()) - 1]
		for xp in old:
			S.d = S.fresh()
			S.d.grow = {"lv": lv, "xp": xp, "days": 30}
			G.open()
			same = same and G.level() == lv and S.d.grow.xp < GrowTable.need(lv) and G.part() >= float(xp) / old - 0.0001 and G.part() < float(xp) / old + 0.06
			var now: int = S.d.grow.xp
			reopen()
			same = same and S.d.grow.xp == now
	ok("旧存档：等级不变，这一级走了几成也不变，只换算一次", same)

func clock() -> void:
	var g := fresh()
	day_all()
	var was := [g.lv, g.xp, S.d.coins]
	S.fake_now = T - 3 * D
	day_all()
	ok("时间调回 3 天前：不会多，也不会少", [S.d.grow.lv, S.d.grow.xp, S.d.coins] == was)
	S.fake_now = T - 2 * D
	G.did("clean")
	ok("调回去之后隔天照样算，不会卡住", S.d.grow.days == 2)
	fresh()
	day_all()
	S.fake_now = T + 400 * D
	G.open()
	was = [S.d.grow.lv, S.d.grow.xp, S.d.coins]
	ok("离线 400 天：等级和金币都不变", was[0] == 3 and S.d.grow.day.did.is_empty())
	var r := G.did("clean")
	ok("  回来只算一天，补做的事最多积 %d 件" % GrowTable.LATE_MAX, r.xp == GrowTable.CARE.clean + GrowTable.EXTRA[1] and S.d.grow.lv <= 4 and G.late().size() == GrowTable.LATE_MAX)
	fresh()
	S.fake_now = T + 14 * 3600 + 3540                    # 23:59
	day_all()
	var d1: int = S.d.grow.days
	S.fake_now += 120                                     # 00:01
	day_all()
	ok("过了半夜算新的一天", d1 == 1 and S.d.grow.days == 2)
	ok("相差天数算对（跨年）", G._days_between("2026-12-30", "2027-01-02") == 3)

## 从今天起每天签到 n 天，回传最后一天的
func week(n := 7) -> Dictionary:
	var r := {}
	for d in n:
		if d > 0:
			S.fake_now += D
		r = G.login()
	return r

## 停在「漏了 n 天，今天回来」
func miss(n: int) -> void:
	S.fake_now += (n + 1) * D

func asks(missed: int, price: int, can := true) -> bool:
	var r := G.login()
	return r.coins == 0 and r.cell == 0 and r.item.is_empty() and r.ask.get("missed") == missed and r.ask.get("price") == price and r.ask.get("can") == can

func login() -> void:
	ok("签到表：7 格，每天比前一天多，没礼物送的金币也比第 6 天多", GrowTable.LOGIN.size() == 7 and range(1, 6).all(func(i: int) -> bool: return GrowTable.LOGIN[i] > GrowTable.LOGIN[i - 1]) and GrowTable.LOGIN_NONE > GrowTable.LOGIN[5])
	fresh()
	S.d.grow.own = _cheap()
	S.d.grow.login.prize = ""
	var got := []
	for d in 9:
		S.fake_now = T + d * D
		var r := G.login()
		got.append(r.coins)
		if G.login().coins != 0 or r.cell != d % 7 + 1:
			ok("签到：第 %d 天不对" % (d + 1), false)
	ok("签到：每格的金币对，第 7 格签满，第 8 天是新卡第 1 格", got == GrowTable.LOGIN.slice(0, 6) + [GrowTable.LOGIN_NONE] + GrowTable.LOGIN.slice(0, 2))
	ok("签到：不给经验、不升级", G.level() == 1 and S.d.grow.xp == 0 and S.d.grow.days == 0)
	reopen()
	var before: int = S.d.coins
	for back in [1, 2]:
		S.fake_now -= back * D
		G.login()
		S.fake_now += back * D
		G.login()
	ok("签到：重开、时间往回调 1、2 天，都不能重拿", S.d.coins == before and G.card().cell == 2 and G.card().today)
	fresh()
	week(3)
	var real: int = S.fake_now
	S.fake_now = real + 2000 * D
	G.login()
	S.fake_now = real
	before = S.d.coins
	ok("签到：日期设错几年再改回来，当天不多给", G.login().coins == 0 and S.d.coins == before)
	S.fake_now = real + D
	ok("  隔天就正常，不会卡几年", G.login().coins == GrowTable.LOGIN[1])
	fresh()
	S.fake_now = T + 14 * 3600 + 3540
	G.login()
	S.fake_now += 120
	ok("签到：跨过半夜就是下一格", G.login().cell == 2)
	S.fake_now += 400 * D
	ok("签到：离线 400 天，不问，直接新卡第 1 格，当天就有金币", G.login().cell == 1 and S.d.coins == 5 + 10 + 5)

func gifts() -> void:
	var pool := ids(GrowTable.LIST.filter(func(it: Dictionary) -> bool: return it.at <= 20 and it.get("price", 0) == 300))
	at(20)
	S.d.grow.own = ["crate"]
	S.d.grow.login.prize = ""
	var prize: Dictionary = G.card().item
	ok("礼物：第 1 天就看得到，是可以买、还没有的 300 那档", prize.id in pool and G.card().coins == 0)
	var fine := true
	for i in 30:
		reopen()
		G.login()
		S.fake_now = T + (i % 3 - 1) * D
		G.open()
		S.fake_now = T
		fine = fine and G.card().item == prize
	ok("  重开、改时间 30 次都是同一样", fine)
	var seen := {}
	for i in 500:
		at(20)
		S.d.grow.own = ["crate"]
		S.d.grow.login.prize = ""
		seen[G.card().item.id] = 1
	ok("  随机抽，每样都有机会，没有别的", seen.size() == pool.size() and seen.keys().all(func(i: String) -> bool: return i in pool))
	at(20)
	prize = G.card().item
	G.aim(prize.id)
	var c: int = S.d.coins
	var r := week()
	ok("签满 7 格：送到的就是预告那样，那天不给金币", r.cell == 7 and r.item == prize and r.coins == 0 and S.d.coins == c + 105 and G.has(prize.id))
	ok("  刚好是存钱目标，目标就拿掉", G.goal().is_empty())
	reopen()
	ok("  同一天再叫、重开，不会多", G.login().item.is_empty() and S.d.grow.own == [prize.id] and G.card().full and G.card().coins == 0)
	for back in [1, 2]:
		S.fake_now -= back * D
		G.login()
		S.fake_now += back * D
		G.login()
	ok("  时间调来调去，不会多送", S.d.grow.own.size() == 1)
	miss(3)
	ok("  签满之后隔几天才来：不算断，直接新卡，换一样还没有的", G.login().cell == 1 and not G.card().item.is_empty() and not G.has(G.card().item.id))
	fine = true
	var turns := {}
	at(20)
	for i in 400:
		G.login()
		var was: String = G.card().item.id
		turns[was] = turns.get(was, 0) + 1
		miss(3)
		G.login()
		fine = fine and G.card().item.id != was
	ok("每张卡换不同的一样，连续两张不会一样", fine)
	ok("  错过的会再轮到", turns.size() == pool.size() and turns.values().all(func(n: int) -> bool: return n > 1))
	at(20, 5000)
	prize = G.card().item
	G.buy(prize.id)
	ok("中途自己买了那一样：换另一样", G.card().item.id != prize.id and not G.has(G.card().item.id))
	at(20)
	var dear := ids(GrowTable.LIST.filter(func(it: Dictionary) -> bool: return it.at <= 20 and it.get("price", 0) == 500))
	S.d.grow.own = pool.slice(1)
	S.d.grow.login.prize = ""
	ok("300 那档还剩一样：先送那一样", G.card().item.id == pool[0])
	S.d.grow.own = pool.duplicate()
	prize = G.card().item
	ok("300 那档全部有了：改送 500 那档，当天就换", prize.price == 500 and prize.id in dear)
	reopen()
	ok("  重开还是同一样；没断就不会变", G.card().item == prize)
	S.d.grow.lv = 40
	ok("  定好 500 的，后来又有新的 300 可以送：这张卡不变", G.card().item == prize)
	S.d.grow.lv = 20
	r = week()
	ok("  签满真的送到，不给金币，隔天那张也是 500 那档", r.item == prize and r.coins == 0 and G.has(prize.id))
	S.fake_now += D
	G.login()
	ok("  不会送同一样", G.card().item.price == 500 and G.card().item.id != prize.id)
	at(300)
	S.d.grow.own = _cheap()
	S.d.grow.login.prize = ""
	ok("500 那档也全部有了：不送更贵的，预告 50 金币", G.card().item.is_empty() and G.card().coins == 50)
	r = week()
	ok("  签满给 50 金币", r.item.is_empty() and r.coins == 50)
	fresh()
	ok("第 1 天、1 级也有东西可以送，是 300 那档", G.level() == 1 and G.card().item.get("price") == 300)
	G.all_ready = false
	var made := GrowTable.LIST.filter(func(it: Dictionary) -> bool: return it.ready)          # 假装都还没做好
	for it: Dictionary in made:
		it.ready = false
	at(200)
	r = week()
	ok("还没做好的不送，签满也是 50 金币", r.item.is_empty() and r.coins == 50)
	for it: Dictionary in made:
		it.ready = true
	G.all_ready = true
	GrowTable.LOGIN_GIFT = [80]
	at(10)
	ok("改表里的设定就能送别的价钱", G.card().item.id in ["crate", "pinwheel"])
	GrowTable.LOGIN_GIFT = [300, 500]
	at(20)
	S.d.grow.login.prize = "autumn"
	ok("存档里写了不能送的东西：换掉", G.card().item.id != "autumn")
	S.fake_now = T                                       # 还没有签到卡的旧存档
	S.d = S.fresh()
	S.d.grow = {"lv": 5, "xp": 3, "days": 6, "own": ["crate"]}
	reopen()
	r = G.login()
	ok("旧存档：从今天开始第一张卡，等级和东西都在", r.cell == 1 and r.coins == 5 and G.card().item.price == 300 and G.has("crate") and G.level() == 5)

## 会当签到礼物的全部，可以留一样
func _cheap(but := "") -> Array:
	return ids(GrowTable.LIST.filter(func(it: Dictionary) -> bool: return it.get("price", 0) in GrowTable.LOGIN_GIFT and it.id != but))

func mending() -> void:
	var all: int = GrowTable.MEND.reduce(func(a: int, b: int) -> int: return a + b)
	ok("补签表：全部补满（%d）低过一样普通装饰（%d）" % [all, 300], all < 300)
	ok("补签表：后一次比前一次贵", range(1, GrowTable.MEND.size()).all(func(i: int) -> bool: return GrowTable.MEND[i] > GrowTable.MEND[i - 1]))
	at(20, 2000)
	week(3)
	var prize: Dictionary = G.card().item
	ok("补签：没断就没有要补的", G.broken().is_empty() and G.mend(80).cell == 0 and G.restart().cell == 0 and G.card().cell == 3)
	miss(1)
	var c: int = S.d.coins
	var x: int = S.d.grow.xp
	ok("补签：漏 1 天，先问，要 80，还没扣也还没签", asks(1, 80) and S.d.coins == c)
	ok("  问的时候说得出这张卡送什么", G.login().ask.item == prize and not G.login().ask.now)
	reopen()
	ok("  没选就重开，还在问", asks(1, 80) and S.d.coins == c)
	ok("  没选也照样能玩、能赚金币", G.job_done(G.jobs()[0].id).coins > 0)
	c = S.d.coins
	x = S.d.grow.xp
	ok("  价钱跟给看的不一样就不扣", G.mend(79).cell == 0 and S.d.coins == c)
	var r := G.mend(80)
	ok("  补了：接着签第 5 格，只拿今天的，不给经验，礼物不变", r.cell == 5 and r.coins == 25 and S.d.coins == c - 80 + 25 and S.d.grow.xp == x and G.card().item == prize)
	c = S.d.coins
	G.mend(80)
	G.mend(120)
	G.restart()
	G.login()
	ok("  再按几次不会扣第二次，也不会断掉", S.d.coins == c and G.card().cell == 5)
	reopen()
	miss(1)
	ok("补签：同一张卡第二格要 120，重开也记得", asks(1, 120))
	r = G.mend(120)
	ok("  今天刚好第 7 格，拿到礼物", r.cell == 7 and r.item == prize and G.has(prize.id))
	S.fake_now += D
	G.login()
	miss(1)
	ok("补签：新卡从 80 算起", asks(1, 80))
	at(20, 2000)
	week(6)
	prize = G.card().item
	miss(1)
	ok("补签：只漏最后一天，回来还可以补，先说一补就拿到", asks(1, 80) and G.broken().now)
	c = S.d.coins
	r = G.mend(80)
	ok("  补了：拿到礼物，今天是新卡第 1 格，礼物换一样", r.item == prize and r.cell == 1 and r.coins == 5 and S.d.coins == c - 80 + 5 and G.card().cell == 1 and G.card().item.id != prize.id and G.card().mends == 2)
	at(20, 2000)
	week(6)
	miss(9)
	ok("补签：漏最后一天、九天后才回来，也只要补 1 格", asks(1, 80))
	at(20, 2000)
	week(2)
	miss(2)
	ok("补签：一次漏 2 天，总共 200", asks(2, 200))
	at(20, 2000)
	week(2)
	prize = G.card().item
	miss(3)
	c = S.d.coins
	r = G.login()
	ok("漏 3 天：补不了，不问，当天就是新卡第 1 格，换一样礼物，不用等", r.ask.is_empty() and r.cell == 1 and r.coins == 5 and S.d.coins == c + 5 and G.card().item.id != prize.id)
	at(20, 2000)
	week(4)
	prize = G.card().item
	miss(1)
	c = S.d.coins
	r = G.restart()
	ok("选不补：当天就是新卡第 1 格，换一样礼物，不扣钱", r.cell == 1 and r.coins == 5 and S.d.coins == c + 5 and G.card().item.id != prize.id)
	prize = G.card().item
	c = S.d.coins
	for i in 5:
		G.restart()
		G.login()
		G.mend(80)
	reopen()
	ok("  一天只能开一张，不会再换礼物、再拿金币", G.card().item == prize and S.d.coins == c and G.card().cell == 1)
	at(20)
	week(2)
	miss(1)
	S.d.coins = 79
	ok("补签：差 1 金币不能补，还可以再选", asks(1, 80, false) and G.mend(80).cell == 0 and S.d.coins == 79)
	S.d.coins = 80
	ok("  刚好够就可以，不会变负的", G.mend(80).cell == 4 and S.d.coins == 20)
	at(20, 2000)
	S.fake_now = T + 14 * 3600 + 3540                     # 23:59
	week(2)
	S.fake_now += D
	ok("补签：隔天 23:59 还没断", G.broken().is_empty())
	S.fake_now += 120
	ok("  过了半夜才算断", asks(1, 80))
	S.fake_now += D
	c = S.d.coins
	ok("  看了价钱、过了半夜才按：不扣，重新问", G.mend(80).ask.price == 200 and S.d.coins == c)
	G.mend(200)
	c = S.d.coins
	var n: int = G.card().cell
	for back in [1, 2]:
		S.fake_now -= back * D
		G.login()
		G.mend(80)
		G.restart()
		S.fake_now += back * D
		G.login()
	ok("补签：补完再调时间，不会多扣多拿，也不会断", S.d.coins == c and G.card().cell == n)
	at(1, 999)
	S.d.grow.own = _cheap()
	S.d.grow.login.prize = ""
	week(2)
	miss(1)
	ok("补签：没有东西可以送时，会先说签满只有 50 金币", G.login().ask.item.is_empty() and G.login().ask.coins == 50)

func swapping() -> void:
	at(20)
	week(4)
	var prize: Dictionary = G.card().item
	var c: int = S.d.coins
	var was := JSON.stringify(S.d)
	ok("换礼物：先说会丢掉 4 格，问的时候什么都不动", G.can_swap() == {"can": true, "lose": 4} and JSON.stringify(S.d) == was)
	ok("  换了：别的一样，今天签过了就算第 1 格，不再给金币，拿过的不收回", G.swap() and G.card().item.id != prize.id and G.card().cell == 1 and G.card().today and G.login().coins == 0 and S.d.coins == c)
	prize = G.card().item
	reopen()
	ok("  一天只能换一次，重开也一样", not G.can_swap().can and not G.swap() and G.card().item == prize)
	for back in [1, 2]:
		S.fake_now -= back * D
		G.swap()
		G.login()
		S.fake_now += back * D
		G.swap()
		G.login()
	ok("  时间往回调不能再换，也不能再拿金币", G.card().item == prize and S.d.coins == c)
	S.fake_now += D
	ok("  隔天接着签第 2 格，也可以再换", G.login().cell == 2 and G.can_swap().can)
	at(20)
	week(3)
	S.fake_now += D
	c = S.d.coins
	G.swap()
	ok("还没签就换：今天签新卡第 1 格，只拿一次 5 金币", G.login().cell == 1 and G.login().coins == 0 and S.d.coins == c + 5)
	at(20, 2000)
	week(3)
	G.mend(80)
	miss(1)
	G.mend(80)
	G.swap()
	ok("换了之后补签次数重新算", G.card().mends == 2)
	at(20)
	week(3)
	miss(5)
	G.login()                                             # 断了，自动开新卡
	c = S.d.coins
	prize = G.card().item
	ok("断了开新卡，同一天还可以换一次", G.swap() and G.card().item.id != prize.id and G.login().coins == 0 and S.d.coins == c)
	ok("  但只有一次", not G.swap())
	at(20, 2000)
	week(3)
	miss(1)
	c = S.d.coins
	ok("还没选补不补就换：旧卡结束，今天签第 1 格，不扣钱", G.swap() and G.broken().is_empty() and G.login().cell == 1 and S.d.coins == c + 5)
	at(20)
	week()
	ok("签满那天不能换", not G.can_swap().can and not G.swap() and G.card().full)
	at(20)
	S.d.grow.own = _cheap("bamboo")
	S.d.grow.login.prize = ""
	ok("只剩一样可以送：不给换", G.card().item.id == "bamboo" and not G.swap())
	at(1)
	S.d.grow.own = _cheap()
	S.d.grow.login.prize = ""
	ok("没有东西可以送：不给换", not G.swap())
	at(20)
	S.d.grow.login.flip = S.day_of(T + 3000 * D)
	G.open()
	S.fake_now = T + D
	ok("换的日期设错几年：隔天就正常", G.can_swap().can)

func summing() -> void:
	at(20, 1000)
	var mine := {"login": 0, "jobs": 0, "scoop": 0, "level": 0}
	var r := {}
	for d in 7:
		if d > 0:
			S.fake_now += D
		r = G.login()
		mine.login += r.coins
		if d == 6:
			break
		for i in 3:
			var o := G.did("clean") if i == 0 else G.job_done(G.jobs()[0].id)
			var gift: int = o.ups.reduce(func(a: int, u: Dictionary) -> int: return a + u.gift, 0)
			mine.jobs += o.coins - gift
			mine.level += gift
		S.d.coins += 13                                   # 铲屎那边加的
		mine.scoop += 13
		if d == 2:
			for id in ["crate", "goldfish", "path", "collar", "pinwheel"]:
				if id != G.card().item.id:
					G.buy(id)                             # 花钱不影响
					break
		if d == 4:
			reopen()
	mine.total = mine.values().reduce(func(a: int, b: int) -> int: return a + b)
	ok("小总结：签满时每一项都对，买了东西也不会算少", r.cell == 7 and mine.keys().all(func(k: String) -> bool: return r.week[k] == mine[k]) and mine.level > 0)
	ok("  没有写到好感", not "love" in str(r.week) and r.week.keys().size() == 6)
	S.d.coins += 20
	ok("  签满那天后来赚的，再叫一次就算进去", G.week().scoop == mine.scoop + 20)
	ok("  还没签满就没有小总结", G.login().week.is_empty())
	S.fake_now += D
	G.login()
	ok("  新卡从 0 开始", G.week() == {"login": 5, "jobs": 0, "level": 0, "food": 0, "scoop": 0, "total": 5})
	G.job_done(G.jobs()[0].id)
	G.swap()
	ok("  换礼物：从 0 开始", G.week().total == 0)
	at(20, 1000)
	week(3)
	miss(5)
	G.login()
	ok("  断了：从 0 开始", G.week().total == 5)
	at(20, 1000)
	week(5)
	miss(1)
	G.mend(80)
	ok("  补签花的钱不会扣掉总数", G.card().full and G.week().total == 75)
	at(20, 1000)
	week(6)
	miss(1)
	ok("  漏了最后一天才补满：总结是旧卡的", G.mend(80).week.total == 105 and G.week().total == 5)
	S.d.coins = 0
	ok("  别的地方花了金币：不会变负的", G.week().scoop == 0)

func jobs() -> void:
	ok("任务表：没有重复、要的东西都存在、没写到好感", GrowTable.JOBS.all(func(j: Dictionary) -> bool: return GrowTable.JOBS.filter(func(k: Dictionary) -> bool: return k.id == j.id).size() == 1 and (j.get("needs", "") == "" or not G.item(j.needs).is_empty()) and not "好感" in j.name))
	var touch := RegEx.create_from_string("陪|摸|抱|逗|梳|喂猫|给猫|看猫|找到.*的猫|叫猫")
	ok("任务表：没有要碰猫、陪猫的", GrowTable.JOBS.all(func(j: Dictionary) -> bool: return touch.search(j.name) == null and not j.get("needs", "") in ["hide_seek", "brush", "paper_ball", "wand", "scratcher"]))
	ok("任务表：不用买东西、不用解锁的够排 3 个不重复", GrowTable.JOBS.filter(func(j: Dictionary) -> bool: return j.job and not j.has("needs")).size() >= 6)
	var g := fresh()
	ok("任务：第一天就有 3 个，都不同种", G.jobs().size() == GrowTable.JOB_SHOW and G.jobs_left() == GrowTable.JOB_MAX)
	var was := ids(G.jobs())
	reopen()
	ok("任务：重开还是同样 3 个", ids(G.jobs()) == was)
	ok("任务：看不到的不算", G.job_done("throw").coins == 0 and G.job_done("").coins == 0 and S.d.coins == 0)
	g = S.d.grow
	var fine := true
	for round_ in 200:
		S.fake_now = T + round_ * D
		var before := -1
		var n := 0
		var last := ""
		while not G.jobs().is_empty() and n < 20:
			var now := ids(G.jobs())
			var uniq := {}
			for i in now:
				uniq[i] = 1
			fine = fine and uniq.size() == now.size() and not last in now and now.size() <= 3
			last = now.pick_random()
			var c: int = S.d.coins
			var r := G.job_done(last)
			fine = fine and r.xp >= 0 and r.xp <= 2 and r.coins == GrowTable.JOB_COINS + r.ups.reduce(func(a: int, u: Dictionary) -> int: return a + u.gift, 0) and S.d.coins == c + r.coins
			n += 1
		fine = fine and n == GrowTable.JOB_MAX and G.jobs_left() == 0
	ok("任务：200 天，每天刚好 %d 个，不连续同一种，金币对，经验一件最多 2" % GrowTable.JOB_MAX, fine)
	ok("任务：只做任务、不清理，不算来了一天", S.d.grow.days == 0)
	fresh()
	G.job_done(G.jobs()[0].id)
	S.fake_now = T + 5 * D
	ok("任务：没做完的不累积，隔几天还是 %d 个" % GrowTable.JOB_MAX, G.jobs_left() == GrowTable.JOB_MAX and G.jobs().size() == GrowTable.JOB_SHOW)
	fresh()
	S.d.grow.day.done = GrowTable.JOB_MAX + 1
	G.open()
	ok("旧存档今天做多了：打开后不坏、不会出现负数", G.jobs_left() == 0 and S.d.grow.day.done == GrowTable.JOB_MAX)
	# 以前一天 6 张、3 金币：今天做到一半换新版，树上还夹着 1 到 3 张
	for n in 7:
		fresh()
		var left := ids(G.jobs()).slice(0, 6 - n)
		S.d.coins = 77
		S.d.grow.xp = 5
		S.d.grow.day.merge({"done": n, "jobs": left}, true)
		reopen()
		var can := maxi(0, GrowTable.JOB_MAX - n)
		var kept: bool = S.d.coins == 77 and S.d.grow.xp == 5 and S.d.grow.lv == 1 and G.jobs_left() == can and G.jobs().size() == can
		var more := 0
		while not G.jobs().is_empty() and more < 9:
			G.job_done(G.jobs()[0].id)
			more += 1
		S.fake_now += D
		ok("旧存档今天做了 %d 张：金币经验都在，还能做 %d 张，明天照样 3 张" % [n, can], kept and more == can and G.jobs().size() == 3 and G.jobs_left() == 3)
	fresh()
	while not G.jobs().is_empty():
		G.job_done(G.jobs()[0].id)
	S.fake_now -= 2 * D
	ok("任务：时间调回去不能重做", G.jobs().is_empty())
	at(8)
	ok("任务：没有风车就不会出风车", not G._can_do(G._job("spin"), S.d.grow))
	S.d.grow.own.append("pinwheel")
	ok("  买了才会出；玩法解锁了才会出", G._can_do(G._job("spin"), S.d.grow) and G._can_do(G._job("fish"), S.d.grow) and not G._can_do(G._job("water"), S.d.grow))
	G.all_ready = false
	fresh()
	ok("任务：没做好的种类不出", G.jobs().all(func(j: Dictionary) -> bool: return j.ready))
	G.all_ready = true

func caring() -> void:
	var good := [{"fed": true, "fit": true}]
	fresh()
	ok("照顾加成：没有人告诉它就是 0，原价", G.care_more() == 0.0 and _mean() == GrowTable.POOP[int(S.d.own.box)])
	G.tend(true, good)
	ok("照顾加成：今天照顾好，明天才算，一天里不会变", G.care_more() == 0.0)
	var got := []
	for d in range(1, 6):
		S.fake_now = T + d * D
		got.append(snappedf(G.care_more(), 0.001))
		G.tend(true, good)
	ok("照顾加成：三天慢慢加到 30%，之后不会超过", got == [0.1, 0.2, 0.3, 0.3, 0.3])
	for i in 100:
		G.tend(true, good)
	S.fake_now += D
	ok("  一天叫 100 次也一样", snappedf(G.care_more(), 0.001) == 0.3)
	reopen()
	ok("  存档重开还在", snappedf(G.care_more(), 0.001) == 0.3)
	var before: int = S.d.coins
	for i in GrowTable.JOB_MAX:
		G.job_done(G.jobs()[0].id)
	var gift: int = S.d.grow.login.sum.level
	ok("  任务也多三成，零头不会不见", S.d.coins - before - gift == int(GrowTable.JOB_MAX * GrowTable.JOB_COINS * 1.3 + 0.001))
	before = S.d.coins
	ok("  签到不加", G.login().coins == GrowTable.LOGIN[0])
	S.fake_now += 5 * D
	ok("照顾加成：几天没来就回到原价，不倒扣", G.care_more() == 0.0 and _mean() == GrowTable.POOP[int(S.d.own.box)])
	fresh()
	G.tend(true, good + [{"fed": false, "fit": false}])
	S.fake_now += D
	var two := G.care_more()
	fresh()
	G.tend(true, good + good + good)
	S.fake_now += D
	ok("照顾加成：几只猫取平均，养多不会多赚", is_equal_approx(G.care_more(), 0.1) and is_equal_approx(two, 0.1 * 2 / 3))
	fresh()
	G.tend(true, [{"fed": true, "fit": false}])
	S.fake_now += D
	ok("照顾加成：太胖或太瘦会少，所以喂多没有好处", G.care_more() < 0.1)
	fresh()
	G.tend(false, [])
	G.tend(true, [])
	S.fake_now += D
	ok("照顾加成：没有猫也不会坏", G.care_more() <= 0.1)
	fresh().tend = {"zzz": 5, "2026-01-01": 1.0, "2099-01-01": 1.0, 3: "x"}
	S.d.grow.frac = NAN
	ok("照顾加成：坏掉的存档不会坏，也不会多给", G.care_more() == 0.0 and S.d.grow.tend.is_empty() and S.d.grow.frac == 0.0)

func bowl() -> void:
	var B := CatBowl
	fresh(100)
	S.fake_now = T + 9 * D
	ok("饭盆：还没养猫就不会空", not B.empty() and not B.fill(B.price()).ok and S.d.coins == 100)
	fresh(100)
	S.d.cats = {"c1": {"name": "测试", "body": "mid", "love": 50.0}}
	ok("饭盆：一开始是满的，没有图标", not B.empty() and S.d.coins == 100)
	S.fake_now = T + GrowTable.BOWL_HOURS * 3600 - 1
	ok("  差 1 秒还没空", not B.empty())
	S.fake_now += 1
	ok("  时间到就空，价钱 6；只看不会扣", B.empty() and B.price() == 6 and S.d.coins == 100)
	reopen()
	ok("  重开还是空的", B.empty())
	ok("  价钱跟写的不一样就不扣", not B.fill(5).ok and S.d.coins == 100)
	var fed := 0
	var asked := 0
	for i in 5:
		var r := B.fill(6)
		fed += 1 if r.ok else 0
		asked += 1 if r.ask == B.ASK else 0
	ok("  连点 5 下：只扣一次、只喂一次，之后都是先问", fed == 1 and asked == 4 and S.d.coins == 94 and not B.empty() and B.fed_today())
	var g: Dictionary = S.d.grow
	ok("  补猫粮不给金币、经验，也不动猫的资料", g.xp == 0 and g.lv == 1 and S.d.cats.c1 == {"name": "测试", "body": "mid", "love": 50.0})
	var r2 := B.fill(6, true)
	ok("  确定了才多加，照收钱；一天最多多加一次", r2.ok and r2.more and S.d.coins == 88 and not B.fill(6, true).ok and S.d.coins == 88)
	S.fake_now = T + D
	while S.day_of(S.fake_now) == S.day_of(S.fake_now - 60):
		S.fake_now += 60
	ok("  过了半夜就是新的一餐，不用问", not B.fed_today() and B.fill(6).ok and S.d.coins == 82)
	S.fake_now += 22 * 3600
	ok("  半夜喂的，同一天晚上不会又空", not B.empty())
	S.fake_now -= D
	ok("  日期往回调：不会多一餐", B.fed_today())
	S.fake_now += 61 * D
	ok("  60 天没来：只空一盆，只扣一次", B.fill(B.price()).ok and S.d.coins == 76 and not B.empty())
	for few in [5, 1, 0]:
		S.d.coins = few
		S.fake_now += D
		ok("  只剩 %d 金币：正餐免费补满，不扣、不变负；多加的不免费" % few, B.price() == 0 and B.fill(0).ok and S.d.coins == few and not B.empty() and not B.fill(B.price(), true).ok)
	S.d.coins = 6
	S.fake_now += D
	ok("  刚好够就照付", B.fill(6).ok and S.d.coins == 0)
	S.fake_now += D
	S.d.coins = 100
	var bill := []
	for list in [["thin"], ["fat"], ["mid", "mid", "mid", "mid", "mid"], ["fat", "mid"], ["odd"]]:
		S.d.cats = {}
		for i in list.size():
			S.d.cats["c%d" % i] = {"body": list[i]}
		bill.append(B.price())
	ok("饭盆：瘦 6、胖 8；5 只 18（不是 30），胖加中 11；不认识的体型当适中", bill == [6, 8, 18, 11, 6])
	var out := []
	for love in [0.0, 100.0]:
		S.d.cats = {"c1": {"body": "mid", "love": love}}
		out.append(B.price())
	ok("  好感 0 和 100 价钱一样", out[0] == out[1])
	S.fake_now += D
	var now: int = S.fake_now
	B.fill(6)
	S.fake_now = now - 400 * D
	ok("饭盆：时间调回去不会坏，当作刚补满", not B.empty())
	S.fake_now += D
	ok("  隔天照样空，不会卡住", B.empty())
	at(20, 1000)
	S.d.cats = {"c1": {"body": "fat"}}
	G.login()
	G.open()
	B.empty()
	S.fake_now += D
	G.login()
	S.d.coins += 30
	B.fill(8)
	var w := G.week()
	ok("小总结：猫粮另外列，赚的总数和铲屎不会算少", w.food == 8 and w.scoop == 30 and w.total == w.login + w.scoop + w.jobs + w.level)
	for junk: Variant in ["x", NAN, -5, 9.0e14, null]:
		S.d.grow.bowl = junk
		B.empty()
		if B.empty():
			ok("  坏掉的时间：%s" % junk, false)

func more_cats() -> void:
	at(40)
	S.d.own.box = 4
	var got := []
	for n in [0, 1, 2, 3, 4, 5, 50]:
		_have(n)
		got.append(snappedf(_mean() * G.poop_day() / 15.0, 0.01))
	ok("几只猫：一天的总数慢慢加，5 只约 3.7 倍，再多也不会涨", str(got) == "[1.0, 1.0, 1.7, 2.38, 3.15, 3.73, 3.73]")
	got = []
	for body in ["thin", "mid", "fat"]:
		S.d.cats = {"c1": {"body": body}}
		got.append(snappedf(_mean() * G.poop_day(), 0.01))
	ok("  三种体型一天的总数一样", got[0] == got[1] and got[1] == got[2])
	var fits := []
	for box in 5:
		S.d.own.box = box
		S.d.own.litter = 0
		var n := 0
		for k in range(1, 6):
			_have(k)
			n = k if G.box_fits() else n
		fits.append(n)
	ok("盆：越高级放得越多，纸箱够 1 只、塑料盆 2 只、木边 3 只、猫厕所 5 只", fits == [0, 1, 2, 3, 5])
	_piles()
	_guests()
	at(1, 10000)
	ok("花金币升级盆：没解锁不能换", G.box_next().is_empty() and not G.buy_box())
	at(12, 100)
	ok("  开放了才有：先说第二只猫来的时候", G.box_next().is_empty() and G.box_ahead() == {"id": "box2", "name": "塑料盆", "price": 300, "when": "第二只猫来的时候"} and not G.ahead(99).any(func(a: Dictionary) -> bool: return a.items.any(func(it: Dictionary) -> bool: return it.id == "box2")))
	_room(2)
	ok("  旧纸箱还是免费自动；塑料盆 300，不够钱不能换；砂不会比盆高级", S.d.own.box == 1 and S.d.own.litter == 1 and G.box_next() == {"id": "box2", "name": "塑料盆", "price": 300} and not G.buy_box() and S.d.coins == 100)
	ok("  可以当存钱目标，下一个以外的盆不行", G.aim("box2") and G.goal().short == 200 and not G.aim("box3") and not G.aim("box1"))
	S.d.coins = 9000
	ok("  只开放到塑料盆：不能一次升到底", G.buy_box() and not G.buy_box() and S.d.own.box == 2 and G.box_next().is_empty())
	S.d.own.box = 1
	S.d.grow.lv = 40
	_room(4)
	G.aim("box2")
	S.d.coins = 2000
	ok("  一级一级换，钱对，砂跟着换", G.buy_box() and S.d.own.box == 2 and S.d.own.litter == 2 and G.buy_box() and G.buy_box() and S.d.own.box == 4 and S.d.coins == 100 and S.d.own.litter == 3 and G.goal().is_empty())
	ok("  换到最好就没有下一个", G.box_next().is_empty() and not G.buy_box())
	reopen()
	ok("  重开还在", S.d.own.box == 4)
	at(40)
	G.open()
	_room(5)
	ok("  一直不升：盆停在纸箱，砂也不会超过它", S.d.own.box == 1 and S.d.own.litter == 1)
	ok("  签到礼物不会是盆", G._gifts(S.d.grow).all(func(i: String) -> bool: return not i.begins_with("box")))
	GrowTable.BOX_BUY = false
	at(40)
	_room(4)
	ok("  关掉开关：开放了就自动换", S.d.own.box == 4 and G.box_next().is_empty())
	GrowTable.BOX_BUY = true
	var names := []
	for lv in [1, 23, 24, 47, 48, 500]:
		at(lv)
		names.append(G.shovel().name)
	ok("铲子：升到就自动换，不会换回小的", names == ["小铲子", "小铲子", "宽口铲", "宽口铲", "长柄铲", "长柄铲"])
	ok("  一把比一把好，不用买，也不会多给金币", range(1, 3).all(func(i: int) -> bool: return GrowTable.SHOVEL[i].carry > GrowTable.SHOVEL[i - 1].carry and GrowTable.SHOVEL[i].wide > GrowTable.SHOVEL[i - 1].wide and GrowTable.SHOVEL[i].dig < GrowTable.SHOVEL[i - 1].dig) and G.why_not("shovel1") == "none" and not GrowTable.SHOVEL[2].has("coins"))
	G.all_ready = false
	ok("  图还没接好：还是小铲子", G.shovel().name == "小铲子")
	G.all_ready = true
	ok("表：可以买的刚好 100 样", GrowTable.LIST.filter(G.sells).size() == 100)

## 大便和尿团平均一坨几个金币
func _mean() -> float:
	return (G.poop_worth("poop") + 2 * G.poop_worth("pee")) / 3.0

func _room(n: int) -> void:
	S.d.grow.room = n
	G.open()

## 放 days 天，每天 rate 坨，回传 {poop, pee, lawn, box}
func _drop_days(days: float, love: float) -> Dictionary:
	var out := {"poop": 0, "pee": 0, "lawn": 0, "box": 0}
	var rate := G.poop_day()
	for i in int(days * rate):
		var r := G.drop(out.poop + out.pee, out.lawn, (i + 1) / rate, love)
		if r.where != "":
			out[r.kind] += 1
			out[r.where] += 1
			if r.where == "lawn" and r.kind == "pee":
				out.lawn = 999
	return out

func _piles() -> void:
	at(40)
	S.d.own.box = 1
	_have(1)
	var one := _drop_days(1.0, 100.0)                     # 很熟的猫也有 3% 会拉在草坪，所以不查放哪里
	ok("厕所：一只猫一天 2 坨大便、4 团尿", one.poop == 2 and one.pee == 4 and one.lawn + one.box == 6)
	var lawn := []
	for days in [2, 3, 4, 8, 400]:
		lawn.append(_drop_days(days, 100.0).lawn)
	ok("  没来清理：纸箱满了，漏 1、2、3、7、399 天，草坪 2、3、4、5、5 坨", lawn == [2, 3, 4, 5, 5])
	var later := []
	for box in range(1, 5):
		S.d.own.box = box
		later.append(_drop_days(3, 100.0).lawn)
	ok("  盆越大越慢溢到草坪：漏 2 天，每大一级都不会比较多", (later[0] >= later[1] and later[1] >= later[2] and later[2] >= later[3] and later[0] > later[3]))
	var same := true
	var tidy := true
	for box in range(1, 5):
		for n in range(1, 6):
			S.d.own.box = box
			_have(n)
			for days in [1, 2, 3, 4, 8]:
				S.d.grow.drops = 0
				var shy := _drop_days(days, 0.0)
				S.d.grow.drops = 0
				var pal := _drop_days(days, 100.0)
				same = same and shy.poop == pal.poop and shy.pee == pal.pee
				tidy = tidy and shy.lawn <= G.lawn_most(days) and pal.lawn <= G.lawn_most(days) and shy.box <= G.box_hold() and pal.box <= G.box_hold()
	ok("  好感 0 和 100：大便、尿团的数目一样，所以金币一样；只差放在哪里", same)
	ok("  草坪不超过上限，尿团不上草坪，盆也不会放过头", tidy)
	S.d.own.box = 4
	var rate := []
	for love in [0.0, 25.0, 50.0, 80.0, 100.0, -1.0, NAN]:
		var n := 0
		for i in 4000:
			S.d.grow.drops = 1                                      # 轮到大便
			n += 1 if G.drop(0, 0, 0.5, love).where == "lawn" else 0
		rate.append(n / 4000.0)
	var want := [0.5, 0.35, 0.2, 0.03, 0.03, 0.2, 0.2]
	ok("  越熟越会去盆，不知道好感就当中段", range(7).all(func(i: int) -> bool: return absf(rate[i] - want[i]) < 0.03))
	S.d.own.box = 1
	_have(1)
	var often := 0
	for d in 30:
		var p := _drop_days(1.0, 100.0)
		often += p.poop * 2 + p.pee
	var most := 0
	for every in [2, 3, 7]:
		var sum := 0
		for d in 30 / every:
			var p := _drop_days(every, 100.0)
			sum += p.poop * 2 + p.pee
		most = maxi(most, sum)
	ok("  隔几天才来，加起来不会比每天来多", most < often)

func _guests() -> void:
	at(20)
	S.d.cats = {"a": {"body": "mid", "love": 79.0, "care": {}}}
	G.open()
	for d in 20:
		S.fake_now += D
		G.open()
	ok("新猫：还不够熟就不会来", not G.can_add_cat() and G.box_ahead().id == "box2")
	S.d.cats.a.love = 97.0
	for d in 1:
		S.fake_now += D
		for i in 3:
			G.open()
	S.d.cats.a.love = 60.0
	for d in 4:
		S.fake_now += D
		G.open()
	S.d.cats.a.love = 100.0
	S.fake_now += D
	reopen()
	ok("  最熟的日子累计：中间掉下来只是暂停，一天只算一次，重开还在", not G.can_add_cat() and S.d.grow.close == 2)
	S.fake_now += D
	G.open()
	ok("  满 3 天：可以来第二只，塑料盆同时开放", G.can_add_cat() and G.box_next().id == "box2" and G.box_ahead().id == "box3")
	ok("  没升级盆也可以加猫", S.d.own.box == 1 and G.can_add_cat())
	S.d.cats.b = {"body": "mid", "love": 10.0, "care": {}}
	for d in 10:
		S.fake_now += D
		G.open()
	ok("  第二只来了：看第二只熟不熟，第一只不算", not G.can_add_cat() and S.d.grow.close == 0)
	S.d.cats.b.love = 100.0
	for d in 6:
		S.fake_now += D
		G.open()
	ok("  第三只要久一点：第二只熟了 6 天还不行", not G.can_add_cat())
	for d in 1:
		S.fake_now += D
		reopen()
	ok("  第二只也熟了：第三只，木边大盆", G.can_add_cat() and G.open_for("box3") and not G.open_for("box4"))
	_have(5)
	for d in 30:
		S.fake_now += D
		G.open()
	ok("  最多 5 只", not G.can_add_cat() and S.d.grow.room == 5 and G.box_ahead().is_empty())
	at(20)
	S.d.own.box = 3
	S.d.own.litter = 3
	S.d.cats = {"a": {"body": "mid", "love": 10.0}}
	G.open()
	ok("  旧存档已经升过的盆：留着", S.d.own.box == 3 and S.d.own.litter == 3)
	for d in 60:
		S.fake_now += D
		G.did("clean")
	ok("  照顾规则没接上、不知道好感：玩久了还是会来", G.can_add_cat())
	S.d.grow.merge({"cats": [1, ["x"], [NAN, NAN]], "room": 99, "close": "x", "close_day": "2099-01-01", "drops": -4}, true)
	G.open()
	ok("  坏掉的存档不会坏", S.d.grow.room == 5 and S.d.grow.close == 0 and S.d.grow.drops == 0 and S.d.grow.cats.size() == 1)
	ok("  没有字提到好感", not "好感" in str(GrowTable.BOX_MORE) and not "熟" in str(GrowTable.BOX_MORE))

func _have(n: int) -> void:
	S.d.cats = {}
	for i in n:
		S.d.cats["c%d" % i] = {"body": "mid", "love": i * 20.0}

func late() -> void:
	fresh()
	day_all()
	ok("补做：第一天没有", G.late().is_empty())
	S.fake_now = T + D
	G.open()
	ok("补做：每天来的没有", G.late().is_empty())
	day_all()
	S.fake_now = T + 3 * D
	ok("补做：漏一天积 2 件", G.late().size() == 2)
	var x: int = S.d.grow.xp
	var lv := G.level()
	var c: int = S.d.coins
	for j: Dictionary in G.late():
		G.late_done(j.id)
	ok("补做：两件 = 一天的经验，金币一点点", S.d.grow.xp + (GrowTable.need(lv) if G.level() > lv else 0) == x + 2 * GrowTable.LATE_XP and 2 * GrowTable.LATE_XP == 20 and S.d.coins >= c + 2 * GrowTable.LATE_COINS and G.late().is_empty())
	ok("补做：做完了不能再做", G.late_done("leaves").xp == 0)
	ok("补做：跟任务不会同一种", G.jobs().size() == 3)
	day_all()
	S.fake_now = T + 30 * D
	ok("补做：漏很久最多积 6 件", G.late().size() == 6)
	var pend := ids(G.late())
	ok("补做：看得到的任务里没有同一种", not ids(G.jobs()).any(func(i: String) -> bool: return i in pend))
	G.late_done(pend[0])
	reopen()
	ok("补做：做到一半重开，剩下的还在", G.late().size() == 5)
	day_all()
	S.fake_now += D
	G.open()
	ok("补做：不会过期", G.late().size() == 5)
	at(20)
	day_all()
	S.d.grow.xp = GrowTable.NEED_LAST - 10
	S.fake_now = T + 4 * D
	lv = G.level()
	day_all()
	for j: Dictionary in G.late():
		G.late_done(j.id)
	ok("补做：一天还是最多升 1 级，多的留着", G.level() == lv + 1 and S.d.grow.xp >= 0)
	fresh()
	day_all()
	S.fake_now = T + D
	G.open()
	S.fake_now = T + 2 * D
	ok("补做：只打开、什么都没做的那天，也算漏", G.late().size() == 2)
	for i in 2:
		G.late_done(G.late()[0].id)
	S.fake_now = T - 10 * D
	G.open()
	S.fake_now = T + 2 * D
	G.open()
	ok("补做：时间调回去再调回来，同一天不会积两次", G.late().is_empty())
	fresh()
	S.fake_now = T + 9 * D
	ok("补做：从来没玩过的，不会一开始就欠", G.late().is_empty())

func shop() -> void:
	at(5, 1000)
	ok("5 级：小店有木箱、风车，加 77 样不锁的", ids(G.shop()).slice(0, 2) == ["crate", "pinwheel"] and G.shop().size() == 79)
	at(1, 5000)
	ok("1 级：打扮和植物一开始就能买，钱够就行", G.shop().size() == 77 and G.buy("crown") and G.has("crown") and G.buy("dino") and S.d.coins == 5000 - 900 - 1200)
	fresh(100)
	ok("  不锁的不算新东西，不会一开始跳出 77 样", G.news().is_empty())
	ok("想要：1 级就能标恐龙装，看得到还差多少", G.aim("dino") and G.goal().name == "恐龙装" and G.goal().short == 1100)
	S.d.coins += 150
	reopen()
	ok("  赚了就变少，重开还在", G.goal().short == 950)
	ok("  换一样就换过去，也可以不要", G.aim("crown") and G.goal().id == "crown" and G.aim("") and G.goal().is_empty())
	G.aim("crown")
	S.d.coins = 900
	ok("  买到就自动取消", G.buy("crown") and G.goal().is_empty() and not G.aim("crown"))
	at(5, 1000)
	ok("没解锁的买不到", G.why_not("cushion") == "locked" and not G.buy("cushion"))
	ok("盆、玩法、没有的东西买不到", ["box2", "fish_feed", "xx", ""].all(func(i: String) -> bool: return G.why_not(i) == "none" and not G.buy(i)))
	ok("买木箱：扣对钱", G.buy("crate") and S.d.coins == 1000 - 80 and G.has("crate"))
	ok("买第二次：不行，不扣钱", G.why_not("crate") == "have" and not G.buy("crate") and S.d.coins == 1000 - 80)
	at(5, 80 - 1)
	ok("差 1 金币：买不到，说得出差多少", G.why_not("crate") == "coins" and G.short("crate") == 1 and not G.buy("crate") and S.d.coins == 80 - 1)
	var was := JSON.stringify(S.d)
	ok("钱不够也能试摆，试摆不动存档", G.can_try("crate") and not G.can_try("cushion") and JSON.stringify(S.d) == was)
	at(6, 100)
	ok("目标：没解锁的不能选", not G.aim("tent") and G.goal().is_empty())
	ok("目标：显示还差多少", G.aim("cushion") and G.goal().short == 500 - 100 and G.goal().name == "软坐垫")
	reopen()
	ok("目标：重开还在", G.goal().get("id") == "cushion")
	S.d.coins = 600
	ok("目标：买了就自动拿掉", G.buy("cushion") and G.goal().is_empty())
	reopen()
	ok("买的东西重开还在，金币对", G.has("cushion") and S.d.coins == 600 - 500)
	at(200, 1000000)
	for it in GrowTable.LIST:
		if G.sells(it):
			G.buy(it.id)
	var all: int = GrowTable.LIST.filter(G.sells).map(GrowTable.price).reduce(func(a: int, b: int) -> int: return a + b)
	ok("全部都买得完", G.shop().all(func(it: Dictionary) -> bool: return G.has(it.id)) and S.d.coins == 1000000 - all)

func preview() -> void:
	at(5)
	var a := G.ahead(3)
	ok("预告：接下来三次解锁", a.map(func(x: Dictionary) -> int: return x.level) == [6, 8, 10] and a[0].away == 1 and a.all(func(x: Dictionary) -> bool: return x.items.all(func(it: Dictionary) -> bool: return it.at > 0)) and ids(a[0].items) == ["litter1", "cushion"])
	at(200)
	ok("预告：表走完就是空的，不会坏", G.ahead().is_empty())
	at(6)
	ok("新东西：解锁了还没看的", ids(G.news()) == ["box1", "crate", "pinwheel", "litter1", "cushion"])
	G.saw("crate")
	G.saw("tent")
	reopen()
	ok("新东西：看过的不再出现，没解锁的不能当看过", not "crate" in ids(G.news()) and not S.d.grow.seen.has("tent"))
	G.all_ready = false
	at(75, 99999)
	var named := G.shop() + G.news()
	ok("没做好的：小店和新东西都不显示", named.all(func(it: Dictionary) -> bool: return it.ready))
	at(1)
	ok("没做好的：预告不显示", G.ahead(99).all(func(x: Dictionary) -> bool: return x.items.all(func(it: Dictionary) -> bool: return it.ready)))
	at(20, 99999)
	var draft: Array = GrowTable.LIST.filter(func(it: Dictionary) -> bool: return G.sells(it) and not it.ready)
	ok("没做好的：买不到", draft.all(func(it: Dictionary) -> bool: return not G.buy(it.id)) and S.d.coins == 99999)
	G.all_ready = true
	ok("后来才做好：已经过了那一级的人马上看得到", G.open_for("cushion") and "cushion" in ids(G.news()))

func broken() -> void:
	# 旧存档：铲屎那版的，没有这一格，盆是买的
	S.fake_now = T
	S._write(S.key, JSON.stringify({"v": 1, "coins": 260, "own": {"litter": 2, "box": 3}, "cats": {"c1": {"name": "奶油", "body": "mid", "love": 44.0}}, "found": {"sock": 2}, "yard": {"x": 1}, "later": [1, 2]}))
	S.load_all()
	G.open()
	ok("旧存档：从 1 级开始，买过的盆和砂、金币都不收回", G.level() == 1 and S.d.own.box == 3 and S.d.own.litter == 2 and S.d.coins == 260)
	day_all()
	reopen()
	ok("旧存档：别人的格子没动", S.d.cats.c1.love == 44.0 and S.d.found.sock == 2 and S.d.yard.x == 1 and S.d.later.size() == 2)
	ok("旧存档：玩一天再重开，等级还在", G.level() == 3)
	S.d.grow.merge({"new_thing": 7, "own": ["from_future"]}, true)
	reopen()
	ok("以后版本加的格子和东西：留着", S.d.grow.new_thing == 7 and G.has("from_future"))
	var junk: Array = [null, 5, "abc", [], {"lv": "x"}, {"lv": -5, "xp": -1}, {"lv": NAN, "xp": INF}, {"own": {"a": 1}, "seen": 3, "goal": 8}, {"day": 4}, {"day": {"date": 9, "did": "pet", "ups": -2}}, {"login": 5, "late": "x", "upto": 3}, {"login": {"date": "zzz", "run": -3, "mends": "x", "prize": 7, "flip": "zzz", "sum": {"care": "x", "from": -4}, "n": 99, "before": []}, "late": ["xx", 4, "leaves"], "upto": "zzz"}, {"day": {"date": "zzz", "jobs": ["xx", "leaves", "leaves"], "done": 99, "last": 1}}, {"own": [1, null, "crate", "crate"], "goal": "nope"}, {"tend": 4, "frac": "x"}]
	var fine := true
	for j: Variant in junk:
		S.d = S.fresh()
		S.d.grow = j
		G.open()
		G.login()
		fine = fine and G.jobs().size() == GrowTable.JOB_SHOW
		day_all()
		var g: Dictionary = S.d.grow
		fine = fine and G.jobs().is_empty() and g.day.done == GrowTable.JOB_MAX and G.card().cell == 1 and g.day.date == S.day_of(T) and g.lv >= 1 and g.xp >= 0 and g.day.did.size() == 2 and g.own.all(func(x: Variant) -> bool: return x is String) and G.goal().is_empty() and G.ahead().size() > 0
	ok("坏掉的格子 %d 种：都不会卡死" % junk.size(), fine)
	S.d = S.fresh()
	S.d.grow = {"lv": 1e30, "xp": 1e30}
	G.open()
	ok("大到离谱的数字：换回 1 级", G.level() == 1 and S.d.grow.xp == 0)
	at(10)
	reopen()
	S._write(S.key, "{坏掉了")
	S.load_all()
	G.open()
	ok("整个存档坏掉：用上一次的，等级还在", S.broken and G.level() == 10)
