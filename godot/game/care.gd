class_name CatCare
extends RefCounted
## 照顾规则：饱肚、好感、哪里给摸、体型。只算数，没有画面。
## 资料放在 GameSave.d.cats[id]：love、body 是本来就有的，其余全部在 care 这一格，别人不用管。
##   care = {at, full, lost, tier, open:[部位], met:[部位], lean, extra 上一餐之后有没有多喂, came 哪天来的, grew 长大了还没演, day:{date, pet, play, feed, fed, more, swat}}
## 每个函数一开始都会先把不在的时间算进来，所以谁先叫、一天叫几次，结果都一样。
## 好感、分档、解锁都只在程式里用，不能写在画面上。

# ---- 数值，要调只改这里。【定】= 已经定案  【建议】= 设计里写的，还没确认  【暂填】= 设计没写，先放一个 ----
const START_LOVE := 10.0           # 【建议】领养时的好感
const START_FULL := 70.0           # 【建议】领养时的饱肚（0 到 100）
const HUNGER := 4.0                # 【建议】饱肚每小时掉多少，吃饱约撑 25 小时
const HUNGRY_LOVE := 0.05          # 【建议】饿到 0 之后，好感每小时掉多少
const AWAY_MAX := 10.0             # 【定】离开一次，好感最多掉这么多。摸过、玩过或喂过才算回来，只打开看看不算
const DAY_MAX := {"pet": 2.2, "play": 1.2, "feed": 0.5}     # 【建议】每天最多加多少好感。每天来，约第 3、10、14、18 天各升一档
const FILL_SECS := 60.0            # 【暂填】摸满（或玩满）一天的份要几秒
const STEPS: Array[float] = [20.0, 48.0, 64.0, 80.0]        # 【建议】好感分五档的界线
const STEP_BACK := 5.0             # 【建议】要低过界线这么多才降档，才不会来回跳
## 【定】每个部位解锁的好感不同；【建议】对应哪一档（0 到 4）
const PARTS := {"head": 0, "cheek": 0, "chin": 1, "back": 2, "tail": 3, "paw": 3, "belly": 4}
const SWAT_LOVE := 0.3             # 【建议】硬摸到被拍才扣
const SWAT_MAX := 1.0              # 【建议】一天最多扣这么多
const SULK_SECS := 30              # 【建议】被拍之后多久和好
const BODIES: Array[String] = ["thin", "mid", "fat"]        # 【定】只有中猫有三种；一天一餐，同一天再加久了会变胖
const LEAN_STEP := 7               # 【建议】有 7 天多喂就变胖；恢复一天一餐，约 7 天变回中。瘦的猫好好吃 7 天也变回中
const GROW_DAY := 7                # 【定】小猫来的第几天长大（来的那天算第 1 天）
const WAND_NEAR := 1.2             # 【建议】逗猫棒离猫多近算近，用几个猫身长算。近的用手拍，远的扑上来

## 体型的图和动作都接好之后才打开。关着的时候倾向一直是 0，所以打开那天是从头算，不会突然变样
static var body_changes := false

const OLDEST := 1735689600         # 2025-01-01，游戏还没有的时候；比这个早就是坏掉的时间
const TINY := 0.00001              # 小数误差
static var _sulk := {}             # id → 几时被拍的；关掉游戏就忘了，不用存

# ---- 给画面用的 ----
## 开游戏、回到游戏时叫一次：把每只猫不在的时间算进来
static func open_all() -> void:
	for id: Variant in GameSave.d.cats:
		_open(str(id))

## 熟到第几档，0（爱理不理）到 4（黏人）。猫的反应看这个，不要直接看 love
static func tier(id: String) -> int:
	var c := _open(id)
	return 0 if c.is_empty() else int(c.care.tier)

static func hungry(id: String) -> bool:
	var c := _open(id)
	return not c.is_empty() and c.care.full <= 0.0

static func can_pet(id: String, part: String) -> bool:
	var c := _open(id)
	return not c.is_empty() and c.care.open.has(part)

