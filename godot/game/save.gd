class_name GameSave
extends RefCounted
## 唯一的存档。每个功能只写自己的一格，不认识的格子原样保留，所以旧版本不会弄丢新版本的东西。
##   网页：localStorage[key]，另有 key + "_bak" 是上一次读得到的存档。电脑：user://<key>.json
##   {v, coins, frac, own:{litter 0-4, box 0-4}, cats:{id:{name, body, love, care: CatCare 写, nap: CatRoutine 写}},
##    poop:{last 算到几时, first 看完故事后第一坨几时（拉了就没有这格）, clean 上次全部清完, turn 轮到哪只猫, list:[{cat, at, u, v, kind 样子 0-3, hide, what "poop"/"pee", where "box"/"lawn"}]},
##    day:{date, clean, pet, feed}, found:{}, yard:{…庭院自己写}, grow:{…YardGrow 写}}
## 一天几坨、放哪里、一坨几个金币、盆的价钱，全部看 grow.gd 和 grow_table.gd，这里不再写一份。
## 好感（love）只在程式里用，不能显示。

const V := 1
const PER_DAY := {"thin": 5, "mid": 6, "fat": 8}   # 体型差多少：胖的多、每坨少赚一点，一天的总数一样
const LONG := 7 * 86400                            # 离开更久也只算前面这几天：盆和草坪早就满了
const FIRST := 300                                 # 看完开头故事住进庭院，几秒以后有第一坨【建议 5 分钟】
const FINDS: Array[String] = ["sock", "yarn", "fish", "bell"]

static var key := "kittycatty_save"
static var d := {}
static var fake_now := 0          # 测试用：假装现在是这个时间
static var broken := false        # 上次的存档读不出来（没有被盖掉，在 _bad 里）

static func now() -> int:
	return fake_now if fake_now > 0 else int(Time.get_unix_time_from_system())

static func fresh() -> Dictionary:
	var t := now()
	return {"v": V, "coins": 0, "frac": 0.0, "own": {"litter": 0, "box": 0}, "cats": {},
		"poop": {"last": t, "clean": t, "turn": 0, "list": [{"cat": "", "at": t - 3 * 3600 - 1260, "u": 0.42, "v": 0.45, "kind": 0, "hide": "coin10", "what": "poop", "where": "lawn"}]},
		"day": {"date": "", "clean": false, "pet": false, "feed": false}, "found": {}, "yard": {}}

static func load_all() -> Dictionary:
	broken = false
	var raw := _read(key)
	var got: Variant = _parse(raw)
	if got == null and raw != "":
		_write(key + "_bad", raw)
		broken = true
		got = _parse(_read(key + "_bak"))
	elif got != null:
		_write(key + "_bak", raw)
	d = _fill(got if got != null else {}, fresh())
	_clean_up()
	settle()
	return d

static func save() -> bool:
	return _write(key, JSON.stringify(d))

## 少了的格子补上，多的留着；种类不对的换回预设
static func _fill(have: Dictionary, base: Dictionary) -> Dictionary:
	for k in base:
		if not have.has(k) or (typeof(have[k]) != typeof(base[k]) and not (_num(have[k]) and _num(base[k]))):
			have[k] = base[k]
		elif base[k] is Dictionary:
			_fill(have[k], base[k])
	return have

static func _num(x: Variant) -> bool:
	return x is int or x is float

