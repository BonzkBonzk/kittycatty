extends SceneTree
## 猫的作息、补觉、生物钟、劝你早点睡的检查：godot4 --headless --path godot --script res://tools/check_routine.gd
var bad := 0
var ran := false
var S := GameSave
var C := CatRoutine
var R := RoutineTable
var D := 0                       # 一天的开始：当地半夜 12 点

func ok(name: String, yes: bool) -> void:
	if not yes:
		bad += 1
	print("合格  " if yes else "不合格  ", name)

func nap(id := "c1") -> Dictionary:
	return S.d.cats[id].nap

## 一只猫，时间是第 day 天的 hour 点
func fresh(hour := 9.0, love := 50.0, more := {}) -> void:
	S.fake_now = D + int(hour * 3600)
	S.d = S.fresh()
	C._facts.clear()
	C._next.clear()
	C.rng.seed = 7
	S.d.cats = {"c1": {"name": "测试", "body": "mid", "love": love}}
	S.d.cats.c1.merge(more, true)
	C.open_all()
	nap().met = false
	nap().up = 0                 # 不要第一次见面的那五分钟，另外查

func go(secs: int) -> void:
	S.fake_now += secs

## 一直碰着它多久
func play(secs: int, id := "c1") -> void:
	for i in range(0, secs, 5):
		C.touch(id)
		go(5)
	C.done(id)

## 从现在起没人碰，睡了几成。step 秒看一次，不当作有人在看
func share(secs: int, id := "c1", step := 60) -> float:
	var n := 0
	for i in range(0, secs, step):
		n += int(C.asleep(id))
		go(step)
	return n * float(step) / secs

## 往前走到猫睡着（或醒着）
func until(sleeping: bool, id := "c1") -> void:
	for i in 5000:
		if C.asleep(id) == sleeping:
			return
		go(20)