## 手正在摸，每一帧叫。secs = 这一帧几秒。回传：
##   "ok" 给摸   "first" 这个部位第一次给摸（只会有一次）   "no" 还不给摸   "away" 刚拍完你，还没和好
static func pet(id: String, part: String, secs: float) -> String:
	var c := _open(id)
	if c.is_empty() or not c.care.open.has(part):
		return "no"
	if sulking(id):
		return "away"
	_gain(c, "pet", secs)
	if c.care.met.has(part):
		return "ok"
	c.care.met.append(part)
	GameSave.save()
	return "first"

## 正在玩，每一帧叫
static func play(id: String, secs: float) -> void:
	var c := _open(id)
	if not c.is_empty():
		_gain(c, "play", secs)

## 手放开、玩完时叫：存档。摸的时候不存，免得每一帧都写
static func let_go() -> void:
	GameSave.save()

## 被拍到时叫。拍两下、叫两次也只算一次
static func swatted(id: String) -> void:
	var c := _open(id)
	if c.is_empty() or sulking(id):
		return
	_sulk[id] = GameSave.now()
	var less := minf(SWAT_LOVE, SWAT_MAX - c.care.day.swat)
	c.care.day.swat += less
	c.love = maxf(0.0, c.love - less)
	_sort(c)
	GameSave.save()

static func sulking(id: String) -> bool:
	var gone: int = GameSave.now() - int(_sulk.get(id, -SULK_SECS))
	return gone >= 0 and gone < SULK_SECS

## 今天吃过了没有。是 true 还要加，画面先问 MORE_ASK，确定了才叫 feed()
static func fed_today(id: String) -> bool:
	var c := _open(id)
	return not c.is_empty() and c.care.day.fed

const MORE_ASK := "今天已经吃过了，确定要加吗？"

## 加了一次猫粮，猫就会吃。只在玩家加猫粮时叫，猫自己走去盆边吃不要叫，所以一盆分早晚两次吃也只算一餐。
## 回传 "first" 今天的正餐（算好感）、"more" 多喂的（只会让中猫慢慢变胖，一天多喂几次都只算一次）、"" 没有这只猫
static func feed(id: String) -> String:
	var c := _open(id)
	if c.is_empty():
		return ""
	c.care.full = 100.0
	c.care.lost = 0.0
	var first: bool = not c.care.day.fed
	if first:
		c.care.day.fed = true
		_add(c, "feed", DAY_MAX.feed)
		if not c.care.extra:
			_lean(c, -1)
		c.care.extra = false
	elif not c.care.day.more:
		c.care.day.more = true
		c.care.extra = true
		_lean(c, 1)
	GameSave.save()
	return "first" if first else "more"

## 小猫刚长成中猫：只会有一次 true，画面演长大
static func just_grew(id: String) -> bool:
	var c := _open(id)
	if c.is_empty() or not c.care.grew:
		return false
	c.care.grew = false
	GameSave.save()
	return true

## 逗猫棒离猫 far 个身长：近的 "bat" 用手拍，远的 "pounce" 扑上来
static func wand(far: float) -> String:
	return "bat" if far <= WAND_NEAR else "pounce"

# ---- 里面 ----
static func _open(id: String) -> Dictionary:
	var c: Variant = GameSave.d.get("cats", {}).get(id)
	if not c is Dictionary:
		return {}
	_mend(c)
	_settle(c)
	_new_day(c.care.day)
	_grow(c)
	_sort(c)
	return c

## 少了的格子补上，坏掉的值换回预设，不认识的留着
static func _mend(c: Dictionary) -> void:
	c.love = _within(c.get("love"), 0.0, 100.0, START_LOVE)
	if not c.get("care") is Dictionary:
		c.care = {}
	var k: Dictionary = c.care
	k.at = int(_within(k.get("at"), OLDEST, INF, GameSave.now()))
	k.full = _within(k.get("full"), 0.0, 100.0, START_FULL)
	k.lost = _within(k.get("lost"), 0.0, AWAY_MAX, 0.0)
	k.tier = int(_within(k.get("tier"), 0.0, STEPS.size(), 0.0))
	k.lean = int(_within(k.get("lean"), -LEAN_STEP, LEAN_STEP, 0.0))
	for list: String in ["open", "met"]:
		if not k.get(list) is Array:
			k[list] = []
	if not k.get("day") is Dictionary:
		k.day = {}
	if not k.day.get("date") is String:
		k.day.date = ""
	for flag: String in ["fed", "more"]:
		if not k.day.get(flag) is bool:
			k.day[flag] = false
	for flag: String in ["extra", "grew"]:
		if not k.get(flag) is bool:
			k[flag] = false
	if not k.get("came") is String or not k.came.is_valid_filename() or k.came.length() != 10 or not k.came.replace("-", "").is_valid_int():
		k.came = GameSave.day_of(GameSave.now())
	for what: String in DAY_MAX:
		k.day[what] = _within(k.day.get(what), 0.0, DAY_MAX[what], 0.0)
	k.day.swat = _within(k.day.get("swat"), 0.0, SWAT_MAX, 0.0)

