class_name CatRoutine
extends RefCounted
## 猫的一天：现在是睡是醒、在做什么、在哪里，叫醒和补觉，还有给玩家看的生物钟。只算数，没有画面。数值在 routine_table.gd
## 资料放在 GameSave.d.cats[id].nap：
##   {at 算到几点, debt 欠几秒睡眠, shift 作息移了几小时（+ = 晚）, plays:[[几时, 当地第几分钟]], up 被留着醒到几点, own 是自己醒的,
##    cost 上次记吵醒, woke 上次半夜或午觉被弄醒, seen 上次看到, visit 这次几时打开, met 这次醒来看过你了, touch 上次碰它, ate 上次吃,
##    act:{id, do, at, from, secs, there, n}}
## 什么时候睡是用时间和猫的 id 算出来的，不用存，所以关掉再开一样，离开多久都算得出。
## 不改好感、金币、饱肚，也不会因为吵醒而不熟。

const T := preload("res://game/routine_table.gd")
const OLDEST := 1735689600                  # 2025-01-01，比这个早就是坏掉的时间
const HOUR := 3600

static var rng := RandomNumberGenerator.new()
static var fake_zone := 9999                # 测试用：假装手机在这个时区（分钟）
static var _facts := {}                     # id → 画面告诉的事，不用存
static var _next := {}                      # id → 下一件一定要做的事

# ================ 给画面用的 ================
## 开游戏、从背景回来时叫一次
static func open_all() -> void:
	for id: Variant in GameSave.d.get("cats", {}):
		now(str(id))

## 告诉猫现在的情况，有变才要再说。全部可以不给：
##   tier 熟到第几档 0 到 4（CatCare.tier）  hungry 饿了（CatCare.hungry）  bowl 盆里有没有猫粮（not CatBowl.empty()）
static func tell(id: String, facts: Dictionary) -> void:
	var had: Variant = _facts.get(id, {}).get("bowl")
	_facts[id] = facts
	if had == false and facts.get("bowl") == true and not asleep(id):       # 刚补满：马上来吃
		_next[id] = "eat"
		_end_act(id)

## 猫现在该做什么，每一帧都可以叫。没有这只猫 = {}
##   act 做什么  do 照顺序播的动作（播完就保持那个姿势）  at 去哪里（SPOTS），"" = 就在现在的地方
##   n 变了 = 换了一件事  there 已经在那里了（刚打开时直接放在那里，不用走）  left 大约还有几秒，睡着时是 -1
##   asleep 睡着  sleepy 有多困 0 到 1（半闭眼）
static func now(id: String) -> Dictionary:
	var c := _open(id)
	if c.is_empty():
		return {}
	var k: Dictionary = c.nap
	var t := GameSave.now()
	var gone: bool = t - k.seen > 60 or k.act.id == ""                      # 刚才没有人在看
	if t - k.seen > T.VISIT_GAP or k.visit == 0:
		k.visit = t
		k.met = false
		if tier(id) >= 3 and not _sleeping(id, k, t) and _sleepy(id, k, t) == 0.0:
			_next[id] = "come"
	if k.seen == 0:                                                         # 第一次见面不会在睡
		k.up = t + T.STAY_FIRST
		k.own = true
	k.seen = t
	if _sleeping(id, k, t):
		if not k.met and part(id).id != "night" and t - k.visit >= _greet_after(id, k):
			k.met = true
			k.own = true
			k.up = t + (T.STAY_SELF if _deep(id, k, t) else T.STAY_LONG)
			_next[id] = "wake"
			_set_act(id, k, t, gone)
		elif k.act.id != "sleep" or gone:
			_set_sleep(id, k, t, gone)
	else:
		k.met = true
		if t - k.touch < 2:
			pass                                                              # 你正在跟它玩
		else:
			if not k.act.there and t - k.act.from >= T.GO_MAX:
				k.act.there = true
				k.act.from = t
			if k.act.id != "wind" and k.act.there and t - k.act.from >= T.WIND / 2 and _till_sleep(id, k, t) <= T.WIND * 0.75:      # 路上走久了：来得及的话，还是要先看得出累
				_next[id] = "wind"
				_set_act(id, k, t, gone)
			elif k.act.id in ["", "sleep", "with_you"] or k.act.there and t - k.act.from >= k.act.secs:
				_set_act(id, k, t, gone)
	return {"act": k.act.id, "do": k.act.do.duplicate(), "at": k.act.at, "n": k.act.n, "there": k.act.there,
		"left": -1 if k.act.id == "sleep" else maxi(0, k.act.from + k.act.secs - t),
		"asleep": k.act.id == "sleep", "sleepy": _sleepy(id, k, t)}

