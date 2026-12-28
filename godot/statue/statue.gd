class_name StatueGame
extends Node2D
## 「一二三，木头猫」：按住画面 = 手盖住眼睛，放手 = 打开。小猫只在你看不到时靠近，看它就定住；最后碰鼻子、扑到手掌上。没有输。
## 手指在猫身上滑或点一下 = 摸，随时都可以。
## 猫是庭院那只（CurveCat + CatPlayer，garden 打开），姿势在 statue_act.gd。整层自己画背景、自己收手指，不靠庭院。
## 接进庭院：add_child 之前设 home = true（多两颗「离开」「好了」）、light = YardSky.now；听 closed（离开）和 finished(个性)。
## 坐标都是「画面的点」：宽 390，地面往下到 860（跟试玩页一样），_fit 换成萤幕。

signal closed
signal finished(mood: String)

const DIR := "res://art/statue/"
const WIDE := 390.0
const DEEP := 860.0
const MID := Vector2(495, 703)            # 小猫自己图上的中间、脚底
## 每个位置：小猫站哪（at）、多大、面向哪边、能摆什么姿势。躲在后面的由 PROPS 的脚底线盖住
const SPOT := {
	"bush": {"at": Vector2(314, 374), "s": 0.175, "f": -1.0, "acts": ["peek"]},
	"tree": {"at": Vector2(149, 468), "s": 0.215, "f": 1.0, "acts": ["peek"]},
	"mid": {"at": Vector2(204, 566), "s": 0.30, "f": -1.0, "acts": ["skid", "innocent", "bow", "leaf"]},
	"pot": {"at": Vector2(352, 608), "s": 0.35, "f": -1.0, "acts": ["peek"]},
	"close": {"at": Vector2(150, 682), "s": 0.40, "f": 1.0, "acts": ["bow", "leaf", "innocent"]},
	"nap": {"at": Vector2(196, 682), "s": 0.40, "f": -1.0, "acts": ["asleep"]},          # 往右一点，Z 才有地方飘
	"near": {"at": Vector2(208, 784), "s": 0.505, "f": 1.0, "acts": ["near"]}}
## 四种个性：走哪几站、跑一段多久、隔多久才敢再跑一段、在哪一站一定摆什么、哪一站会先不见
const MOOD := {
	"好奇的小猫": {"way": ["bush", "tree", "mid", "close", "near"], "quick": 0.72, "next": 1.7, "acts": {}, "gone": ""},
	"爱玩的小猫": {"way": ["bush", "mid", "close", "near"], "quick": 0.5, "next": 1.2, "acts": {"mid": "skid", "close": "bow"}, "gone": ""},
	"胆小的小猫": {"way": ["bush", "tree", "mid", "pot", "near"], "quick": 0.95, "next": 2.3, "acts": {}, "gone": "mid"},
	"爱睡的小猫": {"way": ["bush", "tree", "mid", "nap", "near"], "quick": 0.8, "next": 1.9, "acts": {"mid": "innocent"}, "gone": ""}}
const GAP := 0.24                       # 手盖好以后多久它才动
const HOLD := 0.16                      # 按在猫身上多久没滑，就是要遮眼不是要摸
const HEART_LIFE := 1.7
const DAY := {"tint": Color.WHITE, "cat": 0.0, "wash": Color.BLACK, "warm": Color(0, 0, 0, 0)}
const SKIN := Color(0.996, 0.898, 0.812)
const PAW_EDGE: Array[Vector2] = [Vector2(-72, -30), Vector2(-68.5, -17), Vector2(-63.5, -8.6), Vector2(-56, -1.1), Vector2(-47, 3)]       # 坐在手上时，近侧前脚的外缘（从脚底中间算）
const GROUND := Color("e6e9c0")

var home := false
var light := DAY                        # 庭院现在的光（YardSky.LOOK 那种字典）
var round_ := 0                         # 第几局，决定个性；庭院可以给随机数
var mood_name := ""
var mood := {}
var state := "open"                     # open 看着、cover 遮着、end 结尾
var t := 0.0
var spot := "bush"                      # 小猫现在在哪一站
var stop := 0                           # 走到 way 的第几站
var act: StatueAct
var act_t := 0.0
var gone := false                       # 躲到不见了
var down := false                       # 手指按着（遮眼）
var hands := 0.0                        # 手盖了多少，会弹过头一点点
var face := false                       # 结尾：脸贴着画面
var hug_t := -1.0                       # 坐在手上多久了
var opens := 0
var glad := 0.0                         # 还会舒服多久；大过 0 = 正在被摸
var hearts: Array[Dictionary] = []
var hint := ""
var hint_a := 0.0
var hint_top := false
var unit := 1.0
var top := 0.0                          # 画面最上面是第几点
var tall := 844.0
var player: CatPlayer
var cat: CurveCat

