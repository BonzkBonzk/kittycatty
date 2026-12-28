extends SceneTree
const KEY := "kittycatty_test_feed"
func _initialize() -> void:
	OS.set_environment("YARD_SAVE", KEY)
	root.size = Vector2i(390, 844)
	_go.call_deferred()
func _go() -> void:
	root.size = Vector2i(390, 844)
	for age in ["kitten", "adult"]:
		for at: Vector2 in [Vector2(1413, 620), Vector2(1500, 700), Vector2(1700, 640), Vector2(1650, 450), Vector2(1000, 600), Vector2(2200, 600), Vector2(1450, 480)]:
			GameSave.key = KEY
			GameSave._write(KEY, JSON.stringify({"coins": 500, "cats": {"c1": {"name": "x", "age": age, "body": "mid", "love": 20, "care": {"came": "9999-12-31"}}}, "poop": {"last": 9e9, "clean": 0, "turn": 0, "list": []}}))
			GameSave.d = {}
			var y: Node2D = load("res://yard.tscn").instantiate()
			root.add_child(y)
			for i in 30: await process_frame
			var c: YardCat = y.cat
			c.position = at
			c.player.play("sit", true)
			c.plan.assign(["wait 60"])
			c._n = CatRoutine.now(c.id).get("n", -1)
			for i in 10: await process_frame
			y.open_bowl()
			for i in 30: await process_frame
			y.talk._fill(false)
			var t := 0.0
			var turns := 0
			var f := c.face
			var log := ""
			var was := c.player.now
			while c.player.now != "eat" and t < 60.0:
				await process_frame
				t += 1.0 / 30.0
				if c.face != f:
					f = c.face
					turns += 1
				if c.player.now != was:
					was = c.player.now
					log += " %s@%.1f(%d)" % [was, t, c.position.x]
			print("%s %s -> %.1fs turns %d%s" % [age, at, t, turns, log])
			y.queue_free()
			await process_frame
	print(root.get_visible_rect())
	quit()