## 走到了就叫，从这时才开始算做多久。没有叫也不会卡住
static func arrived(id: String) -> void:
	var c := _open(id)
	if not c.is_empty() and not c.nap.act.there:
		c.nap.act.there = true
		c.nap.act.from = GameSave.now()

## 叫醒，跟碰它一样
static func wake(id: String) -> Dictionary:
	return touch(id)

## 手指碰着它、跟它玩的时候，每一帧叫。睡着就会醒。只会让它之后多睡一点，不扣任何东西
## 回传 {ok, woke 刚刚被吵醒, do 醒来先播什么, sleepy}
static func touch(id: String) -> Dictionary:
	var c := _open(id)
	if c.is_empty():
		return {"ok": false, "woke": false, "do": [], "sleepy": 0.0}
	var k: Dictionary = c.nap
	var t := GameSave.now()
	var woke := _sleeping(id, k, t)
	if woke and _deep(id, k, t):
		k.woke = t
	if woke and _plan_asleep(id, t, k.shift) and _deep(id, k, t) and t - k.cost >= T.WAKE_AGAIN:
		k.debt = minf(T.DEBT_MAX, k.debt + T.WAKE_COST)
		k.cost = t
	if k.plays.is_empty() or t - k.plays[-1][0] >= 6 * HOUR:                # 几点在玩，一次只记一笔
		k.plays.append([t, _minute(t)])
		k.plays = k.plays.slice(-3 * T.HABIT_DAYS)
	k.own = false
	k.met = true
	k.seen = t
	k.up = t + _stay(id, k, t)
	k.touch = t
	if k.act.id != "with_you":
		k.act = {"id": "with_you", "do": ["sit"], "at": "", "from": t, "secs": 1, "there": true, "n": k.act.n + 1}
		_next[id] = "back_off" if woke and tier(id) == 0 else "come" if woke and tier(id) >= 3 else ""
	if woke:
		GameSave.save()
	return {"ok": true, "woke": woke, "do": ["stretch"] if woke else [], "sleepy": _sleepy(id, k, t)}

## 现在就去躲起来（测试版的按钮）。睡着的会醒
static func hide(id: String) -> void:
	if touch(id).ok:
		_next.erase(id)
		var k: Dictionary = GameSave.d.cats[id].nap
		k.up = maxi(k.up, GameSave.now() + 180)          # 不要躲到一半去睡
		_put(id, k, GameSave.now(), "seek", ["sit"], "hide", 60, false)

## 手放开、玩完时叫：存档。没有叫也没关系，猫过一下会自己去做别的
static func done(id: String) -> void:
	if not _open(id).is_empty():
		GameSave.save()

static func asleep(id: String) -> bool:
	var c := _open(id)
	return not c.is_empty() and _sleeping(id, c.nap, GameSave.now())

## 0 = 不困。画面用来半闭眼
static func sleepy(id: String) -> float:
	var c := _open(id)
	return 0.0 if c.is_empty() else _sleepy(id, c.nap, GameSave.now())

