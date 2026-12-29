class_name ScoopLayer
extends Node2D
## 铲屎：盖在庭院上的一层，镜头拉近后玩，玩完拉回去。
##   铲：手指带着铲子划过便便 → 便便跳上铲子 → 往上甩进桶（甩歪掉在地上，再捡就好，没有惩罚）
##   一次只清一个地方：盆里（"box"）或草坪上（"lawn"）；盆里的尿团跟便便一样铲
##   清理：全部铲完做一次。草坪用花洒浇干净；猫砂盆用小木耙抹平，再补一点新沙
## 用法（见 yard_demo.gd）：
##   layer.base = 庭院「点 → 萤幕」的转换；layer.open(spot, size, 哪里)，spot/size = 这个近景（430x932）放在庭院的哪里、多大
##   每一格 layer.view = 庭院镜头该用的转换（跟着它拉近，两边才对得上）；结束时发 done
##   摸猫：铲子、花洒是空的，手靠近旁边的猫就变成摸猫的小手，离开就变回来（pet，规则全部照 yard_pet.gd）
##   手里的东西浮在手指上面，不会被手指盖住
## 离得远的空地方短短点一下 = 先不铲了，回庭院：铲好的和金币都算，没铲完、没洗完的留到下次。
## 铲的时候手指全部由这一层收，庭院不会跟着滑。

signal done

const FLOAT := {"scoop": 74.0, "can": 58.0}        # 铲子、水落下来的地方，比手指高多少
const CAN := Rect2(0, -140, 165, 170)              # 花洒从 tool 算占多大（壶嘴在左边的时候）
const POUR_IN := Vector2(62, 46)                   # 离脏的地方多近才倒水；倒着的时候要离开 POUR_OUT 才停，边上不会一直开开关关
const POUR_OUT := Vector2(80, 60)
const PET_WAIT := 0.1                              # 手经过猫这么久才变，扫过去不算
const PET_OUT := 110.0                             # 离开猫多远才变回铲子（猫图的像素）
const BOOST := 1.4                                 # 音效多大声，跟 yard_sound.gd 一样（样片没有打包那个档）
const PAIL := Vector2(356, 398)
const MOUTH := Vector2(356, 324)
const AREA := Rect2(86, 506, 258, 204)            # 草坪上便便的位置（u、v 0 到 1）落在这里；盆里的看 SAND
const SAND: Array[Vector2] = [Vector2(92, 572), Vector2(246, 0), Vector2(20, 132)]      # 盆里的便便：左后角、后面多宽、左边往前（前面窄一点，盆边是斜的）
const SAND_EDGE: Array[Vector2] = [Vector2(56, 562), Vector2(108, 532), Vector2(322, 532), Vector2(374, 562), Vector2(386, 660), Vector2(342, 738), Vector2(88, 738), Vector2(44, 660)]
const GRAIN := [Color("f4ecdd"), Color("e2d2b8"), Color("e3e8bf"), Color("f3cfc4"), Color("e6f1f3")]
const GROOVE := [Color("cbbda8"), Color("c4ab86"), Color("b7c188"), Color("e0ab9e"), Color("a9c8cd")]

var base := Transform2D.IDENTITY
var view := Transform2D.IDENTITY
var spot := Vector2.ZERO
var size := 0.25
var zoom := 0.0
var state := ""                       # in, scoop, turn（换工具）, clean, sand, end, out
var clock := 0.0
var real := 0.0                       # 没有截短的时间，算甩的速度用
var since := 0.0                      # 这个 state 开始多久
var box := 0                          # 清草坪时是 0
var litter := 0
var poops: Array[Dictionary] = []     # {p, kind, dug, st: ground/hop/held/fly/roll/gone, t, d: 存档那一坨}
var stains: Array[Dictionary] = []    # {p, a, was}
var held: Array[Dictionary] = []
var bits: Array[Dictionary] = []      # 沙粒、水、小草、星星
var pops: Array[Dictionary] = []      # 飞去右上角的金币和惊喜
var marks: Array = []                 # 耙过的痕
var tag := {}                         # 正在铲的那坨的小牌子
var gain := 0
var green := 0.0                      # 草坪变回绿色多少
var shown := 0.0                      # 左上角的金币数字，慢慢加上去
var tool := Vector2(330, 960)
var tool_v := Vector2.ZERO
var tool_in := 0.0
var lean := 0.0
var finger := Vector2.ZERO
var down := false
var near := false                     # 铲子已经跟上手指
var place_ := "box"                   # 这次清哪里
var tap_at := Vector2.INF             # 手指按下去的地方；滑开了就不算点一下
var tap_t := 0                        # 几时按的（毫秒）
var drag_t := 0                       # 上次拖完放手是几时（毫秒）
var pour := 0.0                       # 花洒倾斜多少，1 = 正在倒
var face := 1.0                       # 花洒的壶嘴：1 在左边，-1 在右边（靠右边的时候翻过来，整个才看得到）
var _face := 1.0
var tip := 0.0                        # 画出来斜多少：斜下去快，收回来慢，经过两块脏印中间不会一直摇
var pet: Node2D                       # YardPet；样片没有庭院，是空的
var petting := false                  # 手现在是摸猫的手
var pet_t := 0.0
var tool_a := 1.0
var trail: Array = []                 # 最近的手指位置，算甩的速度
var inside: Array = []                   # 桶里有什么 [图, 多大]，越丢越满
var pail_hit := 0.0
var drip := 0.0
var step_snd := 0.0
var top := 66.0                       # 金币牌子的高度：避开刘海，画面矮的时候跟着往下
var told := {}                        # 提示教过了没
var hint := ""
var hint_a := 0.0
var lifted := 0                       # 这次铲起几坨，算哪一坨留脏印
var stats := {"scoop": 0.0, "clean": 0.0}

var _under := Node2D.new()
var _over := Node2D.new()
var _ui := Node2D.new()
var _cat := CurveCat.new()
var _player: CatPlayer
var _watch := Watch.new()
var _meow: MeowAction
signal mew(n: String)
var _said := 0                            # 叫到第几声
var _snd := {}

## 猫坐着看铲子：眼睛跟着走，头轻轻跟一点
class Watch extends CatAction:
	var eye := Vector2.ZERO
	var perk := 0.0
	func _init() -> void:
		from = "sit"
		to = "sit"
		length = 2.0
		loop = true
	func apply(o: Dictionary, _t: float, _d: float) -> void:
		o.look = eye
		o.head_rot = eye.y * 0.006
		o.ears = -0.05 * perk

