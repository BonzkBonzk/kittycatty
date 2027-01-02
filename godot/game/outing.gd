class_name CatOuting
extends RefCounted
## 猫猫外出：什么时候出门、几时回来、摇铃叫回来、叼了什么。只算数，没有画面。数值在 bond_table.gd。
## 资料放在 GameSave.d.outing：
##   {due 哪一天以后可以出门, tries 到期后已经有几个来的日子, last 上次是哪只, trip:{cat, from, to, item, called} 正在外面，没有就是 {},
##    back:{cat, item, first} 回来了、画面还没演, things:{东西: {n 几个, date 第一次哪天, cat 谁叼的}}}
## 每次一只、一定会回来、一定叼一样东西；不会走丢，也不扣任何东西。
##
## 接法：画面只要叫 CatSurprise.look()，出门和回来都从那里来。名牌和铃铛用 call_home()，画猫之前先问 away(id)，收集册用 things()。

static var wet := false                     # 天气系统接好后，下雨、暴雨时写 true

## 这只猫正在外面，庭院里不要画它，也不要给它喂、摸
static func away(id: String) -> bool:
	return _open().trip.get("cat", "") == id

## 摇名牌（那只猫的 id）或铃铛（""）。回传几秒后跑到；-1 = 没有猫在外面，照平常叫猫
static func call_home(id := "") -> int:
	var o := _open()
	var t := GameSave.now()
	if o.trip.is_empty() or id != "" and o.trip.cat != id:
		return -1
	if not o.trip.called:                                       # 连摇几下不会变慢
		o.trip.called = true
		o.trip.to = mini(o.trip.to, t + BondTable.CALL_SECS)
		GameSave.save()
	return maxi(0, o.trip.to - t)

## 收集册：[{id, name, n 有几个, date, cat}]，没拿过的 n = 0
static func things() -> Array:
	var have: Dictionary = _open().things
	return BondTable.FINDS.map(func(f: Dictionary) -> Dictionary:
		var h: Dictionary = have.get(f.id, {"n": 0, "date": "", "cat": ""})
		return {"id": f.id, "name": f.name, "n": h.n, "date": h.date, "cat": h.cat})

# ---- CatSurprise.look() 叫的 ----
## before = 上次还开着是几时；fresh = 刚刚打开；first = 今天第一次打开；stay = 这次开了几秒；room = 今天还放得下一件事
## 回传 {} 或 {what: "out", cat, seen 是不是在你面前出门} 或 {what: "back", cat, item, first 第一次拿到}
static func step(before: int, fresh: bool, first: bool, stay: int, busy: bool, room: bool) -> Dictionary:
	var o := _open()
	var t := GameSave.now()
	if first and CatBond.today() >= o.due and not _who("").is_empty():
		o.tries += 1
	if not o.trip.is_empty():
		if first or wet or t >= o.trip.to or t < o.trip.from:       # t < from = 手机时间调回去了
			_home(o)
	elif room and _may(o, t):
		if first and o.tries > BondTable.OUT_SKIP:                  # 趁你不在的时候已经去过了
			_leave(o, t, t, "")
			_home(o)
		elif fresh and not first:
			var long := CatBond.rng.randi_range(BondTable.OUT_SECS[0], BondTable.OUT_SECS[1])
			var from := maxi(before + 60, t - int(long * CatBond.rng.randf() * 0.8))
			if _leave(o, mini(from, t), from + long, ""):
				return {"what": "out", "cat": o.trip.cat, "seen": false}
		elif not busy and o.tries >= 2 and stay >= BondTable.OUT_STAY:
			var long := CatBond.rng.randi_range(BondTable.OUT_SECS[0], BondTable.OUT_SECS[1])
			if _leave(o, t, t + long, "awake"):
				return {"what": "out", "cat": o.trip.cat, "seen": true}
	if not busy and not o.back.is_empty():
		var got: Dictionary = o.back
		o.back = {}
		GameSave.save()
		return {"what": "back", "cat": got.cat, "item": got.item, "first": got.first}
	return {}

# ---- 里面 ----
static func _may(o: Dictionary, t: int) -> bool:
	var h := CatBond.hour(t)
	return not wet and CatBond.today() >= o.due and h >= BondTable.OUT_FROM and h < BondTable.OUT_TO and o.back.is_empty()

