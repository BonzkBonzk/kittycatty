class_name YardChores
extends Node
## 夹在大树上的小纸条，和纸条上那几件事：扫落叶、捡小树枝、找毛线球、擦池塘边、扶正栅栏。
## 都在真的庭院里做，镜头推近，用手指拖；拿着的东西浮在手指上面。没有时间、不会失败，中途离开不扣什么，纸条还在。
## 接进庭院要的五样看 post/note_demo.gd：add_child + setup、input、tap、live。

const UP := 58.0                   # 拿着的东西浮在手指上面多高（点）
const SHORT := 260                 # 轻轻点一下 = 比这个短（毫秒）
const LAWNS: Array[Vector2] = [Vector2(1462, 662), Vector2(1702, 566)]    # 空草地：猫砂盆和饭盆中间、小店前面。猫在哪一块，就用另一块
const POND := Vector2(590, 600)
const PICKET := 24                 # 第几片栅栏会歪：小木门左边，前面没有东西挡
const LEAN := -0.36
const HELP := {"leaves": "拖着扫把，把落叶扫成一堆", "twigs": "把小树枝拖进篮子里", "lost_yarn": "拨一拨草丛，找找毛线球", "pond": "拖着抹布，把泥脚印擦掉", "fence": "抓住歪掉的木板，把它扶正"}

var yard: Node2D
var notes := PostNotes.new()
var open_ := false                 # 纸条开着
var lawn := LAWNS[0]
var job := ""                      # 正在做哪一件
var things: Array[Dictionary] = [] # 落叶、树枝、草丛、泥
var tool := Vector2.ZERO           # 扫把、抹布在庭院哪里
var finger := Vector2.ZERO         # 画面的像素
var down := false
var ending := -1.0                 # 做好了几秒
var _bits := Node2D.new()
var _over := Node2D.new()          # 手上拿的、亮晶晶：最上面
var _flat := Node2D.new()          # 毛线、泥、那一堆落叶的影子：贴在草地上
var _extra: Array[Node] = []
var _press := Vector2.INF
var _pressed := 0
var _drag_t := -9.0
var _t := 0.0                      # 这件事做了多久
var _clock := 0.0
var _held := -1
var _grip := Vector2.ZERO
var _step := 0                     # 毛线球：0 找、1 滚出来、2 卷；栅栏：0 扶、1 敲
var _s := 0.0                      # 毛线还剩几成
var _path := PackedVector2Array()
var _where := 0                    # 毛线球在哪一丛
var _angle := 0.0
var _hits := 0
var _swing := 9.0                  # 木槌敲下去多久了
var _sparks: Array[Dictionary] = []
var _sound_t := 0.0
var _said := false
var _words := PostWords.new()
var _from := []                    # 镜头从大树滑到做事的地方：[看哪里, 推多近]
var _to_ := []
var _slide := 1.0
var _went := false                 # 镜头真的推过来了

func setup(y: Node2D) -> void:
	yard = y
	yard.tree.add_child(_bits)
	_bits.draw.connect(_draw_bits)
	yard.ground.add_child(_flat)
	_flat.draw.connect(_draw_flat)
	yard.world.add_child(_over)
	_over.draw.connect(_draw_over)
	yard.talk.add_child(notes)
	notes.show_behind_parent = true                # 金币和名字留在最上面
	notes.visible = false
	_words.setup(yard)

func _to(p: Vector2) -> Vector2:
	return (p - yard.world.position) / yard.world.scale.x

func _busy() -> bool:
	return yard.near > 0.0 or yard.goal > 0.0 or yard.scoop.state != "" or yard.mover.on or yard.shop.visible or yard.weeds.on != "" or yard.weeds.ask != ""

# ---------------------------------------------------------------- 纸条
func open() -> void:
	if open_ or job != "" or _busy():
		return
	open_ = true
	yard.talk.pick({})
	yard.talk.toast_t = 99.0
	yard.talk.play("open")
	notes.jobs = YardGrow.jobs()
	notes.down = ""
	yard.go_close("shop", yard.tree.position + Vector2(0, -60), 2.4)

func close() -> void:
	if not open_:
		return
	open_ = false
	yard.talk.play("close")
	yard.go_close("")

