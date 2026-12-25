extends Node2D
## 庭院：一条长长的院子（1960 x 932 点，手机画面 430 x 932），手指左右滑着看。
## 每件东西 = 一张图 + 一份资料：东西长什么样在 art/yard/kinds.json（tools/yard/art.py 生成），摆在哪里在 yard_layout.json。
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
var cat: YardCat
var zoom := 1.0
var look_x := START_X
var speed := 0.0                 # yard points per second
var clock := 0.0
var _drag := false
var _trail: Array[Vector2] = []  # (time, finger x) of the last moments, to know how fast it let go
var _sway: Array[Dictionary] = []
var _buttons := {}
var _pressed := ""

func _ready() -> void:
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
			_place(it)
	cat = YardCat.new()
	cat.setup(self)
	stand.add_child(cat)
	_make_hud()
	get_viewport().size_changed.connect(_fit)
	_fit()

func _json(path: String) -> Dictionary:
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return d if d is Dictionary else {}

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
	world.scale = Vector2(zoom, zoom)
	_look(look_x)
	_fit_hud(vs)

func _look(x: float) -> void:
	var vs := get_viewport_rect().size / zoom
	var half := vs.x / 2.0
	look_x = clampf(x, half, SIZE.x - half)
	if look_x != x:
		speed = 0.0                        # the edge
	world.position = -Vector2(look_x - half, (SIZE.y - vs.y) / 2.0) * zoom

func sees(x: float, wide: float) -> bool:
	return absf(x - look_x) < get_viewport_rect().size.x / zoom / 2.0 + wide

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed:
				_pressed = _button_at(e.position)
				if _pressed == "":
					_drag = true
					speed = 0.0
					_trail = [Vector2(clock, e.position.x)]
			else:
				if _drag:
					_let_go()
				_drag = false
				_pressed = ""
		elif e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_LEFT]:
			speed = clampf(speed - 380.0, -1900.0, 1900.0)
		elif e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_RIGHT]:
			speed = clampf(speed + 380.0, -1900.0, 1900.0)
	elif e is InputEventMouseMotion and _drag:
		_look(look_x - e.relative.x / zoom)
		if _trail[-1].x == clock:
			_trail.pop_back()                 # several moves within one frame count as one
		_trail.append(Vector2(clock, e.position.x))
		while _trail.size() > 2 and _trail[-1].x - _trail[0].x > 0.1:
			_trail.pop_front()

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
	for b in _buttons:
		var n: Sprite2D = _buttons[b].node
		var to: float = 0.9 if b == _pressed else 1.0
		_buttons[b].squish = lerpf(_buttons[b].squish, to, 1.0 - exp(-24.0 * delta))
		n.scale = Vector2.ONE * _buttons[b].size * _buttons[b].squish

# --- on top of the picture: only looks for now ------------------------------------

func _make_hud() -> void:
	add_child(hud)
	for id in ["coin", "name", "feed", "scoop", "shop"]:
		var s := Sprite2D.new()
		s.texture = load("res://art/yard/hud_%s.png" % id)
		s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		hud.add_child(s)
		if id in ["feed", "scoop", "shop"]:
			_buttons[id] = {"node": s, "size": 1.0, "squish": 1.0}
		else:
			s.name = id

func _fit_hud(vs: Vector2) -> void:
	var u := minf(vs.x / 430.0, vs.y / 720.0)            # one point of the drawing on this screen
	var top := maxf(_notch("--sat") * vs.y, 10.0 * u)
	var low := maxf(_notch("--sab") * vs.y, 10.0 * u)
	var coin: Sprite2D = hud.get_node("coin")
	var name_: Sprite2D = hud.get_node("name")
	for s in [coin, name_]:
		s.scale = Vector2.ONE * u / 3.0
	coin.position = Vector2(16 * u + (coin.texture.get_width() / 6.0 - 14.0) * u, top + 28 * u)
	name_.position = Vector2(vs.x - 14 * u - (name_.texture.get_width() / 6.0 - 14.0) * u, top + 28 * u)
	var i := -1
	for id in _buttons:
		_buttons[id].size = u / 3.0
		_buttons[id].node.position = Vector2(vs.x / 2.0 + i * 100.0 * u, vs.y - low - 46 * u)
		i += 1

## iPhone: space kept free for the notch and the home bar, as a part of the screen height
func _notch(side: String) -> float:
	if not OS.has_feature("web"):
		return 0.0
	var v: Variant = JavaScriptBridge.eval("(parseFloat(getComputedStyle(document.documentElement).getPropertyValue('%s'))||0)/window.innerHeight" % side)
	return float(v) if v != null else 0.0

func _button_at(p: Vector2) -> String:
	for id in _buttons:
		if p.distance_to(_buttons[id].node.position) < 40.0 * _buttons[id].size * 3.0:
			return id
	return ""
