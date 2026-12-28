class_name NailGame
extends Node2D
## 剪指甲小游戏：猫面对着你，前脚放在你手上。摸摸它 → 它闭上眼睛 → 拖指甲剪去对准透明那段 → 放手就剪。
## 它会偷看、缩指甲、扭来扭去、把指甲剪拨掉；睁着眼睛时剪、剪到粉红那段，它就抽回手、奶凶一下。
## 整层自己画、自己收手指，不靠庭院。接进庭院：add_child，听 closed（点旁边离开）和 finished（四个剪完）。
## 图是 tools/nails/art.py 拆的，座标都是原图像素（raw），_cam 换成画面。猫会动是把图切成小格子，每一格各自移一点（_bend）。

signal closed
signal finished

const DIR := "res://art/nails/"
const TOES: Array[Vector2] = [Vector2(803, 2196), Vector2(905, 2232), Vector2(1029, 2232), Vector2(1130, 2196)]
const LEAN: Array[float] = [0.14, 0.035, -0.05, -0.16]      # 每根指甲往外斜多少
const UP_PAW := Vector2(40, -262)      # 抽回手时前脚抬到胸前多高
const FACE := Vector2(1208, 1304)       # 两眼中间
const FACE_WIDE := 452.0                # 两眼距离，跟庭院小猫的头比照
const UP := Vector2(-6, -60)     # 指甲剪的刀口浮在手指上面多少（点）
const TURN := -0.62              # 拿着时指甲剪斜多少
const CALM := 0.5                # 怕的程度在这个以下才肯闭上眼睛
const BLINK := 0.24             # 眨一下多久
const ZOOM := 1.2                # 拿着指甲剪时推近多少，两只眼睛都要还看得到
const NEAR := 15.0               # 刀口离指甲左右多少算对到（点）
const SAY := {"first": "它有点怕……先摸摸它", "calm": "它放松了，把指甲剪拖过去，放手就剪", "deep": "有点太近了，等它一下",
	"seen": "它睁着眼睛呢，等它闭上再剪", "look": "它睁开眼睛了，先别放手", "more": "还有一点长", "back": "它又把手给你了"}

# 这两个数字都是【建议】，要改就改这里
const EVERY := 10 * 86400          # 剪完多少秒以后又长长了：10 天
const TIER := 2                    # 熟到第几档（CatCare.tier，0 到 4）才肯给剪

var cat := ""                      # 哪只猫，add_child 之前给；每只猫的指甲分开记
var once := false                  # 庭院用 true：剪完只有「好了」，不能马上再剪
var claws: Array[Dictionary] = []      # {len, quick, goal, done}；len = 露出来多长（raw）
var fear := 0.8
var pose := "hold"               # hold 手放在你手上、pull 正在抽走、back 缩在胸前、give 正在放回来、end 剪完
var pose_t := 0.0
var act := ""                    # 正在捣什么蛋：peek 偷看、hide 缩指甲、wiggle 扭、flick 拨开
var act_t := 0.0
var act_len := 0.0
var next := 3.0
var clock := 0.0
var held := false                # 手指拿着指甲剪
var petting := false
var finger := Vector2.ZERO       # 都用点（390 宽）
var tool := Vector2.ZERO
var tool_v := Vector2.ZERO
var tool_a := -1.55
var knocked := 0.0
var snip := 0.0
var aim := -1                    # 刀口对到哪一根
var aim_at := 0.0                # 对到离根多远
var huff := 0.0
var shock := 0.0
var roof := 0.0                  # 画面最上面、最下面几点不要放字（刘海、底下那条），庭院给
var floor_ := 0.0
var unit := 1.0
var wide := 390.0
var tall := 844.0
var zoom := 1.0
var hand := YardHand.new()
var over := Node2D.new()
var behind := Node2D.new()       # 背景和身体；脸挂在它下面，所以手、指甲剪一定在脸前面
var face := CatFace.new()        # 跟庭院、故事同一张脸（cat_face.gd）

var _cam := Transform2D()
var _tex := {}
var _at := {}
var _grid := {}
var _press := Vector2.ZERO
var _press_t := 0.0
var _moved := 0.0
var _touch := ""
# 猫身上现在的样子，慢慢跟到目标
var _open := 1.0
var _smile := -1.0               # -1 嘴角向下、1 笑
var _look := Vector2.ZERO
var _ear := Vector2.ZERO         # 左右耳各压多少
var _head := 0.0
var _head_to := Vector2.ZERO
var _arm := Vector2.ZERO
var _rub := 0.0                  # 摸了多少，还没算进去的
var _tuck := 0.0                 # 指甲缩进去多少
var _hand_at := Vector2.ZERO
var _blink := 2.0                # 倒数到下一次眨眼；小过 0 就是正在眨
var _joy := 0.0
var _talk := 0.0                 # 正在「喵」：嘴跟着声音张开
var _twitch := 3.0
var _far := Color.WHITE
var _fog := Color(0, 0, 0, 0)
var _bits: Array[Dictionary] = []
var _say := ""
var _say_t := 0.0
var _said := {}
var _snd := {}
var _purr: AudioStreamPlayer
var _end_t := 0.0

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_at = JSON.parse_string(FileAccess.get_file_as_string(DIR + "at.json"))
	for n: String in ["bg", "body", "arm", "hand", "thumb", "clip_f", "clip_b"]:
		_tex[n] = load(DIR + n + ".png")
	for n: String in ["body", "arm"]:
		_grid[n] = _make_grid(_rect(n), 22 if n == "body" else 12, 30 if n == "body" else 14)
	behind.show_behind_parent = true
	behind.texture_filter = texture_filter
	behind.draw.connect(_draw_behind)
	add_child(behind)
	face.turn = 0.0
	face.roll = 0.0
	behind.add_child(face)
	add_child(over)
	over.draw.connect(_draw_over)
	add_child(hand)
	_purr = AudioStreamPlayer.new()
	var s: AudioStreamOggVorbis = load("res://art/nails/purr.ogg").duplicate()
	s.loop = true
	_purr.stream = s
	_purr.volume_linear = 0.0
	add_child(_purr)
	get_viewport().size_changed.connect(_fit)
	_fit()
	tool = _rest()
	_load_claws()
	_tell("first", 5.0)

