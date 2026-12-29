class_name ChoreSpot
extends Node
## 庭院里的一件小事：落叶、小树枝、毛线球、泥脚印、歪掉的木板。摆出来、动手做、猫来捣乱都在这里；可以同时摆几件，各管各的。
## 镜头、手指、纸条、叫猫由 YardChores 管（chores.gd）。

const UP := 58.0                   # 拿着的东西浮在手指上面多高（点）
const POND := Vector2(590, 600)
const PICKET := 24                 # 第几片栅栏会歪：小木门左边，前面没有东西挡
const FENCE := Vector2(PICKET * 43.4 + 5.6, 274.0)     # 那一片木板的脚
const LEAN := -0.36
const HELP := {"leaves": "拖着扫把，把落叶扫成一堆", "twigs": "把小树枝拖进篮子里", "lost_yarn": "拨一拨草丛，找找毛线球", "pond": "拖着抹布，把泥脚印擦掉", "fence": "抓住歪掉的木板，把它扶正"}
const LAWN := Vector2(240, 170)    # 草地上那三件要多大一块

signal finished                    # 做好了

var yard: Node2D
var words: PostWords
var job := ""
var lawn := Vector2.ZERO           # 那块草地的正中
var kept := false                  # 庭院摆出来的：中途离开也留着
var on := false                    # 正在做这一件，镜头到了
var things: Array[Dictionary] = [] # 落叶、树枝、草丛、泥
var tool := Vector2.ZERO           # 扫把、抹布在庭院哪里
var finger := Vector2.ZERO         # 画面的像素
var down := false
var ending := -1.0                 # 做好了几秒
var _show := 0.0                   # 出来多少：1 = 都在了
var _gone := -1.0                  # 正在收走
var _hand := 0.0                   # 扫把、抹布出来多少
var _over := Node2D.new()          # 手上拿的、亮晶晶：最上面
var _flat := Node2D.new()          # 毛线、泥、那一堆落叶的影子：贴在草地上
var _extra: Array[Node] = []
var _solid: Array[Node] = []       # 不跟着淡入的（栅栏）
var _clock := 0.0
var _held := -1
var _grip := Vector2.ZERO
var _step := 0                     # 毛线球：0 找、1 滚出来、2 卷；栅栏：0 扶、1 敲
var _s := 0.0                      # 毛线还剩几成
var _roll := 1.0                   # 正滚去哪里
var _path := PackedVector2Array()
var _where := 0                    # 毛线球在哪一丛
var _ball_node: Node2D
var _angle := 0.0
var _hits := 0
var _swing := 9.0                  # 木槌敲下去多久了
var _nails: Node2D
var _sparks: Array[Dictionary] = []
var _sound_t := 0.0

func setup(y: Node2D, w: PostWords, id: String, at: Vector2) -> void:
	yard = y
	words = w
	job = id
	lawn = at
	yard.ground.add_child(_flat)
	_flat.draw.connect(_draw_flat)
	yard.world.add_child(_over)
	_over.draw.connect(_draw_over)
	match id:
		"leaves":
			tool = lawn + Vector2(66, 44)
			for i in 15:
				var a := TAU * (i + randf_range(-0.25, 0.25)) / 15.0
				_thing("leaf_" + "abc"[i % 3], lawn + Vector2(cos(a) * randf_range(52, 96), sin(a) * randf_range(36, 66)), 0.8, randf_range(0, TAU))
				things[-1].wait = randf_range(0.0, 0.35)
		"twigs":
			_basket(lawn + Vector2(0, 62))
			var spots := [Vector2(-88, -44), Vector2(-20, -58), Vector2(62, -50), Vector2(-60, 2), Vector2(24, -8), Vector2(92, 8)]
			for i in spots.size():
				_thing("twig%d" % (1 + i % 2), lawn + spots[i] + Vector2(randf_range(-10, 10), randf_range(-8, 8)), 0.86, randf_range(-0.7, 0.7))
		"lost_yarn":
			_where = randi() % 3
			for i in 3:
				var p: Vector2 = lawn + [Vector2(-74, -22), Vector2(8, -52), Vector2(78, -16)][i]
				things.append({"at": p, "node": _bush(["bush1", "bush2", "bush4"][i], p), "shake": 9.0, "seen": false})
		"pond":
			tool = POND + Vector2(0, 40)
			for deg: float in [48.0, 80.0, 112.0, 138.0, 226.0, 262.0, 304.0]:
				_print(deg_to_rad(deg + randf_range(-6, 6)))
		"fence":
			_loosen()                                    # 先是直的，一阵风慢慢吹歪
	_fade(0.0)

