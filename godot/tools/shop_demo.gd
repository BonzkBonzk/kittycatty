extends SceneTree
## 小店静态图：开真的庭院，把小店接上（还没接进 yard.gd），截图。只给我们看样子用，不碰真的存档。
## SHOP_SHOTS="名字:等级:金币:分类:看哪一样:想要哪一样:已经有的+..,..." SHOP_OUT=/tmp/shop  xvfb-run godot4 --path godot --script res://tools/shop_demo.gd --resolution 780x1688
const DRAWN := ["crate", "pinwheel", "cushion", "goldfish", "scratcher", "blanket", "path", "wood_fence", "cat_grass", "paper_ball", "bench", "lamp", "succulent", "sunflower"]
var yard: Node2D
var shop := YardShop.new()

func _initialize() -> void:
	OS.set_environment("YARD_SAVE", "kittycatty_test_shop")
	for it in GrowTable.LIST:
		if it.id in DRAWN:
			it.ready = true
	yard = load("res://yard.tscn").instantiate()
	root.add_child(yard)
	_go.call_deferred()

func _go() -> void:
	var fence: Node = null
	for n in yard.ground.get_children():
		if n is ColorRect:
			fence = yard.ground.get_child(n.get_index() + 1)
	shop.setup(yard, fence)
	yard.hud.add_child(shop)
	for s in OS.get_environment("SHOP_SHOTS").split(",", false):
		var q := s.split(":")
		var g := YardGrow._open()
		g.lv = q[1].to_int()
		GameSave.d.coins = q[2].to_int()
		g.own = Array(q[6].split("+", false))
		g.goal = q[5]
		yard.talk.shown = GameSave.d.coins
		if q[3] == "yard":
			shop.on = false
			shop.visible = false
			shop.a = 0.0
			yard.near = 0.0
			yard.goal = 0.0
			yard._look(q[4].to_float())
		else:
			shop.tab = q[3]
			shop.open()
			shop.pick = q[4]
		for i in 70:
			await process_frame
		if q[3] != "yard":
			yard.near = 1.0
			yard._frame()
		await process_frame
		await process_frame
		root.get_texture().get_image().save_png("%s/%s.png" % [OS.get_environment("SHOP_OUT"), q[0]])
	quit()
