extends SceneTree
## 音效：叫到的名字都有声音、不会连着两次一样、高低差在 4% 以内、「音效大小」管得到庭院和铲屎、旧存档是大声。
## godot4 --headless --path godot --script res://tools/check_sound.gd
## 每个猫叫听得到几秒（音量掉到最响的两成以下就算停）
const LAST := {"meow_adult1": 0.70, "meow_adult2": 0.72, "meow_adult3": 0.38, "meow_adult4": 0.52, "meow_adult5": 0.40, "meow_adult6": 0.38, "meow_adult7": 0.56, "meow_ask1": 0.50}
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
	ok("按「小」：小声", YardSound.loud() == 0.4 and is_equal_approx(s._all.open.volume_linear, 0.4 * YardSound.BOOST))
	yard.scoop.play("tap")
	ok("铲屎小游戏也跟着小声", ScoopLayer.BOOST == YardSound.BOOST and is_equal_approx(yard.scoop._snd.tap.volume_linear, 0.4 * YardSound.BOOST))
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
	yard.near = 0.0
	tap.call(talk._credits_rect().get_center())
	ok("制作名单：%s" % ("点得开" if YardMusic.SHOW_CREDITS else "测试版先不写，点那里没有反应"), talk.credits == YardMusic.SHOW_CREDITS)
	talk.credits = false
	for q: Variant in ["x", null, -3, 9e9]:
		GameSave.d.sfx = q
		ok("坏掉的值 %s 不会出错" % str(q), YardSound.loud() >= 0.0 and YardSound.loud() <= 1.0)
	# 环境声、呼噜、歌：不打包，放在 godot/music/
	var need := ["purr.ogg", YardMusic.SEEK]
	for part: String in YardMusic.AIR:
		need.append(YardMusic.SONGS[part])
		for n: String in YardMusic.AIR[part].bed:
			need.append("amb_%s.ogg" % n)
		for o: Array in YardMusic.AIR[part].one:
			for i: int in o[1]:
				need.append("amb_%s%d.ogg" % [o[0], i + 1])
	gone = need.filter(func(n: String) -> bool: return n != "" and not FileAccess.file_exists("res://music/" + n))
	ok("每个时段都有环境声，歌和环境声 %d 个档都在 %s" % [need.size(), str(gone)], gone.is_empty() and YardMusic.AIR.size() == YardSky.PARTS.size())
	ok("半夜：很小声的歌播一遍，安静的时候只有蟋蟀，歌没有放大", YardMusic.AIR.late.bed.keys() == ["night_crickets"] and YardMusic.AIR.late.one.is_empty() and YardMusic.SONGS.late == "bgm_midnight.ogg" and YardMusic.REST_LATE.pass == 1 and YardMusic.DUCK[YardMusic.SONGS.late] < 1.0)
	# 猫叫：嘴张着的时候才有声音，声音停的时候嘴也差不多合上
	GameSave.d.sfx = 1.0
	var off := 0.0
	var gone2 := []
	for n: String in YardSound.MEOW:
		for f: String in YardSound.MEOW[n]:
			if not ResourceLoader.exists(YardSound.DIR + f + ".ogg") or not preset.contains(YardSound.DIR + f + ".ogg"):
				gone2.append(f)
	ok("猫叫都有档案，也在打包清单里 %s" % str(gone2), gone2.is_empty())
	var cat: YardCat = yard.cat
	yard.set_process(false)
	var wrong := []
	for kind in 3:
		var a := MeowAction.new(kind)
		cat.player.play_made("meow", a)
		cat.player.queue.clear()
		cat.player.act = a
		cat.player.t = 0.0
		cat._mews = 0
		var heard := []
		while cat.player.t < a.length - 0.1:
			cat.player.t += 1.0 / 60.0
			var had := cat._mews
			cat._mew()
			if cat._mews > had:
				heard.append(cat.player.t)
				var o := {"face": {}, "look": Vector2.ZERO, "head_rot": 0.0, "head_off": Vector2.ZERO, "ears": 0.0, "chest_y": 0.0, "bob": 0.0, "sleepy": 0.0, "amp": 0.0, "cyc": 0.0}
				a.apply(o, cat.player.t + 0.1, 0.0)
				if o.face.meow < 0.5:
					wrong.append("%d 嘴没开" % kind)
		if heard.size() != a.mews.size():
			wrong.append("%d 叫了 %d 声" % [kind, heard.size()])
		for i in a.mews.size():
			for f: String in YardSound.MEOW[a.mews[i].snd]:
				off = maxf(off, absf(LAST[f] - a.mews[i].long))
	ok("三种叫法，嘴张开就出声，每声一次 %s" % str(wrong), wrong.is_empty())
	ok("听得到的长度跟嘴张着的长度最多差 %.2f 秒" % off, off <= 0.15)
	yard.free()
	await create_timer(1.5).timeout
	print("全部合格" if bad == 0 else "不合格 %d 项" % bad)
	quit(int(bad > 0))
