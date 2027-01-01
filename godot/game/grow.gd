class_name YardGrow
extends RefCounted
## 庭院等级和装饰：升级解锁东西，金币只买装饰。只算数，没有画面。数值全部在 grow_table.gd。
## 资料放在自己的一格 GameSave.d.grow = {lv, xp, days, upto, day:{date, did:[], ups, play:{玩什么: 几次}, play_xp 今天玩的给了多少, jobs:[id], done, last},
##   late:[id], login:{date 上次签到, n 签了几格, mends 补了几格, prize 这张卡的礼物, before 上一样, flip 上次换礼物, sum 这张卡赚的}, own:[id], goal, seen:[id],
##   tend:{日期: 那天照顾得多好 0 到 1}, frac 任务加成的零头, bowl 饭盆上次补满的时间, meal_day 上次加猫粮是哪一天, meals 那天加了几次,
##   cats:[[猫的 id, 来的时候玩了几天]] 照来的先后, room 可以有几只猫, close 最新那只熟了几天, close_day 最后算到哪一天, drops 大便和尿团轮到哪一个}，
## 另外只会加 d.coins（赚、花），和把 d.own 的盆、砂换成更好的（不会换回比较差的）。
## 跟猫玩的只给经验、不给金币；照顾和玩给多少都跟好感无关，所以看不出好感。
##
## 接法：清理完 YardGrow.did("clean")，喂了 did("feed")，一天叫几次都只算第一次；玩完一次 played("hide")。铲一坨的金币用 poop_worth()；喂过、清理完都叫一次 tend()。
##       打开游戏、过了半夜叫 login()，签到卡用 card()、mend(价钱)、restart()、swap()；任务用 jobs()、job_done(id)；补做用 late()、late_done(id)。
##       开游戏时叫 open()；小店用 shop()、why_not()、buy()；预告用 ahead()；新东西提示用 news() 和 saw()。

const LEVEL_MAX := 1000000              # 等级没有上限，这个只挡坏掉的存档
static var all_ready := false           # 测试用：当作全部做好了

# ---- 每天做的事 ----
## 开游戏时叫：补上少了的格子，把该有的盆和砂换上
static func open() -> void:
	_open()

## 照顾了一次。回传 {coins, xp, ups:[{level, items:[…], gift}]}；今天已经算过就全部是 0 和空的
static func did(what: String) -> Dictionary:
	var g := _open()
	var got := _nothing()
	if not GrowTable.CARE.has(what) or g.day.did.has(what):
		return got
	g.day.did.append(what)
	got.xp = int(GrowTable.CARE[what])
	if what == "clean":                                   # 有清理才算来了一天
		g.days += 1
		if g.days <= GrowTable.EXTRA.size():
			got.xp += GrowTable.EXTRA[g.days - 1]
	return _earn(g, got)

## 玩完一次（GrowTable.PLAY 和 RARE 的 id）。只给经验，没有金币；今天给完了就是 0，画面照样开心，不要写「没有了」。回传跟 did() 一样
static func played(what: String) -> Dictionary:
	var g := _open()
	var got := _nothing()
	got.xp = _play_xp(g, what)
	return _earn(g, got) if got.xp > 0 else got

## 今天玩过这一样几次
static func plays(what: String) -> int:
	return int(_open().day.play.get(what, 0))

static func _play_xp(g: Dictionary, what: String) -> int:
	if GrowTable.RARE.has(what):
		return GrowTable.RARE[what]
	if not GrowTable.PLAY.has(what):
		return 0
	var n := int(g.day.play.get(what, 0))
	g.day.play[what] = n + 1
	var each: Array = GrowTable.PLAY[what]
	var xp := mini(each[n] if n < each.size() else 0, GrowTable.PLAY_MAX - int(g.day.play_xp))
	g.day.play_xp += xp
	return xp