## 看起来有多累 0 到 1，画面用来垂眼皮、低头：半夜刚被弄醒时最累，慢慢精神；快睡的时候又累起来
static func drowsy(id: String) -> float:
	var c := _open(id)
	if c.is_empty():
		return 0.0
	var t := GameSave.now()
	var k: Dictionary = c.nap
	if _sleeping(id, k, t):
		return 1.0
	return maxf(clampf(1.0 - (t - k.woke) / float(T.GROGGY), 0.0, 1.0), clampf((T.WIND * 1.5 - _till_sleep(id, k, t)) / T.WIND * 2.0, 0.0, 1.0))

## 给旁白小字用：woke 半夜或午觉几时被弄醒  tired 正在累、快去睡了  visit 这次几时打开  deep 现在是长睡的时段
static func news(id: String) -> Dictionary:
	var c := _open(id)
	if c.is_empty():
		return {}
	var t := GameSave.now()
	return {"with": _company(id, c.nap, t), "woke": c.nap.woke, "tired": c.nap.act.id == "wind" and not _sleeping(id, c.nap, t), "visit": c.nap.visit, "deep": _deep(id, c.nap, t), "asleep": _sleeping(id, c.nap, t)}

## 再过几秒会睡着；两分钟内不会睡 = 999
static func _till_sleep(id: String, k: Dictionary, t: int) -> int:
	for s in range(0, 121, 5):
		if _sleeping(id, k, t + s):
			return s
	return 999

## 本来该睡，被你弄醒在陪你
static func _company(id: String, k: Dictionary, t: int) -> bool:
	return k.up > t and not k.own and _plan_asleep(id, t, k.shift)

## 照猫自己的作息，现在是哪一段（RoutineTable.PARTS 的一行）
static func part(id: String) -> Dictionary:
	var c := _open(id)
	return _part_at(id, GameSave.now(), 0.0 if c.is_empty() else c.nap.shift)

## 生物钟，打开那个画面时叫一次就好，不要每一帧叫。只写大概，不会讲下一个动作，也看不出熟不熟
##   parts [{from, to 当地第几分钟（to 可能小于 from = 跨过半夜）, kind, name, say}]  meals [通常第几分钟吃饭]
##   now 现在第几分钟  part 现在是 parts 的第几个  catching 在补觉  till 大约睡到第几分钟，取半小时；-1 = 不是长睡
##   line 一行小字，系统说的，例如「还想睡，大约睡到 3 点」
##   moved 作息跟着主人移了几小时，+ 是变晚
static func clock(id: String) -> Dictionary:
	var c := _open(id)
	if c.is_empty():
		return {}
	var k: Dictionary = c.nap
	var t := GameSave.now()
	var by := roundi(k.shift * 4.0) * 15                                    # 移了几分钟，取一刻钟
	var parts := []
	for p in T.PARTS:
		parts.append({"from": posmod(p.from * 60 + by, 1440), "to": posmod(p.to * 60 + by, 1440), "kind": p.kind, "name": T.KIND_NAME[p.kind], "say": p.say})
	var meals := []
	for m in T.MEALS:
		meals.append(posmod(int(m * 60) + by, 1440))
	var catching: bool = k.debt >= T.TIRED
	var end := t
	if catching:
		var ahead: Dictionary = {"at": t, "debt": k.debt, "shift": k.shift, "up": 0, "own": true, "plays": k.plays}
		while ahead.debt >= T.TIRED and end < t + 2 * 86400:
			end += 600
			_run(id, ahead, end)
	var p := _part_at(id, end, k.shift)
	var till := -1
	if p.kind == "sleep":
		var h := posmod(_cat_time(end, k.shift), 86400)
		end += p.to * HOUR - h
	if catching or p.kind == "sleep":
		till = posmod(roundi(_minute(end) / 30.0) * 30, 1440)
	var line: String = _part_at(id, t, k.shift).say
	if till >= 0:
		line = "%s，大约睡到 %d 点%s" % ["还想睡" if catching else line, till / 60, "半" if till % 60 else ""]
	return {"line": line, "parts": parts, "meals": meals, "now": _minute(t), "part": T.PARTS.find(_part_at(id, t, k.shift)), "catching": catching, "till": till, "moved": by / 60.0}

