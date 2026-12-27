extends SceneTree
## 「抱起来」由游戏控制时：抱起 → 一直抱着（被拖来拖去）→ 放手才放下 → 接坐着；五种身形，老猫不给抱。还有脏小猫：洗干净、站在盆里洗、吃鸡肉不带自己的肉。
## 用法：godot4 --headless --path godot -s res://tools/check_held.gd     不合格会退出 1
var bad := 0

func say(ok: bool, what: String) -> void:
	print("合格  " if ok else "不合格  ", what)
	bad += int(not ok)

func _initialize() -> void:
	for body: String in ["", "_kitten", "_thin", "_fat", "_old"]:
		var cat := CurveCat.new()
		cat.art = load("res://curve_art%s.gd" % body)
		root.add_child(cat)
		var p := CatPlayer.new(cat)
		await process_frame
		if body == "_old":
			say(not p.can("held"), "老猫没有抱起来")
			continue
		say(p.can("held"), "可以抱起来" + body)
		var h := HeldAction.new(false)
		p.play("sit", true)
		p.play_made("held", h, true)
		for i in 60:
			p.step(1.0 / 30.0)
		var top := cat.position.y
		say(p.now == "held" and top < -60.0, "抱起来了 %.0f" % top)
		var far := 0.0
		for i in 900:
			h.pull = sin(i * 0.2) * 900.0
			p.step(1.0 / 30.0)
			far = maxf(far, absf(cat.rotation))
		say(p.now == "held" and h.up() and far < 0.5, "拖 30 秒还抱着，最多歪 %.2f" % far)
		h.stop()
		var n := 0
		while p.now == "held" and n < 200:
			p.step(1.0 / 30.0)
			n += 1
		p.step(1.0 / 30.0)
		say(p.now == "sit" and cat.position.length() < 0.5 and absf(cat.rotation) < 0.01, "放下用了 %.1f 秒，接 %s，回到原位 %s" % [n / 30.0, p.now, cat.position])
		if body != "_kitten":
			continue
		# ---- 脏小猫 ----
		p.dirty()
		for tub: bool in [false, true]:
			p.dirty()
			var w := WashAction.new(false)
			w.tub = tub
			p.play_made("wash", w, true)
			p.step(1.0 / 30.0)
			w.down = true
			n = 0
			while w.next_spot() != Vector2.INF and n < 1500:
				w.finger = w.next_spot() + Vector2(sin(n * 0.8) * 40.0, 0)
				p.step(1.0 / 30.0)
				n += 1
			p.step(1.0 / 30.0)
			p.step(1.0 / 30.0)
			say(cat.muddy() <= 0.0 and cat.leaf <= 0.0 and w.clean >= 1.0, "照着 next_spot 擦，%.1f 秒洗干净（盆 %s）" % [n / 30.0, tub])
			p.play("sit")
			for i in 60:
				p.step(1.0 / 30.0)
			say(p.now == "sit" and cat.muddy() <= 0.0, "洗完坐好、还是干净的")
		var s := SnackAction.new(false)
		p.play("idle", true)
		p.play_made("snack", s, true)
		var bites := []
		var was := 1.0
		for i in 400:
			p.step(1.0 / 60.0)
			if p.now == "snack" and s.left < was - 0.2:
				bites.append(snappedf(p.t, 0.01))
				was = s.left
		say(bites.size() == 3 and s.left <= 0.0, "鸡肉三口吃完，变小的时间 %s" % [bites])
	print("全部合格" if bad == 0 else "不合格 %d 项" % bad)
	quit(int(bad > 0))