# ---- 照顾得好，铲屎和任务多赚一点 ----
## 告诉这里今天照顾得怎样，一天叫几次都可以，记最好的一次。没有人叫就当 0，照样能玩。
## clean = 地上都清干净了；cats = 每只猫 {fed 今天吃饱了, fit 体型适中}，几只就取平均，养多不会赚多。
## 只收这几样，好感和摸了几次都不要传进来
static func tend(clean: bool, cats: Array) -> void:
	var g := _open()
	var fed := 0.0
	var fit := 0.0
	for c: Dictionary in cats:
		fed += float(c.get("fed", false)) / cats.size()
		fit += float(c.get("fit", false)) / cats.size()
	var now := (float(clean) + fed + fit) / 3.0
	if now > g.tend.get(_today(), 0.0):
		g.tend[_today()] = now
		GameSave.save()

## 现在多赚几成，0 到 CARE_MORE。看前几天，不看今天，所以一天里不会变来变去
static func care_more() -> float:
	var g := _open()
	var sum := 0.0
	for day: String in g.tend:
		var ago := _days_between(day, _today())
		if ago >= 1 and ago <= GrowTable.CARE_DAYS:
			sum += g.tend[day]
	return minf(1.0, sum / GrowTable.CARE_DAYS) * GrowTable.CARE_MORE

## 铲一坨几个金币，全部算好了：盆、几只猫、体型、照顾加成。kind = "poop" 或 "pee"。有小数，零头由 GameSave.d.frac 存着
static func poop_worth(kind: String) -> float:
	return GrowTable.POOP[int(GameSave.d.own.box)] * GrowTable.DROP_COIN.get(kind, 0.0) * GrowTable.CAT_COIN[_cats() - 1] / _body() * (1.0 + care_more())

## 全部猫加起来一天几坨。胖猫多、每坨少，一天的总数一样
static func poop_day() -> float:
	return GrowTable.CAT_POOP[_cats() - 1] * _body()

## 现在的盆放得下几坨，画面用沙盖着；多出来的才放草坪
static func box_hold() -> int:
	return GrowTable.BOX_HOLD[int(GameSave.d.own.box)]

## 猫又上了一次厕所，叫一次。回传 {kind: "poop" / "pee", where: "box" 盆里 / "lawn" 草坪 / "" 放不下，不出现}
## total、lawn = 现在全部几坨、其中草坪几坨；days = 上次清理完到那时候几天；love = 那只猫的好感，不知道就 -1
## 盆没满：都算在盆的份里，不熟的猫的大便有时会放草坪。盆满了：只剩大便，会放到草坪，满了就不再出现
## 好感只改变放在哪里，不改变有几坨、多少金币。画面不要说明为什么在草坪
static func drop(total: int, lawn: int, days: float, love := -1.0) -> Dictionary:
	var g := _open()
	var kind: String = GrowTable.DROPS[int(g.drops) % GrowTable.DROPS.size()]
	g.drops = (int(g.drops) + 1) % GrowTable.DROPS.size()
	var most := lawn_most(days)
	var where := "box"
	if total >= box_hold():
		if kind == "pee" or total - box_hold() >= most:
			where = ""
		elif lawn < most or box_hold() == 0:
			where = "lawn"
	elif kind == "poop" and lawn < most and randf() < _stray(love):
		where = "lawn"
	return {"kind": kind, "where": where}

## 草坪最多露出几坨。days = 几天没清理
static func lawn_most(days: float) -> int:
	var missed := clampf(days, 1.0, 99.0) - 1.0
	return GrowTable.LAWN[mini(roundi(missed), GrowTable.LAWN.size() - 1)]

## 盆对现在的猫够不够：false 就可以提示「盆有点小了」
static func box_fits() -> bool:
	return box_hold() >= poop_day()

## 现在可不可以加一只猫。画面只说有新猫来了，不要说明为什么
static func can_add_cat() -> bool:
	var g := _open()
	return GameSave.d.cats.size() < g.room