func start(id: String) -> void:
	open_ = false
	job = id
	ending = -1.0
	_t = 0.0
	_step = 0
	_held = -1
	_said = false
	down = false
	things.clear()
	_sparks.clear()
	yard.talk.play("tab")
	yard.cat.stay()
	lawn = LAWNS[int(_cat_in(LAWNS[0]) and not _cat_in(LAWNS[1]))]
	var at := lawn
	var big := 1.75
	match id:
		"leaves":
			tool = lawn + Vector2(66, 44)
			for i in 15:
				var a := TAU * (i + randf_range(-0.25, 0.25)) / 15.0
				_thing("leaf_" + "abc"[i % 3], lawn + Vector2(cos(a) * randf_range(52, 96), sin(a) * randf_range(36, 66)), 0.8, randf_range(0, TAU))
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
			at = POND + Vector2(0, 6)
			big = 1.24
			tool = POND + Vector2(0, 40)
			var i := 0
			for deg: float in [48.0, 80.0, 112.0, 138.0, 226.0, 262.0, 304.0]:
				var a := deg_to_rad(deg + randf_range(-6, 6))
				things.append({"at": POND + Vector2(cos(a) * 192.0, sin(a) * 111.0), "pic": "mud%d" % (1 + i % 3), "dirt": 1.0, "turn": randf_range(-0.4, 0.4)})
				i += 1
		"fence":
			at = _foot() + Vector2(0, -34)
			big = 2.3
			_angle = LEAN
			_hits = 0
			_swing = 9.0
			_loosen()
	_from = [yard.aim, yard.close]
	_to_ = [at, big]
	_slide = 0.0
	yard.go_close("chore", _from[0], _from[1])         # 「返回」由 YardTalk 画

## 猫坐在那块草地上（或前面），会挡住要捡的东西
func _cat_in(at: Vector2) -> bool:
	return Rect2(at - Vector2(175, 90), Vector2(350, 270)).has_point(yard.cat.position)

## 镜头到了，可以动手
func _there() -> bool:
	return yard.near >= 1.0 and yard.goal == 1.0 and _slide >= 1.0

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
	things.append({"at": p, "node": n, "pic": pic, "k": k, "turn": turn, "in": false})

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

## 离开：摆出来的东西收走
func _clean() -> void:
	for n in _extra:
		if is_instance_valid(n):
			n.queue_free()
	_extra.clear()
	yard.cat.hold = false
	things.clear()
	_sparks.clear()
	_tighten()
	job = ""
	_held = -1
	_flat.queue_redraw()
	_over.queue_redraw()

func leave() -> void:
	yard.talk.play("close")
	yard.go_close("")

func _finish() -> void:
	ending = 0.0
	down = false
	_held = -1
	var had := int(GameSave.d.coins)
	YardGrow.job_done(job)
	yard.talk.refresh()
	var got := int(GameSave.d.coins) - had
	yard.talk.play("jingle_buy")
	_words.say("做好了，送你 %d 金币" % got if got > 0 else "做好了")
	for i in 7:
		_spark(yard.aim + Vector2(randf_range(-70, 70), randf_range(-50, 40)), i * 0.09)

func _spark(p: Vector2, wait := 0.0) -> void:
	_sparks.append({"at": p, "t": -wait, "turn": randf_range(-0.4, 0.4), "k": randf_range(0.6, 1.1)})

# ---------------------------------------------------------------- 每一格
func live(d: float) -> void:
	_clock += d
	_sound_t -= d
	_live_notes(d)
	_bits.queue_redraw()
	if job == "":
		return
	if yard.goal == 0.0 or yard.focus != "chore":            # 按了「返回」，或别的东西把镜头拉走了
		if yard.near <= 0.25 or yard.focus not in ["chore", ""]:
			_clean()
			return
	if _slide < 1.0 and yard.goal == 1.0:
		_slide = minf(1.0, _slide + d / 0.8)
		var x := smoothstep(0.0, 1.0, _slide)
		yard.aim = (_from[0] as Vector2).lerp(_to_[0], x)
		yard.close = lerpf(_from[1], _to_[1], x)
		yard._frame()
		if _slide == 1.0:
			yard._keep_seen()
	_t += d
	for q in _sparks:
		q.t += d
	_sparks = _sparks.filter(func(q: Dictionary) -> bool: return q.t < 0.7)
	if ending >= 0.0:
		ending += d
		if ending > 1.9 and yard.goal == 1.0:
			yard.go_close("")
	elif _there():
		if not _said:
			_said = true
			_words.say(HELP[job], 5.0)
		if down:
			_work(d)
	_settle(d)
	_flat.queue_redraw()
	_over.queue_redraw()