func _init() -> void:
	S.key = "kittycatty_routine_test%d" % OS.get_process_id()       # 几个一起跑也不会互相盖掉
	C.fake_zone = 480 if OS.get_environment("ZONE") == "" else OS.get_environment("ZONE").to_int()
	D = 1798156800 - C.fake_zone * 60          # 当地 0 点
	for part: Callable in [table, day, watching, waking, habit, face, broken, many, bed]:
		ran = false
		part.call()
		ok("（%s 整段跑完）" % part.get_method(), ran)                        # 中途出错的话，后面的检查会被跳过
	for k in ["", "_bak", "_bad"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://%s%s.json" % [S.key, k]))
	print("全部合格" if bad == 0 else "%d 项不合格" % bad)
	quit(bad)

# ---- 表 ----
func table() -> void:
	var ids := {}
	var fine := true
	var spots := true
	var plays := true
	for a in R.ACTS:
		fine = fine and not ids.has(a.id) and a.secs[0] >= 20 and a.secs[1] <= 60 and a.secs[0] <= a.secs[1] and (a.ready or a.get("needs", "") != "")
		ids[a.id] = 1
		for s: String in a.at:
			spots = spots and R.SPOTS.has(s)
		for p: String in a.get("w", {}):
			fine = fine and R.PARTS.any(func(x: Dictionary) -> bool: return x.id == p)
		if a.ready:
			for x: String in a.do:
				plays = plays and CatPlayer.ACTIONS.has(x)
	for s in R.SLEEPS:
		plays = plays and (not s.ready or CatPlayer.ACTIONS.has(s.do))
	ok("动作表：名字不重复、每件 20 到 60 秒、没有的动作写了要什么", fine)
	ok("排得出来的，动作都真的有", plays)
	var kinds := {}
	for it: Dictionary in JSON.parse_string(FileAccess.get_file_as_string("res://yard_layout.json")).items:
		kinds[it.kind] = 1
	for s: String in R.SPOTS:
		for x: String in R.SPOTS[s]:
			spots = spots and kinds.has(x)
	ok("地方都在庭院里", spots)
	var sum := 0.0
	var last := 0
	var joined := true
	for p in R.PARTS:
		joined = joined and p.from == last
		last = p.to
		sum += (p.to - p.from) * (1.0 - p.awake)
	ok("一天六段接得起来，照表睡 12 到 16 小时（%.1f）" % sum, joined and last == 24 and sum > 12 and sum < 16)
	ran = true

# ---- 没有人吵它 ----
func day() -> void:
	var low := 99.0
	var high := 0.0
	for n in 6:
		fresh(0.0)
		S.d.cats["cat%d" % n] = {"love": 50.0}
		var h := share(20 * 86400, "cat%d" % n, 120) * 24
		low = minf(low, h)
		high = maxf(high, h)
	ok("六只猫各 20 天：一天睡 12 到 16 小时（%.1f 到 %.1f）" % [low, high], low > 12 and high < 16)
	fresh(3.2)
	var a := []
	for i in 300:
		a.append(C.asleep("c1"))
		go(313)
	S.fake_now = D + int(3.2 * 3600)
	var b := []
	for i in 300:
		S.d.cats.c1.nap = {}
		b.append(C.asleep("c1"))
		go(313)
	ok("什么时候睡只看时间，存档没了也一样", a == b)
	fresh()
	nap().debt = 7000.0
	nap().plays = habit_plays(2.0)
	nap().shift = -1.0
	var was: Dictionary = S.d.cats.c1.duplicate(true)
	go(5 * 86400 + 777)
	C.asleep("c1")
	var once := [nap().debt, nap().shift]
	S.d.cats.c1 = was
	S.fake_now -= 5 * 86400 + 777
	for i in 900:
		go((5 * 86400 + 777) / 900)
		C.asleep("c1")
	S.fake_now = D + 9 * 3600 + 5 * 86400 + 777
	C.asleep("c1")
	ok("离开五天：开一次跟开九百次一样", absf(once[0] - nap().debt) < 1 and absf(once[1] - nap().shift) < 0.001)
	fresh(9.0)
	nap().debt = 3000.0
	was = S.d.cats.c1.duplicate(true)
	go(2 * 3600)
	C.asleep("c1")
	var part_paid: float = nap().debt
	S.d.cats.c1 = was
	S.fake_now -= 2 * 3600
	for i in 7200:
		go(1)
		C.asleep("c1")
	ok("  补了一半的觉也一样，不会一开就补完", part_paid > 0 and part_paid < 3000 and absf(part_paid - nap().debt) < 2)
	ran = true

func habit_plays(h: float, days := 7) -> Array:
	var out := []
	for i in days:
		out.append([S.now() - (days - i) * 86400 + 60, int(h * 60)])
	return out

# ---- 你在看 ----
func watching() -> void:
	var twice := false
	var long := 0
	var short := 99999
	var unready := false
	var kinds := {}
	for love: float in [0.0, 25.0, 45.0, 65.0, 95.0]:
		for hour: float in [1.0, 5.5, 9.0, 13.0, 17.5, 21.0]:
			for bowl: Variant in [true, false, null]:
				fresh(hour, love)
				C.tell("c1", {} if bowl == null else {"bowl": bowl, "hungry": bowl == false})
				var last := {}
				var since: int = S.now()
				for i in 1500:
					var x := C.now("c1")
					if last.is_empty() or x.n != last.n:
						if not last.is_empty():
							twice = twice or x.act == last.act
							if last.act != "sleep":
								long = maxi(long, S.now() - since)
								if x.act != "sleep":
									short = mini(short, S.now() - since)
						since = S.now()
						last = x
						C.arrived("c1")
					kinds[x.act] = 1
					unready = unready or x.act != "sleep" and not C.act_row(x.act).ready
					if C.sleepy("c1") > 0 and not C.asleep("c1") and x.act in ["stroll", "zoom"]:
						unready = true
					go(1)
	ok("每 20 至 60 秒换一件事（最短 %d、最长 %d 秒）" % [short, long], short >= 20 and long <= 61)
	ok("不会连续两次一样", not twice)
	ok("没有动作的不会排出来", not unready)
	var missing := R.ACTS.filter(func(a: Dictionary) -> bool: return a.ready and not kinds.has(a.id) and a.id != "goodnight").map(func(a: Dictionary) -> String: return a.id)
	ok("排得出来的每一件都真的会出现 %s" % str(missing), missing.is_empty())
	var kept: Array = R.ACTS.map(func(a: Dictionary) -> bool: return a.ready)
	for a in R.ACTS:
		a.ready = true
	var got := {}
	for i in 60:
		fresh([5.5, 9.0, 17.5, 21.0][i % 4], 95.0)
		nap().act = {"id": "", "do": ["sit"], "at": "", "from": 0, "secs": 0, "there": true, "n": 0}
		until(false)
		for j in 20:
			got[C.now("c1").act] = 1
			C.arrived("c1")
			go(61)
	ok("以后动作做好，把 ready 打开就会出现", ["groom", "box", "chase", "zoom", "drink", "loaf", "scratch", "roll"].all(func(x: String) -> bool: return got.has(x)))
	for i in R.ACTS.size():
		R.ACTS[i].ready = kept[i]
	# 刚打开
	var slow := 0
	var night := false
	for d in 12:
		for h in range(5, 24):
			for love: float in [5.0, 95.0]:
				fresh(h + 0.3, love)
				go(d * 86400)
				S.d.cats.c1.nap.seen = 1
				var wait := 0
				while C.now("c1").asleep and wait < 400:
					go(1)
					wait += 1
				slow = maxi(slow, wait if love < 50 else wait * 7)
		fresh(2.0, 95.0)
		go(d * 86400)
		S.d.cats.c1.nap.seen = 1
		until(true)
		var from := S.now()
		if C.part("c1").id == "night":
			for i in 300:
				if not C.now("c1").asleep and C._plan_asleep("c1", S.now(), 0.0):
					night = true
				go(1)
	ok("白天打开时在睡，一定会自己醒一次：刚来的 150 秒内，最熟的 20 秒内", slow <= 150)
	ok("半夜不会自己醒来找你", not night)
	var met := true
	for h in 24:
		fresh(h)
		S.d.cats.new = {"love": 10.0}
		for i in 280:
			met = met and not C.now("new").asleep
			go(1)
		met = met and nap("new").debt == 0.0
	ok("第一次见面：不管几点，猫都醒着，也不欠觉", met)
	fresh(17.5, 95.0)
	until(false)
	S.d.cats.c1.nap.seen = 1
	S.d.cats.c1.nap.visit = 0
	ok("最熟的醒着：一打开就走过来", C.now("c1").act == "come")
	fresh(17.5, 5.0)
	var shy := true
	for i in 1200:
		shy = shy and not C.now("c1").act in ["come", "look"]
		go(1)
	ok("刚来的：不会自己走到你面前", shy)
	# 关掉再开
	fresh(17.5)
	until(false)
	var x := C.now("c1")
	S.save()
	go(5)
	S.load_all()
	var y := C.now("c1")
	ok("关掉马上再开：还在做同一件事", x.act == y.act and x.at == y.at and x.n == y.n)
	fresh(2.0)
	until(true)
	x = C.now("c1")
	S.save()
	go(120)
	S.load_all()
	y = C.now("c1")
	ok("  在睡的话，地方和睡姿不变", y.asleep and x.at == y.at and x.do == y.do)
	go(3 * 3600)
	ok("隔很久再开：已经在那里了，不用走", C.now("c1").there)
	# 走路
	fresh(17.5)
	for i in 3000:
		x = C.now("c1")
		if not x.there:
			break
		go(1)
	go(15)
	C.arrived("c1")
	ok("走到了才开始算时间", C.now("c1").left == x.left)
	for i in 3000:
		x = C.now("c1")
		if not x.there:
			break
		go(1)
	go(R.GO_MAX)
	ok("画面忘了说走到，也不会卡住", C.now("c1").there)
	# 吃饭
	fresh(17.5)
	C.tell("c1", {"bowl": false, "hungry": true})
	var beg := 0
	for i in 1200:
		x = C.now("c1")
		beg += int(x.act == "beg")
		if x.act == "eat":
			beg = -99999
		go(1)
	ok("盆空了：会坐在盆边看你，不会假装吃", beg > 100)
	until(false)
	C.tell("c1", {"bowl": true, "hungry": false})
	ok("补满了：马上去吃", C.now("c1").act == "eat")
	fresh(17.5)
	var ate := []
	for i in 3 * 3600:
		x = C.now("c1")
		if x.act == "eat" and (ate.is_empty() or ate[-1] != x.n):
			ate.append(x.n)
		go(1)
	ok("看着它三小时，只吃一餐", ate.size() == 1)
	fresh(21.0)
	until(false)
	C.tell("c1", {"bowl": true, "hungry": true})
	var fast := false
	for i in 200:
		fast = fast or C.now("c1").do == ["eat_hungry"]
		go(1)
	ok("晚上才来、猫饿了：也会去吃，而且吃得快", fast)
	var sun := false
	for h: float in [19.0, 21.0, 23.0, 2.0, 5.5]:
		fresh(h)
		nap().shift = 10.0
		for i in 1500:
			sun = sun or C.now("c1").act == "sun"
			go(1)
	ok("晚上不会晒太阳", not sun)
	ran = true

# ---- 叫醒、补觉 ----
func waking() -> void:
	fresh(2.0, 5.0)
	until(true)
	var x := C.touch("c1")
	ok("半夜碰它：马上醒，先伸懒腰", x.ok and x.woke and x.do == ["stretch"] and not C.asleep("c1"))
	ok("  看得出很困", x.sleepy >= 0.3)
	ok("  一直碰着只会醒一次", not C.touch("c1").woke)
	go(3)
	ok("刚来的：被吵醒后退远一点", C.now("c1").act == "back_off")
	fresh(2.0, 95.0)
	until(true)
	C.touch("c1")
	go(3)
	ok("很熟的：被吵醒后走过来", C.now("c1").act == "come")
	fresh(2.0)
	until(true)
	play(300)
	var last_touch: int = nap().touch
	ok("放开手以后还陪你约 5 分钟，已经精神了", nap().up - last_touch == R.STAY and R.STAY >= 270 and C.drowsy("c1") < 0.1)
	# 12-27 改：陪你从 25 秒变成 5 分钟，过了 5 分钟可能刚好轮到它自己醒着，所以只查「该睡的时候有睡」
	go(R.STAY + 2)
	ok("玩完没多久就睡回去", C.now("c1").asleep or not C._plan_asleep("c1", S.now(), nap().shift))
	until(true)
	ok("  再碰一样叫得醒", C.touch("c1").woke)
	# 12-27 加：看得出累、不会一直换
	fresh(2.0, 5.0)
	until(true)
	C.touch("c1")
	ok("半夜刚弄醒：睡眼惺忪", C.drowsy("c1") > 0.9)
	var acts := []
	var wind := 0
	var least := 9999
	var since := S.now()
	var calm := 1.0
	while S.now() < nap().up + 1:
		var y := C.now("c1")
		C.arrived("c1")
		if acts.is_empty() or acts[-1] != y.act:
			if acts.size() > 1 and y.act != "sleep":
				least = mini(least, S.now() - since)
			acts.append(y.act)
			since = S.now()
		wind += int(y.act == "wind")
		calm = minf(calm, C.drowsy("c1"))
		go(1)
	ok("陪你的 5 分钟：每件事至少 30 秒，中间不困（最短 %d 秒，%s）" % [least, acts], least >= 30 and acts.size() <= 9 and calm == 0.0 and not acts.has("nod"))
	ok("睡之前 20 到 60 秒看得出累（%d 秒）" % wind, wind >= 20 and wind <= 60)
	var short_wind := 0
	var falls := 0
	for d in 40:
		fresh(8.0 + d * 0.37, 45.0)
		go(d * 86400)
		until(false)
		var tired := 0
		for i in 3600:
			var y := C.now("c1")
			C.arrived("c1")
			if y.asleep:
				falls += 1
				short_wind += int(tired < 15)
				break
			tired = tired + 1 if y.act == "wind" else 0
			go(1)
	ok("自己去睡也一样，先看得出累（%d 次里 %d 次太赶）" % [falls, short_wind], falls > 20 and short_wind <= falls / 5)
	# 欠多少，还多少
	for a: Array in [[2.0, 300], [2.0, 3600], [3.0, 6 * 3600], [14.0, 1800], [13.0, 4 * 3600]]:
		fresh(a[0])
		until(true)
		play(a[1])
		var owe: float = nap().debt
		var pay := S.now()
		while nap().debt > 0 and S.now() - pay < 3 * 86400:
			go(300)
			C.asleep("c1")
		ok("%d 点吵了 %d 分钟：欠 %d 分钟，%.1f 小时补完" % [a[0], a[1] / 60, roundi(owe / 60), (S.now() - pay) / 3600.0], owe >= mini(a[1], 1200) and owe <= R.DEBT_MAX and S.now() - pay <= 86400)
	var worst := 0
	for h in 24:
		fresh(h)
		nap().debt = float(R.DEBT_MAX)
		var from := S.now()
		while nap().debt > 0:
			go(300)
			C.asleep("c1")
		worst = maxi(worst, S.now() - from)
	ok("欠到最多，不管几点开始，一天内补完（最久 %.1f 小时）" % (worst / 3600.0), worst <= 86400)
	fresh(17.0)
	var plain := share(12 * 3600)
	fresh(17.0)
	nap().debt = 3600.0
	var more := share(12 * 3600)
	ok("补觉时真的多睡一小时（多了 %d 分钟）" % roundi((more - plain) * 720), absf((more - plain) * 12 - 1.0) < 0.1)
	fresh(17.2)
	until(false)
	play(600)
	ok("它本来就醒着：玩多久都不算欠", nap().debt == 0.0)
	fresh(21.0)
	until(true)
	play(120)
	ok("晚上的小睡被弄醒：只记玩了多久，也看不出困（%d 秒）" % nap().debt, nap().debt <= 120 and C.sleepy("c1") == 0.0)
	fresh(13.0, 95.0)
	until(true)
	S.d.cats.c1.nap.seen = 1
	for i in 200:
		C.now("c1")
		go(1)
	ok("它自己醒来看你：不算你吵的", nap().debt == 0.0)
	fresh(1.0)
	until(true)
	for i in 30:
		C.touch("c1")
		go(R.STAY + 5)
	ok("一直吵醒又放开：不会乱加（%d 分钟）" % (nap().debt / 60), nap().debt <= 20 * 60 + 30 * (R.STAY + 5) + 1)          # 每次最多记真的醒着的那段；陪的时间变长，上限跟着变
	fresh(17.3)
	nap().debt = 3000.0
	until(true)
	C.touch("c1")
	ok("补觉时吵醒它，不会再多记", nap().debt <= 3000.0)
	# 不罚
	fresh(2.0, 33.0)
	S.d.coins = 77
	S.d.cats.c1.care = {"full": 41.5, "at": S.now()}
	for i in 20:
		play(120)
		go(1800)
		C.now("c1")
	ok("不动好感、金币、饱肚", S.d.cats.c1.love == 33.0 and S.d.coins == 77 and S.d.cats.c1.care.full == 41.5)
	fresh(1.0)
	var most := 0.0
	for d in 30:
		play(3600)
		most = maxf(most, nap().debt)
		go(86400 - 3600)
		C.asleep("c1")
		if d == 29:
			ok("每天半夜玩一小时，30 天：没有越欠越多（最多 %d 分钟，隔天剩 %d）" % [most / 60, nap().debt / 60], most <= 90 * 60 and nap().debt == 0.0)
	ran = true

# ---- 适应主人 ----
func run_days(hour: float, days: int, secs := 300) -> void:
	for d in days:
		S.fake_now = _next_time(hour)
		play(secs)

func _next_time(hour: float) -> int:
	var t: int = S.now() - posmod(S.now() + C._zone(), 86400) + int(hour * 3600)
	return t if t > S.now() else t + 86400

func habit() -> void:
	fresh(12.0)
	run_days(2.0, 5)
	ok("半夜玩了五天：还没移", nap().shift == 0.0)
	run_days(2.0, 9)
	ok("半夜玩两星期：移到半夜有精神（移 %.1f 小时）" % nap().shift, absf(nap().shift + 4.5) < 0.3)
	S.fake_now = _next_time(2.0)
	ok("  那时它是有精神的一段，玩了也不欠", C.part("c1").kind == "lively")
	var n := 0
	var h := share(10 * 86400, "c1", 120) * 24
	ok("  一天还是睡 12 到 16 小时（%.1f）" % h, h > 12 and h < 16)
	ok("  不来了就慢慢移回去", nap().shift == 0.0)
	fresh(12.0)
	run_days(2.0, 14)
	run_days(10.0, 1)
	run_days(2.0, 3)
	ok("  漏了一两天不会跳回去", absf(nap().shift + 4.5) < 0.3)
	go(4 * 86400)
	C.asleep("c1")
	ok("  已经移了的，四天没来也先留着", absf(nap().shift + 4.5) < 0.3)
	run_days(18.0, 14)
	ok("  改成傍晚玩：移回平常", absf(nap().shift) < 0.1)
	fresh(12.0)
	for d in 40:
		run_days([2.0, 14.0, 9.0, 20.0, 23.0, 6.0, 16.0, 11.5][n % 8], 1)
		n += 1
	ok("时间很乱的人：不移", nap().shift == 0.0)
	fresh(12.0)
	run_days(7.0, 14)
	ok("早上玩：本来就醒着，不移", nap().shift == 0.0)
	fresh(12.0)
	run_days(23.8, 14)
	var a: float = nap().shift
	ok("刚好跨半夜玩：算得对（移 %.1f）" % a, absf(a - 5.3) < 0.3)
	fresh(12.0)
	for i in 7:
		nap().plays.append([S.now() - (7 - i) * 86400 + 600, 1434 if i % 2 else 12])
	go(12 * 3600)
	C.asleep("c1")
	ok("  一天 11:54、一天 12:12 也当同一段时间", nap().shift > 0.5)
	R.adapt = false
	fresh(12.0)
	run_days(2.0, 20)
	ok("开关关掉：不移", nap().shift == 0.0)
	run_days(2.0, 1, 600)
	ok("  一样叫得醒、会补", nap().debt > 0)
	R.adapt = true
	fresh(12.0)
	run_days(2.0, 14)
	R.adapt = false
	go(8 * 86400)
	C.asleep("c1")
	ok("  移了之后才关：慢慢移回去", nap().shift == 0.0)
	R.adapt = true
	ran = true

# ---- 生物钟 ----
## 生物钟那一刻写的是哪种
func kind_at(x: Dictionary, m: int) -> String:
	for p: Dictionary in x.parts:
		if posmod(m - p.from, 1440) < posmod(p.to - p.from, 1440):
			return p.kind
	return ""

func matches(shift: float) -> Array:
	var sums := {"sleep": [0, 0], "calm": [0, 0], "lively": [0, 0]}
	fresh(0.0)
	nap().shift = shift
	for i in 15 * 720:
		nap().shift = shift
		nap().at = S.now()
		if i % 720 == 0:
			_c = C.clock("c1")
		var k := kind_at(_c, C._minute(S.now()))
		sums[k][0] += int(C.asleep("c1"))
		sums[k][1] += 1
		go(120)
	return ["sleep", "calm", "lively"].map(func(k: String) -> float: return float(sums[k][0]) / maxi(1, sums[k][1]))
var _c := {}

func face() -> void:
	for s: float in [0.0, -4.5, 5.3, 3.1]:
		var x := matches(s)
		ok("钟跟实际一样，移 %.1f 小时：写睡觉的睡 %d%%、有时的 %d%%、有精神的 %d%%" % [s, x[0] * 100, x[1] * 100, x[2] * 100], x[0] > 0.8 and x[1] > 0.4 and x[1] < 0.65 and x[2] < 0.25)
	var same := true
	for h in 24:
		var one := []
		for love: float in [0.0, 45.0, 100.0]:
			fresh(h + 0.4, love)
			C.tell("c1", {"tier": int(love / 25)})
			nap().debt = 2000.0
			for i in 200:
				C.now("c1")
				go(1)
			nap().debt = 2000.0
			one.append(str(C.clock("c1")))
		same = same and one[0] == one[1] and one[1] == one[2]
	ok("熟不熟，钟看起来都一样", same)
	fresh(2.0)
	var x := C.clock("c1")
	ok("半夜两点：在睡觉那段，大约睡到五点", x.parts[x.part].kind == "sleep" and x.till == 300 and not x.catching and x.now == 120 and x.moved == 0.0 and x.line == "睡得很沉，大约睡到 5 点")
	fresh(17.5)
	x = C.clock("c1")
	ok("傍晚：没有补觉就不写睡到几点", x.till == -1 and x.parts[x.part].kind == "lively")
	ok("吃饭的钟点落在有精神的时段", x.meals.all(func(m: int) -> bool: return kind_at(x, m) == "lively"))
	# 补觉写的时间对不对
	var off := 0
	var after := true
	for h in 24:
		for owe: float in [1200.0, 3600.0, 10800.0]:
			fresh(h + 0.2)
			nap().debt = owe
			x = C.clock("c1")
			var end := posmod(x.till - x.now, 1440)
			var paid := 0
			while nap().debt >= R.TIRED:
				go(60)
				paid += 1
				C.asleep("c1")
			var p := C.part("c1")
			if p.kind == "sleep":                                           # 补完刚好到了该睡的一段，会接着睡完
				while C.part("c1").id == p.id:
					go(60)
					paid += 1
			off = maxi(off, absi(int(C._wrap(end - paid, 1440.0))))
			after = after and x.catching and not C.clock("c1").catching
	ok("补觉写的「大约睡到几点」跟实际最多差 %d 分钟" % off, off <= 25 and after)
	fresh(2.0)
	S.d.cats.c1.nap.debt = 900.0
	var was := str(S.d)
	C.clock("c1")
	ok("看钟不会改到任何东西", str(S.d) == was)
	fresh(12.0)
	run_days(2.0, 14)
	ok("移了之后，钟会写移了几小时（%.2f）" % C.clock("c1").moved, absf(C.clock("c1").moved - nap().shift) <= 0.13)
	ok("没有这只猫：空的，不出错", C.clock("x").is_empty() and C.now("x").is_empty() and not C.touch("x").ok and C.sleepy("x") == 0.0)
	ran = true

# ---- 坏掉的存档、改时间 ----
func broken() -> void:
	for junk: Variant in ["坏", null, [], {}, true, INF, -INF, NAN, -5, 9e18]:
		fresh()
		var n := {}
		for k: String in ["at", "debt", "shift", "plays", "up", "own", "cost", "seen", "visit", "met", "touch", "ate", "act"]:
			n[k] = junk
		S.d.cats.c1.nap = n.duplicate(true)
		var x := C.now("c1")
		C.touch("c1")
		C.clock("c1")
		go(90)
		var y := C.now("c1")
		S.d.cats.c1.nap = {"act": {"id": junk, "do": junk, "at": junk, "from": junk, "secs": junk, "there": junk, "n": junk}, "plays": [junk, [junk, junk], [junk]]}
		var z := C.now("c1")
		S.d.cats.c1.nap = junk
		S.d.bedtime = junk
		CatBedtime.ask()
		S.d.bedtime = {"off": junk, "from": junk, "seen": junk, "said": junk, "last": junk}
		CatBedtime.ask()
		S.d.bedtime = {"said": [junk]}
		CatBedtime.ask()
		ok("每格都是 %s：照样过日子" % str(junk), [x, y, z, C.now("c1")].all(func(q: Dictionary) -> bool: return q.act != "" and not q.do.is_empty() and CatPlayer.ACTIONS.has(q.do[0])) and nap().debt >= 0 and nap().debt <= R.DEBT_MAX)
	fresh()
	S.d.cats.c2 = "坏掉的猫"
	C.open_all()
	CatBedtime.ask()
	ok("猫整只坏掉：不出错", C.now("c2").is_empty() and not C.now("c1").is_empty())
	S.d.cats.clear()
	C.open_all()
	ok("还没养猫：不出错", CatBedtime.ask().is_empty())
	fresh()
	S.d.cats.c1.nap.future = 9
	nap().act.do = ["fly"]
	ok("存档里有不认识的动作：换掉；不认识的格子留着", C.now("c1").do != ["fly"] and nap().future == 9)
	fresh(17.5)
	nap().debt = 5000.0
	nap().plays = habit_plays(2.0)
	S.save()
	S.load_all()
	ok("存了再开：欠的和玩的时间都在", nap().debt == 5000.0 and nap().plays.size() == 7)
	# 调时间
	fresh(12.0)
	nap().debt = 5000.0
	play(60)
	S.fake_now -= 3 * 86400
	var x := C.now("c1")
	ok("时间调回三天前：不会卡住，欠的不会乱跳", nap().debt > 4000 and nap().debt <= 5060 + 1200 and x.act != "")
	go(120)
	var n0: int = x.n
	var was: float = nap().debt
	share(20 * 3600)
	ok("  照样补得完，不用等到原来那天", was > 0 and nap().debt == 0.0)
	S.fake_now -= 20 * 3600
	C.now("c1")
	go(120)
	x.n = n0
	ok("  过一下照样换事情做", C.now("c1").n > x.n or C.now("c1").asleep)
	fresh(12.0)
	nap().debt = 5000.0
	go(400 * 86400)
	x = C.now("c1")
	S.fake_now -= 400 * 86400
	ok("调快一年再调回来：照样过日子", C.now("c1").act != "" and x.act != "" and nap().debt == 0.0)
	fresh(12.0)
	run_days(2.0, 3)
	for i in 60:                                                            # 一直把日期往前调，骗不出奇怪的结果
		go(86400 * (1 if i % 2 else -1))
		C.touch("c1")
	ok("日期来回调 60 次：不出错", absf(nap().shift) <= 12 and nap().debt <= R.DEBT_MAX)
	# 飞去别的时区
	fresh(12.0)
	var home := C.fake_zone
	nap().debt = 3000.0
	C.now("c1")
	C.fake_zone = home - 780
	x = C.now("c1")
	ok("飞去差 13 小时的地方：马上照当地时间，欠的没变", absf(nap().debt - 3000) < 1 and C.clock("c1").now == posmod(720 - 780, 1440) and x.act != "")
	C.fake_zone = home
	ran = true

# ---- 几只猫 ----
func many() -> void:
	fresh(17.0)
	for i in 5:
		S.d.cats["k%d" % i] = {"love": 90.0}
	var both := false
	var together := 0
	for i in 5400:
		var eating := 0
		var awake := 0
		for id: String in S.d.cats:
			var x := C.now(id)
			eating += int(x.at == "food")
			awake += int(not x.asleep)
		both = both or eating > 1
		together += int(awake == 0)
		go(1)
	ok("六只猫：不会两只挤在同一个饭盆", not both)
	ok("  傍晚几乎不会全部同时睡着（%d 秒）" % together, together < 60)
	fresh(2.0)
	S.d.cats.k = {"love": 50.0}
	until(true)
	until(true, "k")
	C.touch("c1")
	ok("吵醒一只，另一只照睡", C.asleep("k") and nap("k").debt == 0.0)
	ran = true

# ---- 太晚了 ----
## 从 from 点玩到 to 点，回传说了几次、几点说的
func late(from: float, to: float, poke := true) -> Array:
	S.fake_now = _next_time(from)
	var out := []
	var end := S.now() + int((to - from) * 3600)
	while S.now() < end:
		if poke:
			C.touch("c1")
		C.now("c1")
		var x := CatBedtime.ask()
		if not x.is_empty():
			out.append([C._minute(S.now()), x])
		go(20)
	return out

func bed() -> void:
	fresh(12.0)
	var x := late(0.1, 0.2)
	ok("半夜才打开，六分钟：还不说", x.is_empty())
	fresh(12.0)
	x = late(0.1, 1.9)
	ok("两点前玩很久：只说一次，玩了十分钟才说", x.size() == 1 and x[0][0] >= 16 and x[0][0] <= 17)
	fresh(12.0)
	x = late(0.1, 5.5)
	ok("玩到天亮：最多两次，第二次在两点后", x.size() == 2 and x[1][0] >= 120)
	fresh(12.0)
	x = late(1.7, 4.9)
	ok("  两次至少隔一小时", x.size() == 2 and x[1][0] - x[0][0] >= 60)
	fresh(12.0)
	x = late(8.0, 23.9)
	ok("白天和晚上十二点前：不说", x.is_empty())
	fresh(12.0)
	x = late(23.0, 24.3)
	ok("十二点前就在玩：过了十二点说一次", x.size() == 1 and x[0][0] == 0)
	fresh(12.0)
	var times := 0
	for i in 26:
		times += late(0.1 + i * 0.18, 0.1 + i * 0.18 + 0.08).size()        # 每次五分钟，中间走开
	ok("一直开开关关、每次五分钟：不说", times == 0)
	fresh(12.0)
	S.d.coins = 5
	x = late(0.5, 1.0)
	ok("猫醒着：它过来打瞌睡，字由系统说", x.size() == 1 and x[0][1].cat == "c1" and x[0][1].say != "")
	var a := C.now("c1")
	go(3)
	a = C.now("c1")
	ok("  不动好感和金币", S.d.cats.c1.love == 50.0 and S.d.coins == 5)
	fresh(2.5)
	until(false)
	ok("  猫真的去做", C.goodnight("c1") and C.now("c1").act == "goodnight" and C.now("c1").do == ["doze"])
	fresh(12.0)
	x = late(3.0, 3.4, false)
	ok("猫在睡：不吵醒它，游戏自己说，猫也不欠觉", x.size() == 1 and x[0][1].cat == "" and nap().debt == 0.0)
	fresh(12.0)
	CatBedtime.set_night_shift(true)
	var love: float = S.d.cats.c1.love
	x = late(0.1, 4.9)
	S.save()
	S.load_all()
	ok("开了「我上夜班」：完全不说，存了还在，猫照样会补觉", x.is_empty() and CatBedtime.night_shift() and nap().debt > 0 and S.d.cats.c1.love == love)
	CatBedtime.set_night_shift(false)
	ok("  关掉就恢复", late(0.1, 1.0).size() == 1)
	fresh(12.0)
	late(0.1, 1.0)
	x = late(8.0, 9.0)
	ok("劝过的隔天早上再来：说一次早安", x.size() == 1 and x[0][1].morning and x[0][0] == 480)
	x = late(10.0, 11.0) + late(8.0, 9.0)
	ok("  不重复；没熬夜的早上不说", x.is_empty())
	# 作息移到半夜的人
	fresh(12.0)
	var by := []
	for d in 42:
		by.append(late(2.0, 2.4).size())
	var tail: int = by.slice(14).reduce(func(s: int, v: int) -> int: return s + v, 0)
	ok("猫已经适应半夜：约一星期一次（后面四星期 %d 次）" % tail, tail >= 3 and tail <= 5)
	# 句子
	fresh(12.0)
	var last := ""
	var again := false
	var all := {}
	nap().shift = 0.0
	R.adapt = false
	for d in 60:
		for y: Array in late(0.1, 0.5):
			again = again or y[1].say == last
			last = y[1].say
			all[last] = 1
	R.adapt = true
	ok("不连续说同一句，每句都会用到（%d 句）" % all.size(), not again and all.size() >= 6)
	var kind := true
	for y in R.BED_SAY:
		for w: String in ["我", "喵", "好感", "扣", "死", "生气", "难过", "不乖", "不要再"]:
			kind = kind and not w in y.say
		kind = kind and y.say.length() <= 16
	ok("句子短，没有责备、吓人、讲好感的字，也没有假装猫在说话", kind)
	# 调时间
	fresh(12.0)
	var n := late(2.5, 4.9).size()
	for i in 5:
		S.fake_now -= int(2.3 * 3600)
		n += late_here(int(2.0 * 3600))
	ok("时间调回去再玩：一晚还是最多两次（%d）" % n, n <= 2)
	fresh(12.0)
	n = late(0.1, 4.0).size()
	var home := C.fake_zone
	for i in 3:
		C.fake_zone -= 60 * 2
		n += late_here(1800)
	C.fake_zone = home
	ok("飞过几个时区：还是最多两次（%d）" % n, n <= 2)
	ran = true

func late_here(secs: int) -> int:
	var n := 0
	for i in range(0, secs, 20):
		n += int(not CatBedtime.ask().is_empty())
		go(20)
	return n
