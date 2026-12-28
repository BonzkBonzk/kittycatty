extends SceneTree
## 庭院分八块、一块一块铲开以后，其他东西对不对：小店买的不能摆进杂草、旧存档照旧、猫不走进去。铲草本身看 check_weeds.gd。
##   godot4 --headless --path godot --fixed-fps 30 --script res://tools/check_land.gd
const KEY := "kittycatty_test_land"
const ORDER := ["left1a", "left1b", "left2a", "left2b", "right1a", "right1b", "right2a", "right2b"]
var yard: Node2D
var bad := 0

func _initialize() -> void:
	OS.set_environment("YARD_SAVE", KEY)
	OS.set_environment("YARD_SEED", "2")
	root.size = Vector2i(390, 844)
	_go.call_deferred()

func ok(yes: bool, what: String) -> void:
	print("合格  " if yes else "不合格  ", what)
	bad += int(not yes)

func open(save: Dictionary) -> void:
	if yard:
		yard.free()
	for k in ["", "_bak", "_bad"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://%s%s.json" % [KEY, k]))
	if not save.is_empty():
		GameSave._write(KEY, JSON.stringify(save))
	GameSave.d = {}
	yard = load("res://yard.tscn").instantiate()
	root.add_child(yard)
	for i in 3:
		await process_frame

func old(more := {}) -> Dictionary:
	var s := {"v": 1, "coins": 500, "own": {"box": 1, "litter": 1}, "cats": {"c1": {"name": "x", "age": "adult", "body": "mid", "love": 30}}, "grow": {"lv": 5}}
	s.merge(more, true)
	return s

func outside() -> Array:
	return yard.goods.placed.keys().filter(func(id: String) -> bool: return id not in ["bowl", "goldfish"] and YardWeeds.covers(YardMove.base(yard.goods.placed[id], yard.goods.placed[id].foot)))

func _go() -> void:
	await open({})
	ok(YardWeeds.land().is_empty() and YardWeeds.left() == 1050.0, "新玩家：只开中间一块")
	var half: float = yard.get_viewport_rect().size.x / yard.zoom / 2.0
	ok(yard._ends().x - half > 700.0 and yard._ends().y + half < 2200.0, "镜头只看得到杂草边上（%d 到 %d）" % [yard._ends().x - half, yard._ends().y + half])
	ok(not yard.items.any(func(it: Dictionary) -> bool: return YardWeeds.closed(it.foot) and yard.mover.can(it)), "杂草里的东西搬不动")
	ok(yard.goods.why_not("goldfish") != "", "池塘还没开，不能先买金鱼")

	# 照等级一样一样买。每一块要开的时候，前面买得到的都要摆得下
	var list: Array = YardGoods.SPOTS.keys()
	list.sort_custom(func(a: String, b: String) -> bool: return at(a) < at(b))
	var block := 0
	for id: String in list:
		while block < 8 and int(YardWeeds.COST[ORDER[block]][0]) <= at(id):
			YardWeeds.land().append(ORDER[block])
			yard._opened()
			block += 1
		var why: String = yard.goods.why_not(id)
		ok(why == "", "%d 级买「%s」，开了 %d 块：%s" % [at(id), id, block, "摆得下" if why == "" else why])
		if why == "":
			YardGrow._open().own.append(id)
			yard.goods.put(id, true)
			yard.mover._settle()
	ok(outside().is_empty(), "买的 %d 样没有一样在杂草里 %s" % [yard.goods.placed.size(), outside()])

	# 只开中间，全部先买了：放得下几样；放不下的要先说，不能收钱
	await open({})
	var n := 0
	for id: String in list:
		if id != "goldfish" and yard.goods.why_not(id) == "":
			YardGrow._open().own.append(id)
			yard.goods.put(id, true)
			yard.mover._settle()
			n += 1
	ok(outside().is_empty() and n >= 4, "只开中间放得下 %d 样，都在外面" % n)
	yard.mover.ask = true
	yard.mover.reset()
	ok(outside().is_empty(), "全部放回原位，也不会放进杂草里 %s" % [outside()])
	GameSave.save()
	var save: Dictionary = GameSave.d.duplicate(true)
	await open(save)
	ok(yard.goods.placed.size() == n and outside().is_empty(), "关掉重开，还是在外面")
	yard.cat.by_clock = false
	var far := Vector2(INF, -INF)
	for i in 30 * 60 * 10:
		yard.cat.live(1.0 / 30.0)
		far = Vector2(minf(far.x, yard.cat.position.x), maxf(far.y, yard.cat.position.x))
	ok(far.x > 1000.0 and far.y < 1940.0 and far.y - far.x > 300.0, "猫走 10 分钟都在开着的地方（%d 到 %d）" % [far.x, far.y])

	await open(old({"yard": {"moved": {"bush1#1": [700, 860]}}, "grow": {"lv": 30, "own": ["hammock", "umbrella", "sunflower"]}}))
	ok(YardWeeds.land().size() == 8 and yard.weeds.clumps.is_empty(), "以前的存档：整个庭院照旧开着，没有长草")
	ok(yard.goods.placed.hammock.foot == Vector2(2290, 390) and yard.items.any(func(it: Dictionary) -> bool: return it.foot == Vector2(700, 860)), "以前摆的东西都在原来的位置")
	print("不合格 %d 项" % bad if bad else "全部合格")
	quit(int(bad > 0))

func at(id: String) -> int:
	for g: Dictionary in GrowTable.LIST:
		if g.id == id:
			return int(g.at)
	return 0
