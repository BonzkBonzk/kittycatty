extends SceneTree
## 看节奏：第几天几级、多久买得到一样、会不会没东西可买。改了 grow_table.gd 就跑一次：
##   godot4 --headless --path godot --script res://tools/grow_sim.gd -- --all
## 当作每样东西都做好了；晚上 9 点来，便宜的先买。铲屎的金币用 GrowTable.POOP（合并时才放进 ShopItems）
static var days := 171
static var seeds := 5

## every = 几天来一次，或一星期里哪几天不来 [4]、[3, 5]；jobs = 每次做几个任务；补做的事都会做完
static var mends := false                                # 断了、钱够、有东西送，就补签
static var quiet := false
static var body := "mid"
static var food := true                                 # 要不要付猫粮
static var trick := false                              # 买完东西后先补猫粮、再领今天的金币，看能省多少
## 假设第几级有几只猫（设计没写什么时候来第几只，只说能专心照顾 1 到 3 只）
const CATS := {20: 2, 35: 3, 50: 4, 65: 5}
static var buy_box := "first"                           # first 先存钱升盆、last 装饰买光才升、never 一直不升
static var many := true
static var good := true                                 # 猫照顾得好不好（吃饱、干净、体型适中）

func run(every: Variant, jobs: int, seed_: int) -> Dictionary:
	var S := GameSave
	var G := YardGrow
	seed(seed_)
	S.key = "kittycatty_grow_sim"
	S.fake_now = 1798000000
	while S.day_of(S.fake_now) == S.day_of(S.fake_now + 3 * 3600):
		S.fake_now += 60
	S.d = S.fresh()
	S.d.cats = {"c1": {"body": body}}
	CatBowl.empty()
	var out := {"lv": {}, "new": [], "buy": {}, "idle": 0, "most": 0, "earn": 0, "acts": 0, "visits": 0, "last": 1, "at30": [], "weeks": [], "free": 0, "mend": 0, "worth": 0, "food": 0, "gratis": 0, "lost": 0, "box": {}, "net": [0]}
	var pile := 1
	var left_over := 0.0
	var frac := 0.0
	var spent := 0
	for day in range(1, days):
		if day > 1:
			left_over += G.poop_day()
			var more := int(left_over)
			left_over -= more
			out.lost += maxi(0, pile + more - G.poop_most())
			pile = mini(G.poop_most(), pile + more)
			S.fake_now += 86400
		if (every is Array and (day - 1) % 7 + 1 in every) or (every is int and (day - 1) % every != 0):
			continue
		out.visits += 1
		if many:
			for from: int in CATS:
				if G.level() >= from:
					for i in range(S.d.cats.size(), CATS[from]):
						S.d.cats["c%d" % (i + 1)] = {"body": body}
		out.acts += pile + 4                              # 摸、喂、玩、铲完
		var fresh := false
		if trick:
			spent += _feed(out)
		var sign := G.login()
		if not sign.ask.is_empty():
			if mends and sign.ask.can and not sign.ask.item.is_empty():
				var price: int = sign.ask.price
				sign = G.mend(price)
				spent += price
				out.mend += price
			else:
				sign = G.restart()
		if not sign.item.is_empty():
			out.buy[sign.item.name] = day
			out.free += 1
			out.worth += GrowTable.price(sign.item)
			fresh = true
		frac += pile * G.poop_worth() + (10 if day == 1 else 0)
		for i in pile:
			if randf() < 0.05:
				frac += [5, 10, 20].pick_random()
		S.d.coins += int(frac)
		frac -= int(frac)
		pile = 0
		G.tend(good, [{"fed": good, "fit": good and body == "mid"}])
		var got := []
		for w in G.DOES:
			got.append(G.did(w))
		for j: Dictionary in G.late():
			got.append(G.late_done(j.id))
			out.acts += 1
		for i in jobs:
			if not G.jobs().is_empty():
				got.append(G.job_done(G.jobs()[0].id))
				out.acts += 1
		for r: Dictionary in got:
			for u: Dictionary in r.ups:
				out.lv[u.level] = day
				fresh = fresh or not u.items.is_empty()
		if not trick:
			spent += _feed(out)
		out.earn = int(S.d.coins) + spent
		out.net.resize(day + 1)
		out.net[day] = out.earn - out.food
		if G.card().full:
			out.weeks.append(G.week())
		if day <= 30 * 5:
			out.at30 = [out.earn, out.mend, out.free, out.worth]
		var next := G.box_next()
		if buy_box == "first" or (buy_box == "last" and G.shop().all(func(it: Dictionary) -> bool: return G.has(it.id))):
			if G.buy_box():
				spent += next.price
				out.box[next.name] = day
		var gift: String = G.card().item.get("id", "") if every is Array or every < 7 else ""      # 会送的那样就不买
		while buy_box != "first" or G.box_next().is_empty():          # 先升盆的人，换到盆之前不买装饰
			var left := G.shop().filter(func(it: Dictionary) -> bool: return not G.has(it.id) and it.id != gift)
			left.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return _order(a) < _order(b))
			if left.is_empty() and gift == "":
				out.idle += 1
				out.most = maxi(out.most, int(S.d.coins))
			if left.is_empty() or not G.buy(left[0].id):
				break
			spent += GrowTable.price(left[0])
			out.buy[left[0].name] = day
			fresh = true
		if fresh:
			out.new.append(day)
	out.last = G.level()
	return out