# ---------------------------------------------------------------- 存档：剪到一半离开也记得
static func _note(id: String) -> Dictionary:
	var all: Variant = GameSave.d.get("nail_log")
	var n: Variant = all.get(id) if all is Dictionary else null
	return n if n is Dictionary else {}

## 这只猫的指甲该剪了没有：没剪过、剪到一半、或上次剪完够久了
static func due(id: String) -> bool:
	var at: Variant = _note(id).get("at")
	if not _number(at) or at <= 0:
		return true
	var gone := GameSave.now() - int(at)
	return gone >= EVERY or gone < -86400              # 手机时间往回调过，不要让它永远长不出来

func _load_claws() -> void:
	claws.clear()
	var l: Variant = _note(cat).get("claws", GameSave.d.get("nails") if cat == "" else null)      # nails 是试玩页的旧写法
	if l is Array and l.size() == 4:
		for q: Variant in l:
			if q is Dictionary and _number(q.get("len")) and _number(q.get("quick")) and q.quick >= 20.0 and q.quick <= 60.0 and q.len >= q.quick and q.len <= 150.0:
				claws.append(_claw(float(q.len), float(q.quick), float(q.goal) if _number(q.get("goal")) else 80.0, q.get("done") == true))
	if claws.size() != 4 or claws.all(func(c: Dictionary) -> bool: return c.done):
		fresh()

static func _number(x: Variant) -> bool:
	return (x is float or x is int) and is_finite(float(x))

func _claw(l: float, quick: float, goal: float, done: bool) -> Dictionary:
	return {"len": l, "quick": quick, "goal": clampf(goal, quick + 20.0, 110.0), "done": done, "pop": 0.0}

## 四根新的长指甲，每次长短、粉红那段都不一样
func fresh() -> void:
	claws.clear()
	for i in 4:
		var quick := randf_range(30.0, 42.0)
		claws.append(_claw(quick + randf_range(58.0, 72.0), quick, quick + randf_range(36.0, 40.0), false))
	keep()

func keep() -> void:
	if not GameSave.d.get("nail_log") is Dictionary:
		GameSave.d.nail_log = {}
	GameSave.d.nail_log[cat] = {"at": GameSave.now() if left() == 0 else 0,
		"claws": claws.map(func(c: Dictionary) -> Dictionary: return {"len": c.len, "quick": c.quick, "goal": c.goal, "done": c.done})}
	GameSave.save()

## 晚上：背景染成 far，猫、手、指甲剪染成 c（浅一点，才看得清），字和肉垫不染
func tint(c: Color, far: Color, fog := Color(0, 0, 0, 0)) -> void:
	self_modulate = c
	behind.modulate = c
	_fog = fog                                              # 背景上再盖一层夜色，草才不会灰灰的
	_far = Color(far.r / c.r, far.g / c.g, far.b / c.b)

## 剪到多短才算好：越后面越要剪得准
func _goal(c: Dictionary) -> float:
	return c.goal - 5.0 * (4 - left())

func left() -> int:
	return claws.filter(func(c: Dictionary) -> bool: return not c.done).size()

func again() -> void:
	fresh()
	fear = 0.7
	pose = "hold"
	pose_t = 0.0
	_end_t = 0.0
	act = ""
	next = 3.0

# ---------------------------------------------------------------- 画面大小
func _fit() -> void:
	var v := get_viewport_rect().size
	unit = v.x / 390.0 if v.x / v.y < 0.75 else v.y / 844.0
	wide = v.x / unit
	tall = v.y / unit
	ScoopKit.fine = unit
	scale = Vector2.ONE * unit
	if not held:
		tool = _rest()

func _rest() -> Vector2:
	return Vector2(wide / 2.0 + 34.0, tall - 118.0)

## 猫在画面哪里。拿起指甲剪时往爪子推近，脸还看得到
func _camera() -> Transform2D:
	var s := minf(0.31, (tall - 176.0) / 1850.0)
	var o := Vector2(wide / 2.0 - 1206.0 * s, tall - 148.0 - 2380.0 * s)
	o.y = maxf(o.y, tall + 4.0 - 3000.0 * s)
	var f := Vector2(1040, 2060)
	var fs := f * s + o
	var to := fs + Vector2(6, -14)
	fs = fs.lerp(to, (zoom - 1.0) / (ZOOM - 1.0))
	return Transform2D(0.0, Vector2.ONE * s * zoom, 0.0, fs - f * s * zoom)

func _rect(n: String) -> Rect2:
	return Rect2(_at[n][0], _at[n][1], _at[n][2], _at[n][3])