## 下一个可以花金币升级的盆 {id, name, price}；还没开放、已经最好就是 {}。只能一级一级升，升了不能退
static func box_next() -> Dictionary:
	var it := _box_after()
	if not GrowTable.BOX_BUY or it.is_empty() or not open_for(it.id):
		return {}
	return {"id": it.id, "name": it.name, "price": GrowTable.price(it)}

## 预告用：下一个还没开放的盆 {id, name, price, when: "第二只猫来的时候"}；没有就是 {}
static func box_ahead() -> Dictionary:
	for it in GrowTable.BOX_MORE:
		if not open_for(it.id):
			return {"id": it.id, "name": it.name, "price": GrowTable.price(it), "when": it.when}
	return {}

## 花金币换下一个盆，砂会跟着等级一起换。钱不够、还没解锁就是 false
static func buy_box() -> bool:
	var next := box_next()
	if next.is_empty() or int(GameSave.d.coins) < next.price:
		return false
	var g := _open()
	GameSave.d.coins = int(GameSave.d.coins) - int(next.price)
	g.login.sum.spent += next.price
	GameSave.d.own.box = int(GameSave.d.own.box) + 1
	if g.goal == next.id:
		g.goal = ""
	_wear(g)
	GameSave.save()
	return true

## 现在用哪一把铲子：GrowTable.SHOVEL 的其中一行 {name, carry, wide, dig}
static func shovel() -> Dictionary:
	var best := 0
	for i in range(1, GrowTable.SHOVEL.size()):
		if open_for("shovel%d" % i):
			best = i
	return GrowTable.SHOVEL[best]

## 签到：今天第一次叫才有，不给经验。
## 回传 {coins, item 签满送到的装饰（没有就是 {}）, cell 今天签的是第几格（0 = 没有签到）, ask, week}；今天签过了就是 0 和 {}
## week 不是空的 = 签满了，小总结用，内容见 week()
## ask 不是空的 = 断了，而且还补得回：让玩家选 mend(ask.price) 或 restart()，内容见 broken()。
## 没选之前今天还没签，会一直等着，其他玩法不受影响。补不回的就直接开新卡
static func login() -> Dictionary:
	var g := _open()
	var got := {"coins": 0, "item": {}, "cell": 0, "ask": {}, "week": {}}
	if _today() <= g.login.date:
		return got
	got.ask = broken()
	if got.ask.is_empty():
		if g.login.n > 0 and _gap(g.login) != 0:
			_new_card(g)
		_stamp(g, got)
	return got

## 断了、还补得回的话：{missed 要补几格, price 总共多少, can 金币够不够, now 一补就签满、马上拿到礼物, item / coins 这张卡送什么}
## 没断、或漏的比剩下的补签次数多，就是 {}
static func broken() -> Dictionary:
	var l: Dictionary = _open().login
	var gap := _gap(l)
	var missed := mini(gap, GrowTable.LOGIN.size() - int(l.n))       # 补到签满就够了，后面的日子不用补
	if gap <= 0 or missed + int(l.mends) > GrowTable.MEND.size():
		return {}
	var price := 0
	for i in missed:
		price += GrowTable.MEND[int(l.mends) + i]
	var out := {"missed": missed, "price": price, "can": int(GameSave.d.coins) >= price, "now": int(l.n) + missed >= GrowTable.LOGIN.size()}
	out.merge(login_prize())
	return out

## 补签，接着签今天的；刚好补到签满就先送礼物，今天算新卡第 1 格。
## agreed = 刚才给玩家看的总价：连按两下、或跨过半夜价钱变了，都不会扣，ask 会再给一次
static func mend(agreed: int) -> Dictionary:
	var g := _open()
	var got := {"coins": 0, "item": {}, "cell": 0, "ask": broken(), "week": {}}
	if got.ask.is_empty() or not got.ask.can or got.ask.price != agreed:
		return got
	GameSave.d.coins = int(GameSave.d.coins) - agreed
	g.login.sum.spent += agreed
	g.login.n += got.ask.missed
	g.login.mends += got.ask.missed
	got.ask = {}
	if g.login.n >= GrowTable.LOGIN.size():
		_prize(g, got)
		_new_card(g)
	_stamp(g, got)
	return got

