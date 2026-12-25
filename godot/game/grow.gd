class_name YardGrow
extends RefCounted
## 庭院等级和装饰：升级解锁东西，金币只买装饰。只算数，没有画面。数值全部在 grow_table.gd。
## 资料放在自己的一格 GameSave.d.grow = {lv, xp, days, day:{date, did:[], ups}, own:[id], goal, seen:[id]}，
## 另外只会加 d.coins（赚、花），和把 d.own 的盆、砂换成更好的（不会换回比较差的）。
## 等级只看今天有没有做，不看摸到哪里、猫给不给摸，所以看不出好感。画面不要在摸猫时跳数字。
##
## 接法：清理完 YardGrow.did("clean")；摸过 did("pet")；喂过 did("feed")；玩过 did("play")。一天叫几次都只算第一次。
##       开游戏时叫 open()；小店用 shop()、why_not()、buy()；预告用 ahead()；新东西提示用 news() 和 saw()。

const DOES: Array[String] = ["clean", "pet", "feed", "play"]
const LEVEL_MAX := 1000000              # 等级没有上限，这个只挡坏掉的存档
static var all_ready := false           # 测试用：当作全部做好了

# ---- 每天做的事 ----
## 开游戏时叫：补上少了的格子，把该有的盆和砂换上
static func open() -> void:
	_open()

## 做了一件事。回传 {coins, xp, ups:[{level, items:[…], gift}]}；今天已经算过就全部是 0 和空的
static func did(what: String) -> Dictionary:
	var g := _open()
	var got := {"coins": 0, "xp": 0, "ups": []}
	if not DOES.has(what) or g.day.did.has(what):
		return got
	if g.day.did.is_empty():                              # 今天的第一件事
		g.days += 1
		if g.days <= GrowTable.EXTRA.size():
			got.xp += GrowTable.EXTRA[g.days - 1]
		got.xp += int(g.rest)
		g.rest = 0
	g.day.did.append(what)
	got.xp += _share(GrowTable.XP, what)
	got.coins += _share(GrowTable.COINS, what)
	g.xp += got.xp
	while g.xp >= GrowTable.need(g.lv) and (g.days <= 1 or g.day.ups < GrowTable.UPS_A_DAY):
		g.xp -= GrowTable.need(g.lv)
		g.lv += 1
		g.day.ups += 1
		var items := _at(g.lv)
		var gift: int = GrowTable.GIFT if items.is_empty() else 0
		got.coins += gift
		got.ups.append({"level": int(g.lv), "items": items, "gift": gift})
	GameSave.d.coins = int(GameSave.d.coins) + got.coins
	_wear(g)
	GameSave.save()
	return got

static func level() -> int:
	return int(_open().lv)

## 这一级走了多少，0 到 1。存满了但今天已经升过，就停在 1
static func part() -> float:
	var g := _open()
	return minf(1.0, float(g.xp) / GrowTable.need(g.lv))

# ---- 预告 ----
## 接下来 n 个有东西的等级：[{level, away 还差几级, items:[…]}]。还没做好的不会出现
static func ahead(n := 5) -> Array:
	var lv := level()
	var by := {}
	for it in GrowTable.LIST:
		if it.at > lv and _ready(it):
			by[it.at] = by.get(it.at, []) + [it]
	var levels: Array = by.keys()
	levels.sort()
	return levels.slice(0, n).map(func(l: int) -> Dictionary: return {"level": l, "away": l - lv, "items": by[l]})

## 已经解锁、但还没给玩家看过的。包括升过那一级之后才做好的东西
static func news() -> Array:
	var g := _open()
	return GrowTable.LIST.filter(func(it: Dictionary) -> bool: return open_for(it.id) and not g.seen.has(it.id))

static func saw(id: String) -> void:
	var g := _open()
	if open_for(id) and not g.seen.has(id):
		g.seen.append(id)
		GameSave.save()

## 这样东西（或玩法）解锁了没有
static func open_for(id: String) -> bool:
	var it := item(id)
	return not it.is_empty() and _ready(it) and level() >= it.at

# ---- 小店 ----
static func item(id: String) -> Dictionary:
	for it in GrowTable.LIST:
		if it.id == id:
			return it
	return {}

static func sells(it: Dictionary) -> bool:
	return it.get("kind", "") in ["deco", "place"]

## 小店摆出来的：解锁了的装饰和庭院，买了的也在里面
static func shop() -> Array:
	return GrowTable.LIST.filter(func(it: Dictionary) -> bool: return sells(it) and open_for(it.id))

static func has(id: String) -> bool:
	return _open().own.has(id)

## 现在不能买的原因："" 可以买、"none" 没有这样东西、"locked" 还没解锁、"have" 已经有了、"coins" 金币不够
static func why_not(id: String) -> String:
	var it := item(id)
	if it.is_empty() or not sells(it) or not _ready(it):
		return "none"
	if has(id):
		return "have"
	if not open_for(id):
		return "locked"
	return "coins" if short(id) > 0 else ""