## 镜头看哪里、推多近
func eye() -> Array:
	match job:
		"pond":
			return [POND + Vector2(0, 6), 1.24]
		"fence":
			return [_foot() + Vector2(0, -34), 2.3]
	return [lawn, 1.75]

## 叹号的尾巴尖在庭院哪里
func mark() -> Vector2:
	match job:
		"pond":
			return POND + Vector2(0, -34)
		"fence":
			return _foot() + Vector2(0, -106).rotated(_angle)
		"twigs":
			return lawn + Vector2(0, -2)
		"lost_yarn":
			return lawn + Vector2(8, -112)
	return lawn + Vector2(0, -12)

## 占了哪里：猫平常避开，来捣乱就走进来
func area() -> Rect2:
	match job:
		"pond":
			return Rect2(POND - Vector2(212, 128), Vector2(424, 256))
		"fence":
			return Rect2(_foot() - Vector2(46, 18), Vector2(92, 46))
	return Rect2(lawn - LAWN / 2.0, LAWN)

## 扫把、抹布、拿着的东西现在在哪里（猫的眼睛跟着看）；没拿 = INF
func tool_spot() -> Vector2:
	if on and ending < 0.0:
		match job:
			"leaves", "pond":
				return tool
			"twigs":
				if _held >= 0:
					return things[_held].at
			"lost_yarn":
				if _step > 0:
					return _ball()
			"fence":
				return _foot() + Vector2(0, -70).rotated(_angle)
	return Vector2.INF

## 猫踩到 p，往 way（1 右、-1 左）走：只弄乱一点点，一定做得完。true = 真的弄到了什么
func bother(p: Vector2, way: float) -> bool:
	if ending >= 0.0 or _gone >= 0.0 or _show < 1.0:
		return false
	match job:
		"leaves":
			var n := 0
			for q in things:
				if n < 3 and not q.has("to_") and Vector2(q.at.x - p.x, (q.at.y - p.y) * 1.4).length() < 46.0:
					var to := _in_box(q.at + Vector2(way * randf_range(44, 74), randf_range(-24, 24)))
					var c: Vector2 = to - _pile()
					if Vector2(c.x, c.y * 1.4).length() < 40.0:          # 不要刚好又落回那一堆
						to = _pile() + Vector2(way * 52.0, c.y)
					q.in = false
					q.to_ = to
					n += 1
			if n > 0:
				yard.talk.play("leaves")
			return n > 0
		"twigs":
			for i in things.size():
				var q := things[i]
				if i != _held and not q.in and not q.has("to_") and q.at.distance_to(p) < 46.0:
					q.to_ = _in_box(q.at + Vector2(way * randf_range(26, 44), randf_range(-12, 12)))
					yard.talk.play("put_grass")
					return true
		"lost_yarn":
			if _step == 0:
				for q in things:
					if q.shake > 0.6 and absf(q.at.x - p.x) < 44.0 and absf(q.at.y - p.y) < 44.0:
						q.shake = 0.0
						yard.talk.play("leaves")
						return true
			elif _step == 2 and _held < 0 and _s < 0.9 and _ball().distance_to(p) < 60.0:
				_step = 1                                        # 被拍了一下：又滚出去一点
				_roll = minf(1.0, _s + 0.22)
				return true
		"pond":
			if things.filter(func(q: Dictionary) -> bool: return q.dirt > 0.0).size() < 9:
				_print(Vector2((p.x - POND.x) / 192.0, (p.y - POND.y) / 111.0).angle())
				return true
		"fence":
			if _step == 0 and _held < 0 and absf(p.x - _foot().x) < 60.0:
				_angle += 0.13 * way                             # 蹭到，晃一下
				_turn_picket()
				return true
	return false

func _in_box(p: Vector2) -> Vector2:
	return p.clamp(lawn - Vector2(110, 74), lawn + Vector2(110, 78))

func _print(a: float) -> void:
	things.append({"at": POND + Vector2(cos(a) * 192.0, sin(a) * 111.0), "pic": "mud%d" % (1 + things.size() % 3), "dirt": 1.0, "turn": randf_range(-0.4, 0.4), "age": 0.0})

