class_name CatBond
extends RefCounted
## 爱心和习惯：每只猫跟你的羁绊，只升不降；还有你怎么养，它慢慢变成怎么样。只算数，没有画面。数值在 bond_table.gd。
## 资料放在 GameSave.d.cats[id].bond：
##   {pts 累计几点, seen 日记里看过几颗, day:{date, feed, clean, play, pet_secs, play_secs}, ways:{play, pet, alone 各 0 到 1}, treat:{…CatTreat 写}}
## 跟 love（心情，会掉）完全分开：这里只读一次 love 来换旧存档，不改它，也不给金币和经验。
##
## 接法：开游戏时 open_all()，要在 CatCare.open_all() 后面、喂它之前。加了正餐 fed()；全部清干净 cleaned()；
##       摸的时候每一帧 with_cat(id, "pet", 秒)，玩任何游戏 with_cat(id, "play", 秒)，手放开照旧叫 CatCare.let_go() 就会存。
##       日记画 hearts(id) 颗；new_hearts(id) > 0 就冒小叹号，打开后把新的几颗慢慢染红，再叫 saw(id)。

const FAR := 2                              # 日期比今天晚超过几天 = 手机时间以前设错了（两天以内可能是飞去别的时区）
const WAYS: Array[String] = ["play", "pet", "alone"]
static var rng := RandomNumberGenerator.new()

# ---- 给画面用的 ----
static func open_all() -> void:
	for id: Variant in GameSave.d.get("cats", {}):
		_open(str(id))

## 亮了几颗，0 到 10。没有别的数字可以给画面：不给点数，也不给「还差多少」
static func hearts(id: String) -> int:
	var b := _open(id)
	return 0 if b.is_empty() else _hearts(b.pts)

## 亮了、日记还没翻过的有几颗
static func new_hearts(id: String) -> int:
	var b := _open(id)
	return 0 if b.is_empty() else maxi(0, _hearts(b.pts) - int(b.seen))

static func saw(id: String) -> void:
	var b := _open(id)
	if not b.is_empty() and b.seen < _hearts(b.pts):
		b.seen = _hearts(b.pts)
		GameSave.save()

## 这只猫开放了这一样没有（BondTable.UNLOCK 的 id）。画面还没接好的一直是 false
static func can(id: String, what: String) -> bool:
	for u in BondTable.UNLOCK:
		if u.id == what:
			return (u.ready or BondTable.all_ready) and hearts(id) >= u.heart
	return false

## 加了今天的正餐：全部猫都算。多喂的也可以叫，一天只算一次
static func fed() -> void:
	_all("feed")

## 盆和草坪全部干净了（GameSave.cleaned() 回传 true）：全部猫都算
static func cleaned() -> void:
	_all("clean")

## 正在摸 "pet"、正在玩 "play"，每一帧叫。secs = 这一帧几秒。不存档，免得每一帧都写
static func with_cat(id: String, what: String, secs: float) -> void:
	var b := _open(id)
	if b.is_empty() or not what in ["pet", "play"] or not is_finite(secs) or secs <= 0.0:
		return
	var key := what + "_secs"
	b.day[key] = minf(b.day[key] + secs, BondTable.WAY_SECS)
	if b.day.pet_secs + b.day.play_secs >= BondTable.MET_SECS:
		_point(b, "play")

## 玩完一个小游戏时叫一次也可以，不管玩了几秒都算今天有互动
static func played(id: String) -> void:
	with_cat(id, "play", BondTable.MET_SECS)
	GameSave.save()

## 现在的倾向 {play, pet, alone}，各 0 到 1。只给程式用
static func ways(id: String) -> Dictionary:
	var b := _open(id)
	return {"play": 0.0, "pet": 0.0, "alone": 0.0} if b.is_empty() else (b.ways as Dictionary).duplicate()

## 这个动作（RoutineTable.ACTS 的 id）出现的机会要乘多少。1 = 不变
static func often(id: String, act: String) -> float:
	var w := ways(id)
	var much := 1.0
	for way in WAYS:
		much *= lerpf(1.0, BondTable.WAY_ACTS[way].get(act, 1.0), w[way])
	return much

# ---- 里面 ----
static func _hearts(pts: int) -> int:
	return BondTable.HEARTS.filter(func(n: int) -> bool: return pts >= n).size()

static func _all(what: String) -> void:
	for id: Variant in GameSave.d.get("cats", {}):
		var b := _open(str(id))
		if not b.is_empty():
			_point(b, what)
	GameSave.save()

static func _point(b: Dictionary, what: String) -> void:
	if not b.day[what]:
		b.day[what] = true
		b.pts += BondTable.DAY[what]