var _hands_v := 0.0
var _want := false                      # 遮着时已经放手，时间到就打开
var _final := false
var _moved := 0
var _waited := false
var _asked := false
var _run := {}                          # 正在跑：从哪、到哪、k 跑了多少
var _here := {}                         # 小猫站的地方 {at, s, f}；跑到一半被看到时不在 SPOT 上
var _last := ""
var _maybe := {}                        # 按在猫身上，还不知道是摸还是遮
var _pet := false
var _finger := Vector2.ZERO
var _far := 0.0
var _all := 0.0
var _heart_gap := 9.0
var _cry := 99.0
var _talk := 0.0
var _told := false
var _lean := 0.0
var _push := 0.0
var _ev := 0
var _press := ""                        # 按住的按钮
var _next_hint := ""
var _snd := {}
var _tex := {}

var view := Node2D.new()                # 以下都用画面的点
var world := Node2D.new()               # 庭院：背景、影子、站着的东西、猫
var shades := Node2D.new()
var stand := Node2D.new()
var veil := Node2D.new()                # 结尾时把庭院盖淡
var front := Node2D.new()               # 结尾：贴近的脸、手掌
var rock := Node2D.new()                # 手和猫一起轻轻晃
var palms := Node2D.new()
var holder := Node2D.new()              # 小猫：位置、大小、朝向、歪
var thumbs := Node2D.new()
var flash := Node2D.new()
var shine := Node2D.new()               # 夜色（相加）
var over := Node2D.new()                # 爱心
var cover := Node2D.new()               # 遮眼睛的两只手
var hand := YardHand.new()
var ui := Node2D.new()
var _bush: Node2D
var _cut := ShaderMaterial.new()
static var _dot: GradientTexture2D

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if _dot == null:
		_dot = GradientTexture2D.new()
		_dot.gradient = Gradient.new()
		_dot.gradient.offsets = [0.0, 1.0]
		_dot.gradient.colors = [Color.WHITE, Color(1, 1, 1, 0)]
		_dot.fill = GradientTexture2D.FILL_RADIAL
		_dot.fill_from = Vector2(0.5, 0.5)
		_dot.fill_to = Vector2(1.0, 0.5)
		_dot.width = 128
		_dot.height = 128
	_tex = {"bg": load(DIR + "bg.jpg"), "tree": load(DIR + "tree.webp"), "cover": load(DIR + "cover.webp"), "palm": load("res://art/hand/hand.png"), "thumb": load("res://art/hand/thumb.png")}
	add_child(view)
	stand.y_sort_enabled = true
	for n: Node2D in [world, veil, front, flash, over, cover, shine]:
		view.add_child(n)
	var bg := Sprite2D.new()
	bg.texture = _tex.bg
	bg.centered = false
	bg.scale = Vector2(WIDE, DEEP) / _tex.bg.get_size()
	for n: Node2D in [bg, shades, stand]:
		world.add_child(n)
	_bush = _prop("bush2", Vector2(290, 402), Vector2(-87.6, -116) * 0.8, Vector2(-79.6, -15.2) * 0.8, 0.8)
	_prop("pot_pink", Vector2(318, 640), Vector2(-33.6, -87.2) * 1.42, Vector2(-32, -16) * 1.42, 1.42)
	var trunk: float = 208.0 / _tex.tree.get_width()
	_prop("", Vector2(84, 474), Vector2(-104, 6.0 - _tex.tree.get_height() * trunk), Vector2(-130, -61.2 * 0.39), trunk * 2.5)
	stand.add_child(holder)
	front.add_child(rock)
	rock.add_child(palms)
	rock.add_child(thumbs)
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	shine.material = add
	shades.draw.connect(_draw_shade)
	veil.draw.connect(_draw_veil)
	palms.draw.connect(_draw_palms)
	thumbs.draw.connect(_draw_thumbs)
	flash.draw.connect(_draw_flash)
	shine.draw.connect(_draw_shine)
	over.draw.connect(_draw_hearts)
	cover.draw.connect(_draw_cover)
	ui.draw.connect(_draw_ui)
	add_child(hand)
	add_child(ui)
	_dress()
	get_viewport().size_changed.connect(_fit)
	_fit()
	start()