## 不补：旧卡结束，今天就是新卡第 1 格，礼物也换一样
static func restart() -> Dictionary:
	var g := _open()
	var got := {"coins": 0, "item": {}, "cell": 0, "ask": {}, "week": {}}
	if not broken().is_empty():
		_new_card(g)
		_stamp(g, got)
	return got

## 现在这张卡：{cell 签了几格, today 今天签了没有, full 签满了, mends 还可以补几格, item / coins 签满送什么}
static func card() -> Dictionary:
	var l: Dictionary = _open().login
	var out := {"cell": int(l.n), "today": l.date != "" and _today() <= l.date, "full": l.n >= GrowTable.LOGIN.size(), "mends": GrowTable.MEND.size() - int(l.mends)}
	out.merge(login_prize())
	return out

## 签满会送什么，只会有一样；已经签满、送过了就都是空的
static func login_prize() -> Dictionary:
	var l: Dictionary = _open().login
	if l.n >= GrowTable.LOGIN.size():
		return {"item": {}, "coins": 0}
	var it := item(l.prize)
	return {"item": it, "coins": GrowTable.LOGIN_NONE if it.is_empty() else 0}

## 小总结：这张卡开始到现在赚了多少金币 {total, login 签到, scoop 铲屎, jobs 任务和补做, food 猫粮花掉的（不算进 total）, level 升级送的}
## 花掉的不会扣掉。断卡、换礼物、换新卡都从 0 开始；签满那天可以晚一点再叫一次，当天后来赚的也会算进去
## 铲屎的金币是别的档案加的，所以用「金币总数的变化 + 花掉的 - 其他几项」算；这里以外花金币的话会算少
static func week() -> Dictionary:
	var m: Dictionary = _open().login.sum
	var out := {"login": int(m.login), "jobs": int(m.jobs), "level": int(m.level), "food": int(m.food)}
	out.scoop = maxi(0, int(GameSave.d.coins) - int(m.from) + int(m.spent) - out.login - out.jobs - out.level)
	out.total = out.login + out.jobs + out.level + out.scoop
	return out

## 换一样礼物之前先问：{can 今天还能不能换, lose 会丢掉签了的几格}
static func can_swap() -> Dictionary:
	var l: Dictionary = _open().login
	return {"can": _today() > l.flip and l.n < GrowTable.LOGIN.size() and l.prize != "" and _gifts(_open()).size() > 1, "lose": int(l.n)}

## 换一样礼物，免费，一天一次。要重新连续签到；今天签过了就直接算新卡第 1 格，不再给金币
static func swap() -> bool:
	if not can_swap().can:
		return false
	var g := _open()
	var signed: bool = _today() <= g.login.date
	g.login.flip = _today()
	_new_card(g)
	if signed:
		g.login.n = 1
	else:
		g.login.date = ""
	GameSave.save()
	return true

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

## 做完一个任务。给金币和一点经验（PLAY 的 job）；马上换一个不同种的上来。没有在看得到的里面就不算
static func job_done(id: String) -> Dictionary:
	var g := _open()
	var got := _nothing()
	if not g.day.jobs.has(id):
		return got
	g.day.jobs.erase(id)
	g.day.done += 1
	g.day.last = id
	_draw_jobs(g)
	g.frac += GrowTable.JOB_COINS * (1.0 + care_more())
	got.coins = int(g.frac + 0.0001)
	g.frac = maxf(0.0, g.frac - got.coins)
	got.xp = _play_xp(g, "job")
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

## 已经解锁、但还没给玩家看过的。不锁等级的一开始就在小店，不算新东西。包括升过那一级之后才做好的东西
static func news() -> Array:
	var g := _open()
	return (GrowTable.LIST + GrowTable.BOX_MORE).filter(func(it: Dictionary) -> bool: return it.get("at", 1) > 0 and open_for(it.id) and not g.seen.has(it.id))