## 太晚时走来你面前打瞌睡（bedtime.gd 用）。睡着的不吵醒，回传 false
static func goodnight(id: String) -> bool:
	if _open(id).is_empty() or asleep(id):
		return false
	_next[id] = "goodnight"
	_end_act(id)
	return true

## 熟到第几档。画面没说就照好感大概算
static func tier(id: String) -> int:
	var x: Variant = _facts.get(id, {}).get("tier")
	if not _num(x):
		var c: Variant = GameSave.d.get("cats", {}).get(id)
		var love: Variant = c.get("love") if c is Dictionary else null
		x = love / 20.0 if _num(love) else 0
	return clampi(int(x), 0, 4)

# ================ 时间 ================
static func _zone() -> int:
	return (fake_zone if fake_zone != 9999 else int(Time.get_time_zone_from_system().bias)) * 60

## 当地第几分钟
static func _minute(t: int) -> int:
	return posmod(t + _zone(), 86400) / 60

## 猫自己的钟：当地时间，扣掉移了多少
static func _cat_time(t: int, shift: float) -> int:
	return t + _zone() - int(shift * HOUR)

static func _part_at(_id: String, t: int, shift: float) -> Dictionary:
	var h := posmod(_cat_time(t, shift), 86400) / HOUR
	for p in T.PARTS:
		if h < p.to:
			return p
	return T.PARTS[0]

## 0 到 1，同一只猫、同一个数字永远一样
static func _dice(id: String, n: int, what: String) -> float:
	return ("%s|%s|%d" % [id, what, n]).md5_buffer().decode_u32(0) / 4294967296.0

## 猫的钟第 n 个小时里，从第几秒到第几秒醒着
static func _window(id: String, n: int) -> Vector2:
	var h := posmod(n, 24)
	var share := 0.0
	for p in T.PARTS:
		if h < p.to:
			share = p.awake
			break
	var wide := minf(3500.0, share * HOUR * lerpf(0.8, 1.2, _dice(id, n, "wide")))
	var from := _dice(id, n, "from") * (HOUR - wide)
	return Vector2(from, from + wide)

static func _plan_asleep(id: String, t: int, shift: float) -> bool:
	var ct := _cat_time(t, shift)
	var w := _window(id, floori(ct / float(HOUR)))
	var s := posmod(ct, HOUR)
	return s < w.x or s >= w.y

static func _sleeping(id: String, k: Dictionary, t: int) -> bool:
	if k.up > t:
		return false
	var ct := _cat_time(t, k.shift)
	var w := _window(id, floori(ct / float(HOUR)))
	var s := posmod(ct, HOUR)
	return s < w.x or s >= w.y or k.debt > 0.0 and s < lerpf(w.x, w.y, T.PAY)

## 刚好该睡的时候被留着，至少半困
static func _sleepy(id: String, k: Dictionary, t: int) -> float:
	var x := 0.0 if k.debt < T.TIRED else clampf(k.debt / HOUR, 0.3, 1.0)
	return maxf(x, 0.5) if not k.own and k.up > t and _deep(id, k, t) and _plan_asleep(id, t, k.shift) else x

static func _stay(id: String, k: Dictionary, t: int) -> int:
	return T.STAY_TIRED if k.debt >= T.WORN else T.STAY if _deep(id, k, t) else T.STAY_LONG

## 半夜和午觉那两段：睡得沉，吵醒了要多补
static func _deep(id: String, k: Dictionary, t: int) -> bool:
	return _part_at(id, t, k.shift).kind == "sleep"

static func _greet_after(id: String, k: Dictionary) -> int:
	var g: Array = T.GREET[tier(id)]
	return int(lerpf(g[0], g[1], _dice(id, k.visit, "greet")))