func _prop(n: String, foot: Vector2, at: Vector2, shade_at: Vector2, k: float) -> Node2D:
	var o := Node2D.new()
	o.position = foot
	var s := Sprite2D.new()
	s.texture = load("res://art/yard/%s.png" % n) if n else _tex.tree
	s.centered = false
	s.position = at
	s.scale = Vector2.ONE * k / 2.5
	o.add_child(s)
	stand.add_child(o)
	var d := Sprite2D.new()
	d.texture = load("res://art/yard/%s_s.png" % (n if n else "tree20"))
	d.centered = false
	d.position = foot + shade_at
	d.scale = s.scale
	shades.add_child(d)
	return o

func _dress() -> void:
	var fit := Node2D.new()
	fit.position = -MID
	holder.add_child(fit)
	cat = CurveCat.new()
	cat.art = load("res://curve_art_kitten.gd")
	cat.garden = true
	cat.close_up = true
	cat.leaf_at = Vector2(768, 74)          # 顶在头上，不是贴在额头
	fit.add_child(cat)
	player = CatPlayer.new(cat)
	# 坐在手上时，屁股收在左手后面：左下角不画
	_cut.shader = Shader.new()
	_cut.shader.code = "shader_type canvas_item; uniform vec3 to_x; uniform vec3 to_y; uniform vec2 corner; varying vec2 at; void vertex() { vec3 p = vec3((MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy, 1.0); at = vec2(dot(p, to_x), dot(p, to_y)); } void fragment() { if (at.x < corner.x && at.y > corner.y) discard; }"

# ---------------------------------------------------------------- 玩法
func start() -> void:
	mood_name = MOOD.keys()[round_ % MOOD.size()]
	mood = MOOD[mood_name]
	state = "open"
	t = 0.0
	stop = 0
	opens = 0
	gone = false
	face = false
	hug_t = -1.0
	hands = 0.0
	_hands_v = 0.0
	_final = false
	_run = {}
	_ev = 0
	_asked = false
	_told = false
	hearts.clear()
	_stop_petting()
	spot = "bush"
	_here = SPOT.bush
	_strike("peek", 1.0)
	_tell("按住画面，用手遮住眼睛" if round_ == 0 else "")
	_seat(stand)
	_place()

func again() -> void:
	round_ += 1
	down = false
	if _snd.has("jingle_level"):
		_snd.jingle_level.stop()
	start()

func _strike(kind: String, from := 0.0) -> void:
	act = StatueAct.new(kind)
	act_t = from
	cat.leaf = float(kind == "leaf")
	player.play_made("sit" if act.from == "sit" else "idle", act, true)

func _pick(n: String) -> String:
	if mood.acts.has(n):
		return mood.acts[n]
	var all: Array = SPOT[n].acts.duplicate()
	if all.size() > 1:
		all.erase(_last)
	_last = all.pick_random()
	return _last

## 手盖上来
func shut() -> void:
	if state != "open" or t <= 0.3:
		return
	state = "cover"
	t = 0.0
	_moved = 0
	_run = {}
	_waited = false
	_want = not down
	_stop_petting()
	_tell("放手，看它跑到哪里了" if round_ == 0 and opens == 0 else "")

## 手打开
func open() -> void:
	_want = false
	state = "open"
	t = 0.0
	opens += 1
	_asked = false
	_tell("")
	if not _run.is_empty() and _run.k < 1.0:         # 跑到一半被看到：煞车定住
		_here = _now_at()
		_run = {}
		gone = false
		_strike("skid")
	elif not _run.is_empty():
		_run = {}
		act_t = 0.0
	else:
		act_t = maxf(1.0, act_t)
	if _final:
		_final = false
		state = "end"
		face = true
		_ev = 0
		_seat(front)
		_strike("face")
	elif gone:
		_play("leaves1", 0.6)
	elif act.kind == "peek":
		_play("leaves2", 0.4)

## 正在跑的时候在哪
func _now_at() -> Dictionary:
	var k := smoothstep(0.0, 1.0, _run.k as float)
	var a: Dictionary = _run.a
	var b: Dictionary = _run.b
	return {"at": a.at.lerp(b.at, k), "s": lerpf(a.s, b.s, k), "f": 1.0 if b.at.x >= a.at.x else -1.0}

## 遮着的时候往前一站
func _go() -> void:
	var way: Array = mood.way
	if stop >= way.size() - 1:
		_final = true
		return
	stop += 1
	spot = way[stop]
	_run = {"a": _here, "b": SPOT[spot], "k": 0.0, "act": _pick(spot)}
	_here = SPOT[spot]
	gone = mood.gone == spot
	_strike("run")

func _process(d: float) -> void:
	step(minf(d, 0.05))