static func saw(id: String) -> void:
	var g := _open()
	if open_for(id) and not g.seen.has(id):
		g.seen.append(id)
		GameSave.save()

## 这样东西（或玩法）解锁了没有
static func open_for(id: String) -> bool:
	var it := item(id)
	return not it.is_empty() and _ready(it) and _opened(it, _open())

# ---- 小店 ----
static func item(id: String) -> Dictionary:
	for it: Dictionary in GrowTable.LIST + GrowTable.BOX_MORE:
		if it.id == id:
			return it
	return {}

static func sells(it: Dictionary) -> bool:
	return it.get("kind", "") in ["deco", "place"]

## 小店摆出来的：解锁了的和不锁等级的，买了的也在里面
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
	g.login.sum.spent += GrowTable.price(item(id))
	_keep(g, id)
	return true

## 标成「想要」，存起来，一次一样：现在买得到、还没买的装饰，或下一个盆；"" = 不要了。买到（或签到送到）就自动拿掉
## 画面写「还差多少金币」就好，不要写建议几级买
static func aim(id: String) -> bool:
	if id != "" and not _can_aim(id):
		return false
	_open().goal = id
	GameSave.save()
	return true

## 想要的那样：{id, name, price, have, short 还差多少}；没有就是 {}
static func goal() -> Dictionary:
	var id: String = _open().goal
	if id == "" or not _can_aim(id):
		return {}
	var it := item(id)
	return {"id": id, "name": it.name, "price": GrowTable.price(it), "have": int(GameSave.d.coins), "short": short(id)}

static func _can_aim(id: String) -> bool:
	return can_try(id) or box_next().get("id", "") == id

# ---- 里面 ----
static func _ready(it: Dictionary) -> bool:
	return all_ready or bool(it.get("ready", false))

static func _at(lv: int) -> Array:
	return GrowTable.LIST.filter(func(it: Dictionary) -> bool: return it.at == lv and _ready(it))

static func _today() -> String:
	return GameSave.day_of(GameSave.now())

## 上次签到之后漏了几天；还没签过、或上一张已经签满，是 -1（要开新卡，不算断）
static func _gap(l: Dictionary) -> int:
	return _days_between(l.date, _today()) - 1 if l.date != "" and l.n < GrowTable.LOGIN.size() else -1

## 签今天这一格，签满就送，然后存档
static func _stamp(g: Dictionary, got: Dictionary) -> void:
	g.login.date = _today()
	g.login.n += 1
	got.cell = int(g.login.n)
	got.coins += _add_login(g, GrowTable.LOGIN[got.cell - 1])
	if got.cell >= GrowTable.LOGIN.size():
		_prize(g, got)
	GameSave.save()

static func _prize(g: Dictionary, got: Dictionary) -> void:
	got.item = item(g.login.prize)
	if got.item.is_empty():
		got.coins += _add_login(g, GrowTable.LOGIN_NONE)
	else:
		_keep(g, got.item.id)
	got.week = week()

static func _add_login(g: Dictionary, n: int) -> int:
	g.login.sum.login += n
	GameSave.d.coins = int(GameSave.d.coins) + n
	return n

static func _new_sum() -> Dictionary:
	return {"from": int(GameSave.d.coins), "spent": 0, "login": 0, "jobs": 0, "level": 0, "food": 0}

static func _new_card(g: Dictionary) -> void:
	g.login.merge({"n": 0, "mends": 0, "before": g.login.prize, "prize": "", "sum": _new_sum()}, true)
	_draw_prize(g)

## 现在可以当礼物的：先看 300 的，全部有了才看 500 的
static func _gifts(g: Dictionary) -> Array:
	for price: int in GrowTable.LOGIN_GIFT:
		var pool := GrowTable.LIST.filter(func(it: Dictionary) -> bool: return GrowTable.price(it) == price and _giftable(it, g))
		if not pool.is_empty():
			return pool.map(func(it: Dictionary) -> String: return it.id)
	return []

