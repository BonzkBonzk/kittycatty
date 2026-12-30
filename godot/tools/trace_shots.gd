extends SceneTree
## 「你不在的时候」每一句拍一张，看图对不对得上字：YARD_AGE=adult、YARD_HOUR=几点、YARD_LV=庭院几级、OUT=放哪里、ONLY=只拍哪几句
## xvfb-run -a godot4 --path godot --rendering-driver opengl3 --resolution 390x844 --audio-driver Dummy --fixed-fps 30 --script res://tools/trace_shots.gd
func _initialize() -> void:
	_go.call_deferred()

func _go() -> void:
	OS.set_environment("YARD_SAVE", "kittycatty_test_traces%s" % OS.get_process_id())
	OS.set_environment("YARD_LAND", "all")
	CatRoutine.fake_zone = int(Time.get_time_zone_from_system().bias)
	var h := OS.get_environment("YARD_HOUR")
	GameSave.fake_now = 1798300800 + 5 * 86400 + (h.to_int() if h != "" else 14) * 3600 + 8 * 3600
	var yard: Node2D = load("res://yard.tscn").instantiate()
	root.add_child(yard)
	await process_frame
	if OS.get_environment("YARD_AGE") == "adult":
		GameSave.d.cats.c1.age = "adult"
		yard.dress()
	var g := YardGrow._open()
	g.lv = maxi(1, OS.get_environment("YARD_LV").to_int())
	yard.tree.refresh()
	yard.keep_off()
	GameSave.d.poop.list = []
	for id: String in ["cushion", "blanket", "scratcher", "path", "goldfish", "crate", "bench"]:
		g.own.append(id)
		yard.goods.put(id)
	for i in 40:
		await process_frame
	var out := OS.get_environment("OUT")
	var only := OS.get_environment("ONLY").split(",", false)
	var t: YardTraces = yard.traces
	for id: String in CatAway.LINES:
		if not only.is_empty() and not id in only:
			continue
		var thing: String = {"new_any": "crate", "moved": "bush3#1"}.get(id, id.trim_prefix("new_") if id.begins_with("new_") else id if id in ["cushion", "blanket"] else "")
		yard._look(yard.first_x)
		var q := {"id": id, "thing": thing, "seed": 7 + id.length(), "at": GameSave.now()}
		GameSave.d.away.now = q
		t._put(q)
		if t.spot == Vector2.INF:
			print("画不出来 ", id)
			continue
		yard._look(t.spot.x)
		yard.talk.say(CatAway.words(q))
		for i in 36:
			await process_frame
		root.get_texture().get_image().save_png("%s/%s.png" % [out, id])
	quit()