func step(d: float) -> void:
	t += d
	act_t += d
	var to := float(state == "cover")
	for i in 4:                                       # 弹簧：盖上来快一点，打开更快
		_hands_v += ((to - hands) * (300.0 if to else 420.0) - _hands_v * (26.0 if to else 32.0)) * d / 4.0
		hands += _hands_v * d / 4.0
	match state:
		"cover": _covering(d)
		"open": _watching(d)
		"end": _ending(d)
	_petting(d)
	hint_a = move_toward(hint_a, float(_next_hint == hint and hint != ""), d * 5.0)
	if hint_a <= 0.0 and hint != _next_hint:
		hint = _next_hint
	for h in hearts:
		h.t += d
	hearts = hearts.filter(func(h: Dictionary) -> bool: return h.t < HEART_LIFE)
	_place()
	act.say = sin(PI * clampf(_talk / 0.45, 0.0, 1.0))
	_talk = maxf(0.0, _talk - d)
	player.t = loop(act_t, act.kind) - d
	player.step(d)
	for n: Node2D in [shades, veil, palms, thumbs, flash, shine, over, cover, ui]:
		n.queue_redraw()

## 姿势自己的时间：摆好以后 1 到 6 秒一直循环
static func loop(u: float, kind: String) -> float:
	return u if u < 6.0 or kind in ["hug", "asleep", "run"] else 1.0 + fmod(u - 1.0, 5.0)

func _covering(d: float) -> void:
	if t > GAP and _moved == 0:
		_moved = 1
		_go()
	elif _moved == 1 and not _final and t > GAP + mood.quick + mood.next and stop < mood.way.size() - 1:
		_moved = 2
		_go()
	if t > 6.0 and not _waited:
		_waited = true
		_mew("kitten_soft", 0.8)
		_tell("它在等你放手")
	if not _run.is_empty() and _run.k < 1.0:
		_run.k = minf(1.0, _run.k + d / (mood.quick * 0.8))
		if _run.k >= 1.0:
			_strike(_run.act)
			if act.kind == "peek":
				_play("leaves3", 0.8)
	if _want and t > 0.42:
		open()

func _watching(d: float) -> void:
	if not _maybe.is_empty():
		_maybe.t += d
		if _maybe.t > HOLD:
			_maybe = {}
			down = true
	if down:
		shut()
		return
	if gone and t > 1.5 and not _asked:
		_asked = true
		_mew("kitten_soft", 0.6)
		_tell("咦，不见了？")
	elif not gone and t > 7.0 and not _asked and opens > 0 and act.kind != "asleep":
		_asked = true
		_mew("kitten_short2", 0.45)

func _ending(d: float) -> void:
	if hug_t >= 0.0:
		hug_t += d
	const WHEN: Array[float] = [1.72, 3.42, 3.72, 3.95, 5.6, 7.02, 8.6]
	if _ev >= WHEN.size() or t < WHEN[_ev]:
		return
	_ev += 1
	match _ev:
		1:                                          # 碰鼻子
			_play("heart", 0.8)
			_burst(Vector2(195, tall * 0.29 + top), 2)
		2: _mew("kitten_short1", 0.9)
		3:                                          # 扑到手上
			face = false
			hug_t = 0.0
			_strike("hug")
			_play("leaves1", 0.5)
		4:
			_play("jingle_level", 0.54, false)
			_burst(Vector2(195, tall * 0.39 + top), 3)
		5:
			_tell("这一局是" + mood_name, true)
			finished.emit(mood_name)
		6: _mew("meow_kitten1", 0.9, false)          # 嘴在 act 里自己张开
		7:
			_tell("" if _told else "摸摸它", true)

# ---------------------------------------------------------------- 摸
func on_cat(p: Vector2) -> bool:
	var c := Vector2(200, top + tall / 2.0 - 15.0)
	var r := Vector2(170, 185)
	if state == "end":
		if face:
			return false
	elif gone:
		return false
	else:
		c = _here.at + Vector2(60.0 * _here.f, -265.0) * _here.s
		r = Vector2(maxf(46.0, 310.0 * _here.s), maxf(46.0, 330.0 * _here.s))
	return ((p - c) / r).length() < 1.0

func _touch(p: Vector2, first := false) -> void:
	if face:
		return
	if first:
		_pet = true
		_finger = p
		_far = 60.0
	var go := p.distance_to(_finger)
	_finger = p
	if not on_cat(p) or not first and go < 0.3:
		return
	glad = 0.9
	_far += go
	_all += go
	if state == "open" or t > 8.6:
		_told = true
		_tell("")
	if _far > 50.0 and _heart_gap > 1.5 and hearts.size() < 2:          # 爱心要少
		_far = 0.0
		_heart_gap = 0.0
		hearts.append({"at": p + Vector2(randf_range(-15, 15), -26), "t": 0.0, "s": randf_range(0.5, 0.9) * (1.0 if state == "end" else clampf(_here.s / 0.42, 0.5, 1.0)), "w": randf() * TAU})
		_play("heart", 0.3)
	if _all > 900.0 and _cry > 9.0 and act.kind != "asleep" and (state == "open" or t > 8.2):
		_cry = 0.0
		_mew("kitten_soft", 0.84)