func _feed(out: Dictionary) -> int:
	if not food or not CatBowl.empty():
		return 0
	var paid: int = CatBowl.fill(CatBowl.price()).coins
	out.food += paid
	out.gratis += 1 if paid == 0 else 0
	return paid

func _order(it: Dictionary) -> int:
	return GrowTable.price(it)

func gap(days: Array, from: int, to: int) -> int:
	var most := 0
	for i in range(1, days.size()):
		if days[i] > from and days[i - 1] <= to:
			most = maxi(most, days[i] - days[i - 1])
	return most

func mid(list: Array) -> int:
	list.sort()
	return int(list[list.size() / 2]) if not list.is_empty() else 0

func show(title: String, every: Variant, jobs: int) -> void:
	var all := range(seeds).map(func(i: int) -> Dictionary: return run(every, jobs, i))
	var m := func(f: Callable) -> int: return mid(all.map(f))
	var visits: int = all[0].visits
	var coin: int = m.call(func(o: Dictionary) -> int: return o.earn)
	var a := float(coin) / float(days - 1)
	print("\n== ", title)
	print("  级数（第几天）：", ", ".join([5, 7, 10, 20, 30, 50].map(func(l: int) -> String: return "%d级 %s" % [l, all[0].lv.get(l, "还没")])), "；最后 ", all[0].last, " 级")
	print("  全部共赚 %d，平均一天 %.0f，每次来 %.0f；存 300 要 %.1f 天，存 500 要 %.1f 天" % [coin, a, float(coin) / visits, 300 / a, 500 / a])
	print("  猫粮共 %d，一个月 %.0f，占赚的 %.0f%%；免费补了 %d 次；扣掉之后存 300 要 %.1f 天，存 500 要 %.1f 天" % [all[0].food, 30.0 * all[0].food / (days - 1), 100.0 * all[0].food / coin, all[0].gratis, 300 / (a - float(all[0].food) / (days - 1)), 500 / (a - float(all[0].food) / (days - 1))])
	print("  每次来约 %.0f 个操作，全部共 %d 个" % [float(all[0].acts) / visits, all[0].acts])
	print("  头 7 天有新东西 %d 天；最久几天没新东西：头 30 天 %d，30 到 90 天 %d，90 天以后 %d" % [m.call(func(o: Dictionary) -> int: return o.new.filter(func(d: int) -> bool: return d <= 7).size()), m.call(func(o: Dictionary) -> int: return gap(o.new, 1, 29)), m.call(func(o: Dictionary) -> int: return gap(o.new, 30, 89)), m.call(func(o: Dictionary) -> int: return gap(o.new, 90, 169))])
	print("  大便放不下、没出现的共 %d 坨；换盆第几天：%s" % [all[0].lost, all[0].box])
	print("  来了却没东西可买 %d 次，那时最多存着 %d" % [m.call(func(o: Dictionary) -> int: return o.idle), m.call(func(o: Dictionary) -> int: return o.most)])
	var small := GrowTable.LIST.filter(func(it: Dictionary) -> bool: return it.kind == "deco" and it.at <= 50)
	var total: int = small.map(GrowTable.price).reduce(func(x: int, y: int) -> int: return x + y)
	print("  签满 %d 张卡，拿到装饰 %d 样（其他张是 %d 金币），值 %d；50 级前的装饰共 %d 样，值 %d，送的占 %d%%" % [all[0].weeks.size(), all[0].free, GrowTable.LOGIN_NONE, all[0].worth, small.size(), total, 100 * all[0].worth / total])
	if every is Array or every > 1:
		print("  补签花了 %d，花完剩下能买东西的（连免费拿的）一天 %.0f" % [all[0].mend, (coin - all[0].mend + all[0].worth) / float(days - 1)])
	if every is int and every == 1 and not quiet:
		for part: Array in [["头 4 张卡", 0, 4], ["第 8 到 11 张", 7, 11], ["第 20 到 23 张", 19, 23]]:
			var w: Array = all[0].weeks.slice(part[1], part[2])
			print("  签满一张卡平均赚（", part[0], "）：", ", ".join([["共", "total"], ["签到", "login"], ["铲屎", "scoop"], ["任务", "jobs"], ["升级送", "level"]].map(func(k: Array) -> String: return "%s %d" % [k[0], w.reduce(func(x: int, o: Dictionary) -> int: return x + o[k[1]], 0) / maxi(1, w.size())])))
		print("  猫会用的（几级解锁、多少钱、照那时候赚的扣掉猫粮要存几天）：", ", ".join(GrowTable.LIST.filter(func(it: Dictionary) -> bool: return it.get("tier", "") == "act" and all[0].lv.has(it.at)).map(func(it: Dictionary) -> String:
			var d: int = clampi(all[0].lv[it.at], 8, days - 15)
			return "%s %d级 %d %.1f天" % [it.name, it.at, GrowTable.price(it), GrowTable.price(it) / (float(all[0].net[d + 14] - all[0].net[maxi(1, d - 7)]) / (d + 14 - maxi(1, d - 7)))])))
		print("  买光：第 ", all[0].buy.values().max() if GrowTable.LIST.filter(YardGrow.sells).size() == all[0].buy.size() else "还没", " 天；共拿到 ", all[0].buy.size(), " 样")
		print("  第几天买到：", ", ".join(GrowTable.LIST.filter(YardGrow.sells).map(func(it: Dictionary) -> String: return "%s %s" % [it.name, str(m.call(func(o: Dictionary) -> int: return o.buy.get(it.name, 0))).replace("0", "还没") if m.call(func(o: Dictionary) -> int: return o.buy.get(it.name, 0)) == 0 else str(m.call(func(o: Dictionary) -> int: return o.buy.get(it.name, 0)))])))