## 池塘那块还长着草：先不送金鱼，也不叫人去擦池塘边
static func _pond_shut(id: Variant) -> bool:
	var y: Variant = GameSave.d.get("yard")
	return id == "goldfish" and y is Dictionary and y.get("land") is Array and not y.land.has("left1a")

static func _giftable(it: Dictionary, g: Dictionary) -> bool:
	return not _pond_shut(it.get("id")) and sells(it) and GrowTable.price(it) in GrowTable.LOGIN_GIFT and _ready(it) and g.lv >= it.at and not g.own.has(it.id)

## 定好这张卡送什么。还有效就不动，马上存档，所以重开、改时间都不能重抽；自己买了那一样才换
static func _draw_prize(g: Dictionary) -> void:
	var l: Dictionary = g.login
	var pool := _gifts(g)
	if l.n >= GrowTable.LOGIN.size() or _giftable(item(l.prize), g) or (pool.is_empty() and l.prize == ""):
		return
	if pool.size() > 1:
		pool.erase(l.before)                             # 连续两张不一样
	l.prize = "" if pool.is_empty() else pool.pick_random()
	GameSave.save()

## 手机日期以前设错在很远的以后：不要卡几年。今天算签过了，从第 1 格来，礼物不重抽
static func _far_date(l: Dictionary) -> void:
	for day: String in ["date", "flip"]:
		if l[day] != "" and _days_between(_today(), l[day]) > 2:
			l[day] = _today()
			if day == "date":
				l.n = 1
				l.mends = 0
				l.sum = _new_sum()

## 买的和送的都走这里；刚好是存钱目标就把目标拿掉
static func _keep(g: Dictionary, id: String) -> void:
	g.own.append(id)
	if g.goal == id:
		g.goal = ""
	GameSave.save()

static func _nothing() -> Dictionary:
	return {"coins": 0, "xp": 0, "ups": []}

## 把经验和金币加进去，够了就升级，然后存档
static func _earn(g: Dictionary, got: Dictionary) -> Dictionary:
	g.login.sum.jobs += got.coins
	g.xp += got.xp
	while g.xp >= GrowTable.need(g.lv) and (g.days <= 1 or g.day.ups < GrowTable.UPS_A_DAY):
		g.xp -= GrowTable.need(g.lv)
		g.lv += 1
		g.day.ups += 1
		var items := _at(g.lv)
		var gift: int = GrowTable.GIFT if items.is_empty() else 0
		got.coins += gift
		g.login.sum.level += gift
		got.ups.append({"level": int(g.lv), "items": items, "gift": gift})
	GameSave.d.coins = int(GameSave.d.coins) + got.coins
	_wear(g)
	GameSave.save()
	return got

static func _box_after() -> Dictionary:
	return item("box%d" % (int(GameSave.d.own.box) + 1))

## 盆看可以有几只猫，其他看等级
static func _opened(it: Dictionary, g: Dictionary) -> bool:
	return g.room >= it.cats if it.has("cats") else g.lv >= it.at

## 新猫什么时候可以来：看最新来的那只，跟人最熟的日子一天算一次
static func _new_cat(g: Dictionary) -> void:
	var cats: Dictionary = GameSave.d.cats
	g.cats = g.cats.filter(func(c: Array) -> bool: return cats.has(c[0]))
	for id: Variant in cats:
		if not g.cats.any(func(c: Array) -> bool: return c[0] == str(id)):
			g.cats.append([str(id), g.days])
			g.close = 0
	g.room = clampi(maxi(g.room, cats.size()), 1, GrowTable.CAT_POOP.size())
	if g.cats.is_empty() or cats.size() < g.room or g.room >= GrowTable.CAT_POOP.size() or _today() <= g.close_day:
		return
	if _is_close(cats[g.cats[-1][0]], g):
		g.close_day = _today()
		g.close += 1
		if g.close >= GrowTable.CAT_CLOSE[g.room - 1]:
			g.close = 0
			g.room = cats.size() + 1