func _stop_petting() -> void:
	_pet = false
	_maybe = {}
	glad = 0.0
	_all = 0.0

func _petting(d: float) -> void:
	glad -= d
	_heart_gap += d
	_cry += d
	var on := glad > 0.0 and state != "cover"
	var mid: float = 198.0 if state == "end" else _here.at.x
	var wide: float = 150.0 if state == "end" else 300.0 * _here.s
	_lean = lerpf(_lean, clampf((_finger.x - mid) / wide, -1.0, 1.0) * -0.055 if on else 0.0, 1.0 - exp(-d * 6.0))
	_push = lerpf(_push, float(on), 1.0 - exp(-d * 7.0))
	act.glad = move_toward(act.glad, float(on), d * 12.0)
	hand.live(d, view.position + _finger * unit - Vector2(0, YardHand.UP * unit * 0.4), _pet and on_cat(_finger) and state != "cover", false, unit)

func _burst(c: Vector2, n: int) -> void:
	for i in n:
		hearts.append({"at": c + Vector2(randf_range(-75, 75), randf_range(-30, 30)), "t": -0.09 * i, "s": randf_range(0.55, 1.05), "w": randf() * TAU})

# ---------------------------------------------------------------- 手指
func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			_down(_point(e.position))
		else:
			_up(_point(e.position))
	elif e is InputEventMouseMotion and (down or _pet or not _maybe.is_empty()):
		if e.button_mask & MOUSE_BUTTON_MASK_LEFT == 0:          # 在画面外放开的
			_release()
		else:
			_drag(_point(e.position))

## 切去别的 App、萤幕关掉：当作放手，不会一直盖着
func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED]:
		_release()

func _point(p: Vector2) -> Vector2:
	return (get_global_transform_with_canvas().affine_inverse() * p - view.position) / unit

func _down(p: Vector2) -> void:
	_press = ""
	for id: String in buttons():
		if buttons()[id].grow(6).has_point(p):
			_press = id
			return
	if state == "end":
		if not face and hug_t > 0.4:
			_touch(p, true)
	elif state == "open" and on_cat(p):
		_maybe = {"p": p, "t": 0.0}                              # 先看是要摸还是要遮
	else:
		down = true
		if state == "cover":
			_want = false
		else:
			shut()

func _drag(p: Vector2) -> void:
	if not _maybe.is_empty() and p.distance_to(_maybe.p) > 9.0:
		var from: Vector2 = _maybe.p
		_maybe = {}
		_touch(from, true)
	if _pet:
		_touch(p)

func _up(p: Vector2) -> void:
	if _press != "":
		var id := _press
		_press = ""
		if buttons().has(id) and buttons()[id].grow(12).has_point(p):
			_play("tab1", 0.8)
			if id == "again":
				again()
			else:
				closed.emit()
		return
	_release()

func _release() -> void:
	_press = ""
	if not _maybe.is_empty():                                    # 点一下也是摸
		var from: Vector2 = _maybe.p
		_maybe = {}
		_touch(from, true)
	_pet = false
	if down:
		down = false
		if state == "cover":
			_want = true

## 现在画面上有哪些按钮
func buttons() -> Dictionary:
	var out := {}
	var low := top + tall - 58.0
	if state == "end" and t > 5.6:
		out.again = Rect2(WIDE / 2.0 - (134.0 if home else 63.0), low, 126, 48)
		if home:
			out.done = Rect2(WIDE / 2.0 + 8.0, low, 126, 48)
	elif home and state != "cover":
		out.leave = Rect2(12, top + 54.0, 76, 36)
	return out

# ---------------------------------------------------------------- 画面
func _fit() -> void:
	var v := get_viewport_rect().size
	unit = maxf(v.x / WIDE, v.y / DEEP) if v.x / v.y < 0.75 else v.y / 844.0          # 很长的手机照高度放大，电脑宽萤幕就放中间
	tall = v.y / unit
	top = clampf(842.0 - tall, 0.0, DEEP - tall)
	for n: Node2D in [view, ui]:
		n.scale = Vector2.ONE * unit
		n.position = Vector2((v.x - WIDE * unit) / 2.0, -top * unit)
	ScoopKit.fine = unit