func _thing(pic: String, p: Vector2, k: float, turn: float) -> void:
	var n := Node2D.new()
	n.position = p
	var s := Sprite2D.new()
	s.texture = PostArt.tex(pic)
	s.centered = false
	s.offset = PostArt.at(pic) * PostArt.PX
	s.scale = Vector2.ONE * k / PostArt.PX
	s.rotation = turn
	n.add_child(s)
	yard.stand.add_child(n)
	_extra.append(n)
	things.append({"at": p, "node": n, "pic": pic, "k": k, "turn": turn, "in": false, "wait": 0.0})

func _bush(kind: String, p: Vector2) -> Node2D:
	var k: Dictionary = yard.kinds[kind]
	if k.has("at_s"):
		_extra.append(yard._sprite(kind + "_s", k.at_s, p, false, 0.0, yard.shadows))
	var n: Node2D = yard._sprite(kind, k.at, p, false, 0.0, yard.stand)
	n.scale = Vector2.ONE * 0.5
	_extra.append(n)
	return n

func _basket(p: Vector2) -> void:
	var k: Dictionary = yard._json("res://art/weeds/kinds.json").basket
	for q: Array in [["basket_s", k.at_s, yard.shadows, 0.0], ["basket_b", k.at_b, yard.stand, -1.0], ["basket", k.at, yard.stand, 0.0]]:
		var n: Node2D = yard._sprite(q[0], q[1], p, false, q[3], q[2], "res://art/weeds/")
		n.scale = Vector2.ONE * 0.62
		_extra.append(n)

func _fade(a: float) -> void:
	for n in _extra:
		if not n in _solid:
			n.modulate.a = a

## 收走：慢慢淡掉，再真的拿走
func leave() -> void:
	if _gone < 0.0:
		_gone = 0.0
		on = false
		_drop()

func _exit_tree() -> void:
	_tighten()
	for n: Node in _extra + ([_over, _flat] as Array[Node]):
		if is_instance_valid(n):
			n.queue_free()

func _finish() -> void:
	ending = 0.0
	_drop()
	finished.emit()

func spark(p: Vector2, wait := 0.0) -> void:
	_sparks.append({"at": p, "t": -wait, "turn": randf_range(-0.4, 0.4), "k": randf_range(0.6, 1.1)})

# ---------------------------------------------------------------- 每一格
func live(d: float) -> void:
	_clock += d
	_sound_t -= d
	_show = minf(1.0, _show + d / 1.4)
	_hand = move_toward(_hand, float(on and ending < 0.0), d / 0.3)
	if _gone >= 0.0:
		_gone += d
		if _gone > 0.5:
			queue_free()
			return
	if ending >= 0.0:
		ending += d
	for q in _sparks:
		q.t += d
	_sparks = _sparks.filter(func(q: Dictionary) -> bool: return q.t < 0.7)
	if on and down and ending < 0.0:
		_work(d)
	_settle(d)
	_fade(_seen())
	_flat.queue_redraw()
	_over.queue_redraw()
	if _nails:
		_nails.queue_redraw()

func _seen() -> float:
	return smoothstep(0.0, 0.5, _show) * (1.0 - smoothstep(0.0, 0.45, _gone))

func _to(p: Vector2) -> Vector2:
	return (p - yard.world.position) / yard.world.scale.x

## 手指（浮高以后）在庭院哪里
func _above() -> Vector2:
	return _to(finger - Vector2(0, UP * yard.talk.unit))

func _work(d: float) -> void:
	var to := _above()
	match job:
		"leaves":
			_sweep(to)
		"pond":
			var was := tool
			tool = tool.lerp(to, 1.0 - exp(-22.0 * d))
			_wipe(was.distance_to(tool))
		"twigs":
			if _held >= 0:
				var q := things[_held]
				q.at = (q.at as Vector2).lerp(to + _grip, 1.0 - exp(-24.0 * d))
				q.node.position = q.at
				q.node.z_index = 1
		"lost_yarn":
			if _step == 0:
				for i in things.size():
					if (things[i].at + Vector2(0, -20)).distance_to(_to(finger)) < 34.0:
						_rustle(i)
			elif _step == 2 and _held == 0:
				_wind(to)
		"fence":
			if _step == 0 and _held == 0:
				var v := _to(finger) - _foot()
				var want := clampf(atan2(v.x, -v.y) + _grip.x, -0.6, 0.35)
				_angle = lerpf(_angle, want, 1.0 - exp(-14.0 * d))
				_turn_picket()
				if absf(_angle) < 0.035:
					_angle = 0.0
					_turn_picket()
					_held = -1
					_step = 1
					yard.talk.play("put_wood")
					words.say("点一点钉子，敲紧它")