# ================ 从上次算到现在 ================
## 一小时一小时地走：先算这段欠了多少、补了多少，每过一个整点作息再移一点。分几次算跟一次算一样
static func _run(id: String, k: Dictionary, t: int) -> void:
	if t - k.at > 14 * 86400:                                               # 太久没来：早就补完，作息也早就移回去了
		k.debt = 0.0
		k.shift = 0.0
		k.at = t
	while k.at < t:
		var on := (floori(k.at / float(HOUR)) + 1) * HOUR
		var to := mini(on, t)
		if k.up > k.at:
			to = mini(to, k.up)
			if not k.own:
				k.debt = minf(T.DEBT_MAX, k.debt + _overlap(id, k.at, to, k.shift, false))
		elif k.debt > 0.0:
			k.debt = maxf(0.0, k.debt - _overlap(id, k.at, to, k.shift, true))
		k.at = to
		if to == on:
			var step := T.SHIFT_DAY / 24.0
			k.shift = move_toward(k.shift, _aim(k.plays, to, k.shift), step)

## a 到 b 之间有几秒是：pay = 可以拿来补觉的；否则 = 本来该睡的
static func _overlap(id: String, a: int, b: int, shift: float, pay: bool) -> float:
	var x := _cat_time(a, shift)
	var y := _cat_time(b, shift)
	var sum := 0.0
	for n in range(floori(x / float(HOUR)), floori((y - 1) / float(HOUR)) + 1):
		var w := _window(id, n)
		var p := float(x - n * HOUR)
		var q := float(y - n * HOUR)
		if pay:
			sum += maxf(0.0, minf(q, lerpf(w.x, w.y, T.PAY)) - maxf(p, w.x))
		else:
			sum += minf(q, HOUR) - maxf(p, 0.0) - maxf(0.0, minf(q, w.y) - maxf(p, w.x))
	return sum

## 主人都在差不多的时间来，作息该移几小时；没有固定时间 = 0
static func _aim(plays: Array, t: int, shift: float) -> float:
	if not T.adapt:
		return 0.0
	var late := plays.filter(func(p: Array) -> bool: return p[0] <= t and t - p[0] < T.HABIT_DAYS * 86400)
	var need := T.HABIT_START if absf(shift) < 0.01 else T.HABIT_KEEP
	var best := INF
	for p: Array in late:
		var sum := 0.0
		var n := 0
		for q: Array in late:
			var gap := _wrap(q[1] - p[1], 1440.0)
			if absf(gap) <= T.HABIT_NEAR:
				sum += gap
				n += 1
		if n < need:
			continue
		var mid: float = (p[1] + sum / n) / 60.0
		for l in T.LIVELY:
			var s := _wrap(mid - l, 24.0)
			s = 0.0 if absf(s) <= 1.5 else s                                 # 本来就醒着，不用移
			if absf(s) < absf(best):
				best = s
	return 0.0 if best == INF else best

static func _wrap(x: float, round: float) -> float:
	return fposmod(x + round / 2.0, round) - round / 2.0

# ================ 做什么 ================
static func act_row(id: String) -> Dictionary:
	for a in T.ACTS:
		if a.id == id:
			return a
	return {}

static func _end_act(id: String) -> void:
	var k: Dictionary = GameSave.d.cats[id].nap
	k.act.secs = 0
	k.act.there = true