func _make_grid(r: Rect2, nx: int, ny: int) -> Dictionary:
	var p := PackedVector2Array()
	var uv := PackedVector2Array()
	var ix := PackedInt32Array()
	for y in ny + 1:
		for x in nx + 1:
			var q := Vector2(float(x) / nx, float(y) / ny)
			uv.append(q)
			p.append(r.position + q * r.size)
			if x < nx and y < ny:
				var i := y * (nx + 1) + x
				ix.append_array(PackedInt32Array([i, i + 1, i + nx + 1, i + 1, i + nx + 2, i + nx + 1]))
	return {"p": p, "uv": uv, "ix": ix}

## 原图上的一点，现在移到哪里。呼吸、歪头、耳朵、脸转向、前脚移动都在这里，全部是平滑的，所以没有接缝
func _bend(p: Vector2, arm := false) -> Vector2:
	var q := p
	var b := sin(clock * 2.1)
	q.y -= smoothstep(2340.0, 1500.0, p.y) * b * 6.0
	q.x += (p.x - 1206.0) * 0.007 * b * smoothstep(2340.0, 2000.0, p.y) * smoothstep(1600.0, 1800.0, p.y)
	if p.y < 930.0:                                    # 耳朵
		for i in 2:
			var s := -1.0 if i == 0 else 1.0
			var root := Vector2(1206.0 + s * 400.0, 880.0)
			var near := smoothstep(920.0, 660.0, p.y) * smoothstep(100.0, 250.0, s * (p.x - 1230.0))
			if near > 0.0:
				q += (p - root).rotated(s * _ear[i] * near) - (p - root)
	var h := smoothstep(1740.0, 1560.0, p.y)
	if h > 0.0:
		var pivot := Vector2(1206, 1680)
		q = pivot + (q - pivot).rotated(_head * h) + _head_to * h
	if arm:
		var t := clampf((p.y - 1610.0) / 500.0, 0.0, 1.0)      # 斜率要小过 1，不然格子会叠在一起，出现一条切边
		q += _arm * lerpf(t, smoothstep(0.0, 1.0, t), 0.35)
	return q

# ---------------------------------------------------------------- 手指
func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			_down(e.position / unit)
		else:
			_up(e.position / unit)
	elif e is InputEventMouseMotion and _touch != "":
		if e.button_mask & MOUSE_BUTTON_MASK_LEFT == 0:      # 在画面外放开的，收不到「放手」：放下，不要一直黏着，也不要剪
			_let_go()
		else:
			_drag(e.position / unit)

## 放下手上的东西，不剪
func _let_go() -> void:
	held = false
	petting = false
	_touch = ""

func _on_cat(p: Vector2) -> bool:
	var r := _cam.affine_inverse() * p
	return Rect2(660, 600, 1100, 1060).has_point(r) or Rect2(740, 1600, 960, 740).has_point(r)

## 拿不拿得到指甲剪：要真的点在它身上。点到猫一定是摸猫，就算指甲剪正好在上面
func _on_clip(p: Vector2) -> bool:
	var q := (p - (tool + Vector2(52, 0))).abs()
	return q.x < 78.0 and q.y < 34.0 and not _on_cat(p)

## 猫的脸和头
func _on_face(p: Vector2) -> bool:
	return Rect2(660, 600, 1100, 1000).has_point(_cam.affine_inverse() * p)

func _down(p: Vector2) -> void:
	finger = p
	_press = p
	_press_t = clock
	_moved = 0.0
	if pose == "end":
		_touch = "end"
	elif _on_clip(p):
		_touch = "tool"
		held = knocked <= 0.0
		if held:
			next = minf(next, randf_range(0.9, 3.0) * (1.0 - 0.12 * (4 - left())))
			_play("res://art/sfx/pick_up.ogg", 0.7)
	elif _on_cat(p):
		_touch = "pet"
		petting = true
	else:
		_touch = "side"

func _drag(p: Vector2) -> void:
	var go := (p - finger).length()
	_moved += go
	finger = p
	if _touch == "side" and _on_cat(p) and _moved > 14.0:
		_touch = "pet"
		petting = true
	if held and pose != "end" and _on_face(p):            # 拿着指甲剪去摸它的脸 → 指甲剪放下，变回摸摸的手
		held = false
		_touch = "pet"
		petting = true
	if petting and _on_cat(p):
		_stroke(go)

## 摸：手指要真的在动，按着不动没有用
func _stroke(go: float) -> void:
	if pose == "end":
		return
	_rub = minf(_rub + go * 0.0012, 0.05)                 # 攒着，每秒最多放松一点点（_cat_mind），乱擦很快也没用

func _up(p: Vector2) -> void:
	var tap := _moved < 10.0 and clock - _press_t < 0.35
	var was := _touch
	_touch = ""
	petting = false
	if held:
		held = false
		_cut()
	elif was == "side" and tap and not _in_hand(p):
		keep()
		closed.emit()
	elif was == "end" and tap and _end_t > 1.0:
		if not once and _again_rect().has_point(p):
			again()
		else:
			closed.emit()

func _in_hand(p: Vector2) -> bool:
	var r := _cam.affine_inverse() * p
	return r.x < 800.0 and r.y > 1880.0 and r.y > 2560.0 - r.x

# ---------------------------------------------------------------- 剪
func _tip(i: int) -> Vector2:
	return _bend(TOES[i], true)

func _way(i: int) -> Vector2:
	return Vector2.DOWN.rotated(LEAN[i])