## 不是数字、无限大、比 low 小很多的时间 → 预设；其余夹在范围里
static func _within(x: Variant, low: float, high: float, other: float) -> float:
	if not (x is int or x is float) or not is_finite(x) or (high == INF and x < low):
		return other
	return clampf(x, low, high)

## 不在的时间：先扣饱肚，扣完了剩下的时间才扣好感。lost 记住这次离开已经扣了多少，所以分几次算跟一次算一样
static func _settle(c: Dictionary) -> void:
	var t := GameSave.now()
	var hours := maxf(0.0, t - c.care.at) / 3600.0          # 手机时间调回去：当作没过时间
	var less := minf(HUNGRY_LOVE * maxf(0.0, hours - c.care.full / HUNGER), AWAY_MAX - c.care.lost)
	c.care.lost += less
	c.love = maxf(0.0, c.love - less)
	c.care.full = maxf(0.0, c.care.full - HUNGER * hours)
	c.care.at = t

## 过了半夜才重新算。日期倒退（调时间、飞去别的时区）不会多送一天的份
static func _new_day(day: Dictionary) -> void:
	var today := GameSave.day_of(GameSave.now())
	if today > day.date:
		for what: String in DAY_MAX:
			day[what] = 0.0
		day.swat = 0.0
		day.fed = false
		day.more = false
	day.date = today

static func _gain(c: Dictionary, what: String, secs: float) -> void:
	if is_finite(secs) and secs > 0.0:
		c.care.lost = 0.0                                  # 真的陪了它，下次离开重新算
		_add(c, what, DAY_MAX[what] * secs / FILL_SECS)

static func _add(c: Dictionary, what: String, more: float) -> void:
	more = minf(more, DAY_MAX[what] - c.care.day[what])
	c.care.day[what] += more
	c.love = minf(100.0, c.love + more)
	_sort(c)

## 照好感排档：升马上升，降要低过界线 5。解锁过的部位不会收回
static func _sort(c: Dictionary) -> void:
	var k: Dictionary = c.care
	while k.tier < STEPS.size() and c.love >= STEPS[k.tier] - TINY:
		k.tier += 1
	while k.tier > 0 and c.love < STEPS[k.tier - 1] - STEP_BACK - TINY:
		k.tier -= 1
	for part: String in PARTS:
		if k.tier >= PARTS[part] and not k.open.has(part):
			k.open.append(part)

## 小猫到了第 GROW_DAY 天就长成中猫，长大了不会变回去
static func _grow(c: Dictionary) -> void:
	if c.get("age", "adult") != "kitten":
		return
	var from := Time.get_unix_time_from_datetime_string(c.care.came)
	var to := Time.get_unix_time_from_datetime_string(GameSave.day_of(GameSave.now()))
	if (to - from) / 86400 + 1 >= GROW_DAY:
		c.age = "adult"
		c.care.lean = 0
		c.care.grew = true

## 多喂 +1，好好吃一天一餐 -1。中：多到 7 变胖，最少停在 0；胖：-7 变回中；瘦：好好吃也是往中走。只有中猫会变
static func _lean(c: Dictionary, way: int) -> void:
	var k: Dictionary = c.care
	var body := str(c.get("body", "mid"))
	if not body_changes or c.get("age", "adult") != "adult" or not body in BODIES:
		k.lean = 0
		return
	k.lean += 1 if body == "thin" else way
	if body == "mid":
		k.lean = maxi(0, k.lean)
	elif body == "fat":
		k.lean = mini(0, k.lean)
	if absi(k.lean) >= LEAN_STEP:
		c.body = "fat" if body == "mid" else "mid"
		k.lean = 0