func _ready() -> void:
	for n: Node2D in [_under, _cat, _over, _ui]:
		add_child(n)
	_ui.top_level = true
	_ui.z_index = 10
	_under.draw.connect(_draw_under)
	_over.draw.connect(_draw_over)
	_ui.draw.connect(_draw_ui)
	_player = CatPlayer.new(_cat)
	_player.without = YardCat.later(_cat.garden)
	_player.act = _watch
	for n in ["dig0", "dig1", "dig2", "pop", "whoosh", "plop", "coin", "find", "done", "water0", "water1", "water2", "tap", "sprinkle"]:
		var a := AudioStreamPlayer.new()
		a.stream = load("res://art/scoop/snd/%s.wav" % n)
		a.max_polyphony = 3
		add_child(a)
		_snd[n] = a
	for n: CanvasItem in [_under, _over, _ui]:
		n.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	visible = false
	set_process(false)

## 盆边坐的是小猫还是中猫
func dress(big: bool) -> void:
	if _player != null:
		_player.clear()
		remove_child(_cat)
		_cat.queue_free()
		_cat = CurveCat.new()
	_cat.art = YardCat.art(big)
	_cat.garden = not big
	if _player != null:
		add_child(_cat)
		move_child(_cat, _under.get_index() + 1)
		_player = CatPlayer.new(_cat)
		_player.without = YardCat.later(_cat.garden)
		_player.act = _watch

func play(n: String, pitch := 1.0) -> void:
	if not _snd.has(n):
		return
	var v: Variant = GameSave.d.get("sfx", 1.0)          # 庭院的「音效大小」
	_snd[n].volume_linear = BOOST * (clampf(v, 0.0, 1.0) if v is float or v is int else 1.0)
	if _snd[n].volume_linear <= 0.0:
		return
	_snd[n].pitch_scale = pitch * randf_range(0.95, 1.06)
	_snd[n].play()

func open(at: Vector2, k: float, place := "") -> void:
	spot = at
	size = k
	if place == "":
		place = "box" if int(GameSave.d.own.box) > 0 else "lawn"
	place_ = place
	box = int(GameSave.d.own.box) if place == "box" else 0
	litter = int(GameSave.d.own.litter) if box > 0 else 0
	poops.clear()
	stains.clear()
	held.clear()
	bits.clear()
	pops.clear()
	marks.clear()
	inside.clear()
	tag = {}
	gain = 0
	lifted = 0
	green = 0.0
	shown = GameSave.d.coins
	for e: Dictionary in GameSave.d.poop.list.filter(func(q: Dictionary) -> bool: return q.where == place):
		poops.append({"p": where(e), "kind": int(e.kind), "dug": 0.0, "st": "ground", "t": 0.0, "d": e, "from": Vector2.ZERO, "to": Vector2.ZERO, "wob": 0.0})
	for q: Array in GameSave.left(place):                   # 上次没洗完的
		stains.append({"p": inside_of(place, Vector2(q[0], q[1])), "a": float(q[2]), "was": 1.0})
	YardCat.fit(_cat, 0.3, Vector2(138 if _cat.art == CurveArt else 48, 410 if box == 0 else 452) - Vector2(75, 885) * 0.3)          # 小猫坐着时身体比较靠前，往左挪回影子上
	visible = true
	set_process(true)
	tool = Vector2(330, 980)
	tool_in = 0.0
	pour = 0.0
	petting = false
	pet_t = 0.0
	tool_a = 1.0
	hint = ""
	_go("in")
	_player.act = _watch
	_step_cat(0.0)

## 这一坨是哪张图。湿了结块的尿团跟着猫砂变颜色
static func pic(e: Dictionary) -> String:
	return "clump%d" % int(GameSave.d.own.litter) if e.what == "pee" else "poop%d" % int(e.kind)

## 画多大：小猫的小，大猫的大（我说的，12-30）。只是样子，好不好铲、几个金币都一样
static func big(e: Dictionary) -> float:
	return 0.68 if e.get("small", false) else 1.1

static func where(e: Dictionary) -> Vector2:
	if e.get("where", "") != "box":
		return AREA.position + Vector2(e.u, e.v) * AREA.size
	return SAND[0] + SAND[1] * lerpf(e.u, lerpf(SAND[2].x, SAND[1].x - SAND[2].x, e.u) / SAND[1].x, e.v) + Vector2(0, SAND[2].y * e.v)

## 便便和脏印不能超出这一块。旧存档的脏印照旧盆记的，换了盆要收进新的沙里
static func inside_of(place: String, p: Vector2) -> Vector2:
	if place != "box":
		return p
	var v := clampf((p.y - SAND[0].y) / SAND[2].y, 0.0, 1.0)
	return Vector2(clampf(p.x, SAND[0].x + SAND[2].x * v, SAND[0].x + SAND[1].x - SAND[2].x * v), SAND[0].y + SAND[2].y * v)

func _go(s: String) -> void:
	state = s
	since = 0.0

# ---------------------------------------------------------------- 手指
func _input(e: InputEvent) -> void:
	if state == "":
		return
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		get_viewport().set_input_as_handled()
		var p: Vector2 = base.affine_inverse() * e.position
		if e.pressed:
			down = true
			near = false
			finger = p
			_turn_can()
			trail = [[real, p]]
			tap_at = p
			tap_t = Time.get_ticks_msec()
			if _may_pet() and pet.over(e.position):
				_pet_on()
			if state == "end" and since > 0.5:
				_go("out")
		elif down:
			finger = p
			trail.append([real, p])
			down = false
			var now := Time.get_ticks_msec()
			var short := tap_at.distance_to(p) < 12.0 and now - tap_t < 450
			if petting:
				_pet_off()
			elif short and now - drag_t > 700 and _can_leave() and _beside(p):          # 刚拖完又碰到一下，不算要走
				_leave()
			elif state == "scoop":
				_flick()
			if not short:
				drag_t = now
	elif e is InputEventMouseMotion:
		get_viewport().set_input_as_handled()
		if down:
			finger = base.affine_inverse() * e.position
			if finger.distance_to(tap_at) > 12.0:
				tap_at = Vector2.INF
			if petting:
				pet.move(e.position)
			trail.append([real, finger])
			if trail.size() > 24:
				trail.pop_front()
	elif e is InputEventScreenTouch or e is InputEventScreenDrag:
		get_viewport().set_input_as_handled()        # 庭院不要跟着滑（手指会同时变成滑鼠事件）