static func _is_close(c: Variant, g: Dictionary) -> bool:
	if not c is Dictionary:
		return false
	var love: Variant = c.get("love")
	if c.get("care") is Dictionary and (love is float or love is int) and is_finite(love):
		return love >= GrowTable.CAT_LOVE
	return g.days - int(g.cats[-1][1]) >= GrowTable.CAT_DAYS

static func _cats() -> int:
	return clampi(GameSave.d.cats.size(), 1, GrowTable.CAT_POOP.size())

static func _stray(love: float) -> float:
	if love < 0.0 or is_nan(love):
		return GrowTable.LAWN_ANY
	var rows: Array = GrowTable.LAWN_LOVE
	for i in range(1, rows.size()):
		if love < rows[i][0]:
			return remap(love, rows[i - 1][0], rows[i][0], rows[i - 1][1], rows[i][1])
	return rows[-1][1]

## 体型平均拉多少，适中 = 1
static func _body() -> float:
	var cats: Array = GameSave.d.cats.values()
	var sum := 0.0
	for c: Variant in cats:
		sum += float(GameSave.PER_DAY.get(c.get("body", "mid") if c is Dictionary else "mid", 6)) / 6.0
	return sum / cats.size() if not cats.is_empty() else 1.0

static func _job(id: String) -> Dictionary:
	for j in GrowTable.JOBS:
		if j.id == id:
			return j
	return {}

## 这种事现在做不做得到
static func _can_do(j: Dictionary, g: Dictionary) -> bool:
	if j.is_empty() or not _ready(j) or j.id == "pond" and _pond_shut("goldfish"):
		return false
	var it := item(j.get("needs", ""))
	if it.is_empty():
		return j.get("needs", "") == ""
	return g.own.has(it.id) if sells(it) else _ready(it) and g.lv >= it.at

## 补到 3 个：不跟刚做完的、已经看得到的、要补做的同一种
static func _draw_jobs(g: Dictionary) -> void:
	g.day.jobs = g.day.jobs.filter(func(id: String) -> bool: return _can_do(_job(id), g) and not g.late.has(id))
	var left := maxi(0, mini(GrowTable.JOB_SHOW, GrowTable.JOB_MAX - int(g.day.done)))
	g.day.jobs = g.day.jobs.slice(0, left)                     # 旧存档：以前一天 6 张，多出来的收起来
	while g.day.jobs.size() < left:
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

static func _open() -> Dictionary:
	if not GameSave.d.get("grow") is Dictionary:
		GameSave.d.grow = {}
	var g: Dictionary = GameSave.d.grow
	_mend(g)
	_new_day(g)
	_new_cat(g)
	_wear(g)
	_draw_jobs(g)
	_far_date(g.login)
	_draw_prize(g)
	return g

