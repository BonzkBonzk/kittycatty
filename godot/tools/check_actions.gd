extends SceneTree
## 每个动作是不是真的独立：单独播放时，开头 = 它写的起始姿势，结尾 = 它写的结束姿势（差一点就会跳）。
## godot --headless --path godot --script res://tools/check_actions.gd
func diff(a: Variant, b: Variant) -> float:
	if a is Dictionary:
		var m := 0.0
		for k in a:
			if not k in ["cyc", "speed", "face"]:          # face：只有换了新脸的动作才有，接旧脸的动作时还会换脸，要等坐姿都换好才查
				m = maxf(m, diff(a[k], b[k]))
		return m
	if a is Array:              # 小效果：开头和结尾都不能有东西还在画
		return absf(a.size() - b.size())
	return (a - b).length() if a is Vector2 else absf(a - b)

func _init() -> void:
	var bad := 0
	for n in CatPlayer.ACTIONS:
		var act: CatAction = CatPlayer.ACTIONS[n].new()
		act.start()
		var a := CatAction.rest(act.from)
		act.apply(a, 0.0, 0.0)
		var t := 0.0
		var b := {}
		var run := 3.0 if act.loop else act.length
		var stopped := false
		while t < 30.0:
			t += 1.0 / 60.0
			b = CatAction.rest(act.from)
			act.apply(b, minf(t, act.length) if not act.loop else t, 1.0 / 60.0)
			if t >= run:
				if act.loop:
					act.stop()
				if act.at_rest():
					stopped = true
					break
		var d0 := diff(a, CatAction.rest(act.from))
		var d1 := diff(b, CatAction.rest(act.to))
		var ok := d0 < 0.01 and d1 < 0.7 and stopped
		bad += 0 if ok else 1
		print("%s  动作 %s：%s → %s，开头差 %.2f，结尾差 %.2f" % ["合格  " if ok else "不合格", n, act.from, act.to, d0, d1])
	quit(1 if bad else 0)