## 旁边空的地方：离要清的那一块、桶、猫、手里的东西都有一段距离，手指偏一点不会不小心退出
func _beside(p: Vector2) -> bool:
	var work := AREA.grow(60.0) if box == 0 else Rect2(4, 520, 422, 300)
	return not work.has_point(p) and not Rect2(PAIL + Vector2(-52, -112), Vector2(104, 124)).has_point(p) and not _cat.hit(_cat.transform.affine_inverse() * p, 40.0) and not _hold().has_point(p)

## 手里的东西连下面手指的位置，外面再留一圈
func _hold() -> Rect2:
	var r := Rect2(tool + Vector2(-42, -36), Vector2(84, 160))
	if state == "clean" and box == 0:
		r = Rect2(tool + CAN.position - Vector2(0.0 if face > 0.0 else CAN.size.x, 0), CAN.size + Vector2(0, FLOAT.can))
	return r.grow(36.0)

## 画面左右看得到哪里到哪里（近景的点）。很窄的手机两边会切掉一点
func _sides() -> Vector2:
	var k := base.get_scale().x
	return Vector2(maxf(0.0, -base.origin.x / k), minf(430.0, (get_viewport_rect().size.x - base.origin.x) / k))

# ---------------------------------------------------------------- 摸猫
## 手是空的才摸得到：铲子上有便便、花洒正在倒水都不行
func _may_pet() -> bool:
	return pet != null and state in ["scoop", "clean"] and held.is_empty() and pour < 0.1 and pet.welcome() and _player.act != _meow

func _pet_on() -> void:
	petting = true
	near = false
	_player.queue.clear()
	pet.press(base * finger)

func _pet_off() -> void:
	petting = false
	pet_t = 0.0
	pet.release()
	if pet.petting():
		_player.queue.clear()
		_player.play("sit")
	near = false
	if down:                                           # 还按着：铲子从手指上面冒出来
		tool = _want()
	else:                                              # 放开了：铲子回到旁边，不挡着猫
		tool = _rest()
	tool_v = Vector2.ZERO

func _pet(dt: float) -> void:
	if pet == null:
		return
	if petting:
		if not down or not state in ["scoop", "turn", "clean"] or not pet.over(base * finger, PET_OUT):
			_pet_off()
		elif not pet.petting() and _watch.eye.length() < 0.8:       # 眼睛先看回来，才接得上摸的动作
			pet.play_pet()
	else:
		pet_t = pet_t + dt if down and _may_pet() and pet.over(base * finger) else 0.0
		if pet_t > PET_WAIT:
			_pet_on()
	if _player.now == "sit" and _player.queue.is_empty() and _player.act != _watch and _player.act != _meow:      # 摸完坐好，再看着铲子
		_watch.eye = Vector2.ZERO
		_player.act = _watch
		_player.t = 0.0
	pet.live(dt)
	tool_a = move_toward(tool_a, 0.0 if petting else 1.0, dt * 9.0)

## 洗完的那一刻不能退，会漏算「清干净」
func _can_leave() -> bool:
	return state == "scoop" or state == "clean" and stains.any(func(s: Dictionary) -> bool: return s.a > 0.0)

## 先不铲了，回庭院
func _leave() -> void:
	for q in poops:
		if q.st == "fly":                              # 正飞向桶的：算进桶了
			_in_pail(q)
		elif q.st in ["hop", "held"]:                  # 铲子上的：掉回原来的地方
			q.st = "roll"
			q.t = 0.0
			q.from = q.p
			q.to = where(q.d)
	held.clear()
	_keep()
	play("tap")
	_go("out")

## 没洗完的脏印记进存档。那一坨还在原地的不用记，下次铲起来会再有
func _keep() -> void:
	var rest: Array = GameSave.d.poop.list
	var l := stains.filter(func(s: Dictionary) -> bool: return s.a > 0.0 and not rest.any(func(e: Dictionary) -> bool: return s.has("d") and is_same(e, s.d)))
	GameSave.leave(place_, l.map(func(s: Dictionary) -> Array: return [snappedf(s.p.x, 0.1), snappedf(s.p.y, 0.1), snappedf(s.a, 0.01)]))
	GameSave.save()

func _speed() -> Vector2:
	var end: float = trail[-1][0]
	var span := 0.1
	for i in range(trail.size() - 1, -1, -1):          # 画面卡的时候，一格里可能只有放手那一点：至少多看前面两格
		if trail[i][0] < end:
			span = maxf(span, end - trail[i][0] + 0.14) if end - trail[i][0] > 0.05 else span
			break
	var old: Array = trail[-1]
	for q: Array in trail:
		if end - q[0] <= span + 0.0001:
			old = q
			break
	return (trail[-1][1] - old[1]) / maxf(0.03, end - old[0])

func _flick() -> void:
	if held.is_empty() or trail.size() < 2:
		return
	var v := _speed()
	if v.length() < 260.0:
		return                                         # 只是放开手：便便留在铲子上
	var off := absf(v.angle_to(MOUTH - tool))
	play("whoosh")
	if off < 1.15 or (v.y < 0.0 and tool.y < 470.0):
		_throw(off > 0.62)
	else:
		for i in held.size():
			var q := held[i]
			q.st = "roll"
			q.t = 0.0
			q.from = q.p
			q.to = (tool + v.limit_length(1100.0) * 0.17 + Vector2(i * 22 - 10, i * 9)).clamp(AREA.position, AREA.end)
			q.to = inside_of(place_, q.to)
		held.clear()

## 甩向桶。稍微歪的先撞到桶边，弹一下再掉进去
func _throw(rim: bool) -> void:
	for i in held.size():
		var q := held[i]
		q.st = "fly"
		q.t = -0.7 * i                                # 一坨一坨飞，不要黏成一团
		q.from = q.p
		q.rim = rim
	held.clear()
	told["throw"] = true

