class_name CatAway
extends RefCounted
## 「你不在的时候」：离开 4 小时以上再打开，选一样猫留下的痕迹，画面下面一句字幕。只选、只记，画在哪里由 yard_traces.gd 管。
## 没有金币、经验、好感，也不会催人回来。只说真的发生过的事：玩家做过的，或照作息算得出猫做过的。
## 资料放在自己的一格 GameSave.d.away =
##   {seen 上次还开着的时间, day 哪天说过了, said:{句子: 几时说的}, did:{玩家做过的事: 几时}, was:{上次看到的样子，拿来比出玩家做了什么},
##    first:{小店的东西: 猫第一次用的时间，以后写进日记}, now:{id, thing, seed, at 现在摆着的那一样}}

# 【定】= 用户说都照推荐（12-30）  【暂填】= 我们先放的数字
const GAP := 4 * 3600                       # 【定】离开多久才算
const REST := 14 * 86400                    # 【定】同一句多久内不重复
const LONG := 3 * 86400                     # 【暂填】离开这么久，算好几天没来
const KEEP := 8 * 3600                      # 【暂填】痕迹留多久才淡掉；关掉再开还在，不会再说一次
const NEW := 3 * 86400                      # 【暂填】玩家做过的事，几天内还算新的
const WARM := 30 * 60                       # 【暂填】睡醒多久内，窝还是暖的

## 句子。rank 小的先说：0 好几天没来  1 新摆、刚搬的东西  2 庭院的活  3 喂过、找到过、铲开的地、旧东西又用了  4 睡过、走过、时间
## did = 要玩家做过这件（did 那一格）才说；{物} 换成那样东西的名字
const LINES := {
	"long1": {"rank": 0, "say": "你不在的这几天，小脚印绕了庭院一大圈"},
	"long2": {"rank": 0, "say": "好多小脚印呀，每个角落都逛过了"},
	"new_cushion": {"rank": 1, "say": "软坐垫上，多了一个圆圆的印子"},
	"new_blanket": {"rank": 1, "say": "野餐垫上有一撮毛，有谁抢先躺过了"},
	"new_scratcher": {"rank": 1, "say": "猫抓板旁边有一撮毛，有谁来伸过懒腰"},
	"new_path": {"rank": 1, "say": "石板路上有小脚印，一格一格，刚刚好"},
	"new_goldfish": {"rank": 1, "say": "池塘边坐出了一个印子，看金鱼看了很久吧"},
	"new_any": {"rank": 1, "say": "{物}旁边绕了一圈小脚印，检查完毕"},
	"moved": {"rank": 1, "say": "{物}搬家了，小脚印也跟着来看看"},
	"leaves": {"rank": 2, "did": "leaves", "say": "扫好的落叶，被谁踩散了几片"},
	"twigs": {"rank": 2, "did": "twigs", "say": "漏了一根小树枝，被偷偷拨到这里来了"},
	"yarn": {"rank": 2, "did": "lost_yarn", "say": "毛线球又滚出来了，这次停在大树旁边"},
	"wiped": {"rank": 2, "did": "pond", "say": "刚擦好的池塘边，又有湿湿的小脚印"},
	"picket": {"rank": 2, "did": "fence", "say": "扶正的木板下有一撮毛，有谁来蹭过了"},
	"fed": {"rank": 3, "did": "fed", "say": "饭盆旁边掉了三颗猫粮，吃得好急呀"},
	"land": {"rank": 3, "did": "land", "say": "新开的草地上有一排小脚印，巡逻过了"},
	"found": {"rank": 3, "did": "found", "say": "草丛旁边有小脚印，在找下次躲的地方吧"},
	"cushion": {"rank": 3, "say": "软坐垫的印子，好像又圆了一点"},
	"blanket": {"rank": 3, "say": "野餐垫中间，压出了一只猫的形状"},
	"warm": {"rank": 4, "say": "草地上的窝还暖暖的，刚刚才起来"},
	"bed_tree": {"rank": 4, "say": "大树旁边的草压得圆圆的，有谁在这里睡过"},
	"bed_flowers": {"rank": 4, "say": "小花旁边有一个圆圆的窝"},
	"bed_grass": {"rank": 4, "say": "草地上有一个窝，刚好一只猫那么大"},
	"bed_hide": {"rank": 4, "say": "草丛旁边，压出了一个小小的窝"},
	"dawn": {"rank": 4, "say": "一大早，就有小脚印在草地上散过步"},
	"night": {"rank": 4, "say": "昨晚有谁在草地上，悄悄散了步"},
	"dew": {"rank": 4, "say": "早上的草地凉凉的，积了一小洼露水"},
	"fence": {"rank": 4, "say": "围栏边坐出了一个印子，那里风景很好吧"},
	"rub": {"rank": 4, "say": "大树脚下有一撮毛，有谁来蹭过背"},
	"deck": {"rank": 4, "say": "木台上有一排小脚印，从草地一路走上来"},
	"gate": {"rank": 4, "say": "小木门前有几个小脚印，去看看外面是谁经过"},
	"trowel": {"rank": 4, "say": "小脚印走到小铲子旁边，闻一闻就走了"},
	"bowl": {"rank": 4, "say": "饭盆旁边绕了半圈小脚印，看看有没有漏掉的"},
	"chest": {"rank": 4, "say": "木箱旁边绕了一圈小脚印，在想怎么跳上去吧"},
	"box": {"rank": 4, "say": "从猫砂盆出来的小脚印，跑得好快呀"},
	"turn": {"rank": 4, "say": "小脚印走到一半转了弯，看到蝴蝶了吗"},
	"round": {"rank": 4, "say": "草地上有一圈小脚印，在追自己的尾巴吧"},
	"run": {"rank": 4, "say": "这段小脚印隔得好开，是用跑的"},
	"shop": {"rank": 4, "say": "小店前面有小脚印，也去看新东西了"},
	"leaf": {"rank": 4, "say": "有一片叶子被拨来拨去，玩到这里就忘了"},
	"seats": {"rank": 4, "say": "草地上坐出两个印子，换个位置继续发呆"},
	"mat": {"rank": 4, "say": "木台上留了一撮毛，有谁在这里伸过懒腰"},
	"pond": {"rank": 4, "say": "池塘边有几个湿湿的小脚印"}}