static func _clean_up() -> void:
	d.coins = maxi(0, int(d.coins))
	d.own.box = clampi(int(d.own.box), 0, 4)
	d.own.litter = clampi(int(d.own.litter), 0, d.own.box)
	var ok := []
	for p: Variant in d.poop.list:
		if p is Dictionary and _num(p.get("at")) and _num(p.get("u")) and _num(p.get("v")):
			ok.append({"cat": str(p.get("cat", "")), "at": int(p.at), "u": clampf(p.u, 0, 1), "v": clampf(p.v, 0, 1),
				"kind": clampi(int(p.get("kind", 0)) if _num(p.get("kind", 0)) else 0, 0, 3), "hide": str(p.get("hide", "")),
				"what": "pee" if str(p.get("what", "")) == "pee" else "poop",
				"small": p.small if p.get("small") is bool else _small(str(p.get("cat", ""))),
				"where": str(p.get("where", "")) if str(p.get("where", "")) in ["box", "lawn"] and d.own.box > 0 else _usual()})      # 旧存档没有写放哪里
	d.poop.list = ok
	d.poop.turn = maxi(0, int(d.poop.turn))
	d.poop.clean = int(d.poop.clean)

static func _usual() -> String:
	return "box" if int(d.own.box) > 0 else "lawn"

## 把不在的时候拉的算出来。时间照每天坨数平均排，再错开一点；算好就存，不会变
static func settle() -> void:
	var t := now()
	var ids: Array = d.cats.keys()
	if int(d.poop.clean) > t:                         # 手机时间被调回去
		d.poop.clean = t
	if ids.is_empty() or int(d.poop.last) > t:       # 还没养猫；或手机时间被调回去
		d.poop.last = t
		return
	if _num(d.poop.get("first")) and t >= int(d.poop.first):
		add_poop(str(ids[0]), int(d.poop.first))
		d.poop.erase("first")
	var gap := int(86400.0 / YardGrow.poop_day())
	var first: int = d.poop.last
	var n: int = (t - first) / gap
	for i in mini(n, LONG / gap):
		var at := mini(first + gap * (i + 1) + randi_range(-gap / 4, gap / 4), t - 60 * (n - i))
		var id := str(ids[int(d.poop.turn) % ids.size()])
		var lawn := count("lawn")
		var cat: Variant = d.cats[id]
		var love: Variant = cat.get("love") if cat is Dictionary else null
		var got := YardGrow.drop(d.poop.list.size(), lawn, (at - int(d.poop.clean)) / 86400.0, float(love) if _num(love) else -1.0)
		d.poop.turn = (int(d.poop.turn) + 1) % ids.size()
		if got.where != "":
			add_poop(id, at, got.kind, got.where)
	d.poop.last = first + gap * n

## 盆里（"box"）或草坪上（"lawn"）有几坨
static func count(where: String) -> int:
	return d.poop.list.filter(func(p: Dictionary) -> bool: return p.where == where).size()

## 铲完了还没洗干净的脏印：[[x, y, 多脏], …]，中途退出时留着，下次接着洗
static func left(where: String) -> Array:
	var all: Variant = d.poop.get("left", {})
	var l: Variant = all.get(where, []) if all is Dictionary else []
	return l.filter(func(s: Variant) -> bool: return s is Array and s.size() == 3 and s.all(_num)) if l is Array else []

static func leave(where: String, l: Array) -> void:
	if not d.poop.get("left") is Dictionary:
		d.poop.left = {}
	d.poop.left[where] = l

## 到处都干净了：没有便便，也没有没洗完的
static func tidy() -> bool:
	return d.poop.list.is_empty() and left("box").is_empty() and left("lawn").is_empty()

static func add_poop(cat: String, at: int, what := "poop", where := "") -> void:
	if where == "":
		where = _usual()
	var best := Vector2(0.5, 0.5)
	var far := -1.0
	for i in 40:                                      # 离其他的越远越好，才不会叠在一起
		var c := Vector2(randf(), randf())
		var near := 9.0
		for p: Dictionary in d.poop.list:
			if p.where == where:
				near = minf(near, c.distance_to(Vector2(p.u, p.v)))
		if near > far:
			far = near
			best = c
		if near > 0.45:
			break
	var hide := ""
	var r := randf()
	if r < 0.3 / 6.0:                                 # 一天约 0.3 次金币
		hide = "coin" + str([5, 10, 20].pick_random())
	elif r < 0.17:
		hide = FINDS.pick_random()
	d.poop.list.append({"cat": cat, "at": at, "u": best.x, "v": best.y, "kind": 3 if randf() < 0.07 and what == "poop" else randi() % 3, "hide": hide, "what": what, "where": where, "small": _small(cat)})