func _shown(i: int) -> float:
	return claws[i].len * (1.0 - 0.72 * _tuck)

## 刀口现在对到哪一根、离根多远
func _find_aim() -> void:
	aim = -1
	if pose != "hold" or not held:
		return
	var best := NEAR
	for i in 4:
		if claws[i].done:
			continue
		var a := _cam * _tip(i)
		var w := _way(i)
		var d := (tool_v - a)
		var side := absf(d.dot(w.orthogonal()))
		var along := d.dot(w) / _cam.get_scale().x
		if side < best and along > -26.0 and along < _shown(i) + 46.0:
			best = side
			aim = i
			aim_at = along

func scared() -> bool:
	return (fear >= CALM and _open > 0.5) or (act != "" and act_t > 0.28)     # 给人一点反应的时间

func _cut() -> void:
	_find_aim_free()
	if aim < 0:
		return
	snip = 0.22
	_play(DIR + "snip.wav", 0.9)
	var c := claws[aim]
	if aim_at >= _shown(aim):
		aim = -1
		return
	if scared():
		_pull(0.24)
		shock = 0.7
		_tell("seen", 3.2, true)
	elif aim_at < c.quick + 5.0:
		_pull(0.34)
		huff = 1.5
		_tell("deep", 3.2, true)
	else:
		_bits.append({"kind": "tip", "at": _tip(aim) + _way(aim) * aim_at, "len": c.len - aim_at, "wide": _girth(c, aim_at), "v": Vector2(randf_range(-60, 90), -160.0), "t": 0.0, "turn": LEAN[aim], "spin": randf_range(-7, 7)})
		c.len = aim_at
		fear = minf(1.0, fear + 0.20 + 0.04 * (4 - left()))
		if c.len <= _goal(c):
			c.done = true
			c.pop = 1.0
			_play("res://art/sfx/star.ogg", 0.8)
			for k in 5:
				_bits.append({"kind": "star", "at": _tip(aim) + Vector2(randf_range(-70, 70), randf_range(-30, 110)), "t": -k * 0.05, "size": randf_range(14, 26)})
			if left() == 0:
				_finish()
		else:
			_tell("more", 2.2, true)
		if pose != "end":
			keep()
		next = maxf(next, 0.8)
	aim = -1

## 放手那一下 held 已经是 false，所以借一下
func _find_aim_free() -> void:
	held = true
	_find_aim()
	held = false

func _pull(more: float) -> void:
	fear = clampf(maxf(fear, 0.55) + more, 0.0, 1.0)
	pose = "pull"
	_open = 1.0                                           # 吓一跳：眼睛一下子就睁圆，不慢慢张
	pose_t = 0.0
	act = ""
	_mew("kit1")

func _finish() -> void:
	pose = "end"
	pose_t = 0.0
	_end_t = 0.0
	act = ""
	_play("res://art/scoop/snd/done.wav", 0.8)
	keep()                                                # 先存好才说剪完了
	finished.emit()

# ---------------------------------------------------------------- 每一格
func _process(d: float) -> void:
	d = minf(d, 0.05)
	clock += d
	pose_t += d
	huff = maxf(0.0, huff - d * float(pose == "back"))
	shock = maxf(0.0, shock - d)
	snip = maxf(0.0, snip - d)
	knocked = maxf(0.0, knocked - d)
	_say_t -= d
	zoom = lerpf(zoom, (ZOOM if tall > 760.0 else 1.1) if held and pose != "back" else 1.0, 1.0 - exp(-d * 5.0))
	_cam = _camera()
	_cat_mind(d)
	_cat_body(d)
	_move_tool(d)
	for b: Dictionary in _bits:
		b.t += d
		if b.kind == "tip":
			b.v.y += 1500.0 * d
			b.at += b.v * d
			b.turn += b.spin * d
	_bits = _bits.filter(func(b: Dictionary) -> bool: return b.t < (0.9 if b.kind == "tip" else 0.6))
	for c in claws:
		c.pop = maxf(0.0, c.pop - d * 2.5)
	if pose == "end":
		_end_t += d
	var touch := petting and _on_cat(finger)
	hand.live(d, finger - Vector2(0, YardHand.UP * 0.4), touch, huff > 0.0, 1.0)
	var loud := YardSound.loud()
	var purring := (touch and fear < 0.62 and huff <= 0.0) or pose == "end"
	_purr.volume_linear = move_toward(_purr.volume_linear, 0.5 * loud if purring else 0.0, d * 0.7)
	if _purr.volume_linear > 0.0 and not _purr.playing:
		_purr.play()
	elif _purr.volume_linear <= 0.0 and _purr.playing:
		_purr.stop()
	_show_face(d)
	queue_redraw()
	behind.queue_redraw()
	over.queue_redraw()

