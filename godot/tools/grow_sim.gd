extends SceneTree
## 看节奏：第几天几级、多久买得到一样、会不会没东西可买。改了 grow_table.gd 就跑一次：
##   godot4 --headless --path godot --script res://tools/grow_sim.gd -- --all
## 当作每样东西都做好了；晚上 9 点来，便宜的先买。铲屎的金币用 GrowTable.POOP
static var days := 171
static var seeds := 5

## every = 几天来一次，或一星期里哪几天不来 [4]、[3, 5]；jobs = 每次做几个任务；补做的事都会做完
static var mends := false                                # 断了、钱够、有东西送，就补签
static var quiet := false
static var body := "mid"
static var food := true                                 # 要不要付猫粮
static var trick := false                              # 买完东西后先补猫粮、再领今天的金币，看能省多少
## 好感的简单算法，数字照 PR 23 的 care.gd：摸 2.2、玩 1.2、喂 0.5，再加盆的；吃饱撑 25 小时，之后每小时掉 0.05。play_too = 逗猫棒做好了
static var play_too := true
static var buy_box := "first"                           # first 先存钱升盆、last 装饰买光才升、never 一直不升
static var want := ""                                   # 只存钱买这一样，买到之前不买别的，也不换盆
static var many := true
static var fun: Array = ["pet", "hide"]                 # 每次来跟猫玩什么，--nofun 只照顾、--grind 全部一直玩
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
	S.d.cats = {"c1": {"body": body, "love": 10.0, "care": {}}}
	CatBowl.empty()
	var out := {"lv": {}, "new": [], "buy": {}, "idle": 0, "most": 0, "earn": 0, "acts": 0, "visits": 0, "last": 1, "at30": [], "weeks": [], "free": 0, "mend": 0, "worth": 0, "food": 0, "gratis": 0, "lost": 0, "box": {}, "cats": [], "cat_lv": [], "net": [0]}
	var pile := {"poop": 1, "pee": 0, "lawn": 1}
	var last := 1
	var frac := 0.0
	var spent := 0
	for day in range(1, days):
		if day > 1:
			_fill(pile, day - 1, day, last, out)
			S.fake_now += 86400
		if (every is Array and (day - 1) % 7 + 1 in every) or (every is int and (day - 1) % every != 0):
			continue
		out.visits += 1
		for id: String in S.d.cats:
			var c: Dictionary = S.d.cats[id]
			c.love = maxf(0.0, c.love - 0.05 * maxf(0.0, (day - last) * 24.0 - 25.0))
		last = day
		out.acts += pile.poop + pile.pee + 4                              # 摸、喂、玩、铲完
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
		frac += pile.poop * G.poop_worth("poop") + pile.pee * G.poop_worth("pee") + (10 if day == 1 else 0)
		for i in pile.poop + pile.pee:
			if randf() < 0.05:
				frac += [5, 10, 20].pick_random()
		S.d.coins += int(frac)
		frac -= int(frac)
		pile = {"poop": 0, "pee": 0, "lawn": 0}
		G.tend(good, [{"fed": good, "fit": good and body == "mid"}])
		for id: String in S.d.cats:
			S.d.cats[id].love = minf(100.0, S.d.cats[id].love + 2.7 + (1.2 if play_too else 0.0) + ShopItems.BOX_LOVE[int(S.d.own.box)])
		if many and G.can_add_cat():
			S.d.cats["c%d" % (S.d.cats.size() + 1)] = {"body": body, "love": 10.0, "care": {}}
			out.cats.append(day)
			out.cat_lv.append(G.level())
		var got := []
		for w: String in GrowTable.CARE:
			got.append(G.did(w))
		for w: String in fun:
			got.append(G.played(w))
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
		if want != "" and not G.has(want):
			if G.buy(want):
				out.buy[want] = day
				break
			continue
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