# ---------------------------------------------------------------- 每一格
func _process(dt: float) -> void:
	real += dt
	dt = minf(dt, 0.1)
	clock += dt
	since += dt
	match state:
		"in":
			zoom = minf(1.0, zoom + dt / 0.75)
			if zoom >= 1.0:
				_go("scoop")
		"scoop":
			stats.scoop += dt
			_scoop(dt)
		"turn":
			stats.clean += dt
			if since > 0.45:
				tool = Vector2(330 if box > 0 else 125, 1010)
				face = 1.0
				_face = 1.0
				_go("clean")
		"clean":
			stats.clean += dt
			_clean(dt)
		"sand":
			stats.clean += dt
			_new_sand(dt)
		"end":
			_talk()
			if since > _meow.length + 0.15:
				_go("out")
		"out":
			zoom = maxf(0.0, zoom - dt / 0.6)
			if zoom <= 0.0:
				state = ""
				visible = false
				set_process(false)
				done.emit()
				return
	_pet(dt)
	_move_tool(dt)
	_move_poops(dt)
	_move_bits(dt)
	_hint(dt)
	shown = move_toward(shown, float(GameSave.d.coins) - _coming(), dt * 60.0)
	pail_hit = maxf(0.0, pail_hit - dt * 4.0)
	if not tag.is_empty():
		tag.t += dt
		if tag.t > 1.7:
			tag = {}
	for i in range(marks.size() - 1, -1, -1):
		marks[i].t += dt
		if marks[i].t > 9.0:
			marks.remove_at(i)
	_step_cat(dt)
	fit()
	for n: Node2D in [_under, _over, _ui]:
		n.queue_redraw()

## 庭院镜头和近景用同一个转换，拉近时两边对得上
func fit() -> void:
	var k := smoothstep(0.0, 1.0, zoom)
	var z := pow(1.0 / size, k)
	var o := spot * ((1.0 - 1.0 / z) / (1.0 - size))
	view = base * Transform2D(0.0, Vector2(z, z), 0.0, -o * z)
	transform = view * Transform2D(0.0, Vector2(size, size), 0.0, spot)
	modulate.a = smoothstep(0.55, 0.97, k)
	_ui.transform = base

func _step_cat(dt: float) -> void:
	var c := _cat.position + Vector2(400, 340) * _cat.scale.x
	var to := (tool - c).limit_length(300.0) / 300.0
	if petting:
		to = Vector2.ZERO
	elif state in ["in", "end", "out"]:
		to = Vector2.ZERO if _player.act == _meow else Vector2(0.3, 0.1)
	_watch.eye = _watch.eye.lerp(Vector2(to.x * 7.0, to.y * 6.0), 1.0 - exp(-dt * (20.0 if petting else 7.0)))
	_watch.perk = maxf(0.0, _watch.perk - dt * 2.0)
	_player.step(dt)

## 花洒的壶嘴朝哪边：手指按下去的那一刻，照最近那一块脏的地方决定。拖着的时候，手指要真的到了另一头（超过 TURN）才翻一次，
## 在中间来回浇不会一直翻（我说的「一直转左右 很不顺」，12-30）
const TURN := 55.0
func _turn_can() -> void:
	if state != "clean" or box > 0:
		return
	var best := INF
	var x := finger.x
	for s in stains:
		if s.a > 0.0 and s.p.distance_to(finger) < best:
			best = s.p.distance_to(finger)
			x = s.p.x
	var s2 := _sides()
	if x + CAN.size.x > s2.y - 8.0:
		face = -1.0
	elif x - CAN.size.x < s2.x + 8.0:
		face = 1.0

## 没拿着的时候放哪里：花洒比较宽，放左下角，整个看得到，也不盖住脏的地方
func _rest() -> Vector2:
	return Vector2(_sides().x + 125.0, 846) if state == "clean" and box == 0 else Vector2(330, 800)

## 拿着的时候跟到哪里：浮在手指上面，左右不出画面
func _want() -> Vector2:
	var can := state == "clean" and box == 0
	var s := _sides() + Vector2(38, -38)
	if can:                                            # 整个花洒都在画面里：壶嘴朝左时右边留给壶身，朝右时左边留
		s = _sides() + (Vector2(10, -CAN.size.x - 8.0) if face > 0.0 else Vector2(CAN.size.x + 8.0, -10))
	return Vector2(clampf(finger.x, s.x, s.y), maxf(finger.y - (FLOAT.can if can else FLOAT.scoop), 170.0))

func _move_tool(dt: float) -> void:
	if petting:
		return
	var was := tool
	var want := _rest()
	var use := state in ["scoop", "clean"]
	if use and down:
		want = _want()
	elif use and tool_in >= 1.0:
		want = tool
	elif not use:
		want = Vector2(tool.x, 1030)
	tool = tool.lerp(want, 1.0 - exp(-dt * (30.0 if down and use else 9.0)))
	if use and tool_in < 1.0 and (down or tool.distance_to(want) < 6.0):
		tool_in = 1.0
	elif not use:
		tool_in = 0.0
	if down and tool.distance_to(want) < 34.0:
		near = true
	tool_v = (tool - was) / maxf(dt, 0.001)
	if down and state == "clean" and box == 0:
		var s := _sides()
		if face > 0.0 and finger.x > s.y - CAN.size.x - 8.0 + TURN:
			face = -1.0
		elif face < 0.0 and finger.x < s.x + CAN.size.x + 8.0 - TURN:
			face = 1.0
	_face = move_toward(_face, face, dt * 9.0)
	tip = lerpf(tip, pour, 1.0 - exp(-dt * (18.0 if pour > tip else 3.0)))
	lean = lerpf(lean, clampf(tool_v.x * 0.00035, -0.3, 0.3), 1.0 - exp(-dt * 12.0))

func _scoop(dt: float) -> void:
	if down and near:
		var kind: Dictionary = ShopItems.LITTER[litter]
		var room: int = kind.carry - held.size()
		var gone := tool_v.length() * dt
		var on := false
		if room > 0:
			for q in poops:
				if q.st != "ground":
					continue
				var a: Vector2 = tool - q.p - Vector2(0, -10)
				if absf(a.x) > 48.0 or absf(a.y) > 42.0:
					continue
				on = true
				if q.dug == 0.0 or tag.is_empty() or tag.d != q.d:
					tag = {"d": q.d, "p": q.p, "t": 0.0}
				var far: float = kind.dig * (2.0 if q.kind == 3 else 1.0)       # 特别的一坨比较重，多划一下
				q.dug = minf(1.0, q.dug + (gone + 26.0 * dt) / far)
				q.wob = minf(1.0, q.wob + gone * 0.03)
				if gone > 1.0:
					_spray(q.p + Vector2(randf_range(-22, 22), -4), tool_v.limit_length(500.0) * 0.22, 2)
				if q.dug >= 1.0:
					_lift(q)
				break
		if on and gone > 1.5 and clock - step_snd > 0.13:
			step_snd = clock
			play("dig%d" % (randi() % 3), 0.85 if box == 0 else 1.0)
		elif gone > 3.0 and box > 0 and _in_sand(tool):
			_mark(tool + Vector2(0, 16), 3)
			if clock - step_snd > 0.2:
				step_snd = clock
				play("dig%d" % (randi() % 3), 1.25)
		if not held.is_empty() and tool.distance_to(MOUTH + Vector2(0, -20)) < 46.0:
			_throw(false)
	if poops.all(func(q: Dictionary) -> bool: return q.st == "gone"):
		held.clear()
		_keep()
		_go("turn")

