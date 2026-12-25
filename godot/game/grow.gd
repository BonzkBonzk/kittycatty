class_name YardGrow
extends RefCounted
## 庭院等级和装饰：升级解锁东西，金币只买装饰。只算数，没有画面。数值全部在 grow_table.gd。
## 资料放在自己的一格 GameSave.d.grow = {lv, xp, days, upto, day:{date, did:[], ups, jobs:[id], done, last},
##   late:[id], login:{date, run}, own:[id], goal, seen:[id]}，
## 另外只会加 d.coins（赚、花），和把 d.own 的盆、砂换成更好的（不会换回比较差的）。
## 等级只看今天有没有做，不看摸到哪里、猫给不给摸，所以看不出好感。画面不要在摸猫时跳数字。
##
## 接法：清理完 YardGrow.did("clean")；摸过 did("pet")；喂过 did("feed")；玩过 did("play")。一天叫几次都只算第一次。
##       打开游戏、过了半夜叫 login()；任务用 jobs()、job_done(id)；补做用 late()、late_done(id)。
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
	var got := _nothing()
	if not DOES.has(what) or g.day.did.has(what):
		return got
	if g.day.did.is_empty():                              # 今天的第一件事
		g.days += 1
		if g.days <= GrowTable.EXTRA.size():
			got.xp += GrowTable.EXTRA[g.days - 1]
	g.day.did.append(what)
	got.xp += _share(GrowTable.XP, what)
	got.coins += _share(GrowTable.COINS, what)
	return _earn(g, got)

## 每日登入：今天第一次叫才有金币，不给经验。回传 {coins, day 这一轮第几天（1 到 7）, run 连续几天}；拿过了 coins 是 0
static func login() -> Dictionary:
	var g := _open()
	var l: Dictionary = g.login
	var today := GameSave.day_of(GameSave.now())
	var got := {"coins": 0, "day": 0, "run": 0}
	if today > l.date:
		l.run = int(l.run) + 1 if l.date != "" and _days_between(l.date, today) == 1 else 1
		l.date = today
		got.coins = GrowTable.LOGIN[(l.run - 1) % GrowTable.LOGIN.size()]
		GameSave.d.coins = int(GameSave.d.coins) + got.coins
		GameSave.save()
	elif _days_between(today, l.date) > 2:            # 手机日期以前设错在很远的以后：今天不给，明天起照常
		l.date = today
		l.run = 0
		GameSave.save()
	got.run = int(l.run)
	got.day = (got.run - 1) % GrowTable.LOGIN.size() + 1 if got.run > 0 else 0
	return got

static func level() -> int:
	return int(_open().lv)

## 这一级走了多少，0 到 1。存满了但今天已经升过，就停在 1
static func part() -> float:
	var g := _open()
	return minf(1.0, float(g.xp) / GrowTable.need(g.lv))

# ---- 任务和补做 ----
## 现在看得到的任务：[{id, name, …}]，最多 3 个；做满一天的份就是空的
static func jobs() -> Array:
	return _open().day.jobs.map(_job)

## 今天还可以做几个
static func jobs_left() -> int:
	return GrowTable.JOB_MAX - int(_open().day.done)

## 做完一个任务。只给金币，不给经验；马上换一个不同种的上来。没有在看得到的里面就不算
static func job_done(id: String) -> Dictionary:
	var g := _open()
	var got := _nothing()
	if not g.day.jobs.has(id):
		return got
	g.day.jobs.erase(id)
	g.day.done += 1
	g.day.last = id
	_draw_jobs(g)
	got.coins = GrowTable.JOB_COINS
	return _earn(g, got)

## 没来的日子积下来的事，可以分几天做，不会过期。画面不要写「你没来」之类怪人的话
static func late() -> Array:
	return _open().late.map(_job)

static func late_done(id: String) -> Dictionary:
	var g := _open()
	var got := _nothing()
	if not g.late.has(id):
		return got
	g.late.erase(id)
	got.xp = GrowTable.LATE_XP
	got.coins = GrowTable.LATE_COINS
	return _earn(g, got)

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

static func _nothing() -> Dictionary:
	return {"coins": 0, "xp": 0, "ups": []}

## 把经验和金币加进去，够了就升级，然后存档
static func _earn(g: Dictionary, got: Dictionary) -> Dictionary:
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

static func _job(id: String) -> Dictionary:
	for j in GrowTable.JOBS:
		if j.id == id:
			return j
	return {}