func _seat(where: Node2D) -> void:
	if holder.get_parent() != where:
		holder.reparent(where, false)
	_wear_cut(false)

## 屁股收在左手后面。sink() 会清掉猫自己的材质，所以材质放在外面那层，里面照它的
func _wear_cut(on: bool) -> void:
	holder.material = _cut if on else null
	var all: Array[Node] = holder.find_children("*", "CanvasItem", true, false)
	for n: CanvasItem in all:
		n.use_parent_material = on

## 小猫和镜头这一格在哪里
func _place() -> void:
	var tint: Color = light.tint
	var clear := Color(lerpf(1.0, 1.0 / tint.r, light.cat), lerpf(1.0, 1.0 / tint.g, light.cat), lerpf(1.0, 1.0 / tint.b, light.cat))
	world.modulate = tint
	front.modulate = tint
	veil.modulate = tint
	flash.modulate = tint * clear
	cover.modulate = tint * clear
	holder.modulate = clear
	palms.modulate = clear
	thumbs.modulate = clear
	var zoom := 1.0 if state != "end" else 1.05 if face else 1.12
	world.transform = Transform2D(0.0, Vector2.ONE * zoom, 0.0, Vector2(195, 430) * (1.0 - zoom) + Vector2(0, 26.0 if zoom > 1.1 else 0.0))          # 结尾往下一点：树上的猫头刻痕收到小猫后面，不然耳朵旁边像多了两只角
	_bush.get_child(0).transform = Transform2D(Vector2(0.32, 0), Vector2(-0.32 * _rustle(), 0.32), Vector2(-70.08, -92.8) + Vector2(92.8 * _rustle(), 0))
	holder.visible = not gone or not _run.is_empty()
	if state == "end":
		_place_end()
		return
	var p: Dictionary = _here if _run.is_empty() or _run.k >= 1.0 else _now_at()
	var lean := 0.0
	var j := 0.0
	if act.kind in ["skid", "innocent", "bow"] and state == "open":          # 定久了站不稳，慢慢晃
		lean = (0.020 * sin(act_t * 3.1) + 0.012 * sin(act_t * 7.3)) * smoothstep(3.2, 7.0, act_t) * (1.0 - act.glad)
	lean += _lean * 1.3
	if state == "open" and opens > 0 and act.kind != "asleep" and t < 0.6:   # 被看到：身体一顿
		j = exp(-t * 9.0) * sin(t * 22.0)
	_stand_at(p.at, p.s, p.f, lean, j)

func _stand_at(at: Vector2, s: float, f: float, lean := 0.0, j := 0.0) -> void:
	holder.transform = Transform2D(Vector2(s * f * (1.0 - 0.05 * j), 0), Vector2(lean * s, s * (1.0 + 0.07 * j)), at)

## 草丛：小猫在后面探头时跟着动一动
func _rustle() -> float:
	return 0.035 * sin(t * 24.0) * exp(-t * 5.0) if state == "open" and spot == "bush" and t < 0.9 and opens > 0 else 0.0

func _place_end() -> void:
	var cy := top + tall / 2.0
	rock.visible = not face
	if face:                                       # 脸贴着画面：闻 → 碰鼻子 → 眯眼 → 往后一缩 → 扑
		var bump := smoothstep(1.45, 1.72, t) * (1.0 - smoothstep(1.9, 2.3, t))
		var back := smoothstep(3.12, 3.36, t) * (1.0 - smoothstep(3.42, 3.5, t))
		var leap := clampf((t - 3.44) / 0.26, 0.0, 1.0)
		var s := 0.96 + 0.16 * bump - 0.10 * back + 2.4 * leap * leap
		var nose := Vector2(lerpf(234.0, 224.0, bump) + 4.0 * sin(t * 1.7) * (1.0 - bump), cy + 62.0 + 26.0 * back - 60.0 * leap)
		_stand_at(nose + (MID - Vector2(540, 343)) * s, s, 1.0, 0.012 * sin(t * 2.1))
		return
	if holder.get_parent() != rock:
		holder.reparent(rock, false)
		rock.move_child(holder, 1)
		_wear_cut(true)
	var h := maxf(hug_t, 0.0)
	var y := cy + 72.0 + exp(-h * 5.5) * cos(h * 11.0) * 46.0 + 3.0 * sin(h * 1.3)
	var pivot := Vector2(195, y + 230.0)
	var turn := 0.022 * sin(h * 1.9) + 0.05 * exp(-h * 4.0) * sin(h * 12.0)
	rock.transform = Transform2D(turn, pivot) * Transform2D(0.0, Vector2(-195, -230.0))          # 里面的原点：y 从手掌算（PALM）
	_stand_at(_sit_at(), 0.588, 1.0, _lean)
	var back_to := (rock.get_global_transform()).affine_inverse()
	_cut.set_shader_parameter("to_x", Vector3(back_to.x.x, back_to.y.x, back_to.origin.x))
	_cut.set_shader_parameter("to_y", Vector3(back_to.x.y, back_to.y.y, back_to.origin.y))
	_cut.set_shader_parameter("corner", Vector2(50, PALM - 160.0))