func _lift(q: Dictionary) -> void:
	q.st = "hop"
	q.t = 0.0
	q.from = q.p
	held.append(q)
	play("pop", 0.8 if q.kind == 3 else 1.0)
	if not q.has("loose"):
		var sand: Dictionary = ShopItems.LITTER[litter]
		lifted += 1
		if ceili(lifted * sand.spots) > ceili((lifted - 1) * sand.spots):      # 好的砂只有几坨留脏印，第一坨一定留
			stains.append({"p": q.p, "a": sand.mess, "was": 1.0, "d": q.d})
		_spray(q.p, Vector2(0, -90), 12)
		if q.d.hide != "":
			_find(q)
	q.loose = true
	Input.vibrate_handheld(12)

## 藏着的小惊喜
func _find(q: Dictionary) -> void:
	var what: String = q.d.hide
	q.d.hide = ""
	var n := 0
	if what.begins_with("coin"):
		n = int(what.substr(4))
		GameSave.d.coins += n
		gain += n
	else:
		GameSave.d.found[what] = int(GameSave.d.found.get(what, 0)) + 1
	GameSave.save()
	pops.append({"pic": "coin" if n > 0 else "find_" + what, "p": q.p, "from": q.p, "t": 0.0, "n": n, "find": true})
	play("find")
	_watch.perk = 1.0

func _slot(i: int) -> Vector2:
	if ShopItems.LITTER[litter].carry == 1:
		return tool + Vector2(0, 10).rotated(lean)
	return tool + [Vector2(-10, 13), Vector2(11, 11), Vector2(0, -3)][i % 3].rotated(lean)

func _move_poops(dt: float) -> void:
	for q in poops:
		q.wob = maxf(0.0, q.wob - dt * 2.5)
		match q.st:
			"hop", "held":
				q.t = minf(1.0, q.t + dt / 0.2)
				var k: float = q.t
				q.p = (q.from as Vector2).lerp(_slot(held.find(q)), k) + Vector2(0, -34.0 * sin(PI * k))
				if k >= 1.0:
					q.st = "held"
			"roll":
				q.t = minf(1.0, q.t + dt / 0.5)
				var k: float = q.t
				q.p = (q.from as Vector2).lerp(q.to, k) + Vector2(0, -70.0 * sin(PI * k) if k < 0.7 else -26.0 * sin(PI * (k - 0.7) / 0.3))
				if k >= 1.0:
					q.st = "ground"
					q.dug = 0.75
			"fly":
				q.t += dt / 0.42
				var k := clampf(q.t, 0.0, 1.0)
				var goal := MOUTH + (Vector2(-46, -10) if q.rim else Vector2.ZERO)
				if q.t < 0.0:
					q.from = tool + Vector2(0, -6)
				# 先贴着地往右，再从桶后面升到上方掉进去；不从桶前面穿过，也不飞过猫的脸
				var high := minf(q.from.y, goal.y) - 120.0
				var y := lerpf(q.from.y, high, smoothstep(0.12, 0.65, k)) if k < 0.65 else lerpf(high, goal.y, pow((k - 0.65) / 0.35, 2.0))
				q.p = Vector2(lerpf(q.from.x, goal.x, 1.0 - pow(1.0 - k, 3.0)), y)
				if q.t >= 1.0:
					if q.rim:
						q.rim = false                  # 撞到桶边，弹起来再进去
						q.from = q.p
						q.t = 0.0
						pail_hit = 0.6
						play("tap")
					else:
						_in_pail(q)
	for i in range(pops.size() - 1, -1, -1):
		var c := pops[i]
		c.t += dt
		var wait := 1.05 if c.n == 0 else 0.75 if c.find else 0.3
		if c.t < wait:
			c.p = c.from + Vector2(0, (-150.0 if c.find else -78.0) * (1.0 - pow(1.0 - c.t / wait, 3.0)))
		else:
			var k := clampf((c.t - wait) / 0.45, 0.0, 1.0)
			if c.n == 0:                            # 不是金币：停在上面，慢慢淡掉
				if k >= 1.0:
					pops.remove_at(i)
				continue
			k = k * k * (3.0 - 2.0 * k)
			var o: Vector2 = c.from + Vector2(0, -150 if c.find else -78)
			var via := Vector2(o.x - 40.0, top + 30.0)           # 从上面绕过去，不要飞过猫的脸
			c.p = o.lerp(via, k).lerp(via.lerp(Vector2(34, top + 22), k), k)
			if k >= 1.0:
				if c.n > 0:
					play("coin")
				pops.remove_at(i)

## 还在飞、还没加进左上角数字的金币
func _coming() -> int:
	var n := 0
	for c in pops:
		n += c.n
	return n

func _in_pail(q: Dictionary) -> void:
	q.st = "gone"
	inside.append([pic(q.d), big(q.d)])
	pail_hit = 1.0
	play("plop")
	_watch.perk = maxf(_watch.perk, 0.6)
	Input.vibrate_handheld(20)
	GameSave.d.poop.list.erase(q.d)
	var n := GameSave.earn_poop(q.d.what)
	gain += n
	GameSave.save()
	pops.append({"pic": "coin", "p": MOUTH, "from": MOUTH, "t": 0.0, "n": n, "find": false})
	for i in 6:
		bits.append({"k": "star", "p": MOUTH + Vector2(randf_range(-34, 34), randf_range(-14, 4)), "v": Vector2(randf_range(-60, 60), randf_range(-150, -60)), "t": 0.0, "life": randf_range(0.4, 0.7), "s": randf_range(0.35, 0.7)})

