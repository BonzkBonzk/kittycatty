extends SceneTree
## 开头故事的庭院背景，直接从现在的庭院拍：围栏、小店、远处的树、木台的位置才会跟玩的时候一样。
## 庭院搬了这些东西，就重跑一次：
##   xvfb-run -a godot4 --path godot --rendering-driver opengl3 --script res://tools/story_bg.gd
##   → play/yard-test/story/img/yard.jpg（整段）、hi.jpg（推近用）。故事自己画的（门、名牌、木箱、铲子、草丛、饭盆、树、猫）不拍。
## 位置写在故事 index.html 的 BG、HI，改了 AREA 要一起改。
const AREA := {"yard": [Rect2(380, 0, 1690, 932), 2.0], "hi": [Rect2(1040, 90, 720, 630), 3.2]}
const OWN: Array[String] = ["gate", "plate", "chest", "trowel", "food", "litter", "tree", "bush3"]

func _initialize() -> void:
	OS.set_environment("YARD_SAVE", "kittycatty_test_bg")
	var d := Time.get_date_dict_from_system(true)
	OS.set_environment("YARD_NOW", str(int(Time.get_unix_time_from_datetime_dict({"year": d.year, "month": d.month, "day": d.day, "hour": 13, "minute": 0, "second": 0})) - int(Time.get_time_zone_from_system().bias) * 60))
	_go.call_deferred()

func _go() -> void:
	var yard: Node2D = load("res://yard.tscn").instantiate()
	root.add_child(yard)
	for i in 30:
		await process_frame
	yard.set_process(false)
	yard.hud.visible = false
	for it: Dictionary in yard.items:
		if it.kind in OWN:
			for n: Node2D in it.get("nodes", []):
				n.visible = false
			if it.has("shade"):
				it.shade.visible = false
	yard.cat.visible = false
	yard.cat.shade.visible = false
	yard.tree.visible = false
	yard.shadows.visible = false
	yard.litter.green = 1.0
	yard.litter._lawn.visible = false
	_weeds(yard.stand)
	yard.teach.set_process(false)
	yard.teach._light.visible = false
	for n: String in AREA:
		var r: Rect2 = AREA[n][0]
		var k: float = AREA[n][1]
		var v := SubViewport.new()
		v.size = Vector2i(r.size * k)
		v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(v)
		yard.world.reparent(v, false)
		yard.world.modulate = Color.WHITE
		yard.world.scale = Vector2(k, k)
		yard.world.position = -r.position * k
		for i in 4:
			await process_frame
		v.get_texture().get_image().save_jpg(ProjectSettings.globalize_path("res://").path_join("../play/yard-test/story/img/%s.jpg" % n), 0.86)
		yard.world.reparent(yard, false)
	quit()

## 「荒废很久的庭院，长了好多杂草」：左边那一段长满草，跟铲杂草同一批图。只到 1035，再过去是故事要用的地方
func _weeds(to: Node2D) -> void:
	seed(3)
	for y in range(330, 900, 46):
		for x in range(400, 1036, 62):
			var p := Vector2(x + randf_range(-22, 22), y + randf_range(-16, 16))
			if ((p - Vector2(590, 604)) / Vector2(232, 146)).length() < 1.0 or p.x > 1035.0 or p.x > 830.0 and randf() < 0.4 or randf() < 0.12:
				continue
			var s := Sprite2D.new()
			s.texture = load("res://art/weeds/weed%d.png" % randi_range(1, 4))
			s.offset = Vector2(0, -s.texture.get_height() / 2.0)
			s.scale = Vector2([-1, 1].pick_random(), 1) * randf_range(0.8, 1.1) / 2.5
			s.position = p
			to.add_child(s)