## 出门。晚上 OUT_TO 点以前一定回来；剩不到两分钟就不去。how = "awake" 只挑醒着的
static func _leave(o: Dictionary, from: int, to: int, how: String) -> bool:
	var t := GameSave.now()
	to = mini(to, t + int((BondTable.OUT_TO - CatBond.hour(t)) * 3600))
	var who := _who(how)
	if who.size() > 1:
		who.erase(o.last)                                           # 几只轮流
	if who.is_empty() or to > from and to - t < 120:
		return false
	o.trip = {"cat": who[CatBond.rng.randi() % who.size()], "from": from, "to": to, "item": _pick(o), "called": false}
	GameSave.save()
	return true

## 哪几只够熟、可以出门
static func _who(how: String) -> Array:
	return GameSave.d.cats.keys().map(func(id: Variant) -> String: return str(id)).filter(func(id: String) -> bool:
		return CatBond.can(id, "outing") and (BondTable.OUT_KITTEN or GameSave.d.cats[id].get("age", "adult") != "kitten") and (how == "" or not CatRoutine.asleep(id)))

static func _home(o: Dictionary) -> void:
	if o.trip.is_empty():
		return
	var item: String = o.trip.item
	var h: Dictionary = o.things.get(item, {"n": 0, "date": CatBond.today(), "cat": o.trip.cat})
	h.n += 1
	o.things[item] = h
	o.back = {"cat": o.trip.cat, "item": item, "first": h.n == 1}
	o.last = o.trip.cat
	o.trip = {}
	o.tries = 0
	o.due = CatBond.day_after(CatBond.rng.randi_range(BondTable.OUT_EVERY[0], BondTable.OUT_EVERY[1]))
	GameSave.save()

static func _pick(o: Dictionary) -> String:
	var all := BondTable.FINDS.map(func(f: Dictionary) -> String: return f.id)
	var unseen := all.filter(func(x: String) -> bool: return not o.things.has(x))
	var pool := unseen if not unseen.is_empty() and (unseen.size() == all.size() or CatBond.rng.randf() < BondTable.NEW_FIRST) else all
	return pool[CatBond.rng.randi() % pool.size()]

static func _open() -> Dictionary:
	if not GameSave.d.get("outing") is Dictionary:
		GameSave.d.outing = {}
	var o: Dictionary = GameSave.d.outing
	o.due = CatBond.day_or(o.get("due"), BondTable.OUT_EVERY[1])
	if o.due == "":
		o.due = CatBond.today()                                     # 刚满 2 颗：下次关掉再开就可以
	o.tries = clampi(int(o.tries), 0, 99) if CatBond.num(o.get("tries")) else 0
	o.last = o.last if o.get("last") is String else ""
	var cats: Dictionary = GameSave.d.cats
	var r: Variant = o.get("trip")
	var fine: bool = r is Dictionary and r.get("cat") is String and cats.has(r.cat) and _is_find(r.get("item")) and CatBond.num(r.get("from")) and CatBond.num(r.get("to"))
	o.trip = r if fine else {}
	if fine:
		r.from = int(r.from)
		r.to = clampi(int(r.to), r.from, r.from + 2 * int(BondTable.OUT_SECS[1]))
		r.called = r.called if r.get("called") is bool else false
	r = o.get("back")
	fine = r is Dictionary and r.get("cat") is String and cats.has(r.cat) and _is_find(r.get("item"))
	o.back = r if fine else {}
	if fine:
		r.first = r.first if r.get("first") is bool else false
	var things := {}
	if o.get("things") is Dictionary:
		for x: Variant in o.things:                                 # 名单里没有的也留着：新版本加的，旧版本不会弄丢
			var h: Variant = o.things[x]
			if x is String and h is Dictionary and CatBond.num(h.get("n")) and h.n >= 1:
				things[x] = {"n": clampi(int(h.n), 1, 99999), "date": CatBond.day_or(h.get("date")), "cat": h.cat if h.get("cat") is String else ""}
	o.things = things
	return o

static func _is_find(x: Variant) -> bool:
	return x is String and BondTable.FINDS.any(func(f: Dictionary) -> bool: return f.id == x)
