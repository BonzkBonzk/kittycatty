extends SceneTree
## 音效：叫到的名字都有声音、不会连着两次一样、高低差在 4% 以内、「音效大小」管得到庭院和铲屎、旧存档是大声。
## godot4 --headless --path godot --script res://tools/check_sound.gd
const KEY := "kittycatty_test_sound"
var bad := 0

func ok(name: String, yes: bool) -> void:
	bad += int(not yes)
	print("合格  " if yes else "不合格  ", name)

func _initialize() -> void:
	OS.set_environment("YARD_SAVE", KEY)
	for x in ["", "_bak", "_bad"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://%s%s.json" % [KEY, x]))
	_go.call_deferred()

func _go() -> void:
	root.size = Vector2i(430, 932)
	var yard: Node2D = load("res://yard.tscn").instantiate()
	root.add_child(yard)
	await process_frame
	var talk: YardTalk = yard.talk
	var gone := []
	var preset := FileAccess.get_file_as_string("res://export_presets.cfg")
	for n: String in YardSound.KINDS:
		for i in YardSound.KINDS[n]:
			var f := YardSound.DIR + n + (str(i + 1) if YardSound.KINDS[n] > 1 else "") + ".ogg"
			if not ResourceLoader.exists(f) or not preset.contains(f):
				gone.append(f)
	ok("每个声音都有档案，也在打包清单里 %s" % str(gone), gone.is_empty())
	var find := RegEx.create_from_string("talk\\.play\\(\"([a-z_]+)\"|^\\s+play\\(\"([a-z_]+)\"")
	var odd := []
	var used := 0
	for f in DirAccess.get_files_at("res://"):
		if f.begins_with("yard") and f.ends_with(".gd"):
			for line in FileAccess.get_file_as_string("res://" + f).split("\n"):
				var m := find.search(line)
				if m:
					used += 1
					var n := m.get_string(1) + m.get_string(2)
					if not YardSound.KINDS.has(n):
						odd.append("%s：%s" % [f, n])
	ok("程式里叫到的 %d 处都有这个声音 %s" % [used, str(odd)], odd.is_empty() and used > 20)
	ok("每样东西点了、放下来都有声音", yard.items.all(func(it: Dictionary) -> bool: return YardSound.KINDS.has(YardSound.of(it.kind)) and YardSound.KINDS.has(YardSound.put(it.kind))))
	talk.play("leaves")
	var s: YardSound = talk._snd
	var twice := false
	var seen := {}
	var last := ""
	for i in 300:
		var f := s.choose("leaves")
		twice = twice or f == last
		last = f
		seen[f] = true
	ok("三个草声轮着用，不会连着两次一样", not twice and seen.size() == 3)
	var far := 0.0
	for i in 100:
		s.play("open")
		far = maxf(far, absf(s._all.open.pitch_scale - 1.0))
	ok("高低差最多 %.3f" % far, far > 0.02 and far <= 0.0401)
	s.play("jingle_buy")
	ok("小曲子不变调", s._all.jingle_buy.pitch_scale == 1.0)
	ok("旧存档没有这一格：大声", not GameSave.d.has("sfx") and YardSound.loud() == 1.0)
	# 真的按牌子
	var tap := func(at: Vector2) -> void:
		talk.press(at * talk.unit)
		talk.tap(at * talk.unit)
	tap.call(talk._music_rect().get_center())
	ok("点小音符打开牌子", talk.sound)
	var r: Array = talk._sound_rects()
	tap.call(r[3][0].get_center())
	s.play("open")
	ok("按「小」：小声", YardSound.loud() == 0.4 and is_equal_approx(s._all.open.volume_linear, 0.4))
	yard.scoop.play("tap")
	ok("铲屎小游戏也跟着小声", is_equal_approx(yard.scoop._snd.tap.volume_linear, 0.4))
	tap.call(r[2][0].get_center())
	s._all.open.stop()
	s.play("open")
	ok("按「关」：没有声音", not s._all.open.playing)
	tap.call(r[1][0].get_center())
	ok("音乐关得掉，音效大小不变", not YardMusic.on() and YardSound.loud() == 0.0)
	tap.call(r[0][0].get_center())
	ok("音乐开得回来", YardMusic.on())
	tap.call(Vector2(20, 800))
	ok("点牌子外面就收起来", not talk.sound)
	for q: Variant in ["x", null, -3, 9e9]:
		GameSave.d.sfx = q
		ok("坏掉的值 %s 不会出错" % str(q), YardSound.loud() >= 0.0 and YardSound.loud() <= 1.0)
	yard.free()
	await create_timer(1.5).timeout
	print("全部合格" if bad == 0 else "不合格 %d 项" % bad)
	quit(int(bad > 0))
