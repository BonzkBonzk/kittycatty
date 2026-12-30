class_name YardChores
extends Node
## 夹在大树上的小纸条，和纸条上那几件事：扫落叶、捡小树枝、找毛线球、擦池塘边、扶正栅栏。
## 每一件的做法在 chore_spot.gd，这里管纸条、镜头、手指。
## 都在真的庭院里做，镜头推近，用手指拖；拿着的东西浮在手指上面。没有时间、不会失败，中途离开不扣什么，纸条还在。
## 接进庭院要的四样看 post/note_demo.gd：setup、input、tap、live。
## 庭院可以先把东西摆出来（show），点叹号就 start；纸条上按「去做」也用摆着的那一份。
## 猫由庭院管：听 started、ended，要捣乱叫 bother。

signal started(id: String)
signal ended(id: String, done: bool)      # 镜头开始退回去；done = 做完了

const POND := ChoreSpot.POND       # 这两件的位置是固定的，show 的 at 不看
const FENCE := ChoreSpot.FENCE
const SHORT := 260                 # 轻轻点一下 = 比这个短（毫秒）
const LAWNS: Array[Vector2] = [Vector2(1462, 662), Vector2(1702, 566)]    # 庭院没摆的那件从纸条开始：猫砂盆和饭盆中间、小店前面。猫在哪一块，就用另一块

var yard: Node2D
var notes := PostNotes.new()
var open_ := false                 # 纸条开着
var spots := {}                    # id → ChoreSpot：摆着的
var cur: ChoreSpot                 # 正在做哪一件
var _bits := Node2D.new()
var _words := PostWords.new()
var _press := Vector2.INF
var _pressed := 0
var _drag_t := -9.0
var _clock := 0.0
var _said := false
var _cat := false                  # 这根手指在摸猫
var _box := 0                      # 加经验以前的猫砂盆：升级那句等镜头退回去才说
var _out := false                  # 说过 ended 了
var _from := []                    # 镜头从大树滑到做事的地方：[看哪里, 推多近]
var _to_ := []
var _slide := 1.0

func setup(y: Node2D) -> void:
	yard = y
	yard.tree.add_child(_bits)
	_bits.draw.connect(_draw_bits)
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
	if open_ or cur or _busy():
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

# ---------------------------------------------------------------- 摆在庭院里
## 摆出来，at = 那块草地（ChoreSpot.LAWN 那么大）的正中。已经摆着就不动
func show(id: String, at := Vector2.ZERO) -> bool:
	if spots.has(id) or not ChoreSpot.HELP.has(id):
		return false
	_put(id, at)
	spots[id].kept = true
	return true

func _put(id: String, at: Vector2) -> void:
	var s := ChoreSpot.new()
	add_child(s)
	s.setup(yard, _words, id, at)
	s.finished.connect(_paid.bind(s))
	spots[id] = s

## 收走。正在做的那件不收
func hide(id: String) -> bool:
	if not spots.has(id) or spots[id] == cur:
		return false
	spots[id].leave()
	spots.erase(id)
	return true

func shown() -> Array:
	return spots.keys()

func mark(id: String) -> Vector2:
	return spots[id].mark() if spots.has(id) else Vector2.INF

func area(id: String) -> Rect2:
	return spots[id].area() if spots.has(id) else Rect2()

## 猫踩到 p、往 way（1 右、-1 左）走。true = 真的弄乱了什么
func bother(p: Vector2, way: float) -> bool:
	for id: String in spots:
		if spots[id].area().grow(12.0).has_point(p) and spots[id].bother(p, way):
			return true
	return false

func tool_spot() -> Vector2:
	return cur.tool_spot() if cur else Vector2.INF

## 开始做：点叹号，或纸条上的「去做」
func start(id: String) -> bool:
	if cur or not ChoreSpot.HELP.has(id) or not open_ and _busy():
		return false
	if not spots.has(id):
		_put(id, LAWNS[int(_taken(LAWNS[0]) and not _taken(LAWNS[1]))])
	cur = spots[id]
	_to_ = cur.eye()
	_from = [yard.aim, yard.close] if yard.near > 0.0 else _to_
	_slide = 0.0 if yard.near > 0.0 else 1.0
	open_ = false
	_said = false
	_out = false
	_press = Vector2.INF
	yard.talk.pick({})
	yard.talk.toast_t = 99.0
	yard.talk.play("tab")
	yard.go_close("chore", _from[0], _from[1])         # 「返回」由 YardTalk 画
	started.emit(id)
	return true

## 猫坐在那块草地上（或前面），会挡住要捡的东西；或那里已经摆着别的
func _taken(at: Vector2) -> bool:
	var r := Rect2(at - ChoreSpot.LAWN / 2.0, ChoreSpot.LAWN)
	return r.grow_individual(55, 5, 55, 95).has_point(yard.cat.position) or spots.values().any(func(s: ChoreSpot) -> bool: return s.area().intersects(r))

