class_name CatSurprise
extends RefCounted
## 今天会发生什么：小惊喜（含野生猫猫）、外出、睡不着、猫来邀请。只算数，没有画面。数值在 bond_table.gd。
## 资料放在 GameSave.d.surprise：
##   {visit:{seen 上次还开着, from 这次几时打开, day 上次哪天打开}, day:{date, id 今天抽到的小惊喜, meet, wait, back 隔几天才回来的, did:[今天发生过的], last 上一件几时,
##    invite 打开后几秒来邀请, asked 邀请过了}, log:{小惊喜: 上次哪天}, strays 碰见野生猫猫几次, night 哪天以后会睡不着, game 上次邀请玩什么}
## 错过、不理都没关系：不扣东西，没有提醒，也没有金币和经验。
##
## 接法：开着庭院时每秒叫一次 look(busy)，busy = 正在推近、铲屎、开小店，这时只会记时间。
##   回传 {} = 没事；不然马上演那一件，每件只回传一次：
##     {what: "surprise", id, cat}   id 是 "stray" 时另外有 meet 碰见了 / bite 饭盆少一口 / poop 哪一坨是它的 / soft 熟了，小声哈气
##     {what: "out", cat, seen}      猫外出了。seen = 在你面前走出去，false = 打开时已经不在
##     {what: "back", cat, item, first}   回来了，叼着 item
##     {what: "night", cat}          它睡不着。哄睡时每一帧 CatBond.with_cat(cat, "pet", 秒)
##     {what: "invite", cat, game, secs}  来找你玩，等 secs 秒。真的玩了才叫 CatBond.played(cat)
##   摸猫时每一帧叫 petting(id, 秒)，回传不是 "" = 那只猫吃醋挤过来

static var _pet := {"id": "", "secs": 0.0, "at": 0}      # 这次摸了谁多久，停下来就重新数，不用存

static func look(busy := false) -> Dictionary:
	var s := _open()
	var t := GameSave.now()
	var v: Dictionary = s.visit
	var before: int = v.seen
	var fresh: bool = t - before > BondTable.VISIT_GAP
	var first: bool = v.day == "" or CatBond.today() > v.day
	var gone := CatBond.days(v.day, CatBond.today()) if first and v.day != "" else 0
	v.seen = t
	if fresh:
		v.from = t
	if first:
		v.day = CatBond.today()
		_draw(s, gone >= BondTable.BACK_DAYS)
	var got := CatOuting.step(before, fresh, first, t - v.from, busy, _room(s, t))
	if got.get("what", "") == "out" or got.get("what", "") == "back" and not s.day.did.has("outing"):
		_mark(s, "outing")
	if got.is_empty() and not busy:
		got = _surprise(s, t)
		var waiting: bool = s.day.back and s.day.id != ""             # 隔几天回来的，先让它碰到小惊喜
		if got.is_empty() and not waiting:
			got = _night(s, t)
		if got.is_empty() and not waiting:
			got = _invite(s, t)
	if fresh or first:
		GameSave.save()
	return got

## 正在摸 id，每一帧叫。今天抽到吃醋、摸同一只够久了，回传另一只猫的 id，只会有一次
static func petting(id: String, secs: float) -> String:
	var s := _open()
	if s.day.id != "jealous" or not is_finite(secs) or secs <= 0.0:
		return ""
	var t := GameSave.now()
	if _pet.id != id or absi(t - _pet.at) > 10:
		_pet = {"id": id, "secs": 0.0}
	_pet.at = t
	_pet.secs += secs
	var others := _here().filter(func(x: String) -> bool: return x != id and not CatRoutine.asleep(x))
	if _pet.secs < BondTable.JEALOUS_SECS or others.is_empty() or not _room(s, t):
		return ""
	_done(s, "jealous")
	return others[CatBond.rng.randi() % others.size()]

# ---- 小惊喜 ----
## 今天第一次打开时抽一个。back = 几天没来，一定有、马上来
static func _draw(s: Dictionary, back := false) -> void:
	var y: Dictionary = s.day
	y.id = ""
	y.back = back
	y.wait = 0 if back else CatBond.rng.randi_range(BondTable.WAIT[0], BondTable.WAIT[1])
	if back or CatBond.rng.randf() < BondTable.CHANCE:
		_choose(s)

