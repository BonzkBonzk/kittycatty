extends SceneTree
## 每个动作是不是真的独立：单独播放时，开头 = 它写的起始姿势，结尾 = 它写的结束姿势（差一点就会跳）。
## godot --headless --path godot --script res://tools/check_actions.gd
func diff(a: Variant, b: Variant) -> float:
	if a is Dictionary:
		var m := 0.0
		for k in a:
			if not k in ["cyc", "speed", "hold", "eat", "props"]:          # eat = 盆和趴着的身体，不是姿势，下面另外看
				m = maxf(m, diff(a[k], b.get(k, 0.0)))
		return m
	if a is Array:              # 小效果：开头和结尾都不能有东西还在画
		return absf(a.size() - b.size())
	return (a - b).length() if a is Vector2 else absf(a - b)

## 每个动作；坐、站、伸懒腰这些五种身形都会做的，每种身形再量一次
func _all() -> Array:
	var list := []
	for n in CatPlayer.ACTIONS:
		if n in CatPlayer.KITTEN:          # 只有小猫会，下面用小猫的身形量
			continue
		list.append([n, {}, ""])
	for b in ["thin", "fat", "kitten", "old"]:
		for n in ["sit", "doze", "stand_up", "sit_down", "idle", "stretch", "walk"]:
			list.append([n, load("res://curve_art_%s.gd" % b).BODY, "（%s）" % b])
	for n in ["eat", "eat_hungry"] + CatPlayer.KITTEN:
		list.append([n, load("res://curve_art_kitten.gd").BODY, "（kitten）"])
	return list

func _init() -> void:
	var bad := 0
	for q in _all():
		var n: String = q[0]
		var own: Dictionary = q[1]
		var act: CatAction = CatPlayer.ACTIONS[n].new()
		act.body = own
		act.start()
		var a := CatAction.rest(act.from, own)
		act.apply(a, 0.0, 0.0)
		var t := 0.0
		var b := {}
		var run := 3.0 if act.loop else act.length
		var stopped := false
		while t < 40.0:
			t += 1.0 / 60.0
			b = CatAction.rest(act.from, own)
			act.apply(b, minf(t, act.length) if not act.loop else t, 1.0 / 60.0)
			if t >= run:
				if act.loop:
					act.stop()
				if act.at_rest():
					stopped = true
					break
		var d0 := diff(a, CatAction.rest(act.from, own))
		var d1 := diff(b, CatAction.rest(act.to, own))
		var alone: bool = a.get("eat", {}).get("body", 0.0) == 0.0 and b.get("eat", {}).get("body", 0.0) == 0.0      # 开头和结尾都要是坐着的猫自己
		var ok := d0 < 0.01 and d1 < 0.7 and stopped and alone
		bad += 0 if ok else 1
		print("%s  动作 %s：%s → %s，开头差 %.2f，结尾差 %.2f" % ["合格  " if ok else "不合格", n + q[2], act.from, act.to, d0, d1])
	# 打瞌睡：不管什么时候碰它，碰的那一刻都不能跳，醒完要刚好坐好
	var jump := 0.0
	var left := 0.0
	for k in 60:
		var doze: CatAction = CatPlayer.ACTIONS.doze.new()
		var at := 0.5 + k * 0.61
		var t := at
		var a := CatAction.rest("sit")
		doze.apply(a, t, 0.0)
		doze.poke()
		var b := CatAction.rest("sit")
		doze.apply(b, t, 0.0)
		a.fx = []          # 泡泡在这一刻破掉，本来就会换
		b.fx = []
		jump = maxf(jump, diff(a, b))
		while not doze.over() and t < at + 10.0:
			t += 1.0 / 60.0
			b = CatAction.rest("sit")
			doze.apply(b, t, 1.0 / 60.0)
		left = maxf(left, diff(b, CatAction.rest("sit")))
	var fine := jump < 0.01 and left < 0.01
	bad += 0 if fine else 1
	print("%s  打瞌睡碰 60 个不同的时间：碰的那一刻差 %.2f，醒完差 %.2f" % ["合格  " if fine else "不合格", jump, left])
	quit(1 if bad else 0)