## 参数：--long 看 450 天  --act 第 7 天送连互动档  --all 也看隔几天来的
##       --bad 猫照顾不好  --one 一直只有 1 只猫  --boxlast 先买装饰后升盆  --boxnever 一直不升盆  --boxauto 盆自动换  --fat 胖猫  --nofood 不付猫粮  --trick 先补猫粮再领金币  --only6 只看做满任务  --mend 补签划不划算（一天 3 个任务）
## 补签划不划算：平均一个月（头 5 个月）
func compare() -> void:
	quiet = true
	for jobs in [6 if "--only6" in OS.get_cmdline_user_args() else 3]:
		print("\n第 7 天送 ", GrowTable.LOGIN_GIFT, "，一天做 ", jobs, " 个任务")
		for who: Array in [["每天来", 1, false], ["漏 1 天，不补", [4], false], ["漏 1 天，补", [4], true], ["漏 2 天，不补", [3, 5], false], ["漏 2 天，补", [3, 5], true], ["漏第 7 天", [7], true], ["漏 3 天", [2, 4, 6], true]]:
			mends = who[2]
			var all := range(3).map(func(i: int) -> Dictionary: return run(who[1], jobs, i))
			var m: Array = range(4).map(func(i: int) -> float: return mid(all.map(func(o: Dictionary) -> int: return o.at30[i])) / 5.0)
			print("  %s：一个月赚 %.0f，补签花 %.0f，剩 %.0f；免费拿 %.1f 样（值 %.0f）；合起来 %.0f" % [who[0], m[0], m[1], m[0] - m[1], m[2], m[3], m[0] - m[1] + m[3]])

func _init() -> void:
	YardGrow.all_ready = true
	var arg := OS.get_cmdline_user_args()
	if "--act" in arg:
		GrowTable.LOGIN_GIFT = ["first", "plain", "act"]
	if "--long" in arg:
		days = 451
		seeds = 1
	good = not "--bad" in arg
	body = "fat" if "--fat" in arg else "mid"
	GrowTable.BOX_BUY = not "--boxauto" in arg
	buy_box = "last" if "--boxlast" in arg else ("never" if "--boxnever" in arg else "first")
	many = not "--one" in arg
	food = not "--nofood" in arg
	trick = "--trick" in arg
	if "--mend" in arg:
		compare()
		quit()
		return
	if not "--only6" in arg:
		show("每天来，不做任务", 1, 0)
		show("每天来，做 3 个任务", 1, 3)
	show("每天来，做满 6 个任务", 1, 6)
	if "--all" in arg:
		show("两天来一次，做满", 2, 6)
		show("三天来一次，做满", 3, 6)
		show("一星期来一次，做满", 7, 6)
		mends = true
		show("两天来一次，做满，会补签", 2, 6)
		show("三天来一次，做满，会补签", 3, 6)
	quit()
