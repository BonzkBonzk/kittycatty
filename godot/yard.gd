extends Node2D
## 庭院：一条长长的院子（1960 x 932 点，手机画面 430 x 932），手指左右滑着看。
## 每件东西 = 一张图 + 一份资料：东西长什么样在 art/yard/kinds.json（tools/yard/art.py 生成），摆在哪里在 yard_layout.json。
## 镜头：平时看整个庭院；点了会影响养成的东西（饭盆……）整个镜头推近（near），普通的东西镜头不动。
## 谁盖住谁由脚底线决定（y 越大越前面），所以以后玩家移动东西，前后会自己对。

const SIZE := Vector2(1960, 932)
const PX := 2.5                  # the pictures have 2.5 pixels per yard point
const START_X := 915.0           # what the opening screen looks at
const GLIDE := 2.6               # how fast a swipe dies out: speed * e^(-GLIDE * t)
const TOP_SPEED := 5200.0

var kinds := {}
var items: Array[Dictionary] = []
var world := Node2D.new()
var ground := Node2D.new()       # lawn, back trees, fence, flat things
var shadows := Node2D.new()
var stand := Node2D.new()        # everything that stands, and the cat: sorted by foot line
var hud := CanvasLayer.new()
var talk: YardTalk               # coins, name, bubbles, cards: everything written on top
var cat: YardCat
var food := CatBowlView.new()
var near := 0.0                  # 0 = the whole yard, 1 = the camera is close to `aim`
var goal := 0.0
var aim := Vector2.ZERO
var close := 2.0                 # how much bigger things are when close
var focus := ""                  # what it is close to
var zoom := 1.0
var look_x := START_X
var speed := 0.0                 # yard points per second
var clock := 0.0
var _drag := false
var _trail: Array[Vector2] = []  # (time, finger x) of the last moments, to know how fast it let go
var _sway: Array[Dictionary] = []
var _press := Vector2.INF        # where the finger went down; INF once it has moved: then it is no tap
var _tick := 0.0

func _ready() -> void:
	_open_save()
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	RenderingServer.set_default_clear_color(Color("e6e9c0"))
	add_child(world)
	stand.y_sort_enabled = true
	for n in [ground, shadows, stand]:
		world.add_child(n)
	var lawn := Sprite2D.new()
	lawn.texture = load("res://art/yard/ground.png")
	lawn.centered = false
	ground.add_child(lawn)
	kinds = _json("res://art/yard/kinds.json")
	for it in _json("res://yard_layout.json").get("items", []):
		if it.get("kind", "") == "fence":          # everything behind the fence is paler: far away and quiet
			var haze := ColorRect.new()
			haze.color = Color(0.89, 0.915, 0.75, 0.42)
			haze.size = Vector2(SIZE.x, 274)
			haze.mouse_filter = Control.MOUSE_FILTER_IGNORE
			ground.add_child(haze)
		if kinds.has(it.get("kind", "")):          # an unknown thing is skipped, it must not break the yard
			if it.kind == "food":
				_place_bowl(it)
			else:
				_place(it)
	cat = YardCat.new()
	cat.setup(self)
	stand.add_child(cat)
	if food.waiting():                               # 上次加了还没吃完就关掉
		cat.plan = ["wait 1.5"]
	add_child(hud)
	talk = YardTalk.new()
	talk.yard = self
	hud.add_child(talk)
	get_viewport().size_changed.connect(_fit)
	_fit()

func _json(path: String) -> Dictionary:
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return d if d is Dictionary else {}

## the only save. A new player starts with one grown cat (the story that brings the first kitten comes later) and an empty bowl
func _open_save() -> void:
	if OS.get_environment("YARD_SAVE") != "":          # checks and recordings must not touch the real one
		GameSave.key = OS.get_environment("YARD_SAVE")
	if OS.get_environment("YARD_NOW") != "":
		GameSave.fake_now = OS.get_environment("YARD_NOW").to_int()
	GameSave.load_all()
	if GameSave.d.cats.is_empty():
		GameSave.d.cats = {"c1": {"name": "奶油", "body": "mid", "love": CatCare.START_LOVE}}
		GameSave.d.poop.last = GameSave.now()
		YardGrow._open().bowl = GameSave.now() - (GrowTable.BOWL_HOURS + 1) * 3600
	YardGrow.open()
	CatCare.open_all()
	food.id = str(GameSave.d.cats.keys()[0])
	_saved = GameSave.save()