func _live_notes(d: float) -> void:
	notes.a = move_toward(notes.a, float(open_), d / (0.45 if open_ else 0.25))
	notes.visible = notes.a > 0.0
	if notes.visible:
		notes.wide = yard.talk.wide
		notes.tall = yard.talk.tall
		var w: Color = yard.world.modulate
		notes.dim = Color.WHITE.lerp(Color(w.r, w.g, w.b), 0.6)
		notes.queue_redraw()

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
					_words.say("点一点钉子，敲紧它")

func _settle(d: float) -> void:
	match job:
		"leaves":
			for q in things:
				if q.in:
					q.at = (q.at as Vector2).lerp(q.to, 1.0 - exp(-7.0 * d))
				q.node.position = q.at
				q.node.get_child(0).rotation = q.turn
		"twigs":
			for q in things:
				if q.in:
					q.t += d
					q.node.position = q.from.lerp(q.to, minf(q.t / 0.22, 1.0)) + Vector2(0, -26.0 * sin(PI * minf(q.t / 0.22, 1.0)))
		"lost_yarn":
			for q in things:
				q.shake += d
				q.node.rotation = 0.13 * sin(q.shake * 26.0) * maxf(0.0, 1.0 - q.shake / 0.5)
			if _step == 1:
				_s = minf(1.0, _s + d / 1.1)
				if _s >= 1.0:
					_step = 2
					_words.say("拖着毛线球，把线卷回来")
		"fence":
			_swing += d
			if _held < 0 and _step == 0 and absf(_angle - LEAN) > 0.002 and not down:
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
			if q.in:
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
	if things.all(func(q: Dictionary) -> bool: return q.in):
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
					_spark(q.at + Vector2(randf_range(-16, 16), randf_range(-14, 6)), i * 0.08)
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
			_words.say("不在这里，再找找看")
		q.seen = true
		return
	_step = 1
	_s = 0.0
	_path = _string(q.at + Vector2(0, 6), lawn + Vector2([84, 70, -84][i], 70))
	yard.talk.play("star")
	_words.say("找到了！")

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
	return Vector2(PICKET * 43.4 - 8.4 + 14.0, 274.0)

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
			_spark(_nail(i) + Vector2(-8, -8), 0.08)
			if _hits == 3:
				_finish()
			return

# ---------------------------------------------------------------- 手指
func input(e: InputEvent) -> bool:
	if notes.visible:
		return _input_notes(e)
	if job == "":
		return false
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		var p: Vector2 = e.position
		if e.pressed:
			_press = Vector2.INF
			if yard.goal == 1.0 and yard.near >= 1.0 and yard.talk._buttons().values().any(func(r: Rect2) -> bool: return r.grow(5).has_point(p / yard.talk.unit)):
				return false                                 # 「返回」、音乐：交给庭院
			_press = p
			_pressed = Time.get_ticks_msec()
			finger = p
			if _there() and ending < 0.0:
				down = true
				_grab(_to(p))
			return true
		if _press == Vector2.INF and not down:
			return false
		finger = p
		var tap_: bool = _press.distance_to(p) < 12.0 * yard.talk.unit and Time.get_ticks_msec() - _pressed < SHORT
		var was := down
		var held := _held
		down = false
		if job == "twigs":
			_drop_twig()
		_held = -1
		_press = Vector2.INF
		if was and tap_ and held < 0 and ending < 0.0:
			_tap_in(_to(p))
		elif was:
			_drag_t = _clock
		return true
	if e is InputEventMouseMotion:
		if _press == Vector2.INF:
			return false
		finger = e.position
		return true
	return e is InputEventMouseButton

func _grab(p: Vector2) -> void:
	_held = -1
	match job:
		"twigs":
			var near := 40.0
			for i in things.size():
				if not things[i].in and things[i].at.distance_to(p) < near:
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

## 轻轻点了一下
func _tap_in(p: Vector2) -> void:
	match job:
		"lost_yarn":
			if _step == 0:
				for i in things.size():
					if (things[i].at + Vector2(0, -20)).distance_to(p) < 42.0:
						_rustle(i)
						return
		"fence":
			if _step == 1:
				_strike(p)
				return
	var spots: Array = things.map(func(q: Dictionary) -> Vector2: return q.at)
	spots.append(tool if job in ["leaves", "pond"] else _foot() + Vector2(0, -60) if job == "fence" else lawn)
	if _clock - _drag_t < 0.7 or spots.any(func(s: Vector2) -> bool: return s.distance_to(p) < 70.0):
		return                                               # 点在东西旁边、刚拖完碰到，不算要走
	leave()