static func _set_act(id: String, k: Dictionary, t: int, gone: bool) -> void:
	var want: String = _next.get(id, "")
	_next.erase(id)
	var left := _till_sleep(id, k, t)
	if left >= 20 and left < T.WIND + 20 and k.act.id != "wind" and want != "eat":
		want = "wind"
	var a := act_row(want)
	if a.is_empty() or not a.ready or want == "eat" and _taken(id, "food"):
		a = _pick(id, k, t)
	if a.id == "wake":                                                       # 伸完懒腰，熟的走过来，不熟的退开
		_next[id] = "come" if tier(id) >= 3 else "look" if tier(id) >= 1 else "back_off"
	if a.id == "eat":
		k.ate = t
	var todo: Array = a.do
	if a.id == "eat" and _facts.get(id, {}).get("hungry") == true:
		todo = ["eat_hungry"]
	var at: String = ""
	if not a.at.is_empty() and not (a.id == "goodnight" and tier(id) == 0):      # 还怕生的，在原地打瞌睡就好
		at = a.at[rng.randi() % a.at.size()]
	var secs: int = rng.randi_range(a.secs[0], a.secs[1])
	if a.id == "wind":
		secs = clampi(left, a.secs[0], a.secs[1])
	else:
		if _company(id, k, t):
			secs = int(secs * T.COMPANY)
		if left - secs < T.WIND and left - T.WIND >= a.secs[0]:                  # 留一段给它打哈欠
			secs = left - T.WIND
	_put(id, k, t, a.id, todo, at, secs, gone)

static func _put(_id: String, k: Dictionary, t: int, what: String, todo: Array, at: String, secs: int, gone: bool) -> void:
	k.act = {"id": what, "do": todo.duplicate(), "at": at, "from": t, "secs": secs, "there": gone or at == "" or at == k.act.at, "n": k.act.n + 1}
	GameSave.save()

## 同一觉的地方和睡姿一样：每三小时才换一次。陪完你就地睡
static func _set_sleep(id: String, k: Dictionary, t: int, gone: bool) -> void:
	var n := floori(_cat_time(t, k.shift) / (3.0 * HOUR))
	var poses := T.SLEEPS.filter(func(s: Dictionary) -> bool: return s.ready and s.tier <= tier(id))
	if poses.size() > 1:
		poses = poses.filter(func(s: Dictionary) -> bool: return s.do != "doze")
	var spots: Array = T.SLEEP_AT[tier(id)]
	var at: String = spots[int(_dice(id, n, "spot") * spots.size())]
	_put(id, k, t, "sleep", [poses[int(_dice(id, n, "pose") * poses.size())].do], at if gone or t - k.up > 600 else "", 0, gone)

## 照时间、熟不熟、困不困选一件。不会跟上一件一样
static func _pick(id: String, k: Dictionary, t: int) -> Dictionary:
	var f: Dictionary = _facts.get(id, {})
	if f.get("bowl") == false and k.act.id != "beg" and _sleepy(id, k, t) == 0.0 and rng.randf() < 0.6 and not _taken(id, "food"):
		return act_row("beg")
	var p := _part_at(id, t, k.shift)
	var ct := _cat_time(t, k.shift)
	var w := _window(id, floori(ct / float(HOUR)))
	var awake_now: bool = _company(id, k, t) and t - k.woke > T.GROGGY and k.debt < T.WORN      # 陪你的时候慢慢精神了，也会走走看看
	var quiet: bool = not awake_now and _sleepy(id, k, t) > 0.0 or not awake_now and posmod(ct, HOUR) > lerpf(w.x, w.y, 1.0 - T.DROWSY)
	var list := []
	var sum := 0.0
	for a in T.ACTS:
		var much := _weight(id, k, t, a, p.id, quiet, f)
		if much > 0.0:
			sum += much
			list.append([a, much])
	var r := rng.randf() * sum
	for x: Array in list:
		r -= x[1]
		if r <= 0.0:
			return x[0]
	return act_row("watch") if k.act.id != "watch" else act_row("stretch")

static func _weight(id: String, k: Dictionary, t: int, a: Dictionary, p: String, quiet: bool, f: Dictionary) -> float:
	var love: Array = a.get("tier", [0, 4])
	if not a.ready or not a.has("w") or a.id == k.act.id or tier(id) < love[0] or tier(id) > love[1]:
		return 0.0
	if k.act.at == "hide" and (a.at.is_empty() and a.id != "stroll" or "hide" in a.at):      # 躲完一轮要先走出来。接着原地打瞌睡、又躲一轮，你会找不到它好几分钟
		return 0.0
	var much := float(a.w.get(p, 0))
	if a.id == "eat":                                                        # 饿了几点都去吃，困也会吃
		if f.get("bowl") == false or _taken(id, "food") or tier(id) == 0 and t - k.touch < T.SHY_EAT:
			return 0.0
		if f.get("hungry") == true:
			return 40.0
		return much if t - k.ate >= T.MEAL_GAP and not quiet else 0.0
	if quiet and not a.get("calm", false):
		return 0.0
	if a.id == "nod" and (_company(id, k, t) or t - k.woke < 2 * T.STAY):                                  # 刚把它弄醒又打瞌睡，看起来像没醒
		return 0.0
	var h := _minute(t) / 60
	if a.get("sun", false) and (h < 8 or h >= 18):
		return 0.0
	return much