## 从现在做得到、7 天内没出现过的里面抽，越久没出现越容易抽到
static func _choose(s: Dictionary) -> void:
	var y: Dictionary = s.day
	var pool := []
	var sum := 0.0
	for r in BondTable.SURPRISES:
		var ago := 30 if s.log.get(r.id, "") == "" else absi(CatBond.days(s.log[r.id], CatBond.today()))
		if (r.ready or BondTable.all_ready) and ago >= BondTable.AGAIN and _fits(r) and not (y.back and r.has("on")):
			pool.append([r, float(mini(ago, 30))])
			sum += pool[-1][1]
	y.id = ""
	var x := CatBond.rng.randf() * sum
	for p: Array in pool:
		x -= p[1]
		if x <= 0.0:
			y.id = p[0].id
			y.wait = mini(y.wait, p[0].get("wait", 99999))
			break
	y.meet = CatBond.rng.randf() < BondTable.STRAY_MEET
	if y.id == BondTable.STRAY and not y.meet:                      # 只留下痕迹的，打开就看得到
		y.wait = 0

static func _surprise(s: Dictionary, t: int) -> Dictionary:
	var y: Dictionary = s.day
	var r := _row(y.id)
	if r.is_empty() or r.has("on") or t - s.visit.from < y.wait or not _room(s, t):
		return {}
	var got := {"what": "surprise", "id": r.id, "cat": ""}
	if r.id == BondTable.STRAY and _fits(r):
		got.bite = not CatBowl.empty()
		got.meet = y.meet and got.bite                              # 盆里有东西，才会刚好碰见它在偷吃
		got.poop = {} if got.meet else _stray_poop()
		got.soft = got.meet and s.strays + 1 >= BondTable.STRAY_USED
		if got.bite or not got.poop.is_empty():
			s.strays += 1 if got.meet else 0
			_done(s, r.id)
			return got
	elif r.id != BondTable.STRAY and _fits(r):
		var who := _here().filter(func(id: String) -> bool: return y.back or not CatRoutine.asleep(id))
		if who.is_empty():                                          # 等它醒来。隔几天回来的不等：刚打开，你还没看到它在睡
			return {}
		got.cat = who[CatBond.rng.randi() % who.size()]
		_done(s, r.id)
		return got
	var was: String = s.log.get(r.id, "")                          # 现在做不到了（例如盆补满了）：换一个。先记着，才不会又抽到它
	s.log[r.id] = CatBond.today()
	_choose(s)
	s.log[r.id] = was
	GameSave.save()
	return {}

static func _done(s: Dictionary, id: String) -> void:
	s.log[id] = CatBond.today()
	s.day.id = ""
	_mark(s, "surprise")

static func _fits(r: Dictionary) -> bool:
	match r.needs:
		"empty_bowl":
			return CatBowl.empty()
		"two":
			return _here().size() >= 2
		"sun":
			var h := CatBond.hour(GameSave.now())
			return h >= 8 and h < 18 and not CatOuting.wet
	return true

## 把原本就有的一坨大便算成野生猫猫的：先找草坪上的，没有就从盆里挪一坨过去。数量和金币都不变
static func _stray_poop() -> Dictionary:
	var list: Array = GameSave.d.poop.list
	var own := list.filter(func(q: Dictionary) -> bool: return q.what == "poop")
	var lawn := own.filter(func(q: Dictionary) -> bool: return q.where == "lawn")
	if not lawn.is_empty():
		lawn[-1].cat = BondTable.STRAY
		return lawn[-1]
	if own.is_empty():
		return {}
	var old: Dictionary = own[-1]
	list.erase(old)
	GameSave.add_poop(BondTable.STRAY, old.at, "poop", "lawn")
	list[-1].hide = old.hide
	list[-1].kind = old.kind
	return list[-1]

# ---- 睡不着 ----
static func _night(s: Dictionary, t: int) -> Dictionary:
	var h := CatBond.hour(t)
	if not (BondTable.NIGHT_READY or BondTable.all_ready) or CatBond.today() < s.night or h < BondTable.NIGHT_FROM or h >= BondTable.NIGHT_TO or not _room(s, t):
		return {}
	var who := _here()
	if who.is_empty():
		return {}
	s.night = CatBond.day_after(CatBond.rng.randi_range(BondTable.NIGHT_EVERY[0], BondTable.NIGHT_EVERY[1]))
	_mark(s, "night")
	return {"what": "night", "cat": who[CatBond.rng.randi() % who.size()]}