## 从第 from 天到第 to 天，猫上的厕所一坨一坨放进去；last = 上次哪一天清理完
func _fill(pile: Dictionary, from: int, to: int, last: int, out := {}) -> void:
	var rate := YardGrow.poop_day()
	for i in range(int(from * rate), int(to * rate)):
		var love: float = GameSave.d.cats.values()[-1].love
		var got := YardGrow.drop(pile.poop + pile.pee, pile.lawn, (i + 1) / rate - last, love)
		if got.where == "":
			if not out.is_empty():
				out.lost += 1
			continue
		pile[got.kind] += 1
		pile.lawn += 1 if got.where == "lawn" else 0

## 没来几天，草坪上几坨
func lawns() -> void:
	GameSave.key = "kittycatty_grow_sim"
	GameSave.d = GameSave.fresh()
	YardGrow.open()
	print("草坪上几坨（全部几坨）。猫很熟，所以只有盆满了才会拉到草坪")
	for one in [true, false]:
		for box in range(1, 5):
			GameSave.d.own.box = box
			var n: int = 1 if one else [0, 1, 2, 3, 5][box]
			GameSave.d.cats = {}
			for i in n:
				GameSave.d.cats["c%d" % i] = {"body": "mid", "love": 100.0, "care": {}}
			var row := []
			for missed in [0, 1, 2, 3, 7]:
				var lawn := 0.0
				var all := 0.0
				for start in 30:                                       # 从不同的日子开始，取平均
					var pile := {"poop": 0, "pee": 0, "lawn": 0}
					_fill(pile, start, start + missed + 1, start)
					lawn += pile.lawn / 30.0
					all += (pile.poop + pile.pee) / 30.0
				row.append("漏 %d 天 %.1f（%.0f）" % [missed, lawn, all])
			print("  ", ["", "旧纸箱", "塑料盆", "木边大盆", "猫厕所"][box], "，", n, " 只猫：", "，".join(row))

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
	print("  第 2 只起第几天来：%s，那时几级：%s" % [all[0].cats, all[0].cat_lv])
	print("  大便放不下、没出现的共 %d 坨；换盆第几天：%s" % [all[0].lost, all[0].box])
	print("  来了却没东西可买 %d 次，那时最多存着 %d" % [m.call(func(o: Dictionary) -> int: return o.idle), m.call(func(o: Dictionary) -> int: return o.most)])
	var small := GrowTable.LIST.filter(func(it: Dictionary) -> bool: return it.kind == "deco")
	var total: int = small.map(GrowTable.price).reduce(func(x: int, y: int) -> int: return x + y)
	print("  签满 %d 张卡，拿到装饰 %d 样（其他张是 %d 金币），值 %d；装饰共 %d 样，值 %d，送的占 %d%%" % [all[0].weeks.size(), all[0].free, GrowTable.LOGIN_NONE, all[0].worth, small.size(), total, 100 * all[0].worth / total])
	if every is Array or every > 1:
		print("  补签花了 %d，花完剩下能买东西的（连免费拿的）一天 %.0f" % [all[0].mend, (coin - all[0].mend + all[0].worth) / float(days - 1)])
	if every is int and every == 1 and not quiet:
		for part: Array in [["头 4 张卡", 0, 4], ["第 8 到 11 张", 7, 11], ["第 20 到 23 张", 19, 23]]:
			var w: Array = all[0].weeks.slice(part[1], part[2])
			print("  签满一张卡平均赚（", part[0], "）：", ", ".join([["共", "total"], ["签到", "login"], ["铲屎", "scoop"], ["任务", "jobs"], ["升级送", "level"]].map(func(k: Array) -> String: return "%s %d" % [k[0], w.reduce(func(x: int, o: Dictionary) -> int: return x + o[k[1]], 0) / maxi(1, w.size())])))
		print("  猫会用的（几级解锁、多少钱、照那时候赚的扣掉猫粮要存几天）：", ", ".join(GrowTable.LIST.filter(func(it: Dictionary) -> bool: return it.get("act", false) and all[0].lv.has(it.at)).map(func(it: Dictionary) -> String:
			var d: int = clampi(all[0].lv[it.at], 8, days - 15)
			return "%s %d级 %d %.1f天" % [it.name, it.at, GrowTable.price(it), GrowTable.price(it) / (float(all[0].net[d + 14] - all[0].net[maxi(1, d - 7)]) / (d + 14 - maxi(1, d - 7)))])))
		print("  买光：第 ", all[0].buy.values().max() if GrowTable.LIST.filter(YardGrow.sells).size() == all[0].buy.size() else "还没", " 天；共拿到 ", all[0].buy.size(), " 样")
		print("  第几天买到：", ", ".join(GrowTable.LIST.filter(YardGrow.sells).map(func(it: Dictionary) -> String: return "%s %s" % [it.name, str(m.call(func(o: Dictionary) -> int: return o.buy.get(it.name, 0))).replace("0", "还没") if m.call(func(o: Dictionary) -> int: return o.buy.get(it.name, 0)) == 0 else str(m.call(func(o: Dictionary) -> int: return o.buy.get(it.name, 0)))])))

