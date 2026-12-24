extends Node2D
## 看跑步小样：godot --path godot res://run_test.tscn
##   RUN_MODE = run（只有跑）| both（左走路、右跑）| keys（关键姿势拼图，不动）
const BG := Color("fdf5e6")
const INK := Color("c99b72")
const FLOOR := 880.0
var t := 0.0
var mode := "run"
var cats := []                          # [节点, 在画面哪里, 种类]
var puffs := []

func _ready() -> void:
	RenderingServer.set_default_clear_color(BG)
	mode = OS.get_environment("RUN_MODE") if OS.has_environment("RUN_MODE") else "run"
	var size := get_viewport_rect().size
	if mode == "keys":
		var ks := [0.0, 0.12, 0.24, 0.37, 0.50, 0.62, 0.74, 0.87]
		if OS.has_environment("RUN_KEYS"):
			ks = Array(OS.get_environment("RUN_KEYS").split(",")).map(func(s): return float(s))
		var w := size.x / 4.0
		for i in ks.size():
			var k := w / 1180.0
			_add(CatRun.new(), Vector2((i % 4) * w + 130 * k, (i / 4) * size.y / 2.0 + 130 * k), k, ks[i])
	elif mode == "both":
		var k := size.x / 2.0 / 1180.0
		_add(load("res://cat_soft.tscn").instantiate(), Vector2(130 * k, size.y - 1040 * k), k, -1.0)
		_add(CatRun.new(), Vector2(size.x / 2.0 + 130 * k, size.y - 1040 * k), k, 0.0)
	else:
		var k := size.x / 1180.0
		_add(CatRun.new(), Vector2(130 * k, size.y * 0.62 - 500 * k), k, 0.0)

func _add(c: Node2D, at: Vector2, k: float, start: float) -> void:
	add_child(c)
	c.position = at
	c.scale = Vector2.ONE * k
	cats.append({"n": c, "start": start, "run": c is CatRun})
	if c is CatRun:
		c.run(start)

func _process(d: float) -> void:
	for c in cats:
		if c.run and c.n.bad_fill > 0:
			push_error("run cat: a shape could not be filled at t=%.2f" % t)
			c.n.bad_fill = 0
	if mode != "keys":
		t += d
		for c in cats:
			if c.run:
				c.n.run(t / CatRun.PERIOD)
	queue_redraw()

func _draw() -> void:
	for c in cats:
		var k: float = c.n.scale.x
		draw_set_transform(c.n.position, 0.0, c.n.scale)
		var s: float = clampf(c.n.up / 50.0, 0.0, 1.0) if c.run else 0.0
		for i in 10:                    # 影子：跳高时变小变淡
			var e := PackedVector2Array()
			for j in 40:
				e.append(Vector2(440, FLOOR - 10) + Vector2.from_angle(TAU * j / 40.0) * Vector2(410 - 130 * s, 30 - 11 * s) * (1.0 - i * 0.06))
			draw_colored_polygon(e, Color("d9b48f", (0.055 - 0.02 * s)))
		# 地上的小草和小点，跟脚同速往后
		var v := CatRun.SPEED / CatRun.PERIOD if c.run else 56.0 / 0.6 / 0.9
		var go: float = t * v + (c.start * CatRun.SPEED if c.run else 0.0)
		for i in 5:
			var x := fposmod(i * 420.0 + (i * i * 67) % 200 - go, 2100.0) - 330.0
			if x < -100 or x > 1010:
				continue
			var a := 0.55 * smoothstep(-100, 20, x) * smoothstep(1010, 890, x)
			var y := FLOOR + 38.0 + (i * 53) % 50
			for q in [-1.0, 0.0, 1.0]:
				draw_line(Vector2(x + q * 9, y), Vector2(x + q * 17, y - 20 + 6 * absf(q)), Color(INK, a), 5.0, true)
		# 蹬地、落地时一小团灰
		if c.run:
			var now: float = t / CatRun.PERIOD + c.start
			for ev in [[0.24, 60.0], [0.50, 740.0]]:
				var age := fposmod(now - ev[0], 1.0)
				if age < 0.42:
					var g := age / 0.42
					for q in 3:
						var o := Vector2(ev[1] - CatRun.SPEED * age * 0.55 - [0.0, 24.0, 40.0][q], FLOOR - 6 - [10.0, 26.0, 8.0][q] * (0.4 + g))
						for ring in 5:
							draw_circle(o, [17.0, 21.0, 12.0][q] * (0.6 + 0.8 * g) * (1.0 - ring * 0.13), Color("e6c9a6", 0.20 * (1.0 - g)), true, -1.0, true)
	draw_set_transform(Vector2.ZERO)