func _settle(d: float) -> void:
	for q in things:
		if q.has("to_"):                                      # 被猫踢开：滑过去
			q.at = (q.at as Vector2).lerp(q.to_, 1.0 - exp(-7.0 * d))
			q.turn += 5.0 * d
			if q.at.distance_to(q.to_) < 1.5:
				q.erase("to_")
	match job:
		"leaves":
			for q in things:
				if q.in:
					q.at = (q.at as Vector2).lerp(q.to, 1.0 - exp(-7.0 * d))
				var fall := 1.0 - clampf((_show - q.wait) / 0.6, 0.0, 1.0)      # 刚出来：一片一片飘下来
				q.node.position = q.at
				q.node.get_child(0).position = Vector2(sin(fall * 7.0 + q.turn) * 16.0, -130.0) * fall
				q.node.get_child(0).rotation = q.turn + fall * 2.0
		"twigs":
			for q in things:
				if q.in:
					q.t += d
					q.node.position = q.from.lerp(q.to, minf(q.t / 0.22, 1.0)) + Vector2(0, -26.0 * sin(PI * minf(q.t / 0.22, 1.0)))
				elif q.has("to_"):
					q.node.position = q.at
					q.node.get_child(0).rotation = q.turn
		"lost_yarn":
			for q in things:
				q.shake += d
				q.node.rotation = 0.13 * sin(q.shake * 26.0) * maxf(0.0, 1.0 - q.shake / 0.5)
			if _step == 1:
				_s = minf(_roll, _s + d / 1.1)
				if _s >= _roll:
					_step = 2
					if on:
						words.say("拖着毛线球，把线卷回来")
			if _ball_node:
				_ball_node.position = _ball()
				_ball_node.z_index = int(_held == 0)
				_ball_node.get_child(0).rotation = _s * 14.0
				_ball_node.scale = Vector2.ONE * lerpf(1.3, 0.93, _s) * (1.06 if _held == 0 else 1.0)
		"pond":
			for q in things:
				q.age += d
		"fence":
			_swing += d
			if _held < 0 and _step == 0 and absf(_angle - LEAN) > 0.002:
				_angle = lerpf(_angle, LEAN, 1.0 - exp(-3.0 * d))          # 没扶到位：慢慢歪回去
				_turn_picket()

# ---- 扫落叶：扫把往哪边推，叶子就往哪边跑；到了中间就留在那一堆
func _pile() -> Vector2:
	return lawn + Vector2(0, 6)

func _sweep(to: Vector2) -> void:
	var box := Rect2(lawn - Vector2(118, 82), Vector2(236, 168))
	to = to.clamp(box.position, box.end)
	var way := to - tool
	var n := maxi(1, ceili(way.length() / 6.0))
	var moved := false
	for i in n:                                              # 手指划很快也一小步一小步推，叶子不会被跳过
		tool += way / n
		for q in things:
			if q.in or q.has("to_"):
				continue
			var off: Vector2 = q.at - tool
			var r := Vector2(off.x / 25.0, off.y / 17.0).length()
			if r < 1.0 and way.length() > 0.5:
				var in_: bool = way.dot(_pile() - q.at) > 0.0             # 往外带的时候叶子只动一点点，不会越扫越散
				q.at += (way / n * 1.08 + off.normalized() * (1.0 - r) * 1.4) * (1.0 if in_ else 0.15)
				q.turn += way.x / n * 0.03
				moved = true
			q.at = (q.at as Vector2).clamp(box.position + Vector2(8, 8), box.end - Vector2(8, 8))
			var c: Vector2 = q.at - _pile()
			if Vector2(c.x, c.y * 1.4).length() < 34.0:
				q.in = true
				var k := things.filter(func(x: Dictionary) -> bool: return x.in).size()
				var up := k / 16.0
				q.to = _pile() + Vector2(randf_range(-26, 26) * (1.0 - up), 9.0 - up * 24.0)
				q.node.z_index = 0
	if moved and _sound_t <= 0.0:
		_sound_t = 0.32
		yard.talk.play("leaves")
	if things.all(func(q: Dictionary) -> bool: return q.in and not q.has("to_")):
		_finish()