func _input_notes(e: InputEvent) -> bool:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		var p: Vector2 = e.position / yard.talk.unit
		if e.pressed:
			_press = p
			notes.down = notes.hit(p) if open_ else ""
		else:
			var id := notes.down
			notes.down = ""
			var ok := _press != Vector2.INF and p.distance_to(_press) < 14.0
			_press = Vector2.INF
			if ok and open_:
				if id == "x":
					close()
				elif id.begins_with("go"):
					start(notes.jobs[int(id.right(1))].id)
	return e is InputEventMouse

## 点庭院：点到树上的纸条就打开。p = 画面上的点
func tap(p: Vector2) -> bool:
	if _busy() or job != "":
		return false
	var at: Vector2 = _to(p) - yard.tree.position
	var l := PostArt.bits(yard.tree, 3)
	var box := Rect2(l[0].at, Vector2.ZERO).expand(l[2].at).grow(12.0)
	box.size.y += 26.0
	if YardGrow.jobs().is_empty() and YardGrow.jobs_left() > 0 or not box.has_point(at) or yard.cat.hit(_to(p)) and not yard.cat.hiding():
		return false
	open()
	return true

# ---------------------------------------------------------------- 画
func _draw_bits() -> void:
	var n := YardGrow.jobs().size()
	var i := 0
	for b: Dictionary in PostArt.bits(yard.tree, n):
		PostArt.put(_bits, b.pic, b.at, b.k, 0.05 * sin(_clock * 1.7 + i * 1.9))
		i += 1

func _draw_flat() -> void:
	match job:
		"leaves":
			_flat.draw_set_transform(_pile() + Vector2(0, 6), 0.0, Vector2(1.0, 0.42))
			_flat.draw_circle(Vector2.ZERO, 40, Color(0.62, 0.55, 0.32, 0.16))
			_flat.draw_arc(Vector2.ZERO, 40, 0, TAU, 40, Color(0.62, 0.5, 0.32, 0.4 * float(ending < 0.0)), 1.6, true)
			_flat.draw_set_transform(Vector2.ZERO)
		"pond":
			for q in things:
				if q.dirt > 0.0:
					PostArt.put(_flat, q.pic, q.at, 0.62 + 0.32 * q.dirt, q.turn, Transform2D.IDENTITY, Color(1, 1, 1, minf(1.0, 0.25 + q.dirt)))
		"lost_yarn":
			if _step > 0 and _path.size() > 1 and _s > 0.0:
				var n := maxi(2, int(_s * (_path.size() - 1)) + 1)
				var line := _path.slice(0, n)
				_flat.draw_polyline(line, Color("c97d70"), 3.4, true)
				_flat.draw_polyline(line, Color("eda89c"), 1.9, true)

func _draw_over() -> void:
	if job == "":
		return
	var a := smoothstep(0.55, 0.95, minf(yard.near, _slide)) * (1.0 if ending < 0.0 else 1.0 - smoothstep(0.1, 0.5, ending))
	var col := Color(1, 1, 1, a)
	match job:
		"leaves":
			PostArt.put(_over, "broom", tool, 0.62, 0.22 + (0.1 * sin(_clock * 11.0) if down else 0.0), Transform2D.IDENTITY, col)
		"pond":
			PostArt.put(_over, "cloth", tool, 0.72, 0.09 * sin(_clock * 13.0) if down else 0.0, Transform2D.IDENTITY, col)
		"lost_yarn":
			if _step > 0:
				var k := lerpf(0.78, 0.56, _s)
				PostArt.put(_over, "ball", _ball(), k * (1.06 if _held == 0 else 1.0), _s * 14.0)
		"fence":
			if _step == 1:
				for i in 2:
					if _hits & (1 << i) == 0:
						PostArt.put(_over, "nail", _nail(i) + Vector2(0, -2.5), 0.9 + 0.12 * sin(_clock * 5.0), 0.0, Transform2D.IDENTITY, col)
				if _swing < 0.5:
					var hit_ := 0.7 * (1.0 - smoothstep(0.0, 0.07, _swing)) + 0.5 * smoothstep(0.12, 0.4, _swing)
					PostArt.put(_over, "hammer", tool, 0.62, hit_, Transform2D.IDENTITY, Color(1, 1, 1, 1.0 - smoothstep(0.35, 0.5, _swing)))
	for q in _sparks:
		if q.t > 0.0:
			var x: float = q.t / 0.7
			PostArt.put(_over, "spark", q.at + Vector2(0, -8.0 * x), q.k * sin(PI * x), q.turn, Transform2D.IDENTITY, Color(1, 1, 1, 1.0 - x * x))
