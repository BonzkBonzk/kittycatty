class_name CatTreat
extends RefCounted
## 零食：买、喂、每只猫最爱哪一种、一天几份。只算数，没有画面。数值和价钱在 bond_table.gd。
## 袋子放在 GameSave.d.treats = {fish: 几份, …}；猫的在 GameSave.d.cats[id].bond.treat = {fav 最爱, tried:[试过的], date, n 今天吃了几份}
## 不算正餐、不会变胖、不碰饱肚和好感，也不给金币和经验。

## 小店要写的：[{id, name, price, have 袋子里几份}]
static func shop() -> Array:
	var bag := _bag()
	return BondTable.TREATS.map(func(t: Dictionary) -> Dictionary: return {"id": t.id, "name": t.name, "price": t.price, "have": bag[t.id]})

## 买一份。agreed = 写给玩家看的价钱，跟现在不一样就不扣。回传 "" 买到了、"none" 没有这种、"price" 价钱变了、"full" 袋子满了、"coins" 金币不够
static func buy(what: String, agreed: int) -> String:
	var t := _row(what)
	var bag := _bag()
	if t.is_empty():
		return "none"
	if agreed != t.price:
		return "price"
	if bag[what] >= BondTable.TREAT_BAG:
		return "full"
	if int(GameSave.d.coins) < t.price:
		return "coins"
	GameSave.d.coins = int(GameSave.d.coins) - int(t.price)
	YardGrow._open().login.sum.spent += int(t.price)            # 签到的小总结才算得对，跟 CatBowl 一样
	bag[what] += 1
	GameSave.save()
	return ""

## 这只猫今天还吃得下几份
static func left(id: String) -> int:
	var k := _open(id)
	return 0 if k.is_empty() else maxi(0, BondTable.TREAT_DAY - int(k.n))

## 喂一份。回传 {ok, love 是最爱、跳爱心, first 第一次发现它最爱这个}。
## ok 是 false = 没有这种、袋子里没有、今天吃够了；都不扣东西，画面先看 left() 就不会碰到
static func give(id: String, what: String) -> Dictionary:
	var out := {"ok": false, "love": false, "first": false}
	var k := _open(id)
	var bag := _bag()
	if k.is_empty() or int(bag.get(what, 0)) <= 0 or left(id) <= 0:
		return out
	bag[what] -= 1
	k.n += 1
	out.ok = true
	out.love = what == k.fav
	out.first = out.love and not k.tried.has(what)
	if not k.tried.has(what):
		k.tried.append(what)
	if BondTable.TREAT_IS_PLAY:
		CatBond.played(id)
	GameSave.save()
	return out

## 日记写得出来的：{fav 最爱，还不知道就是 "", plain:[试过、反应普通的]}。试到了，或爱心到了，就知道
static func diary(id: String) -> Dictionary:
	var k := _open(id)
	if k.is_empty():
		return {"fav": "", "plain": []}
	var known: bool = k.tried.has(k.fav) or CatBond.can(id, "know_treat")
	return {"fav": k.fav if known else "", "plain": k.tried.filter(func(x: String) -> bool: return x != k.fav)}

# ---- 里面 ----
static func _row(what: String) -> Dictionary:
	for t in BondTable.TREATS:
		if t.id == what:
			return t
	return {}

static func _bag() -> Dictionary:
	if not GameSave.d.get("treats") is Dictionary:
		GameSave.d.treats = {}
	var bag: Dictionary = GameSave.d.treats
	for t in BondTable.TREATS:
		bag[t.id] = clampi(int(bag[t.id]), 0, BondTable.TREAT_BAG) if CatBond.num(bag.get(t.id)) else 0
	return bag

static func _open(id: String) -> Dictionary:
	var b := CatBond._open(id)
	if b.is_empty():
		return {}
	if not b.get("treat") is Dictionary:
		b.treat = {}
	var k: Dictionary = b.treat
	k.tried = YardGrow._names(k.get("tried")).filter(func(x: String) -> bool: return not _row(x).is_empty())
	if not k.get("fav") is String or _row(k.fav).is_empty():     # 第一次，或坏了：抽一样，跟别的猫尽量不同，抽了就存
		var pool := BondTable.TREATS.map(func(t: Dictionary) -> String: return t.id)
		var free := pool.filter(func(x: String) -> bool: return not GameSave.d.cats.values().any(func(c: Variant) -> bool: return _fav_of(c) == x))
		pool = free if not free.is_empty() else pool
		k.fav = pool[CatBond.rng.randi() % pool.size()]
		k.tried = []
		GameSave.save()
	k.date = CatBond.day_or(k.get("date"))
	k.n = clampi(int(k.n), 0, BondTable.TREAT_DAY) if CatBond.num(k.get("n")) else 0
	if k.date == "" or CatBond.today() > k.date:
		k.date = CatBond.today()
		k.n = 0
	return k

static func _fav_of(c: Variant) -> String:
	if c is Dictionary and c.get("bond") is Dictionary and c.bond.get("treat") is Dictionary and c.bond.treat.get("fav") is String:
		return c.bond.treat.fav
	return ""
