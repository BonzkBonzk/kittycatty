class_name GameSave
extends RefCounted
## 唯一的存档。每个功能只写自己的一格，不认识的格子原样保留，所以旧版本不会弄丢新版本的东西。
##   网页：localStorage[key]，另有 key + "_bak" 是上一次读得到的存档。电脑：user://<key>.json
##   {v, coins, frac, own:{litter 0-4, box 0-4}, cats:{id:{name, body, love}},
##    poop:{last, list:[{cat, at, u, v, kind, hide}]}, day:{date, clean, pet, feed}, found:{}, yard:{…庭院自己写}}
## 好感（love）只在程式里用，不能显示。

const V := 1
const CAP := {"thin": 8, "mid": 9, "fat": 12}      # 最多积几坨（约 36 小时）
const PER_DAY := {"thin": 5, "mid": 6, "fat": 8}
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
		"poop": {"last": t, "list": [{"cat": "", "at": t - 3 * 3600 - 1260, "u": 0.42, "v": 0.45, "kind": 0, "hide": "coin10"}]},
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
				"kind": clampi(int(p.get("kind", 0)) if _num(p.get("kind", 0)) else 0, 0, 3), "hide": str(p.get("hide", ""))})
	d.poop.list = ok

## 把不在的时候拉的算出来。时间照每天坨数平均排，再错开一点；算好就存，不会变
static func settle() -> void:
	var t := now()
	var ids: Array = d.cats.keys()
	if ids.is_empty() or int(d.poop.last) > t:       # 还没养猫；或手机时间被调回去
		d.poop.last = t
		return
	var cat: Dictionary = d.cats[ids[0]]              # 以后多只猫：每只各算各的
	var body: String = cat.get("body", "mid")
	var gap: int = 86400 / int(PER_DAY.get(body, 6))
	var n: int = (t - int(d.poop.last)) / gap
	var room: int = maxi(0, int(CAP.get(body, 9)) - d.poop.list.size())
	var first: int = d.poop.last
	for i in mini(n, room):
		var at := first + gap * (i + 1) + randi_range(-gap / 4, gap / 4)
		add_poop(str(ids[0]), mini(at, t - 60 * (mini(n, room) - i)))
	d.poop.last = t if n > room or d.poop.list.size() >= int(CAP.get(body, 9)) else first + gap * n

static func add_poop(cat: String, at: int) -> void:
	var best := Vector2(0.5, 0.5)
	var far := -1.0
	for i in 40:                                      # 离其他的越远越好，才不会叠在一起
		var c := Vector2(randf(), randf())
		var near := 9.0
		for p: Dictionary in d.poop.list:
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
	d.poop.list.append({"cat": cat, "at": at, "u": best.x, "v": best.y, "kind": 3 if randf() < 0.07 else randi() % 3, "hide": hide})

static func cat_name(id: String) -> String:
	return str(d.cats[id].get("name", "？？？")) if d.cats.has(id) else "？？？"

## 每坨多少金币：三种体型每天总数一样，零头留到下次
static func earn_poop() -> int:
	var body := "mid"
	if not d.cats.is_empty():
		body = d.cats.values()[0].get("body", "mid")
	d.frac += ShopItems.BOX[int(d.own.box)].coins * 6.0 / float(PER_DAY.get(body, 6))
	var whole := int(floor(d.frac + 0.0001))
	d.frac = maxf(0.0, d.frac - whole)
	d.coins += whole
	return whole

## 全部清完：每天第一次有好感（不显示）
static func cleaned() -> void:
	new_day()
	if not d.day.clean:
		d.day.clean = true
		for c: Dictionary in d.cats.values():
			c.love = minf(100.0, float(c.get("love", 10.0)) + ShopItems.BOX[int(d.own.box)].love)
	save()

static func new_day() -> void:
	var today := day_of(now())
	if d.day.date != today:
		d.day = {"date": today, "clean": false, "pet": false, "feed": false}

static func buy(kind: String) -> bool:
	var next := int(d.own[kind]) + 1
	var list: Array = ShopItems.LIST[kind]
	if next >= list.size() or d.coins < list[next].price or (kind == "litter" and next > d.own.box):
		return false
	d.coins -= list[next].price
	d.own[kind] = next
	save()
	return true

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