const JOBS: Array[String] = ["leaves", "twigs", "lost_yarn", "pond", "fence"]

static var rng := RandomNumberGenerator.new()

# ---------------------------------------------------------------- 给画面用的
## 回来了吗：回传离开了几秒，没有离开（或今天说过了）= 0。叫了就算看到，所以一次离开只会有一次
static func back() -> int:
	var a := _open()
	var t := GameSave.now()
	var gone: int = t - int(a.seen)
	a.seen = t
	_compare(a)                                    # 走之前最后一刻买的、搬的
	if gone < GAP or a.day == GameSave.day_of(t) or GameSave.d.cats.is_empty():
		return 0
	return gone

## 还开着：记时间，顺便比出玩家刚做了什么
static func here() -> void:
	var a := _open()
	a.seen = GameSave.now()
	_compare(a)

## 从 can（[[句子, 东西], …] 现在庭院里画得出来的）里选一样，记下来。都说过了就选最久没说的。回传 {id, thing, seed, at}
static func pick(can: Array, gone: int) -> Dictionary:
	var a := _open()
	var t := GameSave.now()
	var fit := can.filter(func(q: Array) -> bool: return _true(a, q[0], q[1], gone, t))
	if fit.is_empty():
		return {}
	var fresh := fit.filter(func(q: Array) -> bool: return t - _said(a, q) >= REST)
	if fresh.is_empty():
		fit.sort_custom(func(x: Array, y: Array) -> bool: return _said(a, x) < _said(a, y))
		fresh = [fit[0]]
	var best: int = fresh.map(func(q: Array) -> int: return LINES[q[0]].rank).min()
	fresh = fresh.filter(func(q: Array) -> bool: return LINES[q[0]].rank == best)
	var got: Array = fresh[rng.randi() % fresh.size()]
	a.said[_key(got)] = t
	a.day = GameSave.day_of(t)
	if str(got[0]).begins_with("new_") and not a.first.has(got[1]):
		a.first[got[1]] = t
	for w: String in ["new:" + str(got[1]), "moved:" + str(got[1]), str(LINES[got[0]].get("did", ""))]:
		a.did.erase(w)                             # 说过了，就不再是新的
	a.now = {"id": got[0], "thing": got[1], "seed": rng.randi() % 100000, "at": t}
	GameSave.save()
	return a.now

## 现在该摆着哪一样；没有、或放太久了 = {}
static func now() -> Dictionary:
	var a := _open()
	return a.now if a.now.has("id") and GameSave.now() - int(a.now.at) < KEEP else {}

static func words(q: Dictionary) -> String:
	var it := YardGrow.item(str(q.thing))
	return str(LINES[q.id].say).replace("{物}", str(it.get("name", THINGS.get(str(q.thing).get_slice("#", 0), "它"))))

## 搬得动、又不是小店买的
const THINGS := {"chest": "木箱", "food": "饭盆", "litter": "猫砂盆", "bush1": "草丛", "bush3": "草丛", "bush4": "草丛", "bush5": "草丛", "stone3": "石头",
	"daisy_pink": "小花", "daisy_cream": "小花"}

## 离开的时候，猫最后一次睡在作息的哪里："tree"、"near"… 没睡 = ""；and 醒来多久了
static func bed(id: String, gone: int) -> Array:
	var c: Variant = GameSave.d.cats.get(id)
	if not c is Dictionary or not c.get("nap") is Dictionary:
		return ["", 0]
	var shift := float(c.nap.get("shift", 0.0))
	var spots: Array = CatRoutine.T.SLEEP_AT[CatRoutine.tier(id)]
	var t := GameSave.now()
	for ago in range(300, mini(gone, 86400), 300):
		if CatRoutine._plan_asleep(id, t - ago, shift):
			var n := floori(CatRoutine._cat_time(t - ago, shift) / (3.0 * 3600))
			return [spots[int(CatRoutine._dice(id, n, "spot") * spots.size())], ago]
	return ["", 0]