## 小猫拉的比较小。拉的时候就记下来，它长大了旧的那几坨也不会突然变大
static func _small(cat: String) -> bool:
	var c: Variant = d.get("cats", {}).get(cat)
	return c is Dictionary and c.get("age", "adult") == "kitten"

static func cat_name(id: String) -> String:
	if not d.cats.has(id):
		return "？？？"
	var n := str(d.cats[id].get("name", "？？？"))
	return n if n != "" else "小猫"          # 先暂时养着，还没取名（开头故事演完）

## 取过名字了没有。没有 = 还没正式领养：围栏上先不挂名牌
static func named(id: String) -> bool:
	return d.cats.has(id) and str(d.cats[id].get("name", "")) != ""

## 铲了一坨，加几个金币。零头留到下次
static func earn_poop(what := "poop") -> int:
	d.frac += YardGrow.poop_worth(what)
	var whole := int(floor(d.frac + 0.0001))
	d.frac = maxf(0.0, d.frac - whole)
	d.coins += whole
	return whole

## 清理完一次。盆和草坪全部干净了才算：每天第一次有好感（不显示）。回传是不是全部干净了
static func cleaned() -> bool:
	new_day()
	var all := tidy()
	if all:
		d.poop.clean = now()
		if not d.day.clean:
			d.day.clean = true
			for c: Variant in d.cats.values():
				if c is Dictionary:
					c.love = minf(100.0, float(c.get("love", 10.0)) + ShopItems.BOX_LOVE[int(d.own.box)])
	save()
	return all

static func new_day() -> void:
	var today := day_of(now())
	if d.day.date != today:
		d.day = {"date": today, "clean": false, "pet": false, "feed": false}

# ---- 时间写成人话，用手机的当地时间 ----
static func _local(t: int) -> Dictionary:
	return Time.get_datetime_dict_from_unix_time(t + int(Time.get_time_zone_from_system().bias) * 60)

static func day_of(t: int) -> String:
	var l := _local(t)
	return "%04d-%02d-%02d" % [l.year, l.month, l.day]

static func when(at: int) -> String:
	var t := now()
	if t - at < 120:
		return "刚刚"
	var l := _local(at)
	var part: String = "凌晨" if l.hour < 5 else "早上" if l.hour < 11 else "中午" if l.hour < 13 else "下午" if l.hour < 18 else "晚上"
	var day := "%d月%d日" % [l.month, l.day]
	for i in 3:
		if day_of(at) == day_of(t - i * 86400):
			day = ["今天", "昨天", "前天"][i]
			break
	return "%s%s %d:%02d" % [day, part, 12 if l.hour % 12 == 0 else l.hour % 12, l.minute]

# ---- 读写 ----
static func _parse(raw: String) -> Variant:
	if raw == "":
		return null
	var j := JSON.new()
	return j.data if j.parse(raw) == OK and j.data is Dictionary else null

static func _read(k: String) -> String:
	if OS.has_feature("web"):
		var r: Variant = JavaScriptBridge.eval("(()=>{try{return localStorage.getItem(%s)||''}catch(e){return ''}})()" % JSON.stringify(k), true)
		return r if r is String else ""
	return FileAccess.get_file_as_string("user://%s.json" % k) if FileAccess.file_exists("user://%s.json" % k) else ""

static func _write(k: String, text: String) -> bool:
	if OS.has_feature("web"):
		return bool(JavaScriptBridge.eval("(()=>{try{localStorage.setItem(%s,%s);return true}catch(e){return false}})()" % [JSON.stringify(k), JSON.stringify(text)], true))
	var f := FileAccess.open("user://%s.json" % k, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(text)
	f.close()
	return true
