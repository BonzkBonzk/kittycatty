extends SceneTree
## 看节奏：第几天几级、多久买得到一样、最久几天没有新东西。改了 grow_table.gd 就跑一次：
##   godot4 --headless --path godot --script res://tools/grow_sim.gd
## 当作每样东西都做好了；每天晚上 9 点来，全部做完，便宜的先买。铲屎的金币用 GrowTable.POOP（合并时才放进 ShopItems）
const DAYS := 260

func run(skip: Callable, seed_: int) -> Dictionary:
	var S := GameSave
	var G := YardGrow
	seed(seed_)
	S.key = "kittycatty_grow_sim"
	S.fake_now = 1798000000
	while S.day_of(S.fake_now) == S.day_of(S.fake_now + 3 * 3600):
		S.fake_now += 60
	S.d = S.fresh()
	var out := {"lv": {}, "new": [], "buy": {}, "idle": 0, "most": 0}
	var pile := 1
	var frac := 0.0
	for day in range(1, DAYS + 1):
		if day > 1:
			pile = mini(9, pile + 6)
			S.fake_now += 86400
		if skip.call(day):
			continue
		frac += pile * GrowTable.POOP[int(S.d.own.box)]
		for i in pile:
			if randf() < 0.05:
				frac += [5, 10, 20].pick_random()
		if day == 1:
			frac += 10                                    # 开局那坨藏的
		S.d.coins += int(frac)
		frac -= int(frac)
		pile = 0
		var fresh := false
		for w in G.DOES:
			for u: Dictionary in G.did(w).ups:
				out.lv[u.level] = day
				fresh = fresh or not u.items.is_empty()
		while true:
			var left := G.shop().filter(func(it: Dictionary) -> bool: return not G.has(it.id))
			left.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return GrowTable.price(a) < GrowTable.price(b))
			if left.is_empty() or not G.buy(left[0].id):
				if left.is_empty() and day <= 170:
					out.idle += 1
					out.most = maxi(out.most, int(S.d.coins))
				break
			out.buy[left[0].name] = day
			fresh = true
		if fresh:
			out.new.append(day)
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

func _init() -> void:
	YardGrow.all_ready = true
	for who: Array in [["每天来", func(_d: int) -> bool: return false], ["每 4 天漏 1 天", func(d: int) -> bool: return d % 4 == 0], ["两天来一次", func(d: int) -> bool: return d % 2 == 0], ["第 15 天起停 7 天", func(d: int) -> bool: return d >= 15 and d < 22]]:
		var all := range(21).map(func(i: int) -> Dictionary: return run(who[1], i))
		print("\n== ", who[0])
		print("  几级在第几天：", ", ".join([3, 5, 7, 10, 20, 30, 40, 50].map(func(l: int) -> String: return "%d级 %s" % [l, all[0].lv.get(l, "还没")])))
		print("  头 7 天有新东西的天数 ", mid(all.map(func(o: Dictionary) -> int: return o.new.filter(func(d: int) -> bool: return d <= 7).size())),
			"；最久几天没新东西：头 30 天 ", mid(all.map(func(o: Dictionary) -> int: return gap(o.new, 1, 29))), "，30 到 90 天 ", mid(all.map(func(o: Dictionary) -> int: return gap(o.new, 30, 89))), "，90 到 170 天 ", mid(all.map(func(o: Dictionary) -> int: return gap(o.new, 90, 169))))
		print("  头 170 天里小店没东西可买的天数 ", mid(all.map(func(o: Dictionary) -> int: return o.idle)), "，那时最多存着 ", mid(all.map(func(o: Dictionary) -> int: return o.most)))
		if who[0] == "每天来":
			print("  第几天买到：", ", ".join(GrowTable.LIST.filter(YardGrow.sells).map(func(it: Dictionary) -> String: return "%s %d" % [it.name, mid(all.map(func(o: Dictionary) -> int: return o.buy.get(it.name, 999)))])))
	for b in 5:
		var p := 6 * GrowTable.POOP[b] + 3.5
		var i: int = GrowTable.COINS.values().reduce(func(x: int, y: int) -> int: return x + y)
		print("盆 %d：一天约 %.0f 金币，铲屎占 %d%%" % [b, p + i, 100 * p / (p + i)])
	quit()