## 它在想什么：什么时候放松、什么时候捣蛋
func _cat_mind(d: float) -> void:
	var far := 1.0 - float(held)
	var was := fear
	var ease_off := minf(_rub, d * (0.14 if pose != "hold" else 0.27))
	_rub -= ease_off
	fear = maxf(0.0, fear - ease_off)
	if was >= CALM and fear < CALM and pose == "hold":
		next = randf_range(2.6, 4.0)
		_tell("calm", 5.0)
	if pose == "pull" and pose_t > 0.3:
		pose = "back"
		pose_t = 0.0
	elif pose == "back":
		if huff <= 0.0:
			fear = maxf(0.0, fear - d * 0.05)
		if pose_t > 2.0 and huff <= 0.0 and (fear < 0.6 or pose_t > 7.0):
			pose = "give"
			pose_t = 0.0
	elif pose == "give" and pose_t > 0.85:
		pose = "hold"
		pose_t = 0.0
		next = randf_range(2.4, 3.6)
		_tell("back", 2.0)
	if pose != "hold":
		return
	if act != "":
		act_t += d
		if act == "flick" and act_t > 0.45 and act_t - d <= 0.45 and held and (tool_v - _cam * Vector2(965, 2200)).length() < 90.0:
			held = false                                   # 拨开：指甲剪飞回原位
			_touch = ""
			knocked = 0.6
			tool += Vector2(40, 20)
			_play("res://art/scoop/snd/whoosh.wav", 1.0)
		if act_t > act_len:
			act = ""
			next = randf_range(2.0, 4.2) * (1.0 - 0.13 * (4 - left()))
		return
	if fear >= CALM:
		fear = maxf(0.42, fear - d * 0.02 * far)          # 不理它也会慢慢放松，只是很慢
		if fear < CALM:
			_tell("calm", 5.0)
		return
	var close := held and (tool_v - _cam * Vector2(965, 2230)).length() < 80.0
	fear = minf(1.0, fear + d * (0.045 + 0.012 * (4 - left())) * float(close))
	if petting:
		next = maxf(next, 0.6)
		return
	next -= d * (1.0 if held else 0.45)
	if next <= 0.0:
		var many: Array = ["peek", "hide", "wiggle"] if left() == 4 or not held else ["peek", "hide", "hide", "wiggle", "wiggle", "flick", "flick"]
		start(many.pick_random())

func start(what: String) -> void:
	act = what
	act_t = 0.0
	act_len = {"peek": 1.5, "hide": 2.2, "wiggle": 2.1, "flick": 1.5}[what]
	fear = minf(CALM - 0.01, fear + 0.05)
	_twitch = 0.0
	if held:                                             # 动手前先小声「喵」一声，第一次加一句字幕
		_play("res://art/sfx/%s.ogg" % YardSound.MEOW.kit0.pick_random(), YardSound.MEOW_LOUD * 0.45, 1.12)
		_talk = 0.5
		_tell("look", 2.4)

## 每个捣蛋都先睁眼、抖耳朵 0.45 秒才动手，看得出来要停手
func _cat_body(d: float) -> void:
	var open := 1.0
	var smile := -1.0
	var ear := Vector2(0.22, 0.22) * clampf(fear * 1.3, 0.0, 1.0)
	var look := Vector2(-34, 30)
	var arm := Vector2.ZERO
	var tuck := 0.0
	var head := 0.0
	var to := Vector2.ZERO
	var fast := 9.0
	var going := act_t - 0.45
	if tool_v != Vector2.ZERO and (held or fear >= CALM):
		look = ((_cam.affine_inverse() * tool_v) - Vector2(1206, 1370)).limit_length(420.0) * Vector2(0.09, 0.075)
	if pose == "hold" and act == "" and fear < CALM:
		open = 0.0
		smile = 1.0
		ear = Vector2.ZERO
		look = Vector2.ZERO
		fast = 6.0
	elif act != "":
		fast = 16.0
		smile = -1.0                                      # 耳朵往两边压、嘴角往下：看得出来要停手
		ear = Vector2(0.52, 0.52)
		if going > 0.0:
			match act:
				"hide":
					tuck = 1.0
					arm = Vector2(0, -14)
				"wiggle":
					var k := sin(minf(going / (act_len - 0.45), 1.0) * PI)
					arm = Vector2(sin(going * 11.0) * 66.0, -absf(cos(going * 11.0)) * 30.0) * k
					head = sin(going * 11.0 + 0.6) * 0.02 * k
				"flick":
					arm = Vector2(66, -120) * pow(sin(clampf(going / 0.42, 0.0, 1.0) * PI), 0.8) + Vector2(-20, 14) * sin(clampf((going - 0.42) / 0.3, 0.0, 1.0) * PI)
	if pose in ["pull", "back", "give"]:
		ear = Vector2(0.54, 0.54) if huff > 0.0 else Vector2(0.36, 0.36)
		look = Vector2(58, -20) if huff > 0.0 or fear > 0.7 else Vector2(10, 6)
		smile = -1.0
		head = 0.035 if huff > 0.0 else 0.012
		to = Vector2(-14, 4)
		if huff > 0.0:
			head += sin(clock * 34.0) * 0.004
	if pose == "pull":
		fast = 24.0
	if pose == "end":
		open = 0.0
		smile = 1.0
		ear = Vector2.ZERO
		look = Vector2.ZERO
		head = sin(_end_t * 3.0) * 0.03
	elif petting and _on_cat(finger) and huff <= 0.0:       # 往手那边蹭
		var r := _cam.affine_inverse() * finger
		head = clampf((r.x - 1206.0) / 500.0, -1.0, 1.0) * 0.045 + sin(clock * 5.0) * 0.008
		to = Vector2(clampf(r.x - 1206.0, -300.0, 300.0) * 0.05, clampf(1200.0 - r.y, -200.0, 300.0) * -0.03)
		ear += Vector2(0.05, 0.05)
		if fear < 0.66:
			open = 0.0
			smile = 1.0
			look = Vector2.ZERO
	# 眨眼、耳朵抖
	_blink -= d
	if _blink < -BLINK or _open < 0.8 or shock > 0.0 or act != "":
		_blink = randf_range(2.2, 4.8)
	_twitch -= d
	if _twitch < -0.35:
		_twitch = randf_range(2.5, 6.0)
	if _twitch < 0.0:
		ear.y += sin(_twitch * 36.0) * 0.12
	var k := 1.0 - exp(-d * fast)
	_open = lerpf(_open, open, 1.0 - exp(-d * maxf(fast, 14.0)))
	_smile = lerpf(_smile, smile, k)
	_ear = _ear.lerp(ear, 1.0 - exp(-d * 18.0))
	_look = _look.lerp(look, k)
	_head = lerpf(_head, head, 1.0 - exp(-d * 9.0))
	_head_to = _head_to.lerp(to, 1.0 - exp(-d * 8.0))
	_tuck = lerpf(_tuck, tuck, 1.0 - exp(-d * 14.0))
	# 前脚和你的手
	var hand_to := Vector2.ZERO
	match pose:
		"pull":
			_arm = UP_PAW * ease(clampf(pose_t / 0.14, 0.0, 1.0), 0.5)
			hand_to = Vector2(-300, 380)
			_tuck = lerpf(_tuck, 0.55, 1.0 - exp(-d * 20.0))
		"back":
			hand_to = Vector2(-900, 1000)              # 你的手整只收走，空手停在旁边很像一只脚
			_arm = UP_PAW + Vector2(sin(clock * 30.0) * 2.5 * float(huff > 0.0), sin(clock * 2.1 + 0.8) * 8.0)
			_tuck = lerpf(_tuck, 0.55, 1.0 - exp(-d * 20.0))
		"give":
			hand_to = Vector2.ZERO
			_arm = UP_PAW * (1.0 - smoothstep(0.0, 1.0, clampf((pose_t - 0.35) / 0.45, 0.0, 1.0)))
		_:
			_arm = arm if act in ["wiggle", "flick"] else _arm.lerp(arm, 1.0 - exp(-d * 12.0))
			hand_to = _arm * 0.55
	_hand_at = hand_to if act in ["wiggle", "flick"] else _hand_at.lerp(hand_to, 1.0 - exp(-d * (15.0 if pose in ["pull", "back"] else 7.0)))

