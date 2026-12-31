extends Node
## 只给测试版 play/yard-test/ 用：那里的面板（test.js）改了测试存档，叫这里当场更新画面，不用重新打开。正式的庭院不会有这个节点。
##   catYard("save") 先把现在的进度存好，面板才去改（正在铲屎时 catBusy = true，先不要改）
##   catYard("load", 猫) 改好了，重新读存档、更新画面。猫 = "sleep" 马上躺着睡，"" 照作息自己来
##   catYard("hide", "tree" 或 "bush") 猫马上去躲起来，睡着的会醒
##   catYard("where") 把猫在画面哪里写进 window.catAt（自动检查用）
##   catYard("far", 0 到 2) 平常的镜头：以前的、远一点、再远一点
##   catYard("nails") 马上打开剪指甲（面板先把存档改成指甲长了）
##   catYard("job", 哪一件) 庭院里马上冒出那一件小事；catYard("visit", "watch"、"meow"、"run") 做小事时猫来凑热闹，还没开始做就等下一次。结果写进 window.catDid
##   catYard("statue") 猫马上来找你玩木头猫，今天玩过几次也重新算
##   catYard("moment", "leaf"、"wind"、"yarn") 庭院马上自己发生那种小事件，结果写进 window.catDid
##   catYard("tick") 时间跳了，马上重算，不等下一个 20 秒

var yard: Node2D
var _call: JavaScriptObject              # 要留着，不然会被清掉

static func wanted() -> bool:
	return OS.has_feature("web") and bool(JavaScriptBridge.eval("!!window.catTest", true))

func _ready() -> void:
	_call = JavaScriptBridge.create_callback(_from_page)
	JavaScriptBridge.get_interface("window").catYard = _call
	var f: Variant = JavaScriptBridge.eval("window.catFar", true)          # 上次选的
	if f != null:
		_far(int(f))

func _far(i: int) -> void:
	yard.far = yard.FAR[clampi(i, 0, 2)]
	yard._fit()
	yard.open_at()

func _from_page(a: Array) -> void:
	if str(a[0]) == "hide":
		yard.nails.shut()
	match str(a[0]):
		"save":
			var busy: bool = yard.scoop.state != ""
			JavaScriptBridge.get_interface("window").catBusy = busy
			if not busy:
				GameSave.save()
		"load": _load(str(a[1]))
		"hide": _hide(str(a[1]))
		"moon": YardSky.pretend = (YardSky.phase() + 1) % 8
		"where":
			var p: Vector2 = yard.screen(yard.cat.middle())
			var k: float = DisplayServer.screen_get_scale()
			JavaScriptBridge.get_interface("window").catAt = "%d,%d,%s" % [p.x / k, p.y / k, yard.cat.hiding()]
		"far": _far(int(str(a[1]).to_int()))
		"nails":
			if yard.shop.on:
				yard.shop.close()
			if yard.mover.on:
				yard.mover.stop()
			yard.nails.open()
		"job":
			yard.nails.shut()
			if yard.near > 0.0:
				yard.go_close("")
				while yard.near > 0.0:
					await get_tree().process_frame
			_say(await yard.errand.call_out(str(a[1])))
		"statue":
			yard.nails.shut()
			yard.go_close("")
			while yard.near > 0.0:
				await get_tree().process_frame
			CatRoutine.touch(yard.cat.id)
			if yard.moment:
				yard.moment.halt()
			if not yard.errand.visit.idle() or yard.cat.playing():          # 睡着、累了、躲着：叫醒，坐好
				_put(yard.cat)
			YardGrow._open().day.merge({"play": {}, "play_xp": 0}, true)
			_say(yard.statue.come())
		"visit": _visit(str(a[1]))
		"moment": _say(await _moment(str(a[1])))
		"tick": yard._tick = 100.0

func _say(ok: bool) -> void:
	JavaScriptBridge.get_interface("window").catDid = ok

func _visit(kind: String) -> void:
	var e: YardErrand = yard.errand
	var c: YardCat = yard.cat
	if not e.visit.idle():                     # 睡着、累了：叫醒，坐好
		CatRoutine.touch(c.id)
		_put(c)
	if e.chores.cur == null:
		e.visit.want = kind
	_say(e.chores.cur != null and e.visit.now(kind))