var _saved := true

func _place_bowl(it: Dictionary) -> void:
	food.setup(Vector2(it.x, it.y), YardCat.EAT_FACE)
	stand.add_child(food)
	items.append({"kind": "food", "foot": food.spot, "flip": false, "data": kinds.food})

## one thing: shadow on the ground, back part, front part (the cat fits between the two)
func _place(it: Dictionary) -> void:
	var k: Dictionary = kinds[it.kind]
	var foot := Vector2(it.x, it.y)
	var flip: bool = it.get("flip", false)
	var flat: bool = k.layer != "stand"
	if k.has("at_s"):
		_sprite(it.kind + "_s", k.at_s, foot, flip, 0.0, ground if flat else shadows)
	if k.has("at_b"):
		_sprite(it.kind + "_b", k.at_b, foot, flip, k.hide.y - 1.0, stand)
	var n := _sprite(it.kind, k.at, foot, flip, 0.0, ground if flat else stand)
	if k.has("sway"):
		var up := Vector2(0, k.pivot * 1.4)
		n.position += up
		n.get_child(0).position -= up
		n.y_sort_enabled = false
		_sway.append({"node": n, "by": k.sway})
	items.append({"kind": it.kind, "foot": foot, "flip": flip, "data": k})

## the node sits on the line that decides who is in front; the picture hangs on it
func _sprite(name_: String, at: Array, foot: Vector2, flip: bool, line: float, to: Node2D) -> Node2D:
	var n := Node2D.new()
	n.position = foot + Vector2(0, line)
	var s := Sprite2D.new()
	s.texture = load("res://art/yard/%s.png" % name_)
	s.centered = false
	s.scale = Vector2(-1 if flip else 1, 1) / PX
	s.position = Vector2(-at[0] if flip else at[0], at[1] - line)
	n.add_child(s)
	to.add_child(n)
	return n

# --- looking around -------------------------------------------------------------

func _fit() -> void:
	var vs := get_viewport_rect().size
	zoom = maxf(vs.y / SIZE.y, vs.x / SIZE.x)
	_look(look_x)
	talk.fit(vs)

func _look(x: float) -> void:
	var vs := get_viewport_rect().size / zoom
	var half := vs.x / 2.0
	look_x = clampf(x, half, SIZE.x - half)
	if look_x != x:
		speed = 0.0                        # the edge
	_frame()

## puts the whole picture where the camera wants it. On the way in and out one point stands still: a straight zoom, no swing
func _frame() -> void:
	var vs := get_viewport_rect().size
	var from := -Vector2(look_x - vs.x / zoom / 2.0, (SIZE.y - vs.y / zoom) / 2.0) * zoom
	var z := zoom * pow(close, smoothstep(0.0, 1.0, near))
	world.scale = Vector2(z, z)
	world.position = from
	if near > 0.0:
		var big := zoom * close
		var to := vs * Vector2(0.5, 0.56) - aim * big
		to = to.clamp(vs - SIZE * big, Vector2.ZERO)          # never past the edge of the yard
		world.position = from.lerp(to, (z - zoom) / (big - zoom))

## the camera goes close to a thing; "" = back to the whole yard
func go_close(what: String, at := Vector2.ZERO, bigger := 2.0) -> void:
	focus = what
	goal = 1.0 if what != "" else 0.0
	speed = 0.0
	_drag = false
	if what != "":
		aim = at
		close = bigger

## a yard point on the screen
func screen(p: Vector2) -> Vector2:
	return world.position + p * world.scale.x

func on_screen(p: Vector2, wide: float) -> bool:
	var s := screen(p).x
	return s > -wide * world.scale.x and s < get_viewport_rect().size.x + wide * world.scale.x

