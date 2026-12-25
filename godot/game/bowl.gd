class_name CatBowl
extends RefCounted
## 饭盆：一个庭院一个，几只猫一起吃。空了画面就在盆上放一个图标，点一下扣金币、补满。只算数，没有画面。
## 数值在 grow_table.gd；补满的时间放在 GameSave.d.grow.bowl。
## 没来的日子盆只会空一次，不累积也不补扣。金币不够照样补满，那次免费，所以猫不会没得吃，金币也不会变负的。
##
## 接法：empty() 是 true 就放图标，旁边写 price()；按下去叫 fill(刚才写的价钱)，回传 ok 才演倒猫粮、才去叫照顾规则的喂食。

## 盆空了没有。还没养猫就不算空
static func empty() -> bool:
	return not GameSave.d.cats.is_empty() and GameSave.now() - _at() >= GrowTable.BOWL_HOURS * 3600

## 现在补满要几个金币；0 = 金币不够，这次免费
static func price() -> int:
	var full := _cost()
	return full if int(GameSave.d.coins) >= full else 0

## 补满。agreed = 图标上写的价钱，跟现在不一样就不扣，让画面更新再点。
## 回传 {ok, coins 扣了几个}；盆没空、连点第二下都是 ok = false
static func fill(agreed: int) -> Dictionary:
	if not empty() or agreed != price():
		return {"ok": false, "coins": 0}
	var g := YardGrow._open()
	g.bowl = GameSave.now()
	GameSave.d.coins = int(GameSave.d.coins) - agreed
	g.login.sum.spent += agreed
	g.login.sum.food += agreed
	GameSave.save()
	return {"ok": true, "coins": agreed}

# ---- 里面 ----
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
