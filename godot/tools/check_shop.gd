extends SceneTree
## 小店的检查：真的用手指点棚子、点东西、买、存档、滑动、点旁边退出；旧存档、坏的资料、每种屏幕大小。
## godot4 --headless --path godot --script res://tools/check_shop.gd --fixed-fps 60
var bad := 0
var yard: Node2D
var shop: YardShop
const KEY := "kittycatty_test_buy"

func ok(name: String, yes: bool) -> void:
	bad += int(not yes)
	print("合格  " if yes else "不合格  ", name)

func _initialize() -> void:
	OS.set_environment("YARD_SAVE", KEY)
	_go.call_deferred()

func path(x := "") -> String:
	return ProjectSettings.globalize_path("user://%s%s.json" % [KEY, x])

func open_yard(raw := "") -> void:
	if yard:
		yard.queue_free()
		await process_frame
	for x in ["", "_bak", "_bad"]:
		if raw != "keep":
			DirAccess.remove_absolute(path(x))
	if raw != "" and raw != "keep":
		var f := FileAccess.open(path(), FileAccess.WRITE)
		f.store_string(raw)
		f.close()
	yard = load("res://yard.tscn").instantiate()
	root.add_child(yard)
	await wait(0.2)
	shop = yard.shop

func wait(s: float) -> void:
	for i in int(s * 60.0):
		await process_frame

func mouse(p: Vector2, down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = down
	e.position = p
	e.global_position = p
	root.push_input(e, true)
	await process_frame

func tap(p: Vector2) -> void:
	await mouse(p, true)
	await mouse(p, false)

func swipe(p: Vector2, by: Vector2) -> void:
	await mouse(p, true)
	for i in 10:
		var e := InputEventMouseMotion.new()
		e.position = p + by * (i + 1) / 10.0
		e.relative = by / 10.0
		root.push_input(e, true)
		await process_frame
	await mouse(p + by, false)

func press(b: String) -> void:
	await tap(shop._buttons()[b].get_center() * shop.unit)

func card(id: String) -> Vector2:
	var l := YardShop.goods(shop.tab).map(func(it: Dictionary) -> String: return it.id)
	var i: int = l.find(id)
	return (shop._grid().position + Vector2(60 + (i % 3) * shop.STEP.x, 80 + (i / 3) * shop.STEP.y - shop.roll)) * shop.unit

func open_shop() -> void:
	yard._look(shop.SPOT.x)
	await tap(yard.screen(shop.SPOT + Vector2(0, -90)))
	await wait(1.0)

func saved() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(path()))