func _move_tool(d: float) -> void:
	var to := _rest()
	var turn := -1.55
	if held:
		to = finger + UP
		turn = TURN
	tool = tool.lerp(to, 1.0 - exp(-d * (24.0 if held else 9.0)))
	tool_v = tool
	tool_a = lerpf(tool_a, turn + knocked * 7.0, 1.0 - exp(-d * 11.0))
	_find_aim()
	if aim >= 0:                                          # 左右帮忙吸过去一点，前后要自己对
		var a := _cam * _tip(aim)
		var n := _way(aim).orthogonal()
		tool_v -= n * (tool - a).dot(n) * 0.8

# ---------------------------------------------------------------- 画
func _mesh(n: String, arm: bool, on: Node2D) -> void:
	var g: Dictionary = _grid[n]
	var p := PackedVector2Array()
	p.resize(g.p.size())
	for i in g.p.size():
		p[i] = _bend(g.p[i], arm)
	RenderingServer.canvas_item_add_triangle_array(on.get_canvas_item(), g.ix, p, PackedColorArray([Color.WHITE]), g.uv, PackedInt32Array(), PackedFloat32Array(), _tex[n].get_rid())

func _flat(n: String, off: Vector2) -> void:
	var r := _rect(n)
	r.position += off
	draw_texture_rect(_tex[n], r, false)

func _draw_behind() -> void:
	var s := maxf(wide / 390.0, tall / 844.0)
	var big := Vector2(488, 898) * s * lerpf(1.0, 1.10, (zoom - 1.0) / (ZOOM - 1.0))
	behind.draw_texture_rect(_tex.bg, Rect2(Vector2(wide / 2.0, tall * 0.42) - big * Vector2(0.5, 0.42), big), false, _far)
	behind.draw_rect(Rect2(0, 0, wide, tall), _fog)
	behind.draw_set_transform_matrix(_cam)
	for k in 5:
		var p := PackedVector2Array()
		for i in 40:
			p.append(Vector2(1210, 2345) + Vector2.from_angle(TAU * i / 40.0) * Vector2(520, 60) * (1.0 - 0.09 * k))
		behind.draw_colored_polygon(p, Color(0.56, 0.63, 0.37, 0.10))
	_mesh("body", false, behind)