# ---- 擦池塘边
func _wipe(by: float) -> void:
	var left := 0
	for q in things:
		if q.dirt <= 0.0:
			continue
		if Vector2(tool.x - q.at.x, (tool.y - q.at.y) * 1.2).length() < 30.0 and by > 0.2:
			q.dirt -= minf(by, 14.0) / 95.0
			if _sound_t <= 0.0:
				_sound_t = 0.4
				yard.talk.play("water", 1.25, 0.6)
			if q.dirt <= 0.0:
				q.dirt = 0.0
				yard.talk.play("star")
				for i in 3:
					spark(q.at + Vector2(randf_range(-16, 16), randf_range(-14, 6)), i * 0.08)
		left += int(q.dirt > 0.0)
	if left == 0:
		_finish()

# ---- 捡小树枝
func _drop_twig() -> void:
	if _held < 0:
		return
	var q := things[_held]
	_held = -1
	q.node.z_index = 0
	var mid := lawn + Vector2(0, 46)
	if Vector2(q.at.x - mid.x, (q.at.y - mid.y) * 0.9).length() < 52.0:
		q.in = true
		q.t = 0.0
		q.from = q.at
		var n := things.filter(func(x: Dictionary) -> bool: return x.in).size()
		q.to = lawn + Vector2((n - 3.5) * 5.0, 61.4)
		q.node.get_child(0).position.y = -36.0 - (n % 2) * 4.0
		q.node.get_child(0).rotation = -1.35 + 0.36 * (n - 1) + 0.9 * float(n > 3)
		yard.talk.play("put_wood")
		if n == things.size():
			_finish()
	else:
		q.at = (q.at as Vector2).clamp(lawn - Vector2(116, 84), lawn + Vector2(116, 84))
		q.node.position = q.at
		yard.talk.play("put_grass")

# ---- 找毛线球
func _rustle(i: int) -> void:
	var q := things[i]
	if q.shake < 0.45:
		return
	q.shake = 0.0
	yard.talk.play("leaves")
	if i != _where:
		if not q.seen:
			words.say("不在这里，再找找看")
		q.seen = true
		return
	_step = 1
	_s = 0.0
	_roll = 1.0
	_path = _string(q.at + Vector2(0, 6), lawn + Vector2([84, 70, -84][i], 70))
	_ball_node = Node2D.new()
	var b := Sprite2D.new()
	b.texture = PostArt.tex("ball")
	b.centered = false
	b.offset = PostArt.at("ball") * PostArt.PX
	b.scale = Vector2.ONE * 0.6 / PostArt.PX
	_ball_node.add_child(b)
	yard.stand.add_child(_ball_node)
	_extra.append(_ball_node)
	yard.talk.play("star")
	words.say("找到了！")

