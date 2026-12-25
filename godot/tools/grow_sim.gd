extends SceneTree
## 看节奏：第几天几级、多久买得到一样、会不会没东西可买。改了 grow_table.gd 就跑一次：
##   godot4 --headless --path godot --script res://tools/grow_sim.gd
## 当作每样东西都做好了；晚上 9 点来，便宜的先买。铲屎的金币用 GrowTable.POOP（合并时才放进 ShopItems）
const DAYS := 171
const SEEDS := 5
const EARLY := {"lamp": 28, "umbrella": 33, "cat_grass": 38, "bowl": 43, "wand": 48}      # 试试看：这 5 件提早

## every = 几天来一次；jobs = 每次做几个任务；补做的事都会做完
func run(every: int, jobs: int, seed_: int) -> Dictionary:
	var S := GameSave
	var G := YardGrow
	seed(seed_)
	S.key = "kittycatty_grow_sim"
	S.fake_now = 1798000000
	while S.day_of(S.fake_now) == S.day_of(S.fake_now + 3 * 3600):
		S.fake_now += 60
	S.d = S.fresh()
	var out := {"lv": {}, "new": [], "buy": {}, "wait": {"plain": [], "act": []}, "idle": 0, "most": 0, "earn": 0, "acts": 0, "visits": 0, "last": 1}
	var pile := 1
	var frac := 0.0
	var spent := 0
	var bought := 1                                       # 上一次买东西是第几天
	for day in range(1, DAYS):
		if day > 1:
			pile = mini(9, pile + 6)
			S.fake_now += 86400
		if (day - 1) % every != 0:
			continue
		out.visits += 1
		out.acts += pile + G.DOES.size()
		G.login()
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
		var fresh := false
		for r: Dictionary in got:
			for u: Dictionary in r.ups:
				out.lv[u.level] = day
				fresh = fresh or not u.items.is_empty()
		out.earn = int(S.d.coins) + spent
		while true:
			var left := G.shop().filter(func(it: Dictionary) -> bool: return not G.has(it.id))
			left.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return GrowTable.price(a) < GrowTable.price(b))
			if left.is_empty():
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

func gap(days: Array, from: int, to: int) -> int:
	var most := 0
	for i in range(1, days.size()):
		if days[i] > from and days[i - 1] <= to:
			most = maxi(most, days[i] - days[i - 1])
	return most

func mid(list: Array) -> int:
	list.sort()
	return int(list[list.size() / 2]) if not list.is_empty() else 0

func show(title: String, every: int, jobs: int) -> void:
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
	if every == 1:
		print("  第几天买到：", ", ".join(GrowTable.LIST.filter(YardGrow.sells).map(func(it: Dictionary) -> String: return "%s %s" % [it.name, str(m.call(func(o: Dictionary) -> int: return o.buy.get(it.name, 0))).replace("0", "还没") if m.call(func(o: Dictionary) -> int: return o.buy.get(it.name, 0)) == 0 else str(m.call(func(o: Dictionary) -> int: return o.buy.get(it.name, 0)))])))

func _init() -> void:
	YardGrow.all_ready = true
	for t: Array in [["每天来，不做任务", 1, 0], ["每天来，做 3 个任务", 1, 3], ["每天来，做满 6 个任务", 1, 6], ["两天来一次，做满", 2, 6], ["三天来一次，做满", 3, 6], ["一星期来一次，做满", 7, 6]]:
		show(t[0], t[1], t[2])
	for it in GrowTable.LIST:
		it.at = EARLY.get(it.id, it.at)
	show("5 件提早：每天来，不做任务", 1, 0)
	show("5 件提早：每天来，做满 6 个任务", 1, 6)
	quit()