## 镜头到了，可以动手
func _there() -> bool:
	return yard.near >= 1.0 and yard.goal == 1.0 and _slide >= 1.0

func leave() -> void:
	yard.talk.play("close")
	yard.go_close("")

func _paid(s: ChoreSpot) -> void:
	var had := int(GameSave.d.coins)
	_box = yard.litter.box()
	var xp: int = YardGrow.job_done(s.job).xp
	yard.talk.refresh()
	if xp > 0:
		yard.talk.pop("+%d 经验" % xp, yard.aim + Vector2(0, -30))
	var got := int(GameSave.d.coins) - had
	yard.talk.play("jingle_buy")
	_words.say("做好了，送你 %d 金币" % got if got > 0 else "做好了")
	for i in 7:
		s.spark(yard.aim + Vector2(randf_range(-70, 70), randf_range(-50, 40)), i * 0.09)

# ---------------------------------------------------------------- 每一格
## 平常也要每一格都叫：摆着的东西靠它画
func live(d: float) -> void:
	_clock += d
	_live_notes(d)
	_bits.queue_redraw()
	if cur:
		_live_cur(d)
	for s in get_children():
		if s is ChoreSpot:
			s.live(d)

func _live_cur(d: float) -> void:
	if yard.goal == 0.0 or yard.focus != "chore":            # 按了「返回」、做完了，或别的东西把镜头拉走了
		var s := cur
		if not _out:
			_out = true
			s.on = false
			s._drop()
			if s.ending < 0.0:
				_words.t = maxf(_words.t, _words.stay)      # 那句教怎么做的话一起收走
			ended.emit(s.job, s.ending >= 0.0)
		if yard.near <= 0.25 or yard.focus not in ["chore", ""]:
			cur = null
			if s.ending >= 0.0:
				if YardGrow.level() > yard.tree.level:
					_words.t = maxf(_words.t, _words.stay)      # 「做好了」先收起来，两句才不会叠在一起
				yard._level_up(_box)
			if s.ending >= 0.0 or not s.kept:
				hide(s.job)
		return
	if _slide < 1.0:
		_slide = minf(1.0, _slide + d / 0.8)
		var x := smoothstep(0.0, 1.0, _slide)
		yard.aim = (_from[0] as Vector2).lerp(_to_[0], x)
		yard.close = lerpf(_from[1], _to_[1], x)
		yard._frame()
		if _slide == 1.0:
			yard._keep_seen()
	cur.on = _there()
	if cur.ending > 1.9:
		yard.go_close("")
	elif cur.on and not _said:
		_said = true
		if cur._step == 0:
			_words.say(ChoreSpot.HELP[cur.job], 5.0)

func _live_notes(d: float) -> void:
	notes.a = move_toward(notes.a, float(open_), d / (0.45 if open_ else 0.25))
	notes.visible = notes.a > 0.0
	if notes.visible:
		notes.wide = yard.talk.wide
		notes.tall = yard.talk.tall
		var w: Color = yard.world.modulate
		notes.dim = Color.WHITE.lerp(Color(w.r, w.g, w.b), 0.6)
		notes.queue_redraw()

# ---------------------------------------------------------------- 手指
func input(e: InputEvent) -> bool:
	if notes.visible:
		return _input_notes(e)
	if not cur:
		return false
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		var p: Vector2 = e.position
		if e.pressed:
			_press = Vector2.INF
			_cat = false
			if yard.goal == 1.0 and yard.near >= 1.0 and yard.talk._buttons().values().any(func(r: Rect2) -> bool: return r.grow(5).has_point(p / yard.talk.unit)):
				return false                                 # 「返回」、音乐：交给庭院
			if cur.on and cur.ending < 0.0 and not cur.press(p):
				_cat = yard.stroke.press(p)                  # 没碰到要拿的东西，又按在猫身上：摸它
				if _cat:
					cur._drop()
					return true
			_press = p
			_pressed = Time.get_ticks_msec()
			return true
		if _cat:
			_cat = false
			yard.stroke.input(e)
			return true
		if _press == Vector2.INF and not cur.down:
			return false
		cur.finger = p
		var tap_: bool = _press.distance_to(p) < 12.0 * yard.talk.unit and Time.get_ticks_msec() - _pressed < SHORT
		var was := cur.down
		var held := cur._drop()
		_press = Vector2.INF
		if was and tap_ and not held and cur.ending < 0.0:
			if not cur.poke(cur._to(p)) and _clock - _drag_t > 0.7:
				leave()                                      # 轻点很旁边 = 退出；刚拖完碰到不算
		elif was:
			_drag_t = _clock
		return true
	if e is InputEventMouseMotion:
		if _cat:
			return yard.stroke.input(e)
		if _press == Vector2.INF:
			return false
		cur.finger = e.position
		return true
	return e is InputEventMouseButton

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
	if _busy() or cur:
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