func _go() -> void:
	root.size = Vector2i(390, 844)
	await open_yard()
	ok("新存档：庭院没有小店的东西", yard.goods.placed.is_empty())
	var half_seen := []                              # 第一屏：小店整间或不出现；画面上下不露出草地外面；推近的大小不跟着镜头远近变
	for vs: Vector2i in [Vector2i(390, 664), Vector2i(390, 844), Vector2i(440, 956), Vector2i(768, 1024)]:
		root.size = vs
		await wait(0.1)
		for f: float in yard.FAR:
			yard.far = f
			yard._fit()
			yard.open_at()
			var half: float = vs.x / yard.zoom / 2.0
			var l: float = shop.SPOT.x - shop.HALF - yard.look_x
			var r: float = shop.SPOT.x + shop.HALF - yard.look_x
			if l < half - 0.5 and r > half + 0.5 or yard.top() < -yard.MORE or yard.top() + vs.y / yard.zoom > yard.size.y + yard.MORE or absf(yard.food.spot.x - yard.look_x) > half - 50.0:
				half_seen.append([vs, f])
	ok("镜头三档、四种萤幕：小店不露一半，不露边，看得到饭盆 %s" % [half_seen], half_seen.is_empty())
	yard.far = 1.15
	root.size = Vector2i(390, 844)
	await wait(0.1)
	var g := YardGrow._open()
	g.lv = 12
	GameSave.d.coins = 1200
	yard.keep_off()
	await open_shop()
	ok("点棚子：小店打开，镜头推近", shop.on and shop.a == 1.0 and yard.near == 1.0)
	var coins: int = GameSave.d.coins
	await tap(card("cushion"))
	ok("点一样东西：看大图，还没扣钱", shop.pick == "cushion" and int(GameSave.d.coins) == coins)
	await press("back")
	ok("再看看：回到全部", shop.pick == "" and shop.on)
	var grass := YardShop.goods("look").filter(func(it: Dictionary) -> bool: return not YardGrow.open_for(it.id))[0] as Dictionary
	await press("tab look")
	ok("换一页", shop.tab == "look")
	shop.pick = grass.id
	ok("没到等级的：没有「带回家」", not shop._buttons().has("go") and not YardGrow.buy(grass.id))
	shop.pick = ""
	await swipe(shop._grid().get_center() * shop.unit, Vector2(0, -200))
	ok("滑动会往下，不会当成点", shop.roll > 100.0 and shop.pick == "" and shop.on)
	for i in 6:
		await swipe(shop._grid().get_center() * shop.unit, Vector2(0, -250))
	await wait(1.0)
	ok("滑到底就停", absf(shop.roll - shop._longest()) < 1.0)
	await press("tab cat")
	await tap(card("cushion"))
	var go: Vector2 = shop._buttons().go.get_center() * shop.unit
	await tap(go)
	await tap(go)                                        # 连按两下
	ok("买：扣 500，只扣一次", int(GameSave.d.coins) == coins - 500 and YardGrow.has("cushion"))
	ok("  马上存好", int(saved().coins) == coins - 500 and saved().grow.own.has("cushion"))
	await wait(2.2)
	ok("  小店自己关，镜头停在新东西，摆好了", not shop.visible and yard.near == 0.0 and yard.goods.placed.has("cushion") and yard.on_screen(yard.goods.placed.cushion.foot, 0.0))
	ok("  蹦完是原来大小", yard.goods.placed.cushion.nodes[-1].scale.is_equal_approx(Vector2.ONE))
	await tap(yard.screen(Vector2(1130, 660)))
	ok("  点它会动", not yard.touch._on.is_empty())
	await open_shop()
	await press("tab cat")
	await tap(card("blanket"))
	await press("go")
	await wait(0.2)
	await press("x")                                    # 刚买完就自己按关
	await wait(2.2)
	ok("买完马上关：一样摆好，没有乱", yard.goods.placed.has("blanket") and not shop.visible and int(GameSave.d.coins) == coins - 1000)
	await open_shop()
	await tap(card("scratcher"))
	await press("go")
	ok("钱不够：不扣，标成想要", int(GameSave.d.coins) == 200 and YardGrow.goal().get("id", "") == "scratcher" and saved().grow.goal == "scratcher")
	await press("go")
	ok("再按一下：不想要了", YardGrow.goal().is_empty())
	await tap(Vector2(195, 100))
	await wait(1.0)
	ok("点面板旁边：退出，镜头回来", not shop.visible and yard.near == 0.0)
	var look: float = yard.look_x
	await swipe(Vector2(300, 500), Vector2(-150, 0))
	ok("  关了以后庭院可以滑", absf(yard.look_x - look) > 50.0)
	await open_shop()
	var ends_at: float = yard.look_x
	await swipe(Vector2(300, 600), Vector2(-200, 0))
	ok("开着的时候手指不会滑到庭院", yard.look_x == ends_at)
	await press("x")
	await wait(1.0)

	await open_yard("keep")
	ok("重新打开：东西和金币都在", yard.goods.placed.has("cushion") and yard.goods.placed.has("blanket") and int(GameSave.d.coins) == 200)
	ok("  挡路的只算一次", yard.goods._wait.is_empty() or (await _settle()))

	g = YardGrow._open()
	g.lv = 90
	GameSave.d.coins = 99999
	for it: Dictionary in YardShop.goods():
		YardGrow.buy(it.id)
		yard.goods.put(it.id)
	ok("卖的每一样都有地方摆", YardShop.goods().all(func(it: Dictionary) -> bool: return yard.goods.placed.has(it.id)))
	ok("卖的每一样点了都有反应", YardGoods.SPOTS.keys().all(func(id: String) -> bool: return not YardTouch.how(id).is_empty()))
	ok("没有动作的先不卖", ["cat_tree", "wand", "paper_ball", "bridge"].all(func(id: String) -> bool: return YardGrow.why_not(id) == "none"))
	await wait(0.5)
	yard.cat.feed(0.5)
	yard.food.live(0.1, yard.cat)
	var skins: Array = yard.cat.player.eat.get_children().filter(func(c: Node) -> bool: return c is Sprite2D and c.texture and "bowl_mint" in c.texture.resource_path)
	ok("新花色饭碗：平常的盆和吃饭时的盆一起换", skins.size() == 2 and "bowl_mint" in yard.food._skin.bowl.texture.resource_path)

	GameSave.d.grow.own = ["cushion"]
	yard.goods.refresh()
	await wait(1.0)
	ok("照存档重新摆：没有的拿掉，不留影子和挡路", yard.goods.placed.keys() == ["cushion"] and not yard.items.any(func(it: Dictionary) -> bool: return it.kind in ["crate", "cabin", "goldfish"]) and yard.goods._spin.is_empty() and not "bowl_mint" in yard.food._skin.bowl.texture.resource_path)
	await open_yard('{"v":1,"coins":80,"cats":{"c1":{"name":"奶油","body":"mid","love":20}}}')
	ok("小店之前的旧存档：打得开，金币还在", int(GameSave.d.coins) == 80 and yard.goods.placed.is_empty())
	await open_yard('{"v":1,"coins":700,"cats":{"c1":{"name":"奶油","body":"mid"}},"grow":{"lv":8,"own":["cushion","not_a_thing","cushion"],"goal":"xyz"}}')
	ok("有不认识的东西：跳过，其他照样摆", yard.goods.placed.keys() == ["cushion"] and int(GameSave.d.coins) == 700)
	await open_yard('{"v":1,"coins":7')
	ok("坏掉的存档：不会卡死，小店打得开", yard.goods.placed.is_empty())
	await open_shop()
	ok("  新玩家（1 级、0 金币）也打得开", shop.on and shop.a == 1.0)

	for s: Vector2i in [Vector2i(320, 568), Vector2i(375, 667), Vector2i(390, 664), Vector2i(430, 932), Vector2i(820, 1180), Vector2i(1280, 720)]:
		root.size = s
		await wait(0.2)
		var fit := true
		for pick in ["", "cushion", "cabin"]:
			shop.pick = pick
			var b := shop._buttons()
			for id: String in b:
				var r: Rect2 = b[id]
				fit = fit and Rect2(0, 0, shop.wide, shop.tall).encloses(r) and shop._panel().encloses(r) and minf(r.size.x, r.size.y) * shop.unit >= 28.0
		ok("屏幕 %dx%d：按钮都在画面里、按得到，看得到 %.1f 排" % [s.x, s.y, shop._grid().size.y / shop.STEP.y], fit and shop._grid().size.y > shop.STEP.y)
	print("全部合格" if bad == 0 else "%d 项不合格" % bad)
	quit(int(bad > 0))

func _settle() -> bool:
	await wait(20.0)
	return yard.goods._wait.is_empty()