static func _open(id: String) -> Dictionary:
	var c: Variant = GameSave.d.get("cats", {}).get(id)
	if not c is Dictionary:
		return {}
	_mend(id, c)
	_new_day(c.bond)
	return c.bond

## 少了的格子补上，坏掉的换掉，不认识的留着
static func _mend(id: String, c: Dictionary) -> void:
	if not c.get("bond") is Dictionary:
		c.bond = {}
	var b: Dictionary = c.bond
	var top := BondTable.HEARTS.size()
	b.seen = int(b.seen) if num(b.get("seen")) and b.seen >= 0 and b.seen <= top else 0
	if num(b.get("pts")) and b.pts >= 0 and b.pts <= 1.0e6:
		b.pts = int(b.pts)
	else:                                                       # 旧存档，或这一格坏了：照好感换；看过的爱心一定留着
		b.pts = maxi(_from_love(id), 0 if b.seen == 0 else BondTable.HEARTS[b.seen - 1])
	if not b.get("day") is Dictionary:
		b.day = {}
	b.day.date = day_or(b.day.get("date"))
	for what: String in BondTable.DAY:
		if not b.day.get(what) is bool:
			b.day[what] = false
	for key: String in ["pet_secs", "play_secs"]:
		b.day[key] = clampf(b.day[key], 0.0, BondTable.WAY_SECS) if num(b.day.get(key)) else 0.0
	if not b.get("ways") is Dictionary:
		b.ways = {}
	for way in WAYS:
		b.ways[way] = clampf(b.ways[way], 0.0, 1.0) if num(b.ways.get(way)) else 0.0

## 刚领养的好感 10 → 0 点；满 100 → OLD_FULL。这次离开掉的好感加回来再换，不然隔很久才更新的人会吃亏。
## 不是今天才来的猫，至少有 1 颗
static func _from_love(id: String) -> int:
	CatCare.tier(id)                                            # 让 care.gd 先把 love、care 补好
	var c: Dictionary = GameSave.d.cats[id]
	var love := minf(100.0, c.love + c.care.lost)
	var pts := roundi(maxf(0.0, love - CatCare.START_LOVE) / (100.0 - CatCare.START_LOVE) * BondTable.OLD_FULL)
	return maxi(pts, BondTable.HEARTS[0]) if c.care.came < today() else pts

## 过了半夜：把刚过完的那天算进习惯，漏掉的日子算「自己过」，今天重新来。先算后算、开几次都一样
static func _new_day(b: Dictionary) -> void:
	var t := today()
	if b.day.date == t or b.day.date != "" and t < b.day.date:
		return
	if b.day.date != "":
		var keep := 1.0 - 1.0 / BondTable.WAY_DAYS
		var pet: float = b.day.pet_secs / BondTable.WAY_SECS
		var play: float = b.day.play_secs / BondTable.WAY_SECS
		var was := {"play": play, "pet": pet, "alone": 0.0 if b.day.play else 1.0}
		var missed := pow(keep, days(b.day.date, t) - 1)
		for way in WAYS:
			b.ways[way] = lerpf(was[way], b.ways[way], keep) * missed
		b.ways.alone += 1.0 - missed
	b.day.merge({"date": t, "feed": false, "clean": false, "play": false, "pet_secs": 0.0, "play_secs": 0.0}, true)

# ---- 养成这几个档案共用的 ----
static func num(x: Variant) -> bool:
	return (x is int or x is float) and is_finite(x)

static func today() -> String:
	return GameSave.day_of(GameSave.now())

static func days(a: String, b: String) -> int:
	return YardGrow._days_between(a, b)

## 存档里的日期。不是日期 → ""；比今天晚太多 → 今天（不然会卡到那一天才动）
static func day_or(x: Variant, most := FAR) -> String:
	if not x is String or x.length() != 10 or not YardGrow._is_day(x) or not x.replace("-", "").is_valid_int():
		return ""
	var m := (x as String).substr(5, 2).to_int()
	var d := (x as String).substr(8, 2).to_int()
	if (x as String).left(4).to_int() < 2025 or m < 1 or m > 12 or d < 1 or d > 31:
		return ""
	return today() if x > today() and days(today(), x) > most else x

## 从今天起几天后
static func day_after(n: int) -> String:
	return Time.get_date_string_from_unix_time(int(Time.get_unix_time_from_datetime_string(today())) + n * 86400)

## 当地几点，有小数
static func hour(t: int) -> float:
	return posmod(t + CatRoutine._zone(), 86400) / 3600.0