static func _taken(id: String, at: String) -> bool:
	for other: Variant in GameSave.d.cats:
		var c: Variant = GameSave.d.cats[other]
		if str(other) != id and c is Dictionary and c.get("nap") is Dictionary and c.nap.get("act") is Dictionary and c.nap.act.get("at") == at:
			return true
	return false

# ================ 存档 ================
static func _open(id: String) -> Dictionary:
	var c: Variant = GameSave.d.get("cats", {}).get(id)
	if not c is Dictionary:
		return {}
	_mend(c)
	_run(id, c.nap, GameSave.now())
	return c

static func _num(x: Variant) -> bool:
	return (x is int or x is float) and is_finite(x)

static func _yes(x: Variant) -> bool:
	return x is bool and x

## 少了的格子补上，坏掉的换掉，不认识的留着。手机时间调回去：之后的时间都当作没发生
static func _mend(c: Dictionary) -> void:
	var t := GameSave.now()
	if not c.get("nap") is Dictionary:
		c.nap = {}
	var k: Dictionary = c.nap
	var back: bool = _num(k.get("at")) and k.at > t
	k.at = int(k.at) if _num(k.get("at")) and k.at >= OLDEST and k.at <= t else t
	k.debt = clampf(k.debt, 0.0, T.DEBT_MAX) if _num(k.get("debt")) else 0.0
	k.shift = clampf(k.shift, -12.0, 12.0) if _num(k.get("shift")) else 0.0
	k.up = int(k.up) if not back and _num(k.get("up")) and k.up >= 0 and k.up <= t + T.STAY_FIRST else 0
	k.own = _yes(k.get("own"))
	k.met = _yes(k.get("met"))
	for x: String in ["cost", "seen", "visit", "touch", "ate", "woke"]:
		k[x] = int(k[x]) if _num(k.get(x)) and k[x] >= 0 and k[x] <= t else 0
	var plays := []
	if k.get("plays") is Array:
		for p: Variant in k.plays:
			if p is Array and p.size() == 2 and _num(p[0]) and _num(p[1]) and p[0] >= OLDEST and p[0] <= t:
				plays.append([int(p[0]), posmod(int(p[1]), 1440)])
	k.plays = plays
	var a: Variant = k.get("act")
	var good: bool = a is Dictionary and a.get("id") is String and a.get("do") is Array and a.get("at") is String and a.get("there") is bool \
		and _num(a.get("from")) and _num(a.get("secs")) and _num(a.get("n")) and a.from <= t and a.secs <= 60 * T.COMPANY \
		and (a.at == "" or T.SPOTS.has(a.at)) and not a.do.is_empty() and a.do.all(_known)
	if good:
		a.from = int(a.from)
		a.secs = int(a.secs)
		a.n = int(a.n)
	else:
		k.act = {"id": "", "do": ["sit"], "at": "", "from": 0, "secs": 0, "there": true, "n": 0}

## 存档里的动作名字要是表里有的，画面才不会去播不存在的动作
static func _known(x: Variant) -> bool:
	if x is String and x in ["sit", "eat_hungry"]:
		return true
	for a in T.ACTS:
		if a.ready and a.do.has(x):
			return true
	return T.SLEEPS.any(func(s: Dictionary) -> bool: return s.ready and s.do == x)