# ---------------------------------------------------------------- 清理
func _clean(dt: float) -> void:
	var wet := POUR_OUT if pour > 0.0 else POUR_IN
	var aim := box == 0 and down and near and stains.any(func(q: Dictionary) -> bool: return q.a > 0.0 and absf(tool.x - q.p.x) < wet.x and absf(tool.y - q.p.y) < wet.y)
	pour = move_toward(pour, float(aim), dt / 0.16)          # 靠近脏的地方才倾斜，斜到底才出水；移开就停
	if down and near and (box > 0 or pour >= 1.0):
		if box == 0:
			drip += dt
			if drip > 0.022:
				drip = 0.0
				for i in 2:
					bits.append({"k": "drop", "p": tool + Vector2(randf_range(-16, 14), -72), "v": Vector2(randf_range(-26, 14), 110), "t": 0.0, "life": 0.3, "s": randf_range(0.8, 1.25)})
			if clock - step_snd > 0.2:
				step_snd = clock
				play("water%d" % (randi() % 3))
		for s in stains:
			var a: Vector2 = tool + (Vector2(0, 0) if box == 0 else Vector2(0, 10)) - s.p
			if s.a > 0.0 and absf(a.x) < (52.0 if box > 0 else POUR_OUT.x) and absf(a.y) < (36.0 if box > 0 else POUR_OUT.y):
				s.a -= dt * 1.5 if box == 0 else tool_v.length() * dt / 150.0
				if s.a <= 0.04:
					s.a = 0.0
					s.at = clock
					play("tap", 1.4)
					for i in 5:
						bits.append({"k": "star", "p": s.p + Vector2(randf_range(-26, 26), randf_range(-14, 6)), "v": Vector2(0, -40), "t": 0.0, "life": randf_range(0.5, 0.8), "s": randf_range(0.4, 0.8)})
		if box > 0 and _in_sand(tool + Vector2(0, 14)) and tool_v.length() * dt > 1.0:
			_mark(tool + Vector2(0, 14), 5)
			if clock - step_snd > 0.16:
				step_snd = clock
				play("dig%d" % (randi() % 3), 1.1)
	if since > 0.5 and (_player.act == _watch or pet == null) and stains.all(func(s: Dictionary) -> bool: return s.a <= 0.0):
		_go("sand" if box > 0 else "end")
		if box > 0:
			play("sprinkle")
		else:
			_finish()

## 补新沙：小袋子从左倒到右
func _new_sand(dt: float) -> void:
	if since < _pour():
		for i in 5:
			bits.append({"k": "grain", "p": _bag() + Vector2(randf_range(-10, 8), 6), "v": Vector2(randf_range(-30, 10), 130), "t": 0.0, "life": randf_range(0.35, 0.8), "c": _grain(), "s": randf_range(1.6, 2.8), "g": 700.0})
		for m: Dictionary in marks:
			m.t += dt * 6.0
	elif state == "sand":
		_go("end")
		_finish()

## 倒新沙要几秒：脏印越少，补得越少
func _pour() -> float:
	return 0.45 + 0.6 * float(ShopItems.LITTER[litter].mess)

func _bag() -> Vector2:
	return Vector2(lerpf(96, 350, smoothstep(0.08, 0.95, since / _pour())), 560 - 30 * sin(since * 7.0))

func _finish() -> void:
	GameSave.leave(place_, [])
	GameSave.cleaned()
	play("done")
	_said = 0
	_meow = MeowAction.new(kind_of_meow(), _watch.eye, _watch.perk)
	_player.act = _meow
	_player.t = 0.0
	_player.clock = CatPlayer.LOOK_ROUND * 2.0 - _meow.length          # 叫完刚好从「安静看着你」接下去，不会马上又眨眼
	for i in 16:
		bits.append({"k": "star", "p": Vector2(randf_range(70, 360), randf_range(480, 720)), "v": Vector2(0, -26), "t": -randf_range(0.0, 0.7), "life": randf_range(0.6, 1.1), "s": randf_range(0.5, 1.1)})

## 每次清理完叫法不一样，不连续两次一样
static var _last := -1
static func kind_of_meow() -> int:
	var e := OS.get_environment("SCOOP_MEOW")                # 录影检查用
	_last = int(e) if e != "" else (_last + randi_range(1, 2)) % 3 if _last >= 0 else randi() % 3
	return _last

## 嘴一张开就出声，手机静音也看得到泡泡
func _talk() -> void:
	if _said < _meow.mews.size() and _player.act == _meow and _player.t >= _meow.mews[_said].at:
		mew.emit(_meow.mews[_said].snd)          # 庭院放（yard_sound.gd）
		_said += 1
		Input.vibrate_handheld(15)

func _in_sand(p: Vector2) -> bool:
	return Geometry2D.is_point_in_polygon(p, PackedVector2Array(SAND_EDGE))

func _mark(p: Vector2, n: int) -> void:
	if marks.is_empty() or marks[-1].p.distance_to(p) > 5.0:
		var join: bool = not marks.is_empty() and marks[-1].p.distance_to(p) < 60.0 and marks[-1].t < 0.12 and marks[-1].n == n
		marks.append({"p": p, "t": 0.0, "n": n, "join": join})
		if marks.size() > 220:
			marks.pop_front()

func _grain() -> Color:
	return GRAIN[litter].darkened(randf_range(0.0, 0.14)) if box > 0 else [Color("b2c487"), Color("cdb183"), Color("a9ba7c")].pick_random()

func _spray(p: Vector2, v: Vector2, n: int) -> void:
	for i in n:
		if bits.size() < 220:
			bits.append({"k": "grain", "p": p + Vector2(randf_range(-20, 20), randf_range(-8, 6)), "v": v + Vector2(randf_range(-90, 90), randf_range(-170, -50)), "t": 0.0, "life": randf_range(0.3, 0.6), "c": _grain(), "s": randf_range(1.6, 3.4), "g": 620.0})

func _move_bits(dt: float) -> void:
	for i in range(bits.size() - 1, -1, -1):
		var b := bits[i]
		b.t += dt
		if b.t < 0.0:
			continue
		b.v.y += float(b.get("g", 300.0 if b.k == "drop" else 40.0)) * dt
		b.p += b.v * dt
		if b.t > b.life:
			if b.k == "drop" and randf() < 0.35:
				bits[i] = {"k": "ring", "p": b.p, "v": Vector2.ZERO, "t": 0.0, "life": 0.3, "s": 1.0, "g": 0.0}
			else:
				bits.remove_at(i)

## 只在第一次、而且停着没动时教
func _hint(dt: float) -> void:
	var want := ""
	if state == "scoop":
		if not held.is_empty() and not told.has("throw"):
			want = "往上甩，丢进桶里"
		elif held.is_empty() and not told.has("throw"):
			want = "划一下，把便便铲起来"
	elif state == "clean":
		want = "浇一浇脏的地方" if box == 0 else "把沙抹平"
		if stains.any(func(s: Dictionary) -> bool: return s.a <= 0.0) and not stains.all(func(s: Dictionary) -> bool: return s.a <= 0.0):
			want = ""
	elif state == "end":
		want = "干干净净，+%d" % gain if gain > 0 else "干干净净"
	if want != hint and hint_a <= 0.0:
		hint = want
	hint_a = move_toward(hint_a, 1.0 if want == hint and want != "" else 0.0, dt * 6.0)

