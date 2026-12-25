extends Node
## 自动玩铲屎样片，录影和检查用（SCOOP_BOT=1）。照真的手指送输入事件，不直接改状态。
## SCOOP_BOT=miss：第一坨故意甩歪
var demo: Node2D
var t := 0.0
var path: Array = []          # [时间, 点, 按着?]
var end := 0.0
var last := Vector2.ZERO
var pressed := false
var missed := false
var log_t := 0.0

func _ready() -> void:
	demo = get_parent()
	t = -0.8

func _process(dt: float) -> void:
	t += dt
	if t < 0.0:
		return
	if path.is_empty():
		_plan()
		t = 0.0
		return
	var p: Vector2 = path[-1][1]
	var hold: bool = path[-1][2]
	for i in range(1, path.size()):
		if t < path[i][0]:
			var k: float = (t - path[i - 1][0]) / (path[i][0] - path[i - 1][0])
			p = (path[i - 1][1] as Vector2).lerp(path[i][1], k)
			hold = path[i - 1][2]
			break
	_send(p, hold)
	if t >= path[-1][0]:
		if pressed:
			_send(p, false)
		path = []
		t = 0.0

func _send(p: Vector2, hold: bool) -> void:
	var s: Vector2 = demo.layer.base * p
	if hold and pressed and p != last:
		var m := InputEventMouseMotion.new()
		m.position = s
		m.button_mask = MOUSE_BUTTON_MASK_LEFT
		get_viewport().push_input(m, true)
	if hold != pressed:
		var b := InputEventMouseButton.new()
		b.button_index = MOUSE_BUTTON_LEFT
		b.pressed = hold
		b.position = s
		get_viewport().push_input(b, true)
	pressed = hold
	last = p

func _wait(s: float) -> void:
	path = [[0.0, last, false], [s, last, false]]

func _plan() -> void:
	var l: ScoopLayer = demo.layer
	match l.state:
		"":
			if GameSave.d.poop.list.is_empty():
				print("BOT 完成 铲 %.1f 秒 清理 %.1f 秒 金币 %d" % [l.stats.scoop, l.stats.clean, GameSave.d.coins])
				_wait(1.0)
				if end > 0.0:
					get_tree().quit()
				end = 1.0
			elif demo.picked.is_empty():
				_tap(demo.at(GameSave.d.poop.list[2]) + Vector2(0, -6))
			elif demo.card_t > 1.1:
				_tap(demo._card().position + Vector2(118, 82))
			else:
				_wait(0.3)
		"scoop":
			var todo := l.poops.filter(func(q: Dictionary) -> bool: return q.st == "ground")
			var full: bool = l.held.size() >= ShopItems.LITTER[l.litter].carry
			if not l.held.is_empty() and (full or todo.is_empty()):
				_wait(0.1)
				return
			if todo.is_empty():
				_wait(0.15)
				return
			var from: Vector2 = l.tool
			todo.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.p.distance_to(from) < b.p.distance_to(from))
			var n: int = mini(ShopItems.LITTER[l.litter].carry - l.held.size(), todo.size())
			var f := Vector2(0, 74)
			path = []
			var c := 0.0
			for i in n:
				var p: Vector2 = todo[i].p + Vector2(0, -10) + f
				path.append([c, p + Vector2(-48, 12), true])
				c += 0.12
				var far: float = ShopItems.LITTER[l.litter].dig * (2.0 if todo[i].kind == 3 else 1.0) * 1.15 + 14.0
				c = _rub(p, far, c)
				c += 0.14
				path.append([c, path[-1][1], true])
			var h: Vector2 = path[-1][1]
			var aim := (ScoopLayer.MOUTH - (h - f)).normalized()
			if OS.get_environment("SCOOP_BOT") == "miss" and not missed:
				missed = true
				aim = Vector2(-0.9, -0.25)
			path.append([c + 0.06, h + Vector2(0, 8), true])
			path.append([c + 0.17, h + aim * 95.0, true])
			path.append([c + 0.18, h + aim * 104.0, false])
			path.append([c + 0.34, h + aim * 104.0, false])
		"clean":
			var todo := l.stains.filter(func(s: Dictionary) -> bool: return s.a > 0.0)
			if todo.is_empty() or l.since < 0.6:
				_wait(0.1)
				return
			var f := Vector2(0, 14) if l.box == 0 else Vector2(0, 66)
			path = []
			var c := 0.0
			var p: Vector2 = last if pressed else todo[0].p + f
			todo.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.p.y < b.p.y)
			path.append([0.0, p, true])
			for s: Dictionary in todo:
				if l.box == 0:
					path.append([c + 0.22, s.p + f + Vector2(-14, 0), true])
					path.append([c + 0.98, s.p + f + Vector2(14, 0), true])
					c += 0.98
				else:
					c += 0.15
					c = _rub(s.p + f, 150.0 * s.a * 1.15 + 14.0, c)
		_:
			_wait(0.1)

## 来回划，直到划够 far 这么远（一秒 300 点，像人慢慢划）
func _rub(p: Vector2, far: float, c: float) -> float:
	var x := -44.0
	path.append([c, p + Vector2(x, 0), true])
	var way := 1.0
	while far > 0.0:
		var n := minf(far, 88.0)
		x += n * way
		way = -way
		far -= n
		c += n / 300.0
		path.append([c, p + Vector2(x, 0), true])
	return c

func _tap(p: Vector2) -> void:
	path = [[0.0, p, true], [0.08, p, true], [0.1, p, false], [0.25, p, false]]
