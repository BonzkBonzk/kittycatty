class_name CatBowl
extends RefCounted
## 饭盆：一个庭院一个，几只猫一起吃，一天一餐。只算数，没有画面。
## 每天第一次加是正餐，全部猫都算吃过；同一天再加是多喂，先问过才加，全部中猫都算多吃了，久了会胖。
## 换日看 GameSave.day_of。一盆猫会分早晚两次吃，那是同一餐，不用叫这里。
## 没来的日子盆只会空一次，不累积也不补扣。正餐金币不够照样补满，那次免费，所以猫不会没得吃；多加的不免费。
##
## 接法：empty() 是 true 就在盆上放图标，旁边写 price()。点盆叫 fill(写的价钱)：
##   回传 ask 不是空的 = 今天吃过了，把那句话给玩家看，确定了再叫 fill(写的价钱, true)
##   回传 ok 才演倒猫粮，并且对每只猫叫一次 CatCare.feed(id)，它自己会分正餐还是多喂

const ASK := "今天已经吃过了，确定要加吗？"

## 盆空了没有。还没养猫就不算空。今天加过的，今天都不算空
static func empty() -> bool:
	return not GameSave.d.cats.is_empty() and GameSave.now() - _at() >= GrowTable.BOWL_HOURS * 3600 and not fed_today()

## 今天的正餐加过了没有
static func fed_today() -> bool:
	return _meals() > 0

## 现在加一次要几个金币；0 = 正餐金币不够，这次免费
static func price() -> int:
	var full := _cost()
	return 0 if int(GameSave.d.coins) < full and not fed_today() else full

## 加猫粮。agreed = 写给玩家看的价钱，跟现在不一样就不扣，让画面更新再点。sure = 玩家看过那句话，还是要加
## 回传 {ok, coins 扣了几个, more 是不是多喂, ask 要先问的话}。连点两下不会扣两次
static func fill(agreed: int, sure := false) -> Dictionary:
	var out := {"ok": false, "coins": 0, "more": fed_today(), "ask": ""}
	if GameSave.d.cats.is_empty() or agreed != price() or int(GameSave.d.coins) < agreed or _meals() >= GrowTable.BOWL_DAY:
		return out
	if out.more and not sure:
		out.ask = ASK
		return out
	var g := YardGrow._open()
	g.meals = _meals() + 1
	g.meal_day = GameSave.day_of(GameSave.now())
	g.bowl = GameSave.now()
	GameSave.d.coins = int(GameSave.d.coins) - agreed
	g.login.sum.spent += agreed
	g.login.sum.food += agreed
	GameSave.save()
	out.ok = true
	out.coins = agreed
	return out

# ---- 里面 ----
## 今天加了几次。手机日期往回调，还是照最后那天算，不会多一餐
static func _meals() -> int:
	var g := YardGrow._open()
	return int(g.meals) if g.meal_day != "" and GameSave.day_of(GameSave.now()) <= g.meal_day else 0

## 吃最多的那只算全部，其他只收一部分，所以养多会多花，但不会养不起
static func _cost() -> int:
	var each := []
	for c: Variant in GameSave.d.cats.values():
		var body: Variant = c.get("body", "mid") if c is Dictionary else "mid"
		each.append(GrowTable.FOOD.get(body, GrowTable.FOOD.mid))
	each.sort()
	var sum := 0.0
	for i in each.size():
		sum += each[i] * (1.0 if i == each.size() - 1 else GrowTable.FOOD_NEXT)
	return ceili(sum)

## 上次补满的时间。手机时间往回调就当作刚补满，不会卡几年
static func _at() -> int:
	var g := YardGrow._open()
	if g.bowl <= 0 or g.bowl > GameSave.now():
		g.bowl = GameSave.now()
	return g.bowl