# ---------------------------------------------------------------- 画
func _draw_under() -> void:
	ScoopKit.put(_under, "bg", Vector2.ZERO)
	if box == 0:
		shadow(_under, Vector2(128, 408), Vector2(118, 17))

static func shadow(ci: CanvasItem, p: Vector2, r: Vector2, a := 0.55) -> void:
	for k in 4:
		ci.draw_set_transform(p, 0.0, r * (1.0 - 0.13 * k))
		ci.draw_circle(Vector2.ZERO, 1.0, Color(0.70, 0.75, 0.50, a * 0.3))
	ci.draw_set_transform(Vector2.ZERO)

func _draw_over() -> void:
	var ci := _over
	if box > 0:
		ScoopKit.put(ci, "shade", Vector2.ZERO)
		ScoopKit.put(ci, "sand%d" % litter, Vector2.ZERO)
		ScoopKit.put(ci, ScoopKit.box_pic(), Vector2.ZERO)
	else:
		var dirty := 1.0 if stains.is_empty() or state in ["in", "scoop", "turn"] else 0.0
		if state == "clean" or state == "out" and not GameSave.left("lawn").is_empty():
			for s in stains:
				dirty += s.was / stains.size()
		green = lerpf(green, 1.0 - dirty, 0.08)
		ScoopKit.put(ci, "bald", Vector2.ZERO, Vector2.ONE, 0.0, Color(1, 1, 1, 1.0 - green))
		ScoopKit.put(ci, "lawn", Vector2.ZERO)
	_draw_marks(ci)
	for s in stains:
		s.was = lerpf(s.was, s.a, 0.2)
		if s.was > 0.02:
			ScoopKit.put(ci, "stain%d" % litter if box > 0 else "stain_g", s.p, Vector2.ONE * lerpf(0.75, 1.0, s.was), 0.0, Color(1, 1, 1, smoothstep(0.0, 0.12, s.was) * lerpf(0.6, 1.0, s.was)))
		if box == 0 and s.a <= 0.0:
			var k := clampf((clock - s.at) / 0.45, 0.0, 1.0)
			ScoopKit.put(ci, "bloom", s.p + Vector2(0, 4), Vector2.ONE * (1.0 + 0.25 * sin(PI * k)) * k)
	var row := poops.filter(func(q: Dictionary) -> bool: return q.st in ["ground", "roll"])
	row.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.p.y < b.p.y)
	for q: Dictionary in row:
		_draw_ground(ci, q)
	# 桶：后面、飞进去的、前面
	var sq := sin(pail_hit * PI) * 0.09
	var ps := Vector2(1.0 + sq, 1.0 - sq)
	for q in poops:
		if q.st == "fly" and q.t <= 0.55:
			_draw_fly(ci, q)
	ScoopKit.put(ci, "pail_b", PAIL, ps)
	for i in inside.size():
		var up := minf(i, 5) * 4.0
		ScoopKit.put(ci, inside[i][0], MOUTH + Vector2([-12, 13, 1, -17, 16, 3][i % 6], 44.0 - up - (pail_hit * 5.0 if i == inside.size() - 1 else 0.0)), Vector2(0.72, 0.72) * inside[i][1])
	for q in poops:
		if q.st == "fly" and q.t > 0.55:
			_draw_fly(ci, q)
	ScoopKit.put(ci, "pail_f", PAIL, ps)
	for b in bits:
		if b.t >= 0.0:
			_draw_bit(ci, b)
	_draw_tool(ci)
	_draw_say(ci)

func _draw_ground(ci: CanvasItem, q: Dictionary) -> void:
	var sway: float = sin(clock * 34.0) * 0.12 * q.wob
	var g0 := big(q.d)
	if q.has("loose"):
		shadow(ci, (q.p if q.st == "ground" else Vector2(q.p.x, lerpf(q.from.y, q.to.y, q.t))) + Vector2(2, 1), Vector2(27, 8) * g0, 0.8)
		ScoopKit.put(ci, pic(q.d), q.p, Vector2.ONE * g0, sway + (q.t * TAU * signf(q.to.x - q.from.x) if q.st == "roll" else 0.0))
		return
	var sink := (1.0 - float(q.dug)) * (6.0 if box > 0 else 3.0)
	if box == 0:
		shadow(ci, q.p + Vector2(3, 1), Vector2(32, 10) * g0, 0.9)
	ScoopKit.put(ci, pic(q.d), q.p + Vector2(0, sink), Vector2(1.0 + 0.05 * q.wob, 1.0 - 0.04 * q.wob) * g0, sway)
	var m := 1.0 - 0.6 * float(q.dug)
	var wide := 1.22 if q.kind == 3 else 1.0
	ScoopKit.put(ci, "mound%d" % litter if box > 0 else ["grassy", "grassy2", "grassy3"][int(q.p.x) % 3], q.p + Vector2(0, 7), Vector2((0.95 + 0.25 * q.dug) * wide, m * 0.8 if box > 0 else 0.92) * g0, sway * 0.4 if box == 0 else 0.0)
	if q.d.hide != "" and fmod(clock + q.p.x, 2.4) < 0.7:          # 底下藏了东西，偶尔闪一下
		var g: float = sin(PI * fmod(clock + q.p.x, 2.4) / 0.7)
		ScoopKit.put(ci, "hint", q.p + Vector2(24, -8), Vector2.ONE * 0.8 * g, 0.0, Color(1, 1, 1, g))

func _draw_fly(ci: CanvasItem, q: Dictionary) -> void:
	var k := clampf(q.t, 0.0, 1.0)
	ScoopKit.put(ci, pic(q.d), q.p, Vector2.ONE * big(q.d) * lerpf(0.94, 0.74, k), 0.5 * sin(k * 9.0) if q.rim else k * 0.9)