const PALM := 166.0                     # rock 里手腕合起来的高度
func _sit_at() -> Vector2:
	var h := maxf(hug_t, 0.0)
	return Vector2(196, PALM + 4.0 + 6.0 * exp(-h * 5.0) * cos(h * 11.0) + 2.5 * _push)

static func _blob(ci: CanvasItem, c: Vector2, r: Vector2, col: Color) -> void:
	ci.draw_texture_rect(_dot, Rect2(c - r, r * 2.0), false, col)

func _draw_shade() -> void:
	if state == "end" or not holder.visible:
		return
	var s := holder.transform.y.length()
	_blob(shades, holder.position + Vector2(0, -57.0 * s + 54.0 * s), Vector2(250, 52) * s, Color(0.45, 0.42, 0.2, 0.26))

func _draw_veil() -> void:
	if state == "end":
		var a := 0.30 * smoothstep(0.0, 0.2, t) if face else 0.45
		veil.draw_rect(Rect2(-600, 0, 1600, DEEP), Color(0.94, 0.935, 0.79, a))

func _hand_at(f: float) -> Transform2D:
	return Transform2D(Vector2(f, 0), Vector2(0, 1), Vector2(195, PALM)) * Transform2D(0.10, Vector2.ZERO)

func _draw_palms() -> void:
	if state != "end" or face:
		return
	var size: Vector2 = _tex.palm.get_size() * 0.7
	for f: float in [1.0, -1.0]:
		palms.draw_set_transform_matrix(_hand_at(f))
		palms.draw_texture_rect(_tex.palm, Rect2(Vector2(-440, -392) * 0.7, size), false)
	palms.draw_set_transform_matrix(Transform2D.IDENTITY)
	for i in 13:                                    # 两脚中间不露出两只手的合缝
		for r: float in [13.0, 9.0]:
			_blob(palms, Vector2(195, PALM - 64.0 + 5.0 * i), Vector2(r, r), SKIN)
	_blob(palms, Vector2(200, PALM + 4.0), Vector2(66, 16.5), Color(0.62, 0.36, 0.22, 0.26))

func _draw_thumbs() -> void:
	if state != "end" or face:
		return
	var at := _sit_at()
	for q: Vector2 in [Vector2(-92, -74), Vector2(-88, -64), Vector2(-84, -54), Vector2(-80, -46), Vector2(-88, -64), Vector2(-83, -52)]:          # 盖掉露出来的一小段后腿线
		_blob(thumbs, at + q, Vector2(17, 17), Color(0.992, 0.937, 0.875))
	var paw := PackedVector2Array(PAW_EDGE)            # 前脚踩在拇指上面：拇指不画在脚的范围里
	paw.append_array([Vector2(-20, 3), Vector2(-20, -30)])
	paw = Transform2D(0.0, at) * paw
	var size: Vector2 = _tex.thumb.get_size() * 0.7
	var from := Vector2(-440, -392) * 0.7
	for f: float in [1.0, -1.0]:
		var x := _hand_at(f)
		var whole := x * PackedVector2Array([from, from + Vector2(size.x, 0), from + size, from + Vector2(0, size.y)])
		for piece: PackedVector2Array in Geometry2D.clip_polygons(whole, paw) if f > 0.0 else [whole]:
			var uv := x.affine_inverse() * piece
			for i in uv.size():
				uv[i] = (uv[i] - from) / size
			thumbs.draw_colored_polygon(piece, Color.WHITE, uv, _tex.thumb)
	_blob(thumbs, Vector2(256, PALM - 11.0), Vector2(10, 10), SKIN)
	_blob(thumbs, Vector2(258, PALM - 16.0), Vector2(9, 9), Color(SKIN, 0.6))

func _draw_flash() -> void:
	var a := 0.0
	if state == "end":
		a = smoothstep(0.55, 1.0, clampf((t - 3.44) / 0.26, 0.0, 1.0)) if face else 1.0 - smoothstep(0.0, 0.28, hug_t)
	if a > 0.0:
		flash.draw_rect(Rect2(-600, 0, 1600, DEEP), Color(0.992, 0.941, 0.878, a))