## 猫换到画面里够空的地方坐好，那种小事件马上发生。这一屏不够空就看旁边的
func _moment(kind: String) -> bool:
	yard.nails.shut()
	yard.statue.shut()
	if yard.shop.on:
		yard.shop.close()
	if yard.mover.on:
		yard.mover.stop()
	yard.go_close("")
	while yard.near > 0.0:
		await get_tree().process_frame
	var c: YardCat = yard.cat
	var m: YardMoment = yard.moment
	m.halt()
	CatRoutine.touch(c.id)
	var look: float = yard.look_x
	for by: float in [0.0, -200.0, 200.0, -400.0, 400.0, -600.0, 600.0]:
		yard._look(look + by)
		for i in 150:
			var p := Vector2(yard.look_x + randf_range(-170, 90), randf_range(YardCat.ROOM.position.y + 130.0, YardCat.ROOM.end.y - 40.0))
			if not YardCat.ROOM.has_point(p) or not c._free(p) or c._hidden(p) or yard.errand.on_it(p):
				continue
			var was := [c.position, c.face]
			c.position = p
			c.face = 1.0
			if m._room(kind):
				_put(c)
				c.position = p
				c.face = 1.0
				c.scale = Vector2(1, 1)
				c.plan.assign(["seat", "wait 1"])
				await get_tree().process_frame
				return m.call_out(kind)
			c.position = was[0]
			c.face = was[1]
	yard._look(look)
	return false

func _load(cat: String) -> void:
	GameSave.load_all()                               # 要最先读：镜头退回去时会存档，会把面板改的盖掉
	yard.nails.shut()
	yard.statue.shut()
	if yard.near > 0.0 and not yard.shop.on:          # 开着小店就留着，加了金币马上能买
		yard.go_close("")
	yard.talk.pick({})
	yard.talk.card = ""
	yard.litter.picked = {}
	YardWeeds.begin(false)
	YardGrow.open()
	CatCare.open_all()
	GameSave.save()
	if yard.cat.kitten == yard.cat.grown():           # 面板换了小猫或中猫
		yard.dress()
		_put(yard.cat)
	yard.tree.refresh()
	yard.keep_off()
	yard._tell()
	if yard.weeds.on != "":
		yard.weeds.leave()
	yard.weeds.ask = ""
	yard.goods.refresh()                 # 小店买过的东西
	yard.mover.out_of_weeds()
	yard._opened()                       # 杂草铲开了哪几块
	yard.weeds.refresh()
	yard._look(yard.look_x)
	yard.food.refresh()
	if yard.mail:
		yard.mail.refresh()
	yard.talk.refresh()
	for i in 2:                          # 树、盆挡住的地方下一帧才算好
		await get_tree().process_frame
	var c: YardCat = yard.cat
	if cat == "sleep" or c.busy_eating() or not c._free(c.position) or c._covered(c.position) and c.hide_in.is_empty():
		_put(c)

func _hide(where: String) -> void:
	yard.go_close("")
	while yard.near > 0.0:
		await get_tree().process_frame
	var c: YardCat = yard.cat
	if c.player.act is LieAction or c.busy_eating() or c.bed != "":
		_put(c)
	var all: Array = yard.items.filter(func(it: Dictionary) -> bool: return it.kind.begins_with(where) and it.data.has("hide") and not it.data.get("no_hide", false))
	all.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return absf(x.foot.x - yard.look_x) < absf(y.foot.x - yard.look_x))
	var it: Dictionary = all.slice(0, 2).pick_random()                # 直接放到那附近，不用等它从很远走过来
	for i in 200:
		var p: Vector2 = it.foot + Vector2(randf_range(-300, 300), randf_range(-60, 160))
		if absf(p.x - it.foot.x) > 170.0 and YardCat.ROOM.has_point(p) and c._free(p) and not c._covered(p):
			_put(c)
			c.position = p
			break
	c.finding = false
	c.hide_at = where
	YardGrow._open().day.merge({"play": {}, "play_xp": 0}, true)        # 每次按都当作今天还没玩过，才看得到加经验
	CatRoutine.hide(c.id)

## 猫马上换姿势：睡着的躺着睡，其他的坐着
func _put(c: YardCat) -> void:
	c.way = []
	c.hide_in = {}
	c.bed = ""
	c.nudge = Vector2.ZERO
	c.turning = 0.0
	c.arrived = false
	c.called = false
	c.wait = 0.0
	yard.food.eating = false
	c.player.eat.visible = false
	c.player.play("sit", true)
	c.appear()