# ---------------------------------------------------------------- 里面
static func _key(q: Array) -> String:
	return q[0] + (":" + str(q[1]) if q[1] != "" else "")

static func _said(a: Dictionary, q: Array) -> int:
	return int(a.said.get(_key(q), 0))

## 这句现在是不是真的
static func _true(a: Dictionary, id: String, thing: String, gone: int, t: int) -> bool:
	var l: Dictionary = LINES[id]
	var recent := func(what: String) -> bool: return a.did.has(what) and t - int(a.did[what]) < NEW + gone
	if l.rank == 0:
		return gone >= LONG
	if id.begins_with("new_"):
		return recent.call("new:" + thing) or id != "new_any" and not a.first.has(thing)          # 以前就买了、还没说过的，也从这句开始
	if id == "moved":
		return recent.call("moved:" + thing)
	if l.has("did") and not recent.call(l.did):
		return false
	var hour: int = GameSave._local(t).hour
	match id:
		"cushion", "blanket":                      # 「又」：要先说过第一次
			return a.first.has(thing)
		"dawn", "dew":
			return hour >= 5 and hour < 10
		"night":
			return hour >= 5 and hour < 12 and gone >= hour * 3600
	return true

static func _open() -> Dictionary:
	if not GameSave.d.get("away") is Dictionary:
		GameSave.d.away = {"seen": _last_visit()}
	var a: Dictionary = GameSave.d.away
	var t := GameSave.now()
	for k: String in ["said", "did", "was", "first", "now"]:
		if not a.get(k) is Dictionary:
			a[k] = {}
	if not GameSave._num(a.get("seen")) or a.seen > t or a.seen < CatCare.OLDEST:           # 坏掉，或手机时间被调回去
		a.seen = t
	if not a.get("day") is String or a.day > GameSave.day_of(t):
		a.day = ""
	for k: String in ["said", "did"]:
		for q: Variant in a[k].keys():
			if not GameSave._num(a[k][q]) or a[k][q] > t:
				a[k].erase(q)
	if not a.now.is_empty() and not (LINES.has(a.now.get("id")) and a.now.get("thing") is String and GameSave._num(a.now.get("seed")) and GameSave._num(a.now.get("at")) and a.now.at <= t):
		a.now = {}
	return a

## 以前的存档没有这一格：看打开前那一份里，猫上次被看到是几时
static func _last_visit() -> int:
	var old: Variant = GameSave._parse(GameSave._read(GameSave.key + "_bak"))
	var best := 0
	if old is Dictionary and old.get("cats") is Dictionary:
		for c: Variant in old.cats.values():
			if c is Dictionary and c.get("nap") is Dictionary and GameSave._num(c.nap.get("seen")):
				best = maxi(best, int(c.nap.seen))
	return best if best > 0 else GameSave.now()

## 跟上次看到的样子比，不用别的程式来通知
static func _compare(a: Dictionary) -> void:
	var g := YardGrow._open()
	var y: Dictionary = GameSave.d.yard if GameSave.d.get("yard") is Dictionary else {}
	var is_ := {"own": g.own.duplicate(), "moved": y.moved.duplicate(true) if y.get("moved") is Dictionary else {}, "land": y.land.size() if y.get("land") is Array else 0,
		"job": "%s %s %s" % [g.day.date, g.day.last, g.day.done], "fed": int(g.bowl), "found": "%s %s" % [g.day.date, YardGrow.plays("hide")]}
	var was: Dictionary = a.was
	a.was = is_
	if was.is_empty() or not was.get("own") is Array or not was.get("moved") is Dictionary:
		return
	var t := GameSave.now()
	for id: Variant in is_.own:
		if not was.own.has(id):
			a.did["new:" + str(id)] = t
	for id: Variant in is_.moved:
		if not _same(was.moved.get(id), is_.moved[id]) and not a.did.has("new:" + str(id)):          # 刚买的，自己会找位置
			a.did["moved:" + str(id)] = t
	if is_.land > int(was.get("land", 0)):
		a.did.land = t
	if is_.job != was.get("job") and int(g.day.done) > 0 and str(g.day.last) in JOBS:
		a.did[str(g.day.last)] = t
	if is_.fed != int(was.get("fed", 0)) and CatBowl.fed_today():
		a.did.fed = t
	if is_.found != was.get("found") and YardGrow.plays("hide") > 0:
		a.did.found = t

static func _same(a: Variant, b: Variant) -> bool:
	return a is Array and b is Array and a.size() == 2 and b.size() == 2 and absf(a[0] - b[0]) + absf(a[1] - b[1]) < 1.0