## 把现在的心情交给 CatFace。嘴只有在「喵」的时候张开，跟声音一起
func _show_face(d: float) -> void:
	_talk = maxf(0.0, _talk - d)
	_joy = lerpf(_joy, 1.0 if pose == "end" or (petting and _smile > 0.4) else 0.0, 1.0 - exp(-d * 9.0))
	var shut := 0.0
	if _blink < 0.0:                                       # 眨眼：闭得快、停一下、开得慢一点
		var t := -_blink / BLINK
		shut = smoothstep(0.0, 0.32, t) * (1.0 - smoothstep(0.48, 1.0, t))
	var mad := clampf(huff, 0.0, 1.0)
	# 半闭是「累」的眼神，眨眼、睁眼时停在那里会像在瞪人：直接跳过去，只留闭着和快睁开
	var seen := _open * (1.0 - shut)
	seen = seen * 0.12 if seen < 0.45 else lerpf(0.86, 1.0, (seen - 0.45) / 0.55)
	face.open = seen * (1.0 + 0.12 * clampf(shock * 2.0, 0.0, 1.0) + 0.05 * float(act != ""))
	face.joy = _joy
	face.look = _look * 0.28
	face.worry = clampf(-_smile, 0.0, 1.0) * (1.0 - _joy)
	var say := sin(PI * pow(clampf(_talk / 0.5, 0.0, 1.0), 0.7))
	face.oh = say if act != "" else 0.0                    # 要捣蛋前小声一下：小圆嘴，张大了会像开心地叫
	face.meow = say if act == "" else 0.0
	face.brave = 0.7 * mad
	face.puff = move_toward(face.puff, 0.9 * mad, d * 5.0)
	face.blush = 0.6 + 0.4 * mad
	var k := FACE_WIDE / CatFace.D
	var mid := _bend(FACE)
	face.transform = _cam * Transform2D(_head, Vector2.ONE * k, 0.0, mid + _look * 0.5) * Transform2D(0.0, Vector2(0, -CatFace.EYE_Y))

func _draw() -> void:
	draw_set_transform_matrix(_cam)
	_flat("hand", _hand_at)
	_mesh("arm", true, self)
	if held or snip > 0.0:
		_clip("clip_b")
		draw_set_transform_matrix(_cam)
	for i in 4:
		_nail(i)
	_flat("thumb", _hand_at)
	draw_set_transform_matrix(Transform2D())
	if not (held or snip > 0.0):
		_clip("clip_b")
	_clip("clip_f")
	draw_set_transform_matrix(_cam)
	for b in _bits:
		if b.kind == "tip":
			draw_set_transform_matrix(_cam * Transform2D(b.turn, b.at))
			var a := clampf((0.9 - b.t) * 4.0, 0.0, 1.0)
			var w: float = b.wide
			draw_colored_polygon(PackedVector2Array([Vector2(-w, 0), Vector2(w, 0), Vector2(w * 0.25, b.len), Vector2(-w * 0.1, b.len)]), Color(1, 0.99, 0.95, a))
			draw_polyline(PackedVector2Array([Vector2(-w, 0), Vector2(w, 0), Vector2(w * 0.25, b.len), Vector2(-w * 0.1, b.len), Vector2(-w, 0)]), Color(0.72, 0.54, 0.38, a), 4.5, true)
		elif b.t > 0.0:
			draw_set_transform_matrix(_cam)
			_star(b.at, b.size * sin(b.t / 0.6 * PI))
	draw_set_transform_matrix(Transform2D())

func _oval(c: Vector2, r: Vector2, col: Color, rings := 1) -> void:
	for k in rings:
		var p := PackedVector2Array()
		for i in 40:
			p.append(c + Vector2.from_angle(TAU * i / 40.0) * r * (1.0 - 0.09 * k))
		draw_colored_polygon(p, col)

func _star(c: Vector2, r: float) -> void:
	if r < 1.0:
		return
	var p := PackedVector2Array()
	for i in 32:
		var t := TAU * i / 32.0
		p.append(c + Vector2(signf(cos(t)) * pow(absf(cos(t)), 3.0), signf(sin(t)) * pow(absf(sin(t)), 3.0)) * r * 1.6)
	draw_colored_polygon(p, Color("fff6cf"))
	p.append(p[0])
	draw_polyline(p, Color("e2b96f"), 4.0, true)

## 指甲在离根 y 的地方多宽（一半）
func _girth(c: Dictionary, y: float) -> float:
	return 23.0 * (1.0 - pow(clampf(y / (c.quick + 74.0), 0.0, 1.0), 2.3) * 0.9)

## 指甲是弯钩，往脚掌中间弯
func _hook(i: int) -> float:
	return 24.0 if i < 2 else -24.0

func _nail(i: int) -> void:
	var c := claws[i]
	var l := _shown(i)
	var full: float = c.quick + 74.0
	var slide: float = c.len - l
	draw_set_transform_matrix(_cam * Transform2D(LEAN[i], _tip(i)))
	if aim == i and held and not scared() and aim_at < l:      # 对得刚好就淡淡发亮
		var good: bool = aim_at >= c.quick + 5.0
		_oval(Vector2(0, clampf(aim_at, 0.0, l)), Vector2(52, 40), Color(1, 0.95, 0.66, 0.22) if good else Color(0.98, 0.62, 0.56, 0.16), 4)
	var a := PackedVector2Array()
	var b := PackedVector2Array()
	var n := 26
	var blunt := 13.0 if c.done or c.len < full - 18.0 else 5.0      # 剪过的那一头是圆圆平平的
	for k in n + 1:
		var y := lerpf(-10.0, l, 1.0 - pow(1.0 - float(k) / n, 1.8))      # 尖那头点密一点才圆
		var w := _girth(c, maxf(y + slide, 0.0))
		if y < 6.0:
			w *= sqrt(clampf((y + 13.0) / 19.0, 0.05, 1.0))
		if l - y < blunt:
			w *= sqrt(clampf(1.0 - pow(1.0 - (l - y) / blunt, 2.0), 0.0, 1.0)) * 0.94 + 0.06
		var curve := pow(maxf(y + slide, 0.0) / full, 2.0) * _hook(i)
		a.append(Vector2(curve - w, y))
		b.append(Vector2(curve + w, y))
	var p := a.duplicate()
	var back := b.duplicate()
	back.reverse()
	p.append_array(back)
	var fill := PackedColorArray()
	var ink := PackedColorArray()
	for q in p:
		var v := smoothstep(-9.0, 12.0, q.y)                # 根淡进毛里
		fill.append(Color(Color("fffdf6").lerp(Color("ece4d6"), clampf((q.x + 6.0) / 30.0, 0.0, 1.0)), v))
		ink.append(Color(0.70, 0.52, 0.36, v))
	draw_polygon(p, fill)
	var pink: float = minf(c.quick * 0.9, l - 12.0) - slide * 0.6
	if pink > 6.0:
		var q := PackedVector2Array()
		var qc := PackedColorArray()
		for k in 18:
			var t := TAU * k / 18.0
			var v := Vector2(sin(t) * 9.0, pink * 0.5 - cos(t) * pink * 0.5)
			q.append(v)
			qc.append(Color(0.97, 0.66, 0.63, 0.9 * smoothstep(-6.0, 16.0, v.y)))
		draw_polygon(q, qc)
	p.append(p[0])
	ink.append(ink[0])
	draw_polyline_colors(p, ink, 4.8, true)
	if c.pop > 0.0:
		_star(Vector2(26, l * 0.6), 26.0 * sin(c.pop * PI))
	draw_set_transform_matrix(_cam)