## 还差多少金币
static func short(id: String) -> int:
	var it := item(id)
	return maxi(0, GrowTable.price(it) - int(GameSave.d.coins)) if not it.is_empty() else 0

## 买之前可以先摆来看：只回答给不给试，不扣钱、不存。试摆的东西由画面自己拿走
static func can_try(id: String) -> bool:
	return why_not(id) in ["", "coins"]

## 买了就是永久的，没有退
static func buy(id: String) -> bool:
	if why_not(id) != "":
		return false
	var g := _open()
	GameSave.d.coins = int(GameSave.d.coins) - GrowTable.price(item(id))
	g.own.append(id)
	if g.goal == id:
		g.goal = ""
	GameSave.save()
	return true

## 存钱的目标：解锁了、还没买的才可以选；"" = 不要目标
static func aim(id: String) -> bool:
	if id != "" and not can_try(id):
		return false
	_open().goal = id
	GameSave.save()
	return true

## {} = 没有目标；不然 {id, name, price, have, short}
static func goal() -> Dictionary:
	var id: String = _open().goal
	if id == "" or not can_try(id):
		return {}
	var it := item(id)
	return {"id": id, "name": it.name, "price": GrowTable.price(it), "have": int(GameSave.d.coins), "short": short(id)}

# ---- 里面 ----
static func _ready(it: Dictionary) -> bool:
	return all_ready or bool(it.get("ready", false))

static func _at(lv: int) -> Array:
	return GrowTable.LIST.filter(func(it: Dictionary) -> bool: return it.at == lv and _ready(it))

## 玩还没接好的时候，它那份给摸猫，这样每天的总数一样
static func _share(from: Dictionary, what: String) -> int:
	if not GrowTable.play_ready:
		if what == "play":
			return 0
		if what == "pet":
			return int(from.get("pet", 0)) + int(from.get("play", 0))
	return int(from.get(what, 0))

static func _open() -> Dictionary:
	if not GameSave.d.get("grow") is Dictionary:
		GameSave.d.grow = {}
	var g: Dictionary = GameSave.d.grow
	_mend(g)
	_new_day(g)
	_wear(g)
	return g

## 少了的格子补上，坏掉的值换回预设，不认识的留着（新版本加的东西，旧版本不会弄丢）
static func _mend(g: Dictionary) -> void:
	g.lv = _whole(g.get("lv"), 1, LEVEL_MAX, 1)
	g.xp = _whole(g.get("xp"), 0, 100000, 0)
	g.days = _whole(g.get("days"), 0, LEVEL_MAX, 0)
	g.rest = _whole(g.get("rest"), 0, GrowTable.REST_MAX, 0)
	for list: String in ["own", "seen"]:
		g[list] = _names(g.get(list))
	if not g.get("goal") is String:
		g.goal = ""
	if not g.get("day") is Dictionary:
		g.day = {}
	if not g.day.get("date") is String:
		g.day.date = ""
	g.day.did = _names(g.day.get("did"))
	g.day.ups = _whole(g.day.get("ups"), 0, LEVEL_MAX, 0)

static func _whole(x: Variant, low: int, high: int, other: int) -> int:
	return clampi(int(x), low, high) if (x is int or x is float) and is_finite(x) and x >= low and x <= 1.0e15 else other

static func _names(x: Variant) -> Array:
	var out := []
	if x is Array:
		for s: Variant in x:
			if s is String and not out.has(s):
				out.append(s)
	return out

## 过了半夜才重新算。日期倒退（调时间、飞去别的时区）不会多送一天
static func _new_day(g: Dictionary) -> void:
	var today := GameSave.day_of(GameSave.now())
	if today > g.day.date:
		if GrowTable.REST > 0 and g.day.date != "":
			g.rest = mini(GrowTable.REST_MAX, int(g.rest) + GrowTable.REST * maxi(0, _days_between(g.day.date, today) - 1))
		g.day.did = []
		g.day.ups = 0
	g.day.date = today

static func _days_between(a: String, b: String) -> int:
	return int((Time.get_unix_time_from_datetime_string(b) - Time.get_unix_time_from_datetime_string(a)) / 86400)

## 盆和砂：升到就换上，已经有更好的就不动。砂不会比盆高级（跟存档的规则一样）
static func _wear(g: Dictionary) -> void:
	var own: Dictionary = GameSave.d.own
	for kind: String in ["box", "litter"]:
		var best := 0
		for it in GrowTable.LIST:
			if it.kind == kind and it.at <= g.lv:
				best = maxi(best, int(str(it.id).trim_prefix(kind)))
		own[kind] = maxi(int(own[kind]), mini(best, int(own.box) if kind == "litter" else best))
