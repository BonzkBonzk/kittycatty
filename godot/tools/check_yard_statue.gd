extends "res://tools/check_stroke.gd"
## 庭院里的木头猫：猫自己来邀请、一天最多几次、不理它就走开、先摸它再玩、点了真的玩完一局、经验 3、1、1、0，歌换过去再换回来。
##   godot4 --headless --path godot --fixed-fps 60 --script res://tools/check_yard_statue.gd      （NAIL_SHOTS=资料夹 顺便截图）

func total() -> int:
	var g := YardGrow._open()
	var sum := int(g.xp)
	for lv in range(1, g.lv):
		sum += GrowTable.need(lv)
	return sum

func until(what: Callable, frames := 1800) -> bool:
	for i in frames:
		if what.call():
			return true
		await wait(1)
	return false

func ready_() -> void:
	yard.statue._next = 0.0
	yard.talk.toast_t = 99.0
	yard.cat.plan.assign(["wait 1"])
	yard.cat.by_clock = true
	CatRoutine.touch(yard.cat.id)

func chip() -> Vector2:
	return yard.statue._spot().get_center() * yard.talk.unit

## 快转玩到摸完
func win() -> void:
	var g: StatueGame = yard.statue.game
	g.set_process(false)
	for i in 60 * 400:
		if g.state == "open" and not g.busy and g.t > 0.8:
			g.down = true
			g.shut()
		elif g.state == "cover" and (not g._run.is_empty() and g._run.k >= 1.0 or g.t > 5.5):
			g._release()
		elif g.state == "end" and g.t > 8.2 and not g._any:
			g._touch(Vector2(195, g.top + g.tall * 0.42), true)
			g._pet = false
		if g.done:
			break
		g.step(1.0 / 60.0)
	g.set_process(true)
	await wait(30)

func press(id: String) -> void:
	var g: StatueGame = yard.statue.game
	var p := g.view.position + (g.buttons()[id] as Rect2).get_center() * g.unit
	await tap(p)

func _go() -> void:
	root.size = Vector2i(390, 844) * (1 if dir == "" else 2)
	OS.set_environment("YARD_NOW", str(int(Time.get_unix_time_from_datetime_string("2026-12-30T06:30:00"))))          # 马来西亚下午 2 点半
	await fresh({"grow": {"lv": 9, "xp": 0, "days": 20}})
	yard.with_errand = false
	var s: YardStatue = yard.statue
	var c: YardCat = yard.cat
	await put(yard.look_x + 300.0, 640.0)
	yard._look(900.0)
	if yard.mail and yard.mail.state == "fall":           # 今天的信正飘进来：先让信
		yard.statue._next = 0.0
		ok(await until(func() -> bool: return yard.mail.state != "fall" or s.state != "", 1200) and s.state == "", "信正飘进来：它先不来")
	else:
		ok(false, "信正飘进来")
	ready_()
	ok(await until(func() -> bool: return s.state == "come", 200), "有空的时候，它自己走过来")
	ok(await until(func() -> bool: return s.state == "ask"), "走到面前坐好")
	ok(yard.sees(c.position.x, -40.0) and not c._covered(c.position) and "想跟你玩" in yard.talk.toast, "看得到它，字幕：" + yard.talk.toast)
	await wait(60)
	ok(s._a == 1.0 and Rect2(Vector2.ZERO, Vector2(root.size)).encloses(Rect2(s._spot().position * yard.talk.unit, s._spot().size * yard.talk.unit)), "「一起玩」在画面里")
	ok(YardStatus.of(c) == "想跟你玩", "右上角写「想跟你玩」")
	await shot("statue_1_ask")
	var was := total()
	var coins := int(GameSave.d.coins)
	ok(await until(func() -> bool: return s.state == "", 2400), "不理它：自己走开")
	await wait(30)
	ok(not c.hold and total() == was and s._a < 1.0, "没有惩罚，照样过日子")
	ready_()
	await wait(120)
	ok(s.state == "" and int(s.log_().n) == 1, "同一天要隔几个小时才再来")
	GameSave.d.statue.at -= StatueRule.GAP + 10
	await put(yard.look_x, 640.0)
	ready_()
	ok(await until(func() -> bool: return s.state == "ask"), "隔够久，再来一次")
	await wait(60)
	await rub(cat_at(), 260)
	ok(c.petting() and s.state == "ask" and s._a == 0.0, "先摸它：按钮让开")
	touch(at, false)
	ok(await until(func() -> bool: return s._a == 1.0, 900), "摸完，它还在等")
	await tap(chip())
	ok(s.on, "点「一起玩」")
	ok(await until(func() -> bool: return s.game != null and s._cover.modulate.a == 0.0, 120), "小游戏打开")
	ok(yard.music.song() != StatueRule.SONG and yard.music._song == StatueRule.SONG, "换成木头猫的歌")
	ok(s.game.round_ == 0 and s.game._next_hint == "按住画面，用手遮住眼睛", "第一次玩：有字幕教")
	var x: float = yard.look_x
	touch(Vector2(30, 700) * yard.talk.unit, true)
	for i in 20:
		move(Vector2(30 + 10 * i, 700) * yard.talk.unit)
		await wait(1)
	touch(at, false)
	ok(yard.look_x == x and yard.near == 0.0, "手指都归小游戏，庭院没有动")
	await shot("statue_2_play")
	await win()
	ok(s.game.done and s.game._next_hint == "玩得很开心，经验 +3" and total() == was + 3, "第一局：+3 经验，马上存好")
	await shot("statue_3_end")
	await press("again")
	ok(not s.game.done and s.game._next_hint == "", "再玩一次：不再教")
	await win()
	ok(total() == was + 4 and s.game.worth == 1, "第二局：+1")
	await press("again")
	await win()
	await press("again")
	await win()
	ok(total() == was + 5 and s.game._next_hint == "玩得很开心", "第三局 +1，第四局没有了，字幕不写经验")
	await press("done")
	ok(await until(func() -> bool: return not s.on, 120), "「好了」回到庭院")
	ok(yard.talk._pops.any(func(q: Array) -> bool: return q[0] == "+5 经验"), "回来冒「+5 经验」")
	ok(int(GameSave.d.coins) == coins, "没有金币")
	ok(yard.music._song == yard.music.song() and s.state == "" and not c.hold, "歌换回来，猫做自己的事")
	await shot("statue_4_back")
	GameSave.d.statue.at -= StatueRule.GAP + 10
	ready_()
	await wait(200)
	ok(s.state == "", "今天来过 %d 次了，不再来" % StatueRule.DAY)
	# 等着的时候你去做别的事
	GameSave.d.statue = {}
	await put(yard.look_x, 640.0)
	ready_()
	await until(func() -> bool: return s.state == "ask")
	yard.open_bowl()
	await wait(60)
	ok(s.state == "" and not c.hold, "你去看饭盆：它不等了")
	yard.go_close("")
	await wait(90)
	GameSave.d.statue = {}
	await put(yard.look_x, 640.0)
	c.player.play("doze", true)
	yard.statue._next = 0.0
	yard.cat.by_clock = true
	await wait(60)
	ok(s.state == "", "打瞌睡的时候不会来")
	yard.cat.by_clock = false
	# 中猫没有图
	AGE = "adult"
	await fresh()
	ok(not yard.cat.kitten and not yard.statue.come(), "中猫还没有图：不会来")
	yard.queue_free()
	yard = null
	await wait(5)
	file(null)
	print("合格" if bad == 0 else "不合格 %d 项" % bad)
	quit(int(bad > 0))