func _clip(n: String) -> void:
	var m := 1.0 if n == "clip_f" else -1.0
	var shut := 0.0
	if snip > 0.0:
		shut = sin(clampf(snip / 0.22, 0.0, 1.0) * PI) * 0.17
	elif held:
		shut = -0.07 if aim >= 0 else -0.03
	var big := 1.1 * lerpf(1.0, 1.15, (zoom - 1.0) / (ZOOM - 1.0))
	var t := Transform2D(tool_a, Vector2.ONE * big, 0.0, tool_v)
	draw_set_transform_matrix(t * Transform2D(0.0, Vector2(0, 36)) * Transform2D(-m * shut, Vector2.ZERO) * Transform2D(0.0, Vector2(0, -36)))
	draw_texture_rect(_tex[n], Rect2(-50, -26, 100, 160), false)
	draw_set_transform_matrix(Transform2D())

# ---------------------------------------------------------------- 上面的字和肉垫
func _tell(k: String, t: float, always := false) -> void:
	if _said.has(k) and not always:
		return
	_said[k] = true
	_say = SAY[k]
	_say_t = t

func _pill(r: Rect2, a := 1.0) -> void:
	var b := StyleBoxFlat.new()
	b.bg_color = Color(1, 0.98, 0.94, a)
	b.border_color = Color(0.78, 0.55, 0.38, a)
	b.set_border_width_all(2)
	b.set_corner_radius_all(int(r.size.y / 2.0))
	b.corner_detail = 12
	over.draw_style_box(b, r)

func _again_rect() -> Rect2:
	return Rect2(wide / 2.0 - 62.0, tall - 92.0 - floor_, 124, 44)

func _draw_over() -> void:
	var seen := clampf(1.0 - (zoom - 1.0) * 14.0, 0.0, 1.0)          # 推近时收起来，不要盖着它的头
	var y := maxf(54.0, roof)
	_pill(Rect2(wide / 2.0 - 66.0, y, 132, 38), 0.94 * seen)
	for i in 4:
		var c := Vector2(wide / 2.0 - 45.0 + i * 30.0, y + 19.0)
		var r: Vector2 = Vector2(8.5, 10.5) * (1.0 + 0.3 * claws[i].pop)
		var p := PackedVector2Array()
		for k in 28:
			p.append(c + Vector2.from_angle(TAU * k / 28.0) * r)
		over.draw_colored_polygon(p, Color(Color("f9b3a6") if claws[i].done else Color("fff3e2"), seen))
		p.append(p[0])
		over.draw_polyline(p, Color(Color("c98a58"), seen), 1.7, true)
	if pose == "end" and _end_t > 0.9:
		var a := clampf((_end_t - 0.9) * 3.0, 0.0, 1.0)
		_pill(_again_rect(), a)
		ScoopKit.text(over, "好了" if once else "再剪一次", _again_rect().get_center(), 18, Color(ScoopKit.INK, a), true)
	elif _say_t > 0.0 and pose != "end" and (not held or _say == SAY.look):
		var a := clampf(_say_t * 3.0, 0.0, 1.0)
		var w := ScoopKit.text_w(_say, 16) + 38.0
		_pill(Rect2(wide / 2.0 - w / 2.0, tall - 62.0 - floor_, w, 36), a * 0.95)
		ScoopKit.text(over, _say, Vector2(wide / 2.0, tall - 44.0 - floor_), 16, Color(ScoopKit.INK, a), true)

# ---------------------------------------------------------------- 声音
func _play(f: String, v: float, pitch := 1.0) -> void:
	var l := YardSound.loud() * v * (1.0 if "/meow_" in f or "/kitten_" in f else YardSound.BOOST)          # 跟庭院的音效一样大声
	if l <= 0.0:
		return
	if not _snd.has(f):
		_snd[f] = AudioStreamPlayer.new()
		_snd[f].stream = load(f)
		add_child(_snd[f])
	_snd[f].volume_linear = l
	_snd[f].pitch_scale = pitch * randf_range(0.97, 1.03)
	_snd[f].play()

func _mew(k: String) -> void:
	_play("res://art/sfx/%s.ogg" % YardSound.MEOW[k].pick_random(), YardSound.MEOW_LOUD, 1.06)
	_talk = 0.5