## 参数：--long 看 800 天  --want 只存一样几天买到  --act 第 7 天连 500 的也送  --all 也看隔几天来的
##       --quick 每种只跑一次  --nofun 不跟猫玩  --grind 什么都一直玩
##       --bad 猫照顾不好  --one 一直只有 1 只猫  --noplay 逗猫棒还没做好  --boxlast 先买装饰后升盆  --boxnever 一直不升盆  --boxauto 盆自动换  --lawn 没来几天草坪上几坨  --three 只看做 3 个任务的  --fat 胖猫  --nofood 不付猫粮  --trick 先补猫粮再领金币  --only6 只看做满任务  --mend 补签划不划算（一天 3 个任务）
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
		GrowTable.LOGIN_GIFT = [300, 500]
	if "--long" in arg:
		days = 801
		seeds = 1
	if "--quick" in arg:
		seeds = 1
	good = not "--bad" in arg
	if "--nofun" in arg:
		fun = []
	if "--grind" in arg:
		for i in 10:
			fun.append_array(GrowTable.PLAY.keys())
	body = "fat" if "--fat" in arg else "mid"
	GrowTable.BOX_BUY = not "--boxauto" in arg
	buy_box = "last" if "--boxlast" in arg else ("never" if "--boxnever" in arg else "first")
	play_too = not "--noplay" in arg
	many = not "--one" in arg
	food = not "--nofood" in arg
	trick = "--trick" in arg
	if "--lawn" in arg:
		lawns()
		quit()
		return
	if "--mend" in arg:
		compare()
		quit()
		return
	if "--want" in arg:                                   # 从第一天起只存一样，第几天买到
		for id: String in ["crown", "dino", "autumn"]:
			want = id
			var row := []
			for who: Array in [["每天来不做任务", 1, 0], ["每天来做满任务", 1, GrowTable.JOB_MAX], ["两天一次做满任务", 2, GrowTable.JOB_MAX]]:
				row.append("%s 第 %d 天" % [who[0], mid(range(seeds).map(func(i: int) -> int: return run(who[1], who[2], i).buy.get(want, 0)))])
			print(YardGrow.item(id).name, " ", GrowTable.price(YardGrow.item(id)), "：", "，".join(row))
		quit()
		return
	if "--three" in arg:
		show("每天来，做满任务", 1, GrowTable.JOB_MAX)
		show("两天来一次，做满任务", 2, GrowTable.JOB_MAX)
		quit()
		return
	if not "--only6" in arg:
		show("每天来，不做任务", 1, 0)
	show("每天来，做满任务", 1, GrowTable.JOB_MAX)
	if "--all" in arg:
		show("两天来一次，做满", 2, GrowTable.JOB_MAX)
		show("三天来一次，做满", 3, GrowTable.JOB_MAX)
		show("一星期来一次，做满", 7, GrowTable.JOB_MAX)
		mends = true
		show("两天来一次，做满，会补签", 2, GrowTable.JOB_MAX)
		show("三天来一次，做满，会补签", 3, GrowTable.JOB_MAX)
	quit()