func _draw_shine() -> void:
	if light.warm.a > 0.005:
		var up := Color(light.warm, light.warm.a)
		var none := Color(up, 0.0)
		shine.draw_polygon(PackedVector2Array([Vector2(-600, 0), Vector2(1000, 0), Vector2(1000, 700), Vector2(-600, 700)]), PackedColorArray([up, up, none, none]))
	if light.wash.b > 0.004:
		shine.draw_rect(Rect2(-600, 0, 1600, DEEP), light.wash)

## 跟庭院找到猫时冒的爱心同一种
func _draw_hearts() -> void:
	for h in hearts:
		if h.t <= 0.0:
			continue
		var a: float = smoothstep(0.0, 0.15, h.t) * (1.0 - smoothstep(1.1, HEART_LIFE, h.t))
		var size: float = 27.0 * h.s * (0.5 + 0.5 * smoothstep(0.0, 0.22, h.t) + 0.18 * sin(clampf(h.t / 0.35, 0.0, 1.0) * PI))
		var c: Vector2 = h.at + Vector2(8.0 * sin(h.t * 3.0 + h.w), -70.0 * h.t)
		var pts := PackedVector2Array()
		for i in 40:
			var u := TAU * i / 40.0
			pts.append(c + (Vector2(16.0 * pow(sin(u), 3.0), -(13.0 * cos(u) - 5.0 * cos(2.0 * u) - 2.0 * cos(3.0 * u) - cos(4.0 * u))) / 16.0 * size).rotated(0.18 * sin(h.t * 2.6 + h.w)))
		over.draw_colored_polygon(pts, Color(Color("f6b3a2"), a))
		pts.append(pts[0])
		over.draw_polyline(pts, Color(Color("d98f7c"), a), 2.0, true)

func _draw_cover() -> void:
	if hands < 0.004:
		return
	var breathe := sin(t * 2.2) * 2.5 if state == "cover" else 0.0
	cover.draw_rect(Rect2(-600, 0, 1600, DEEP), Color(0.30, 0.19, 0.12, 0.24 * clampf(hands, 0.0, 1.0)))
	var size := Vector2(560, 560.0 * _tex.cover.get_height() / _tex.cover.get_width())
	var off := 1.0 - hands
	for f: float in [-1.0, 1.0]:
		cover.draw_set_transform_matrix(Transform2D(Vector2(f, 0), Vector2(0, 1), Vector2(195.0 + f * (-33.0 - off * 330.0), 10.0 + off * 420.0 + breathe * (1.0 if f > 0.0 else 0.6))) * Transform2D(-0.04 - off * 0.55, Vector2.ZERO))
		cover.draw_texture_rect(_tex.cover, Rect2(Vector2(-560.0 * 0.845, 0), size), false, Color(0.88, 0.79, 0.73))
	cover.draw_set_transform_matrix(Transform2D.IDENTITY)

func _draw_ui() -> void:
	var side := view.position.x / unit
	if side > 1.0:                                   # 电脑的宽萤幕：两边空着
		ui.draw_rect(Rect2(-side - 2.0, top, side + 2.0, tall), GROUND)
		ui.draw_rect(Rect2(WIDE, top, side + 2.0, tall), GROUND)
	if hint != "" and hint_a > 0.0:
		Subtitle.put(ui, hint, Vector2(WIDE / 2.0, top + tall * (0.115 if hint_top else 0.89) + 8.0 * (1.0 - hint_a)), hint_a)
	var b := buttons()
	for id: String in b:
		var a: float = smoothstep(5.6, 5.95, t) if state == "end" else 1.0
		Subtitle.button(ui, b[id], {"again": "再玩一次", "done": "好了", "leave": "离开"}[id], a, _press == id)

func _tell(s: String, up := false) -> void:
	_next_hint = s
	if s != "":
		hint_top = up

# ---------------------------------------------------------------- 声音：只用游戏已经有的
func _play(n: String, v := 1.0, vary := true) -> void:
	v *= YardSound.loud()
	var f := "res://art/sfx/%s.ogg" % n
	if v <= 0.0 or not ResourceLoader.exists(f):
		return
	if not _snd.has(n):
		_snd[n] = AudioStreamPlayer.new()
		_snd[n].stream = load(f)
		add_child(_snd[n])
	_snd[n].volume_linear = v
	_snd[n].pitch_scale = randf_range(0.97, 1.03) if vary else 1.0
	_snd[n].play()

## 猫叫：嘴跟着张开
func _mew(n: String, v: float, mouth := true) -> void:
	_play(n, v)
	if mouth:
		_talk = 0.45