## 少了的格子补上，坏掉的值换回预设，不认识的留着（新版本加的东西，旧版本不会弄丢）
static func _mend(g: Dictionary) -> void:
	g.lv = _whole(g.get("lv"), 1, LEVEL_MAX, 1)
	g.xp = _whole(g.get("xp"), 0, 100000, 0)
	_ruler(g)
	g.days = _whole(g.get("days"), 0, LEVEL_MAX, 0)
	if not g.get("upto") is String or not _is_day(g.upto):
		g.upto = ""
	g.late = _names(g.get("late"), true).slice(0, GrowTable.LATE_MAX).filter(func(id: String) -> bool: return not _job(id).is_empty())
	if not g.get("login") is Dictionary:
		g.login = {}
	for day: String in ["date", "flip"]:
		if not g.login.get(day) is String or not _is_day(g.login[day]):
			g.login[day] = ""
	for id: String in ["prize", "before"]:
		if not g.login.get(id) is String:
			g.login[id] = ""
	g.login.n = _whole(g.login.get("n"), 0, GrowTable.LOGIN.size(), 0)
	var sum := _new_sum()
	if g.login.get("sum") is Dictionary:
		for k: String in sum:
			sum[k] = _whole(g.login.sum.get(k), 0, 1000000000, sum[k])
	g.login.sum = sum
	g.login.mends = _whole(g.login.get("mends"), 0, GrowTable.MEND.size(), 0)
	g.frac = float(g.get("frac", 0.0)) if g.get("frac") is float and g.frac >= 0.0 and g.frac < 1.0 else 0.0
	g.drops = _whole(g.get("drops"), 0, GrowTable.DROPS.size() - 1, 0)
	g.meals = _whole(g.get("meals"), 0, GrowTable.BOWL_DAY, 0)
	if not g.get("meal_day") is String or not _is_day(g.meal_day) or (g.meal_day != "" and _days_between(_today(), g.meal_day) > 2):
		g.meal_day = ""
	g.room = _whole(g.get("room"), 1, GrowTable.CAT_POOP.size(), 1)
	g.close = _whole(g.get("close"), 0, GrowTable.CAT_CLOSE.max(), 0)
	if not g.get("close_day") is String or not _is_day(g.close_day) or (g.close_day != "" and _days_between(_today(), g.close_day) > 2):
		g.close_day = ""
	var known: Array = g.cats if g.get("cats") is Array else []
	g.cats = known.filter(func(c: Variant) -> bool: return c is Array and c.size() == 2 and c[0] is String and (c[1] is int or c[1] is float) and is_finite(c[1]))
	g.bowl = _whole(g.get("bowl"), 0, 1000000000000, 0)
	var tended := {}
	if g.get("tend") is Dictionary:
		for day: Variant in g.tend:                       # 太旧的、日期还没到的都丢掉
			var x: Variant = g.tend[day]
			if day is String and day != "" and _is_day(day) and (x is float or x is int) and is_finite(x):
				var ago := _days_between(day, _today())
				if ago >= -2 and ago <= GrowTable.CARE_DAYS:
					tended[day] = clampf(x, 0.0, 1.0)
	g.tend = tended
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
	var play := {}
	if g.day.get("play") is Dictionary:
		for what: Variant in g.day.play:
			if what is String:
				play[what] = _whole(g.day.play[what], 0, 100000, 0)
	g.day.play = play
	g.day.play_xp = _whole(g.day.get("play_xp"), 0, GrowTable.PLAY_MAX, 0)
	g.day.jobs = _names(g.day.get("jobs"))
	g.day.done = _whole(g.day.get("done"), 0, GrowTable.JOB_MAX, 0)
	if not g.day.get("last") is String:
		g.day.last = ""

## 旧存档：升级要的点数换了表，等级不动，这一级走了几成照比例换算。只做一次
static func _ruler(g: Dictionary) -> void:
	if _whole(g.get("ruler"), 1, 2, 1) == 2:
		return
	g.ruler = 2
	var old := float(GrowTable.NEED_OLD[g.lv - 1] if g.lv <= GrowTable.NEED_OLD.size() else GrowTable.NEED_OLD[-1])
	g.xp = ceili(g.xp * GrowTable.need(g.lv) / old)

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
			var idle: int = 1 if not g.day.did.has("clean") and from == g.day.date else 0       # 那天有打开，但没有清理
			_add_late(g, _days_between(from, today) - 1 + idle)
		g.day.did = []
		g.day.ups = 0
		g.day.play = {}
		g.day.play_xp = 0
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
		for it: Dictionary in GrowTable.LIST + GrowTable.BOX_MORE:
			if it.kind == kind and _opened(it, g) and not (kind == "box" and GrowTable.BOX_BUY and GrowTable.price(it) > 0):
				best = maxi(best, int(str(it.id).trim_prefix(kind)))
		own[kind] = maxi(int(own[kind]), mini(best, int(own.box) if kind == "litter" else best))