func sees(x: float, wide: float) -> bool:
	return absf(x - look_x) < get_viewport_rect().size.x / zoom / 2.0 + wide

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed:
				_press = e.position
				if not talk.press(e.position) and near == 0.0:
					_drag = true
					speed = 0.0
					_trail = [Vector2(clock, e.position.x)]
			else:
				if _drag:
					_let_go()
				_drag = false
				if _press != Vector2.INF:
					_tap(e.position)
				talk.release()
		elif near > 0.0:
			return
		elif e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_LEFT]:
			speed = clampf(speed - 380.0, -1900.0, 1900.0)
		elif e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_RIGHT]:
			speed = clampf(speed + 380.0, -1900.0, 1900.0)
	elif e is InputEventMouseMotion and _press != Vector2.INF and e.position.distance_to(_press) > 12.0 * talk.unit:
		_press = Vector2.INF                       # a swipe, not a tap
	if e is InputEventMouseMotion and _drag:
		_look(look_x - e.relative.x / zoom)
		if _trail[-1].x == clock:
			_trail.pop_back()                 # several moves within one frame count as one
		_trail.append(Vector2(clock, e.position.x))
		while _trail.size() > 2 and _trail[-1].x - _trail[0].x > 0.1:
			_trail.pop_front()

## a finger that went down and up in the same place
func _tap(p: Vector2) -> void:
	if talk.tap(p):
		return
	if near > 0.0:
		if near >= 1.0:
			go_close("")                          # beside everything: back
		return
	if food_rect().has_point(p):
		open_bowl()

func food_rect() -> Rect2:
	var c := screen(food.spot)
	return Rect2(c - Vector2(46, 48) * world.scale.x, Vector2(92, 62) * world.scale.x)

func open_bowl() -> void:
	talk.play("tap")
	talk.card = "" if cat.busy_eating() else "bowl"          # 正在来吃、正在吃：只推近看，不挡住它
	go_close("food", food.spot + Vector2(50, -56), 2.0)

## the yard keeps the speed the finger had in its last tenth of a second; a finger that rested first gives none
func _let_go() -> void:
	var span := _trail[-1].x - _trail[0].x
	if span <= 0.0 or clock - _trail[-1].x > 0.08:
		return
	speed = clampf(-(_trail[-1].y - _trail[0].y) / span / zoom, -TOP_SPEED, TOP_SPEED)

func _process(delta: float) -> void:
	clock += delta
	if not _drag and speed != 0.0:
		var half := get_viewport_rect().size.x / zoom / 2.0
		var room := SIZE.x - half - look_x if speed > 0.0 else look_x - half
		speed = signf(speed) * minf(absf(speed), room * 7.0 + 12.0)      # comes softly to rest at the edge
		var k := exp(-GLIDE * delta)
		_look(look_x + speed * (1.0 - k) / GLIDE)
		speed *= k
		if absf(speed) < 6.0:
			speed = 0.0
	for s in _sway:
		s.node.rotation = deg_to_rad(s.by) * sin(clock * 1.5) * (0.7 + 0.3 * sin(clock * 0.37))
	cat.live(minf(delta, 0.05))
	food.live(delta, cat)
	if near != goal:
		near = move_toward(near, goal, delta / 0.7)
		_frame()
		if near == 1.0 and absf(aim.x - look_x) > get_viewport_rect().size.x / zoom * 0.35:
			_look(aim.x)                         # so that it is still on the screen when the camera goes back
	_tick += delta
	if _tick > 20.0:                          # real time goes on: hungry, a new day
		_tick = 0.0
		GameSave.settle()
		CatCare.open_all()
		food.refresh()
		talk.refresh()

func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_IN, NOTIFICATION_WM_WINDOW_FOCUS_IN]:
		_tick = 100.0                            # back from another app: catch up at once

## iPhone: space kept free for the notch and the home bar, as a part of the screen height
func notch(side: String) -> float:
	if not OS.has_feature("web"):
		return 0.0
	var v: Variant = JavaScriptBridge.eval("(parseFloat(getComputedStyle(document.documentElement).getPropertyValue('%s'))||0)/window.innerHeight" % side)
	return float(v) if v != null else 0.0
