extends SceneTree
## 照顾规则的检查：godot4 --headless --path godot --script res://tools/check_care.gd
var bad := 0
var S := GameSave
var C := CatCare
var T := 0

func ok(name: String, yes: bool) -> void:
	if not yes:
		bad += 1
	print("合格  " if yes else "不合格  ", name)

func near(a: float, b: float) -> bool:
	return absf(a - b) < 0.001

func cat() -> Dictionary:
	return S.d.cats.c1

## 一只新猫，时间是当地早上 9 点
func fresh(more := {}) -> Dictionary:
	S.fake_now = T
	S.d = S.fresh()
	C._sulk.clear()
	S.d.cats = {"c1": {"name": "测试", "body": "mid", "love": 10.0}}
	S.d.cats.c1.merge(more, true)
	C.open_all()
	return cat()

func reopen() -> void:
	S.save()
	S.load_all()
	C.open_all()

func _init() -> void:
	S.key = "kittycatty_care_test"
	for k in ["", "_bak", "_bad"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://kittycatty_care_test%s.json" % k))
	T = 1798000000
	while S.day_of(T) == S.day_of(T - 60):
		T += 60 - T % 60 if T % 60 else 60
	T += 9 * 3600
	new_and_old()
	away()
	days()
	parts()
	body()
	growing()
	print("全部合格" if bad == 0 else "%d 项不合格" % bad)
	quit(bad)

func new_and_old() -> void:
	S.fake_now = T
	S.load_all()
	C.open_all()
	ok("还没养猫：不出错，什么都不给摸", S.d.cats.is_empty() and not C.can_pet("c1", "head") and C.tier("c1") == 0 and C.feed("c1") == "" and C.pet("c1", "head", 1) == "no")
	var c := fresh()
	ok("新猫：好感 10、饱肚 70、第 0 档，只有头和脸颊给摸", near(c.love, 10) and near(c.care.full, 70) and c.care.tier == 0 and c.care.open == ["head", "cheek"])
	fresh({"love": 50.0})
	ok("旧存档没有 care：照现在的好感补，不会突然饿", cat().care.tier == 2 and C.can_pet("c1", "back") and not C.can_pet("c1", "tail") and near(cat().care.full, 70))
	c = fresh({"love": 45.0, "hat": "red", "care": {"at": T - 3600, "future": 7}})
	S.d.other = {"x": 1}
	C.feed("c1")
	C.pet("c1", "chin", 5)
	var was := str([c.love, c.care.full, c.care.tier, c.care.open, c.care.met, c.care.day.fed])
	reopen()
	c = cat()
	ok("存了再开一样", str([c.love, c.care.full, c.care.tier, c.care.open, c.care.met, c.care.day.fed]) == was)
	ok("不认识的格子原样留着", c.hat == "red" and c.care.future == 7 and S.d.other.x == 1)
	for junk: Variant in ["坏", null, [], {}, true, INF, -INF, NAN]:
		c = fresh({"love": junk, "care": {"at": junk, "full": junk, "lost": junk, "tier": junk, "lean": junk, "open": junk, "met": junk, "day": junk}}.duplicate(true))
		C.pet("c1", "head", 1)
		C.feed("c1")
		ok("每格都是 %s：换回预设" % str(junk), c.love > 10 and c.love < 11 and near(c.care.full, 100) and c.care.tier == 0 and c.care.lean == 0 and c.care.lost == 0 and c.care.at == T)
		c = fresh({"care": {"day": {"date": junk, "pet": junk, "swat": junk, "fed": junk}}}.duplicate(true))
		C.swatted("c1")
		ok("  今天那几格也是", near(cat().love, 9.7))
	c = fresh({"love": 9999, "care": {"full": -50, "tier": 99, "lean": 500, "at": 5}})
	ok("太大太小：夹回范围；时间是 1970 年：当作现在", c.love == 100.0 and c.care.full == 0.0 and c.care.tier == 4 and c.care.lean <= 7 and c.care.at == T)
	fresh()
	S.d.cats.c2 = "坏掉的猫"
	C.open_all()
	ok("猫整只坏掉：不出错", C.tier("c2") == 0 and not C.can_pet("c2", "head"))
	fresh()
	ok("乱传的部位、份量、秒数：不理", C.pet("c1", "wing", 1) == "no" and C.feed("c9") == "" and not cat().care.day.fed)
	for s: float in [-5.0, NAN, INF]:
		C.pet("c1", "head", s)
	ok("  好感没变", near(cat().love, 10))

func away() -> void:
	for a: Array in [[1, 0.0], [3, 2.35], [30, 10.0], [365, 10.0]]:
		var c := fresh({"love": 90.0, "care": {"at": T, "full": 100.0}})
		S.fake_now += a[0] * 86400
		C.open_all()
		ok("吃饱离开 %d 天：好感掉 %.2f" % [a[0], 90.0 - c.love], near(90.0 - c.love, a[1]) and near(c.care.full, 4.0 if a[0] == 1 else 0.0) and C.hungry("c1") == (a[0] > 1))
		ok("  体型、金币不变", c.body == "mid" and S.d.coins == 0)
		var once := [c.love, c.care.full, c.care.tier]
		fresh({"love": 90.0, "care": {"at": T, "full": 100.0}})
		for i in mini(a[0], 30) * 48:            # 开很多次（30 天内是每半小时），中间也存档再读
			S.fake_now += a[0] * 1800 / mini(a[0], 30)
			C.open_all()
			if i % 12 == 0:
				reopen()
		c = cat()
		ok("  中途开很多次但不碰它，结果一样", near(c.love, once[0]) and near(c.care.full, once[1]) and c.care.tier == once[2])
	var how := {"喂过": func() -> void: C.feed("c1"), "摸过": func() -> void: C.pet("c1", "head", 1), "玩过": func() -> void: C.play("c1", 1)}
	for what: String in how:
		var k := fresh({"love": 90.0, "care": {"at": T, "full": 100.0}})
		S.fake_now += 100 * 86400
		C.open_all()
		how[what].call()
		var back: float = k.love
		reopen()
		S.fake_now += 100 * 86400
		C.open_all()
		ok("回来%s再离开 100 天：重新算，再掉 10" % what, near(back - cat().love, 10))
	var no := fresh({"love": 50.0, "care": {"at": T, "full": 0.0}})
	S.fake_now += 100 * 86400
	C.pet("c1", "belly", 5)
	C.swatted("c1")
	C.pet("c1", "head", 5)
	S.fake_now += 100 * 86400
	C.open_all()
	ok("回来只是硬摸、被拍：不算陪它，不会再扣一轮", near(no.love, 39.7))
	var c := fresh({"love": 1.0, "care": {"at": T, "full": 0.0}})
	S.fake_now += 3650 * 86400
	C.open_all()
	ok("离开十年：好感停在 0", c.love == 0.0 and c.care.full == 0.0)
	c = fresh({"love": 50.0, "care": {"at": T, "full": 60.0}})
	S.fake_now = T - 5 * 86400
	C.open_all()
	ok("手机时间调回 5 天前：什么都没变", near(c.love, 50) and near(c.care.full, 60))
	S.fake_now += 3600
	C.open_all()
	ok("  之后照常走", near(c.care.full, 56))
	c = fresh({"love": 50.0, "care": {"at": T, "full": 100.0}})
	S.fake_now = T + 40 * 86400
	C.open_all()
	var low: float = c.love
	S.fake_now = T
	C.open_all()
	ok("调快 40 天再调回来：只扣一次，不会加回、不会再扣", low < 50 and near(c.love, low) and c.care.at == T)

func days() -> void:
	var c := fresh()
	for i in 6000:
		C.pet("c1", "head", 1.0 / 60)
	ok("摸 100 秒（每秒 60 次）：一天最多 +2.2", near(c.love, 12.2))
	for i in 200:
		C.play("c1", 1)
	C.feed("c1")
	ok("玩 +1.2、第一餐 +0.5", near(c.love, 13.9))
	ok("第二餐不加好感，加之前问得出已经吃过", C.fed_today("c1") and C.feed("c1") == "more" and near(c.love, 13.9))
	ok("拿满了照样给摸", C.pet("c1", "head", 1) == "ok")
	reopen()
	C.pet("c1", "head", 60)
	ok("关掉再开，今天的份不会重来", near(cat().love, 13.9))
	S.fake_now = T + 15 * 3600 - 1                # 当地 23:59:59
	C.pet("c1", "head", 60)
	ok("23:59:59 还是同一天", near(cat().love, 13.9))
	S.fake_now += 1
	C.pet("c1", "head", 60)
	ok("0:00 重新算，第一餐也是", near(cat().love, 16.1) and not C.fed_today("c1") and C.feed("c1") == "first")
	S.fake_now = T
	C.pet("c1", "head", 60)
	ok("日期倒退：不会多送一份", near(cat().love, 16.6) and C.feed("c1") == "more")
	S.fake_now = T + 86400
	C.pet("c1", "head", 60)
	ok("  隔天恢复正常", near(cat().love, 18.8))
	fresh({"love": 99.5})
	C.pet("c1", "head", 60)
	ok("好感最多 100", cat().love == 100.0)
	c = fresh()
	S.d.own.box = 4
	S.d.poop.list = []                        # 全部清完才算
	S.cleaned()
	ok("铲屎加的好感照样算，摸猫的份不受影响", near(c.love, 10.4) and near(C._open("c1").care.day.pet, 0))

func parts() -> void:
	var c := fresh()
	for a: Array in [[19.99, 0, "head,cheek"], [20.0, 1, "head,cheek,chin"], [48.0, 2, "head,cheek,chin,back"], [64.0, 3, "head,cheek,chin,back,tail,paw"], [80.0, 4, "head,cheek,chin,back,tail,paw,belly"]]:
		c.love = a[0]
		ok("好感 %s：第 %d 档，给摸 %s" % a, C.tier("c1") == a[1] and ",".join(c.care.open) == a[2])
	c.love = 0.0
	ok("好感掉到 0：档会降，解锁过的不收回", C.tier("c1") == 0 and C.can_pet("c1", "belly"))
	reopen()
	ok("  重开也一样", C.can_pet("c1", "belly") and cat().care.open.size() == C.PARTS.size())
	c = fresh({"love": 48.0})
	var moves := 0
	var last := C.tier("c1")
	for i in 100:
		c.love = 48.2 if i % 2 else 47.8
		moves += int(C.tier("c1") != last)
		last = C.tier("c1")
	ok("在界线上下来回 100 次：档没跳", moves == 0 and last == 2)
	c.love = 43.0
	var at35 := C.tier("c1")
	c.love = 42.9
	ok("43 还没降，42.9 才降", at35 == 2 and C.tier("c1") == 1)
	c.love = 47.9
	var at39 := C.tier("c1")
	c.love = 48.0
	ok("降了要到 48 才升回", at39 == 1 and C.tier("c1") == 2)
	fresh({"love": 25.0})
	ok("第一次摸下巴是 first，之后是 ok", C.pet("c1", "chin", 0.1) == "first" and C.pet("c1", "chin", 0.1) == "ok")
	reopen()
	ok("  重开后还是 ok", C.pet("c1", "chin", 0.1) == "ok")
	c = fresh()
	ok("没解锁：no，不加好感", C.pet("c1", "belly", 60) == "no" and near(c.love, 10))
	C.swatted("c1")
	C.swatted("c1")
	ok("拍两下只扣一次 0.3，30 秒内 away", near(c.love, 9.7) and C.pet("c1", "head", 1) == "away")
	S.fake_now += 30
	ok("30 秒后和好", not C.sulking("c1") and C.pet("c1", "head", 0) == "first")
	for i in 10:
		C.swatted("c1")
		S.fake_now += 30
	ok("一天最多扣 1", near(c.love, 9.0))
	C.swatted("c1")
	S.fake_now -= 9999
	ok("时间调回去：不会一直生气", not C.sulking("c1"))
	fresh({"love": 0.1})
	C.swatted("c1")
	ok("好感不会低过 0", cat().love == 0.0)

func meals(n: int, more := 0) -> void:
	for i in n:
		S.fake_now += 86400
		for j in 1 + more:
			C.feed("c1")

func body() -> void:
	ok("体型开关预设是关的", not C.body_changes)
	var c := fresh()
	meals(30, 1)
	ok("关着：多喂 30 天不变，倾向是 0", c.body == "mid" and c.care.lean == 0)
	C.body_changes = true
	C.open_all()
	ok("刚打开：不会马上变", c.body == "mid" and c.care.lean == 0)
	meals(60)
	ok("一天一餐 60 天：一直是中", c.body == "mid" and c.care.lean == 0)
	meals(6, 1)
	var six: String = c.body
	meals(1, 1)
	ok("每天多喂一次，第 7 天变胖", six == "mid" and c.body == "fat" and c.care.lean == 0)
	meals(30, 1)
	ok("已经胖：再多喂也不会更胖", c.body == "fat" and c.care.lean == 0)
	meals(7)
	six = c.body
	meals(1)
	ok("恢复一天一餐，约 7 天变回中", six == "fat" and c.body == "mid" and c.care.lean == 0)
	for i in 10:
		meals(1, 1)
		meals(2)
	ok("三天才多喂一次：不会胖", c.body == "mid")
	c = fresh()
	meals(1, 20)
	ok("一天多喂 20 次只算一次", c.care.lean == 1)
	S.fake_now += 60 * 86400
	reopen()
	ok("60 天没上线：体型和倾向不变，不会饿瘦", cat().body == "mid" and cat().care.lean == 1)
	c = fresh({"body": "thin"})
	meals(6)
	six = c.body
	meals(1)
	ok("瘦的猫好好吃 7 天变回中，之后不会再变", six == "thin" and c.body == "mid")
	fresh()
	for hour in [6, 12.5]:                                    # 猫自己早晚去盆边吃，不会叫 feed
		C.open_all()
	ok("只加一次猫粮，早晚分两次吃：不算多喂", C.feed("c1") == "first" and cat().care.lean == 0 and not cat().care.day.more)
	for age: String in ["kitten", "old"]:
		c = fresh({"age": age})
		for i in 5:
			meals(1, 3)
		ok("%s 只有一种体型，不会变" % age, c.body == "mid" and c.care.lean == 0)
	C.body_changes = false

func growing() -> void:
	var c := fresh({"age": "kitten"})
	S.fake_now = T + 5 * 86400
	C.open_all()
	ok("小猫：第 6 天还是小猫", c.age == "kitten" and not C.just_grew("c1"))
	S.fake_now += 86400
	reopen()
	ok("第 7 天长成中猫，只演一次", cat().age == "adult" and C.just_grew("c1") and not C.just_grew("c1"))
	S.fake_now = T
	reopen()
	ok("  时间调回去不会变回小猫", cat().age == "adult")
	fresh({"age": "kitten"})
	S.fake_now += 100 * 86400
	C.open_all()
	ok("离开 100 天回来：也长大了", cat().age == "adult")
	c = fresh({"age": "old"})
	S.fake_now += 100 * 86400
	C.open_all()
	ok("老猫不会变", c.age == "old")
	for junk: Variant in [5, "zzz", null, "2026-13-99x"]:
		c = fresh({"age": "kitten", "care": {"came": junk, "grew": junk, "extra": junk}})
		ok("哪天来的坏掉（%s）：当作今天" % str(junk), c.age == "kitten" and c.care.came == S.day_of(T) and not c.care.grew)
	ok("逗猫棒：近的拍，远的扑", C.wand(0.5) == "bat" and C.wand(C.WAND_NEAR) == "bat" and C.wand(1.3) == "pounce" and C.wand(9.0) == "pounce")
