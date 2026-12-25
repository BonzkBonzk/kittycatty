extends SceneTree
## 看节奏：第几天几级、多久买得到一样、会不会没东西可买。改了 grow_table.gd 就跑一次：
##   godot4 --headless --path godot --script res://tools/grow_sim.gd -- --all
## 当作每样东西都做好了；晚上 9 点来，便宜的先买。铲屎的金币用 GrowTable.POOP（合并时才放进 ShopItems）
const DAYS := 171
const SEEDS := 5
const EARLY := {"lamp": 28, "umbrella": 33, "cat_grass": 38, "bowl": 43, "wand": 48}      # 试试看：这 5 件提早

## every = 几天来一次，或一星期里哪几天不来 [4]、[3, 5]；jobs = 每次做几个任务；补做的事都会做完
static var mends := false                                # 断了、钱够、有东西送，就补签
static var quiet := false

func run(every: Variant, jobs: int, seed_: int) -> Dictionary:
	var S := GameSave
	var G := YardGrow
	seed(seed_)
	S.key = "kittycatty_grow_sim"
	S.fake_now = 1798000000
	while S.day_of(S.fake_now) == S.day_of(S.fake_now + 3 * 3600):
		S.fake_now += 60
	S.d = S.fresh()
	var out := {"lv": {}, "new": [], "buy": {}, "idle": 0, "most": 0, "earn": 0, "acts": 0, "visits": 0, "last": 1, "at30": [], "weeks": [], "free": 0, "mend": 0, "worth": 0}
	var pile := 1
	var frac := 0.0
	var spent := 0
	for day in range(1, DAYS):
		if day > 1:
			pile = mini(9, pile + 6)
			S.fake_now += 86400
		if (every is Array and (day - 1) % 7 + 1 in every) or (every is int and (day - 1) % every != 0):
			continue
		out.visits += 1
		out.acts += pile + G.DOES.size()
		var fresh := false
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
		frac += pile * GrowTable.POOP[int(S.d.own.box)] + (10 if day == 1 else 0)
		for i in pile:
			if randf() < 0.05:
				frac += [5, 10, 20].pick_random()
		S.d.coins += int(frac)
		frac -= int(frac)
		pile = 0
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
		out.earn = int(S.d.coins) + spent
		if G.card().full:
			out.weeks.append(G.week())
		if day <= 30 * 5:
			out.at30 = [out.earn, out.mend, out.free, out.worth]
		var gift: String = G.card().item.get("id", "") if every is Array or every < 7 else ""      # 会送的那样就不买
		while true:
			var left := G.shop().filter(func(it: Dictionary) -> bool: return not G.has(it.id) and (not it.has("of") or G.has(it.of)) and it.id != gift)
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
	var all := range(SEEDS).map(func(i: int) -> Dictionary: return run(every, jobs, i))
	var m := func(f: Callable) -> int: return mid(all.map(f))
	var visits: int = all[0].visits
	var coin: int = m.call(func(o: Dictionary) -> int: return o.earn)
	var a := float(coin) / 170.0
	print("\n== ", title)
	print("  级数（第几天）：", ", ".join([5, 7, 10, 20, 30, 50].map(func(l: int) -> String: return "%d级 %s" % [l, all[0].lv.get(l, "还没")])), "；第 170 天 ", all[0].last, " 级")
	print("  170 天共赚 %d，平均一天 %.0f，每次来 %.0f；存 300 要 %.1f 天，存 500 要 %.1f 天" % [coin, a, float(coin) / visits, 300 / a, 500 / a])
	print("  每次来约 %.0f 个操作，170 天共 %d 个" % [float(all[0].acts) / visits, all[0].acts])
	print("  头 7 天有新东西 %d 天；最久几天没新东西：头 30 天 %d，30 到 90 天 %d，90 到 170 天 %d" % [m.call(func(o: Dictionary) -> int: return o.new.filter(func(d: int) -> bool: return d <= 7).size()), m.call(func(o: Dictionary) -> int: return gap(o.new, 1, 29)), m.call(func(o: Dictionary) -> int: return gap(o.new, 30, 89)), m.call(func(o: Dictionary) -> int: return gap(o.new, 90, 169))])
	print("  来了却没东西可买 %d 次，那时最多存着 %d" % [m.call(func(o: Dictionary) -> int: return o.idle), m.call(func(o: Dictionary) -> int: return o.most)])
	var small := GrowTable.LIST.filter(func(it: Dictionary) -> bool: return it.kind == "deco" and it.at <= 50 and not it.has("of"))
	var total: int = small.map(GrowTable.price).reduce(func(x: int, y: int) -> int: return x + y)
	print("  签满 %d 张卡，拿到装饰 %d 样（其他张是 %d 金币），值 %d；50 级前的装饰共 %d 样，值 %d，送的占 %d%%" % [all[0].weeks.size(), all[0].free, GrowTable.LOGIN_NONE, all[0].worth, small.size(), total, 100 * all[0].worth / total])
	if every is Array or every > 1:
		print("  补签花了 %d，花完剩下能买东西的（连免费拿的）一天 %.0f" % [all[0].mend, (coin - all[0].mend + all[0].worth) / 170.0])
	if every is int and every == 1 and not quiet:
		for part: Array in [["头 4 张卡", 0, 4], ["第 8 到 11 张", 7, 11], ["第 20 到 23 张", 19, 23]]:
			var w: Array = all[0].weeks.slice(part[1], part[2])
			print("  签满一张卡平均赚（", part[0], "）：", ", ".join([["共", "total"], ["签到", "login"], ["陪猫", "care"], ["铲屎", "scoop"], ["任务", "jobs"], ["升级送", "level"]].map(func(k: Array) -> String: return "%s %d" % [k[0], w.reduce(func(x: int, o: Dictionary) -> int: return x + o[k[1]], 0) / maxi(1, w.size())])))
		print("  第几天买到：", ", ".join(GrowTable.LIST.filter(YardGrow.sells).map(func(it: Dictionary) -> String: return "%s %s" % [it.name, str(m.call(func(o: Dictionary) -> int: return o.buy.get(it.name, 0))).replace("0", "还没") if m.call(func(o: Dictionary) -> int: return o.buy.get(it.name, 0)) == 0 else str(m.call(func(o: Dictionary) -> int: return o.buy.get(it.name, 0)))])))