func _string(a: Vector2, b: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	var side := (b - a).orthogonal().normalized()
	for i in 61:
		var t := i / 60.0
		out.append(a.lerp(b, t) + side * sin(t * TAU * 1.25) * 20.0 * sin(PI * t))
	return out

func _ball() -> Vector2:
	var x := clampf(_s, 0.0, 1.0) * (_path.size() - 1)
	var i := mini(int(x), _path.size() - 2)
	return _path[i].lerp(_path[i + 1], x - i) + Vector2(0, -8)

## 球沿着线卷回去：只看手指离哪一段最近，拉歪了也没关系；只会越来越短
func _wind(to: Vector2) -> void:
	var best := _s
	var near := INF
	for i in 25:
		var s := maxf(0.0, _s - i * 0.012)
		var was := _s
		_s = s
		var far := _ball().distance_to(to + _grip)
		_s = was
		if far < near - 0.01:
			near = far
			best = s
	if best < _s:
		_s = best
		if _sound_t <= 0.0:
			_sound_t = 0.3
			yard.talk.play("rope")
	if _s <= 0.03:
		_s = 0.0
		_finish()

# ---- 扶正栅栏：把那一片从栅栏的图里剪出来，后面补一段横木
var _cut := {}                     # {node 原本的栅栏, rect 原本剪到哪里}

func _foot() -> Vector2:
	return FENCE

func _loosen() -> void:
	var foot := _foot()
	for it: Dictionary in yard.items:
		if it.kind != "fence":
			continue
		var s: Sprite2D = it.nodes[-1].get_child(0)
		var from: float = (foot.x - 16.4 - it.foot.x - float(it.data.at[0])) * PostArt.PX
		var to: float = from + 32.8 * PostArt.PX
		if not s.region_enabled or from < s.region_rect.position.x or to > s.region_rect.end.x:
			continue
		_cut = {"node": s, "rect": s.region_rect}
		var end := s.region_rect.end.x
		var parts := [[Rect2(to, 0, end - to, s.region_rect.size.y), s.position + Vector2((to - s.region_rect.position.x) / PostArt.PX, 0), Vector2.ONE],
			[Rect2(to + 6.0, 0, 16, s.region_rect.size.y), s.position + Vector2((from - s.region_rect.position.x) / PostArt.PX, 0), Vector2(32.8 * PostArt.PX / 16.0, 1)]]
		s.region_rect.size.x = from - s.region_rect.position.x
		for q: Array in parts:
			var c := Sprite2D.new()
			c.texture = s.texture
			c.centered = false
			c.region_enabled = true
			c.region_rect = q[0]
			c.position = q[1]
			c.scale = s.scale * q[2]
			it.nodes[-1].add_child(c)
			_extra.append(c)
		var p := Node2D.new()                                 # 歪掉的那一片，绕着脚转
		p.position = foot - it.nodes[-1].position
		var b := Sprite2D.new()
		b.texture = s.texture
		b.centered = false
		b.region_enabled = true
		b.region_rect = Rect2(from + 1.6 * PostArt.PX, 0, 29.6 * PostArt.PX, s.region_rect.size.y)
		b.scale = s.scale
		b.position = Vector2(-14.8, s.position.y - p.position.y)
		p.add_child(b)
		it.nodes[-1].add_child(p)
		_extra.append(p)
		_cut.picket = p
		_nails = Node2D.new()
		_nails.position = p.position
		it.nodes[-1].add_child(_nails)
		_nails.draw.connect(_draw_nails)
		_extra.append(_nails)
		_solid.assign(_extra)
		_turn_picket()
		return

func _turn_picket() -> void:
	if _cut.has("picket"):
		_cut.picket.rotation = _angle

func _tighten() -> void:
	if not _cut.is_empty() and is_instance_valid(_cut.node):
		_cut.node.region_rect = _cut.rect
	_cut = {}

func _nail(i: int) -> Vector2:
	return _foot() + Vector2(0, [-74.6, -30.2][i])

func _strike(p: Vector2) -> void:
	for i in 2:
		if _hits & (1 << i) == 0 and _nail(i).distance_to(p) < 30.0:
			if i == 0 and _hits & 2 == 0 and _nail(1).distance_to(p) < _nail(0).distance_to(p):
				continue
			_hits |= 1 << i
			_swing = 0.0
			tool = _nail(i)
			yard.talk.play("crate")
			spark(_nail(i) + Vector2(-8, -8), 0.08)
			if _hits == 3:
				_finish()
			return

# ---------------------------------------------------------------- 手指
## 按下去。true = 碰到要拿、要点的东西
func press(p: Vector2) -> bool:
	finger = p
	down = true
	_grab(_to(p))
	return _held >= 0 or _near(_to(p))

## 按的地方有要点的东西吗（没有、又按在猫身上，就算摸猫）
func _near(p: Vector2) -> bool:
	match job:
		"leaves", "pond":
			return tool.distance_to(_above()) < 44.0
		"lost_yarn":
			return _step == 0 and things.any(func(q: Dictionary) -> bool: return (q.at + Vector2(0, -20)).distance_to(p) < 34.0)
		"fence":
			return _step == 1 and (_nail(0).distance_to(p) < 30.0 or _nail(1).distance_to(p) < 30.0)
	return false

## 放手。回传刚才有没有拿着东西
func _drop() -> bool:
	var was := _held >= 0
	down = false
	if job == "twigs":
		_drop_twig()
	_held = -1
	return was

func _grab(p: Vector2) -> void:
	_held = -1
	match job:
		"twigs":
			var near := 40.0
			for i in things.size():
				if not things[i].in and not things[i].has("to_") and things[i].at.distance_to(p) < near:
					near = things[i].at.distance_to(p)
					_held = i
			if _held >= 0:
				_grip = Vector2.ZERO
				yard.talk.play("pick_up")
		"lost_yarn":
			if _step == 2 and _ball().distance_to(p) < 48.0:
				_held = 0
				_grip = Vector2.ZERO
				yard.talk.play("pick_up")
		"fence":
			var v := (p - _foot()).rotated(-_angle)
			if _step == 0 and absf(v.x) < 34.0 and v.y < 14.0 and v.y > -124.0:
				_held = 0
				var w := p - _foot()
				_grip.x = _angle - atan2(w.x, -w.y)
				yard.talk.play("pick_up")

## 轻轻点了一下。true = 点到东西，或就在旁边
func poke(p: Vector2) -> bool:
	match job:
		"lost_yarn":
			if _step == 0:
				for i in things.size():
					if (things[i].at + Vector2(0, -20)).distance_to(p) < 42.0:
						_rustle(i)
						return true
		"fence":
			if _step == 1:
				_strike(p)
				return true
	var spots: Array = things.map(func(q: Dictionary) -> Vector2: return q.at)
	spots.append(tool if job in ["leaves", "pond"] else _foot() + Vector2(0, -60) if job == "fence" else lawn)
	return spots.any(func(s: Vector2) -> bool: return s.distance_to(p) < 70.0)

# ---------------------------------------------------------------- 画
func _draw_flat() -> void:
	match job:
		"leaves":
			_flat.draw_set_transform(_pile() + Vector2(0, 6), 0.0, Vector2(1.0, 0.42))
			_flat.draw_circle(Vector2.ZERO, 40, Color(0.62, 0.55, 0.32, 0.16 * _seen()))
			_flat.draw_arc(Vector2.ZERO, 40, 0, TAU, 40, Color(0.62, 0.5, 0.32, 0.4 * _hand), 1.6, true)
			_flat.draw_set_transform(Vector2.ZERO)
		"pond":
			for q in things:
				if q.dirt > 0.0:
					PostArt.put(_flat, q.pic, q.at, 0.62 + 0.32 * q.dirt, q.turn, Transform2D.IDENTITY, Color(1, 1, 1, minf(1.0, 0.25 + q.dirt) * _seen() * smoothstep(0.0, 0.4, q.age)))
		"lost_yarn":
			if _step > 0 and _path.size() > 1 and _s > 0.0:
				var n := maxi(2, int(_s * (_path.size() - 1)) + 1)
				var line := _path.slice(0, n)
				_flat.draw_polyline(line, Color("c97d70"), 3.4, true)
				_flat.draw_polyline(line, Color("eda89c"), 1.9, true)

func _draw_nails() -> void:
	if _step == 1:
		for i in 2:
			if _hits & (1 << i) == 0:
				PostArt.put(_nails, "nail", _nail(i) - _foot() + Vector2(0, -2.5), 0.9 + 0.12 * sin(_clock * 5.0) * _hand, 0.0)

func _draw_over() -> void:
	var a := smoothstep(0.0, 1.0, _hand)
	var col := Color(1, 1, 1, a)
	match job:
		"leaves":
			PostArt.put(_over, "broom", tool, 0.62, 0.22 + (0.1 * sin(_clock * 11.0) if down else 0.0), Transform2D.IDENTITY, col)
		"pond":
			PostArt.put(_over, "cloth", tool, 0.72, 0.09 * sin(_clock * 13.0) if down else 0.0, Transform2D.IDENTITY, col)
		"fence":
			if _step == 1:
				if _swing < 0.5:
					var hit_ := 0.7 * (1.0 - smoothstep(0.0, 0.07, _swing)) + 0.5 * smoothstep(0.12, 0.4, _swing)
					PostArt.put(_over, "hammer", tool, 0.62, hit_, Transform2D.IDENTITY, Color(1, 1, 1, 1.0 - smoothstep(0.35, 0.5, _swing)))
	for q in _sparks:
		if q.t > 0.0:
			var x: float = q.t / 0.7
			PostArt.put(_over, "spark", q.at + Vector2(0, -8.0 * x), q.k * sin(PI * x), q.turn, Transform2D.IDENTITY, Color(1, 1, 1, 1.0 - x * x))