# ---- 邀请 ----
## 一天最多一次，不跟别的事挤在一起；今天已经在哄睡就不来。常陪它玩的那只比较常来
static func _invite(s: Dictionary, t: int) -> Dictionary:
	var y: Dictionary = s.day
	var h := CatBond.hour(t)
	if y.asked or y.did.has("night") or t - s.visit.from < y.invite or t - y.last < BondTable.APART or h < BondTable.INVITE_FROM or h >= BondTable.INVITE_TO:
		return {}
	var who := _here().filter(func(id: String) -> bool: return not CatRoutine.asleep(id))
	if who.is_empty():
		return {}
	var much := who.map(func(id: String) -> float: return 1.0 + 2.0 * CatBond.ways(id).play)
	var cat: String = who[CatBond.rng.rand_weighted(PackedFloat32Array(much))]
	var games := BondTable.GAMES.filter(func(g: Dictionary) -> bool:
		return (g.ready or BondTable.all_ready) and (g.id != "highfive" or CatBond.can(cat, "highfive"))).map(func(g: Dictionary) -> String: return g.id)
	if games.size() > 1:
		games.erase(s.game)
	if games.is_empty():
		return {}
	y.asked = true
	y.last = t
	s.game = games[CatBond.rng.randi() % games.size()]
	GameSave.save()
	return {"what": "invite", "cat": cat, "game": s.game, "secs": BondTable.INVITE_SECS}

# ---- 里面 ----
## 今天还放得下一件事，而且离上一件够久
static func _room(s: Dictionary, t: int) -> bool:
	return s.day.did.size() < BondTable.DAY_MOST and t - s.day.last >= BondTable.APART

static func _mark(s: Dictionary, what: String) -> void:
	s.day.did.append(what)
	s.day.last = GameSave.now()
	GameSave.save()

## 在庭院里的猫
static func _here() -> Array:
	return GameSave.d.cats.keys().map(func(id: Variant) -> String: return str(id)).filter(func(id: String) -> bool:
		return GameSave.d.cats[id] is Dictionary and not CatOuting.away(id))

static func _row(id: String) -> Dictionary:
	for r in BondTable.SURPRISES:
		if r.id == id:
			return r
	return {}

## 少了的格子补上，坏掉的换掉，不认识的留着；过了半夜，今天的重新来
static func _open() -> Dictionary:
	if not GameSave.d.get("surprise") is Dictionary:
		GameSave.d.surprise = {}
	var s: Dictionary = GameSave.d.surprise
	var t := GameSave.now()
	for part: String in ["visit", "day", "log"]:
		if not s.get(part) is Dictionary:
			s[part] = {}
	var v: Dictionary = s.visit
	for x: String in ["seen", "from"]:                              # 手机时间调回去：当作刚打开
		v[x] = int(v[x]) if CatBond.num(v.get(x)) and v[x] >= 0 and v[x] <= t else 0
	v.day = CatBond.day_or(v.get("day"))
	var y: Dictionary = s.day
	y.date = CatBond.day_or(y.get("date"))
	y.id = y.id if y.get("id") is String else ""
	y.meet = y.meet if y.get("meet") is bool else false
	y.back = y.back if y.get("back") is bool else false
	y.asked = y.asked if y.get("asked") is bool else false
	y.did = YardGrow._names(y.get("did"), true)
	y.last = int(y.last) if CatBond.num(y.get("last")) and y.last >= 0 and y.last <= t else 0
	y.wait = clampi(int(y.wait), 0, BondTable.WAIT[1]) if CatBond.num(y.get("wait")) else BondTable.WAIT[1]
	y.invite = clampi(int(y.invite), 0, BondTable.INVITE_WAIT[1]) if CatBond.num(y.get("invite")) else BondTable.INVITE_WAIT[1]
	if y.date == "" or CatBond.today() > y.date:
		y.merge({"date": CatBond.today(), "id": "", "back": false, "did": [], "asked": false,
			"invite": CatBond.rng.randi_range(BondTable.INVITE_WAIT[0], BondTable.INVITE_WAIT[1])}, true)
	for id: Variant in s.log.keys():
		s.log[id] = CatBond.day_or(s.log[id])
	s.strays = clampi(int(s.strays), 0, 9999) if CatBond.num(s.get("strays")) else 0
	s.night = CatBond.day_or(s.get("night"), BondTable.NIGHT_EVERY[1])
	if s.night == "":
		s.night = CatBond.day_after(CatBond.rng.randi_range(BondTable.NIGHT_EVERY[0], BondTable.NIGHT_EVERY[1]))
	s.game = s.game if s.get("game") is String else ""
	return s