## 参数：--colors 每样普通和互动装饰多 2 个颜色款（200 金币），也当礼物  --act 第 7 天送连互动档  --early 5 件提早  --all 也看隔几天来的
##       --mend 补签划不划算
## 补签划不划算：平均一个月（头 5 个月）
func compare() -> void:
	quiet = true
	for jobs in [0, 6]:
		print("\n第 7 天送 ", GrowTable.LOGIN_GIFT, "，一天做 ", jobs, " 个任务")
		for who: Array in [["每天来", 1, false], ["漏 1 天，不补", [4], false], ["漏 1 天，补", [4], true], ["漏 2 天，不补", [3, 5], false], ["漏 2 天，补", [3, 5], true], ["漏第 7 天", [7], true], ["漏 3 天", [2, 4, 6], true]]:
			mends = who[2]
			var all := range(3).map(func(i: int) -> Dictionary: return run(who[1], jobs, i))
			var m: Array = range(4).map(func(i: int) -> float: return mid(all.map(func(o: Dictionary) -> int: return o.at30[i])) / 5.0)
			print("  %s：一个月赚 %.0f，补签花 %.0f，剩 %.0f；免费拿 %.1f 样（值 %.0f）；合起来 %.0f" % [who[0], m[0], m[1], m[0] - m[1], m[2], m[3], m[0] - m[1] + m[3]])

func _init() -> void:
	YardGrow.all_ready = true
	var arg := OS.get_cmdline_user_args()
	if "--early" in arg:
		for it in GrowTable.LIST:
			it.at = EARLY.get(it.id, it.at)
	if "--act" in arg:
		GrowTable.LOGIN_GIFT = ["first", "plain", "act"]
	if "--colors" in arg:
		for it: Dictionary in GrowTable.LIST.duplicate():
			if it.kind == "deco" and it.tier != "first":
				for i in 2:
					GrowTable.LIST.append({"id": it.id + "_c%d" % i, "of": it.id, "name": it.name + "色%d" % (i + 1), "at": it.at, "kind": "deco", "tier": "color", "price": 200, "ready": true})
		GrowTable.LOGIN_GIFT.append("color")                 # 颜色款也当礼物
	if "--mend" in arg:
		compare()
		quit()
		return
	show("每天来，不做任务", 1, 0)
	show("每天来，做满 6 个任务", 1, 6)
	if "--all" in arg:
		show("每天来，做 3 个任务", 1, 3)
		show("两天来一次，做满", 2, 6)
		show("三天来一次，做满", 3, 6)
		show("一星期来一次，做满", 7, 6)
		mends = true
		show("两天来一次，做满，会补签", 2, 6)
		show("三天来一次，做满，会补签", 3, 6)
	quit()