func _draw_marks(ci: CanvasItem) -> void:
	if box == 0:
		return
	var col: Color = GROOVE[litter]
	for i in range(1, marks.size()):
		var m: Dictionary = marks[i]
		if not m.join:
			continue
		var o: Vector2 = marks[i - 1].p
		var a := clampf((9.0 - m.t) / 3.0, 0.0, 1.0) if m.n == 5 else clampf((2.6 - m.t) / 1.6, 0.0, 0.6)
		for j in m.n:
			var x: float = (j - (m.n - 1) / 2.0) * (16.0 if m.n == 5 else 15.0)
			if not _in_sand(o + Vector2(x, 4)) or not _in_sand(m.p + Vector2(x, 4)):
				continue
			ci.draw_line(o + Vector2(x, 0), m.p + Vector2(x, 0), Color(col, 0.55 * a), 3.4, true)
			ci.draw_line(o + Vector2(x + 2.4, 1.2), m.p + Vector2(x + 2.4, 1.2), Color(1, 1, 1, 0.4 * a), 1.6, true)

func _draw_bit(ci: CanvasItem, b: Dictionary) -> void:
	var k: float = b.t / b.life
	match b.k:
		"grain":
			ci.draw_circle(b.p, b.s, Color(b.c, 1.0 - k * k), true, -1.0, true)
		"drop":
			ScoopKit.put(ci, "drop", b.p, Vector2.ONE * b.s)
		"ring":
			ci.draw_set_transform(b.p, 0.0, Vector2(1.0, 0.45))
			ci.draw_arc(Vector2.ZERO, 4.0 + 12.0 * k, 0.0, TAU, 20, Color(0.68, 0.86, 0.86, 0.8 * (1.0 - k)), 1.8, true)
			ci.draw_set_transform(Vector2.ZERO)
		"star":
			ScoopKit.put(ci, "hint", b.p, Vector2.ONE * b.s * sin(PI * k), 0.0, Color(1, 1, 1, sin(PI * k)))

func _draw_tool(ci: CanvasItem) -> void:
	var fade := Color(1, 1, 1, tool_a)
	if state in ["scoop", "turn"] or (state == "in" and zoom > 0.9):
		shadow(ci, tool + Vector2(7, 30), Vector2(36, 11), 0.5 * tool_a if tool.y > 440.0 else 0.0)
		ScoopKit.put(ci, "scoop", tool, Vector2.ONE, lean, fade)
		for i in range(held.size() - 1, -1, -1):
			var q := held[i]
			ScoopKit.put(ci, pic(q.d), q.p + Vector2(0, sin(clock * 9.0 + i) * 0.6), Vector2.ONE * big(q.d) * (0.94 if ShopItems.LITTER[litter].carry == 1 else 0.72), lean * 0.8 + 0.05 * sin(clock * 7.0 + i))
	if state in ["clean", "sand", "end"]:
		if box == 0:
			var turn := 0.32 * (1.0 - smoothstep(0.0, 1.0, tip))
			ScoopKit.put(ci, "can", tool + Vector2(0, -76), Vector2(_face, 1.0), turn * signf(face), fade)
		else:
			ScoopKit.put(ci, "rake", tool, Vector2.ONE, lean, fade)
	if state == "sand":
		var a := smoothstep(0.0, 0.12, since) * (1.0 - smoothstep(0.9, 1.0, since / _pour()))
		ScoopKit.put(ci, "bag", _bag(), Vector2.ONE, 0.06 * sin(clock * 22.0), Color(1, 1, 1, a))

func _draw_say(ci: CanvasItem) -> void:
	if state != "end" or _player.act != _meow:
		return
	var t: float = _player.t - _meow.mews[0].at
	var a := smoothstep(0.0, 0.10, t) * (1.0 - smoothstep(1.15, 1.35, t))
	if a <= 0.0:
		return
	var k := (0.88 if box != 4 else 0.84) * smoothstep(0.0, 0.10, t) * (1.0 + 0.14 * sin(PI * clampf(t / 0.28, 0.0, 1.0)))
	var p: Vector2 = _cat.transform * (_cat._head_xf() * CurveCat.NOSE) + (Vector2(58, 2) if box != 4 else Vector2(38, -20))
	ScoopKit.put(ci, "say", p, Vector2(k, k), 0.0, Color(1, 1, 1, a))
	ci.draw_set_transform(p, -0.05, Vector2(k, k))
	var s: String = _meow.says
	ScoopKit.line(ci, s, Vector2(62.0 - ScoopKit.text_w(s, 28) / 2.0, -36), 28, Color(ScoopKit.INK, a))
	ci.draw_set_transform(Vector2.ZERO)

func _draw_ui() -> void:
	var ci := _ui
	for c in pops:
		var s: float = 1.25 if c.find else 0.9
		var g := smoothstep(0.0, 0.15, c.t) * (1.0 - smoothstep(1.2, 1.5, c.t) if c.n == 0 else 1.0)
		if c.find:
			for i in 7:
				ci.draw_set_transform(c.p + Vector2(0, -12), clock * 0.7 + TAU * i / 7.0)
				ci.draw_colored_polygon(PackedVector2Array([Vector2(-2, -20), Vector2(2, -20), Vector2(5, -46), Vector2(-5, -46)]), Color(1, 0.97, 0.8, 0.75 * g))
			ci.draw_set_transform(Vector2.ZERO)
		ScoopKit.put(ci, c.pic, c.p, Vector2.ONE * s * g)
		if c.n > 0 and c.t < (1.0 if c.find else 0.5):
			ScoopKit.text(ci, "+%d" % c.n, c.p + Vector2(18, -4), 20, Color("8a5a3c"))
	if not tag.is_empty() and state == "scoop":
		var a := smoothstep(0.0, 0.12, tag.t) * (1.0 - smoothstep(1.5, 1.7, tag.t))
		note(ci, tag.d, Vector2(306, top + 3.0 - 6.0 * (1.0 - a)), a)      # 固定在右上角，不挡住铲子和便便
	if hint_a > 0.0:
		var y := 868.0 + 10.0 * (1.0 - hint_a)
		Subtitle.put(ci, hint, Vector2(158, y), hint_a)          # 靠左一点，右边是铲子、浇水器

## 小牌子：头像、名字、几时。p = 牌子上缘中间
static func note(ci: CanvasItem, d: Dictionary, p: Vector2, a: float) -> void:
	ScoopKit.put(ci, "hintbar", p - Vector2(105, 0), Vector2.ONE, 0.0, Color(1, 1, 1, a))
	var s := "%s · %s" % [GameSave.cat_name(d.cat), GameSave.when(d.at)]
	var w := ScoopKit.text_w(s, 16) + 32.0
	ScoopKit.who(ci, d.cat, p + Vector2(-w / 2.0 + 12, 19), 13.0, a)
	ScoopKit.text(ci, s, p + Vector2(-w / 2.0 + 32, 19), 16, Color(ScoopKit.INK, a))
