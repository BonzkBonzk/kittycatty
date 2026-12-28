extends SceneTree
## 庭院里的猫会不会卡住、穿过东西、瞬移：快转几个小时来查。
## godot --headless --path godot --script res://tools/check_yard.gd --fixed-fps 30
const MINUTES := 60
func _initialize() -> void:
	OS.set_environment("YARD_SAVE", "kittycatty_test_yard%s" % OS.get_environment("YARD_SEED"))
	for k in ["", "_bak", "_bad"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://%s%s.json" % [OS.get_environment("YARD_SAVE"), k]))
	var yard: Node = load("res://yard.tscn").instantiate()
	root.add_child(yard)
	await process_frame
	var cat: YardCat = yard.cat
	cat.rng.seed = maxi(1, OS.get_environment("YARD_SEED").to_int())
	seed(cat.rng.seed)
	cat.by_clock = false
	if cat.rng.seed % 2 == 0:                                              # 单数小猫，双数中猫
		GameSave.d.cats.c1.age = "adult"
		yard.dress()
	print("小猫" if cat.kitten else "中猫")
	YardGrow._open().lv = [1, 10, 20, 50, 5][(cat.rng.seed - 1) % 5]          # 大树每个大小都走一遍
	yard.tree.refresh()
	yard.keep_off()
	if OS.get_environment("YARD_FULL") != "":                              # 小店的东西全部摆出来
		for id: String in YardGoods.SPOTS:
			YardGrow._open().own.append(id)
			yard.goods.put(id)
		for i in 60:
			yard.goods.live(0.05)
		if not yard.goods._wait.is_empty():
			print("还没挡路的：", yard.goods._wait.map(func(it: Dictionary) -> String: return it.kind))
	if OS.get_environment("YARD_MOVED") != "":                             # 玩家用小铲子乱搬 80 次
		if cat.rng.seed % 2 == 0:
			GameSave.d.own.box = 1
		var some: Array = yard.items.filter(yard.mover.can)
		var n := 0
		for i in 2000:
			var it: Dictionary = some[cat.rng.randi() % some.size()]
			var to := Vector2(cat.rng.randf_range(80, yard.size.x - 80), cat.rng.randf_range(355, 900))
			if n < 80 and yard.mover.fits(it, to):
				yard.mover.shift(it, to - it.foot)
				n += 1
		yard.mover._settle()
		print("乱搬了 %d 次" % n)
	var bad := {}
	var done := {}
	var spots := {}
	var last := cat.position
	var last_now := ""
	var since := 0.0
	var longest := 0.0
	var litter_from := MINUTES * 60 * 30
	var seen := Rect2(cat.position, Vector2.ZERO)
	for i in MINUTES * 60 * 30:
		if i == MINUTES * 600:                                 # 前 20 分钟没有盆，之后有盆、草坪也有便便
			GameSave.d.own.box = 1
			GameSave.d.poop.list = []
			for n in 3:
				GameSave.add_poop("c1", GameSave.now() - 60, "poop", "lawn")
				GameSave.add_poop("c1", GameSave.now() - 60, "pee", "box")
			litter_from = i + 60 * 30                            # 给它一分钟走开
		if i % 600 == 0:
			yard.keep_off()
		if i % 30 == 0:
			yard.goods.live(1.0)
		cat.live(1.0 / 30.0)
		var now := cat.player.now
		if now != last_now:
			done[now] = done.get(now, 0) + 1
			longest = maxf(longest, since)
			since = 0.0
			if now == "sit" and not cat.hide_in.is_empty():
				spots[cat.hide_in.kind] = spots.get(cat.hide_in.kind, 0) + 1
			last_now = now
		since += 1.0 / 30.0
		var gap := cat.position - last
		if gap.length() > 3.0 or absf(gap.y) > absf(gap.x) + 0.01:
			bad["瞬移或直直往上走"] = bad.get("瞬移或直直往上走", 0) + 1
		if i > litter_from and _on_litter(yard.litter, cat.position):
			bad["踩到盆或便便"] = bad.get("踩到盆或便便", 0) + 1
		if cat.player.walking() and absf(cat.position.x - yard.tree.position.x) < yard.tree.now.half * yard.tree.size and absf(cat.position.y - yard.tree.position.y + 4.0) < 5.0:
			bad["穿过大树"] = bad.get("穿过大树", 0) + 1
		if cat.player.walking() and cat.hide_in.is_empty():
			for it in yard.items:
				if it.data.has("block") and absf(cat.position.x - it.foot.x) < it.data.block[0] and cat.position.y > it.foot.y - it.data.block[1] * 0.5 and cat.position.y < it.foot.y + (it.data.block[2] if it.data.block.size() > 2 else 0) * 0.8:
					bad["穿过 " + it.kind] = bad.get("穿过 " + it.kind, 0) + 1
		last = cat.position
		seen = seen.expand(cat.position)
	await _meals(yard, bad)
	_pets(yard, bad)
	_day(yard, bad)
	if longest > 60.0:
		bad["一个动作停了 %.0f 秒" % longest] = 1
	print("大树 %d 级" % yard.tree.level)
	print("%d 分钟：动作 %s\n躲过 %s\n走过的范围 %s，最长一个动作 %.0f 秒" % [MINUTES, done, spots, seen, longest])
	print("合格" if bad.is_empty() else "不合格 %s" % bad)
	# 刚好在喵的时候结束，声音还没收掉，引擎会当成 ERROR：先拆掉庭院，等声音停
	yard.free()
	for i in 5:
		await process_frame
		OS.delay_msec(40)
	quit(0 if bad.is_empty() else 1)

## 脚真的踩在盆里、便便上（从盆后面走过、被盆挡住一点不算）
func _on_litter(l: YardLitter, p: Vector2) -> bool:
	if l.box() > 0 and absf(p.x - l.position.x) < 60.0 + YardCat.HALF * 0.5 and p.y > l.position.y - 46.0 and p.y < l.position.y + 3.0:
		return true
	return l.list("lawn").any(func(q: Dictionary) -> bool: return absf(p.x - l.at(q).x) < 14.0 and absf(p.y - l.at(q).y) < 10.0)

## 照真实时间过一天：每个钟头看 3 分钟（时间跟着快转）。每一档熟不熟都试；中间有时候点它、喂它
func _day(yard: Node, bad: Dictionary) -> void:
	var cat: YardCat = yard.cat
	cat.by_clock = true
	var acts := {}
	var asleep := 0
	var lying := 0
	var start := GameSave.now() + 7200
	for h in 24:
		var love: float = [5.0, 25.0, 50.0, 70.0, 95.0][(h + cat.rng.seed) % 5]
		GameSave.d.cats[cat.id].love = love
		GameSave.fake_now = start + h * 3600 + cat.rng.randi_range(0, 3000)
		CatCare.open_all()
		var g := YardGrow._open()
		if h % 6 == 0:
			g.bowl = GameSave.now() - 90000
			g.meal_day = ""
			yard.food.refresh()
		yard._tell()
		if h % 4 == 1 and cat.petting():
			cat.end_pet()
		var stuck := 0.0
		for i in 180 * 30:
			if i % 30 == 0:
				GameSave.fake_now += 1
			if i == 1500 and h % 6 == 0:
				yard.food.fill(CatBowl.price())
				yard._tell()
				cat.feed(0.5)
			if i == 2700 and h % 5 == 2 and not cat.busy_eating():
				cat.come_pet()
			if i == 4200 and h % 5 == 2:
				cat.end_pet()
			cat.live(1.0 / 30.0)
			yard.food.live(1.0 / 30.0, cat)
			if i % 30 == 0:
				var r := CatRoutine.now(cat.id)
				acts[r.act] = acts.get(r.act, 0) + 1
				asleep += int(r.asleep)
				var down: bool = cat.player.act is LieAction or cat.player.now in ["doze", "walk_tired"]
				lying += int(down)
				stuck = stuck + 1.0 if r.asleep != (cat.player.act is LieAction or cat.player.now == "doze") and r.act != "sun" and r.act != "nod" and r.act != "goodnight" and not cat.busy_eating() else 0.0
				if stuck > 110.0:                         # 走去睡觉的地方可以很慢
					bad["作息说%s，猫在 %s %s，计划 %s" % [r.act, cat.player.now, cat.position.round(), cat.plan]] = 1
					stuck = -999.0
				if r.asleep and cat.player.act is LieAction and cat._covered(cat.position):
					bad["睡在看不到的地方 %s" % cat.position.round()] = 1
			if not Rect2(-60, 300, yard.size.x + 120, 660).has_point(cat.position):
				bad["走出庭院"] = 1
	print("照时间过一天：%s，该睡 %d 秒，躺或打瞌睡 %d 秒" % [acts, asleep, lying])

## 点它 60 次：随便什么时候点，都要停下来、坐好、给摸；不摸了要自己走开。中间也试一下还没坐好就按返回
func _pets(yard: Node, bad: Dictionary) -> void:
	var cat: YardCat = yard.cat
	var slow := 0.0
	var while_ := {}
	for n in 60:
		for i in cat.rng.randi_range(0, 90 * 30):
			cat.live(1.0 / 30.0)
		if cat.busy_eating():
			continue
		while_[cat.player.now] = while_.get(cat.player.now, 0) + 1
		var was := "%s 躲%s" % [cat.player.now, cat.hide_in.get("kind", "")]
		cat.come_pet()
		if n % 5 == 4:
			for i in cat.rng.randi_range(0, 90):
				cat.live(1.0 / 30.0)
			cat.end_pet()
			continue
		var t := 0.0
		while t < 60.0 and not cat.petting():
			cat.live(1.0 / 30.0)
			t += 1.0 / 30.0
		if t > slow:
			slow = t
			while_.slow = was
		if not cat.petting():
			bad["点了不来给摸，那时在 %s %s" % [cat.player.now, cat.position.round()]] = 1
		elif not cat.hide_in.is_empty():
			bad["躲在东西后面给摸"] = 1
		yard.pet.live(1.0 / 30.0)
		cat.end_pet()
		for i in 300:
			cat.live(1.0 / 30.0)
		if cat.petting():
			bad["不摸了还停在那里"] = 1
	print("点了 60 次，那时在做：%s；最久等 %.0f 秒坐好" % [while_, slow])

## 喂 60 次：随便什么时候叫（走着、坐着、躲着、打瞌睡、睡着），都要走得到、坐得准、吃得完、吃完走得开
func _meals(yard: Node, bad: Dictionary) -> void:
	var cat: YardCat = yard.cat
	var slow := 0.0
	var near := 0.0
	var sides := {}
	var while_ := {}
	GameSave.fake_now = GameSave.now()
	for n in 60:
		GameSave.fake_now += 90000
		for i in cat.rng.randi_range(0, 90 * 30):
			cat.live(1.0 / 30.0)
		var g := YardGrow._open()
		g.bowl = GameSave.now() - 90000                    # 空了、昨天加的
		g.meal_day = ""
		yard.food.refresh()
		if not CatBowl.empty() or not yard.food.fill(CatBowl.price()).ok:
			bad["盆空了却加不了"] = 1
		while_[cat.player.now] = while_.get(cat.player.now, 0) + 1
		var awake: bool = cat.player.now in ["sit", "idle", "walk"] and cat.bed == "" and cat.hide_in.is_empty() and cat.position.distance_to(yard.food.spot) < 300.0
		var from := "%s %s" % [cat.player.now, cat.position.round()]
		cat.feed(cat.rng.randf())
		cat.feed(0.5)                                          # 连按
		var t := 0.0
		var ate := 0.0
		var full := -1.0
		var last := cat.position
		while t < 200.0 and (ate == 0.0 or cat.player.now == "eat" or cat.busy_eating()):
			cat.live(1.0 / 30.0)
			yard.food.live(1.0 / 30.0, cat)
			t += 1.0 / 30.0
			if cat.position.distance_to(last) > 3.0 and (yard.on_screen(last, 80.0) or yard.on_screen(cat.position, 80.0)):
				bad["去吃饭时瞬移"] = bad.get("去吃饭时瞬移", 0) + 1
			last = cat.position
			if ate > 0.0:                                          # 猫粮只会越吃越少：换回地上的盆那一刻不会又满起来
				var eat: CatEat = cat.player.eat
				var left: float = eat._s.level if eat.visible else yard.food.level
				if left < full - 0.01:
					bad["吃完闪了一下满盆"] = 1
				full = left
				if eat.visible == yard.food.visible:
					bad["盆不见了，或有两个"] = 1
			if cat.player.now == "eat" and ate == 0.0:
				ate = t
				sides[cat.eat_face] = sides.get(cat.eat_face, 0) + 1
				var at: Vector2 = cat.player.eat.get_global_transform() * (cat.player.eat._put * CatBowlView.MIDDLE)
				var off: float = (at - yard.food.global_position).length() / yard.world.scale.x
				if off > 0.05 or cat.face != cat.eat_face:
					bad["盆对不上，差 %.2f 点" % off] = 1
		slow = maxf(slow, ate)
		if awake:
			near = maxf(near, ate)
			if ate > 18.0:
				bad["就在附近，倒了猫粮还要等 %.0f 秒，那时在 %s" % [ate, from]] = 1
		if ate == 0.0 or t >= 200.0:
			bad["叫了没来吃，那时在 %s %s" % [cat.player.now, cat.position.round()]] = 1
		elif not is_equal_approx(yard.food.level, CatBowlView.MEALS[1]):
			bad["吃完盆里不对"] = 1
	print("喂了 60 次，叫的时候在做：%s；最久等 %.0f 秒开始吃，醒着在附近的最久 %.0f 秒；从哪边吃 %s" % [while_, slow, near, sides])