## 这种事现在做不做得到
static func _can_do(j: Dictionary, g: Dictionary) -> bool:
	if j.is_empty() or not _ready(j):
		return false
	var it := item(j.get("needs", ""))
	if it.is_empty():
		return j.get("needs", "") == "" or (j.needs == "play" and GrowTable.play_ready)
	return g.own.has(it.id) if sells(it) else _ready(it) and g.lv >= it.at

## 补到 3 个：不跟刚做完的、已经看得到的、要补做的同一种
static func _draw_jobs(g: Dictionary) -> void:
	g.day.jobs = g.day.jobs.filter(func(id: String) -> bool: return _can_do(_job(id), g) and not g.late.has(id))
	while g.day.jobs.size() < mini(GrowTable.JOB_SHOW, GrowTable.JOB_MAX - int(g.day.done)):
		var pool := GrowTable.JOBS.filter(func(j: Dictionary) -> bool:
			return j.job and j.id != g.day.last and not g.day.jobs.has(j.id) and not g.late.has(j.id) and _can_do(j, g))
		if pool.is_empty():
			return
		g.day.jobs.append(pool.pick_random().id)

## 漏了几天就积几天的事，轮流放不同种
static func _add_late(g: Dictionary, missed: int) -> void:
	var pool := GrowTable.JOBS.filter(func(j: Dictionary) -> bool: return j.late and _can_do(j, g))
	var n := mini(GrowTable.LATE_A_DAY * mini(missed, GrowTable.LATE_MAX), GrowTable.LATE_MAX - g.late.size())
	for i in n if not pool.is_empty() else 0:
		g.late.append(pool[(g.late.size()) % pool.size()].id)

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
	_draw_jobs(g)
	return g

## 少了的格子补上，坏掉的值换回预设，不认识的留着（新版本加的东西，旧版本不会弄丢）
static func _mend(g: Dictionary) -> void:
	g.lv = _whole(g.get("lv"), 1, LEVEL_MAX, 1)
	g.xp = _whole(g.get("xp"), 0, 100000, 0)
	g.days = _whole(g.get("days"), 0, LEVEL_MAX, 0)
	if not g.get("upto") is String or not _is_day(g.upto):
		g.upto = ""
	g.late = _names(g.get("late"), true).slice(0, GrowTable.LATE_MAX).filter(func(id: String) -> bool: return not _job(id).is_empty())
	if not g.get("login") is Dictionary:
		g.login = {}
	if not g.login.get("date") is String or not _is_day(g.login.date):
		g.login.date = ""
	g.login.run = _whole(g.login.get("run"), 0, LEVEL_MAX, 0)
	for list: String in ["own", "seen"]:
		g[list] = _names(g.get(list))
	if not g.get("goal") is String:
		g.goal = ""
	if not g.get("day") is Dictionary:
		g.day = {}
	if not g.day.get("date") is String or not _is_day(g.day.date):
		g.day.date = ""
	g.day.did = _names(g.day.get("did"))
	g.day.ups = _whole(g.day.get("ups"), 0, LEVEL_MAX, 0)
	g.day.jobs = _names(g.day.get("jobs"))
	g.day.done = _whole(g.day.get("done"), 0, GrowTable.JOB_MAX, 0)
	if not g.day.get("last") is String:
		g.day.last = ""

static func _whole(x: Variant, low: int, high: int, other: int) -> int:
	return clampi(int(x), low, high) if (x is int or x is float) and is_finite(x) and x >= low and x <= 1.0e15 else other

static func _names(x: Variant, twice := false) -> Array:
	var out := []
	if x is Array:
		for s: Variant in x:
			if s is String and (twice or not out.has(s)):
				out.append(s)
	return out

## 过了半夜才重新算。日期倒退（调时间、飞去别的时区）不会多送一天
## upto = 漏掉的日子已经算到哪一天：时间调来调去，同一天不会积两次
static func _new_day(g: Dictionary) -> void:
	var today := GameSave.day_of(GameSave.now())
	if today > g.day.date:
		if g.days > 0 and today > g.upto:
			var from: String = _later(g.day.date, g.upto)
			var idle: int = 1 if g.day.did.is_empty() and from == g.day.date else 0       # 那天有打开，但什么都没做
			_add_late(g, _days_between(from, today) - 1 + idle)
		g.day.did = []
		g.day.ups = 0
		g.day.jobs = []
		g.day.done = 0
		g.day.last = ""
	g.day.date = today
	g.upto = _later(g.upto, today)

static func _later(a: String, b: String) -> String:
	return a if a > b else b

## 坏掉的日期（例如 "zzz"）会比什么都晚，每天都不会重新算，所以要挡
static func _is_day(s: String) -> bool:
	return s == "" or (s.length() == 10 and s[4] == "-" and s[7] == "-" and s.replace("-", "").is_valid_int())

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
