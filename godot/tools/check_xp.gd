extends "res://tools/check_stroke.gd"
## 玩什么都有经验：在真的庭院里喂、清理、摸、小纸条、剪指甲、铲杂草、躲猫猫，每样都要冒「+N 经验」、真的加了、画面不报错。
## 点数对不对、一天的上限、旧存档在 check_grow.gd。
##   godot4 --headless --path godot --fixed-fps 60 --script res://tools/check_xp.gd      （NAIL_SHOTS=资料夹 顺便截图）

func total() -> int:
	var g := YardGrow._open()
	var sum := int(g.xp)
	for lv in range(1, g.lv):
		sum += GrowTable.need(lv)
	return sum

func popped(n: int) -> bool:
	return yard.talk._pops.any(func(q: Array) -> bool: return q[0] == "+%d 经验" % n)

func gave(n: int, was: int, what: String) -> void:
	ok(total() == was + n and popped(n), "%s：+%d 经验，冒得出来" % [what, n])
	await wait(12)
	await shot("xp_" + what)

func _go() -> void:
	root.size = Vector2i(390, 844) * (1 if dir == "" else 2)
	await fresh({"grow": {"lv": 9, "xp": 0, "days": 20}, "yard": {"land": ["left1a"]}})
	yard.with_errand = false
	var was := total()
	yard.open_bowl()
	await wait(60)
	yard.talk._fill(false)
	await gave(5, was, "喂")
	await wait(400)
	was = total()
	yard.scoop.place_ = "box" if int(GameSave.d.own.box) > 0 else "lawn"
	GameSave.d.poop.list = []
	yard._scooped()
	await gave(15, was, "清理")
	yard._scooped()
	ok(total() == was + 15, "再清理一次：不再加")
	yard.go_close("")
	await wait(120)
	yard.cat.end_pet()
	await put()
	was = total()
	await rub(cat_at(), 200)
	touch(at, false)
	ok(total() == was, "摸一下下还没有")
	await put()
	touch(cat_at(), true)
	for i in 400:
		move(cat_at() + Vector2(sin(i * 0.35) * 14.0 * yard.talk.unit, 0))
		await wait(1)
		if popped(2):
			break
	await gave(2, was, "摸猫")
	for i in 400:
		move(cat_at() + Vector2(sin(i * 0.35) * 14.0 * yard.talk.unit, 0))
		await wait(1)
	touch(at, false)
	ok(total() == was + 2, "一直摸：一天只有一次")
	await wait(260)
	# 小纸条，刚好够升级
	var g := YardGrow._open()
	g.xp = GrowTable.need(g.lv) - 1
	was = total()
	await yard.errand.call_out("twigs")
	yard.errand.start("twigs")
	await wait(120)
	yard.errand.chores.cur.ending = 0.0
	yard.errand.chores.cur.finished.emit()
	await gave(2, was, "小纸条")
	await wait(200)
	ok(yard.near == 0.0 and yard.tree.level == 10 and "10 级" in yard.talk.toast, "够了就升级，镜头退回去才说：" + yard.talk.toast)
	await shot("xp_升级")
	# 剪指甲
	await put()
	was = total()
	yard.nails.open()
	await wait(60)
	yard.nails.game.finished.emit()
	yard.nails.game.closed.emit()
	for i in 90:
		await wait(1)
		if not yard.nails.on:
			break
	await gave(5, was, "剪指甲")
	was = total()
	YardWeeds.land().append("left1b")
	yard.weeds.opened.emit("left1b")
	await gave(10, was, "铲杂草")
	was = total()
	for n: int in [3, 1, 1]:
		yard._found()
		await gave(n, was, "躲猫猫")
		was = total()
		await wait(60)
	yard._found()
	ok(total() == was and yard.talk._pops.any(func(q: Array) -> bool: return q[0] == "！"), "第四次找到：还是有反应，不说没有经验")
	yard.queue_free()
	await wait(5)
	file(null)
	print("合格" if bad == 0 else "不合格 %d 项" % bad)
	quit(int(bad > 0))
