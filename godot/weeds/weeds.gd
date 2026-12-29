class_name YardWeeds
extends Node2D
## 铲杂草、开大庭院：还没开的地方长着一丛一丛杂草，付金币以后用园艺小铲子拖着拔。
## 拖的手感：铲子浮在手指上方；碰到一丛 → 草被拉长 → 拉够了「啵」一声连根起来，飞进篮子，留下的土坑慢慢长回草地。
## 存档（GameSave.d.yard）：land = 开好的地 ["left1a"…]；weeds = 付了钱还没铲完的 {"left1a": [已经拔掉第几丛…]}。
## 旧存档没有 land：由庭院决定当作全部铲开（open_all），不然玩家的东西会关在草里。
## 庭院要问的：left()、right() 开放到哪里；ends() 镜头可以看到哪里；closed(p) 这里还不能放东西。

signal opened(id: String)        # 一块铲完了，庭院变大

const DIR := "res://art/weeds/"
const MID := [1050.0, 1890.0]    # 一开始开放的中间
## 左右各两块，每块再分上半（a）和下半（b），一半一半开。x、y 从哪里到哪里；after 要先开哪一半；gift 整块铲完送的（第一半就先送）；find 藏着什么惊喜。
## 池塘不能切开，所以左 1 切得比较下面。等级和价钱在 GrowTable.LAND
const BLOCKS := {
	"left1a": {"x": [356.0, 1050.0], "y": [340.0, 738.0], "after": "", "gift": [960, 690], "find": "frog"},
	"left1b": {"x": [356.0, 1050.0], "y": [738.0, 908.0], "after": "left1a", "gift": [], "find": "yarn"},
	"left2a": {"x": [66.0, 356.0], "y": [340.0, 624.0], "after": "left1a", "gift": [], "find": "fish"},
	"left2b": {"x": [66.0, 356.0], "y": [624.0, 908.0], "after": "left2a", "gift": [200, 810], "find": "bell"},
	"right1a": {"x": [1890.0, 2330.0], "y": [340.0, 624.0], "after": "", "gift": [], "find": "sock"},
	"right1b": {"x": [1890.0, 2330.0], "y": [624.0, 908.0], "after": "right1a", "gift": [2200, 800], "find": "yarn"},
	"right2a": {"x": [2330.0, 2870.0], "y": [340.0, 624.0], "after": "right1a", "gift": [], "find": "fish"},
	"right2b": {"x": [2330.0, 2870.0], "y": [624.0, 908.0], "after": "right2a", "gift": [2560, 800], "find": "bell"}}
static var COST := _cost()       # {哪一块: [等级, 价钱]}
const PEEK := 270.0              # 没开的地方，镜头多露这么多
const UP := 58.0                 # 铲子浮在手指上面多高（点），跟庭院移东西一样
const REACH := Vector2(30, 24)   # 铲尖离草根多近算碰到
const PULL := 30.0               # 拉多远就起来（庭院点）
const TOUGH := 74.0              # 顽固的一丛第一次拉多远会滑掉
const EASY := 0.32               # 手指停着不动，等这么久也会自己起来
const DEEP := 620.0              # 退后时草地往下铺多少
## 拖着铲子推向左右两边，镜头就跟着走（我说的，12-30）。离边这么近（画面宽的几成）就开始慢慢走，越靠边越快；
## 不用贴到最边，iPhone 从最左边滑会变成「返回上一页」
const EDGE := 0.34
const SLIDE := 640.0
const SHORT := 450
const BASKET := Vector2(76, 46)  # 篮子离画面左下角（点）
const GREEN := 7.0               # 土坑几秒长回草地

var yard: Node2D
var kinds := {}
var clumps := {}                 # 哪一块 → [{at, pic, size, flip, tough, node, shade, state…}]
var ask := ""                    # 牌子开着：问要不要铲这一块
var on := ""                     # 正在铲哪一块
var down := false
var finger := Vector2.ZERO
var tool := Vector2.ZERO         # 铲尖在庭院哪里
var tool_a := 0.0
var tilt := 0.0
var held: Dictionary = {}        # 正拉着的那一丛
var hint := 0.0
var shake := 0.0                 # 顽固的滑掉时，铲子抖一下
var hit := 0.0                   # 篮子被丢中，弹一下
var ending := -1.0
var clock := 0.0
var _press := Vector2.INF
var _pressed := 0
var _drag_t := -9.0
var _pan := NAN
var _moving := false              # 手指真的拖了（不是短短点一下）
var _push := 0.0                  # 镜头正往哪边走，-1 到 1
var _caught := false              # 铲子追上手指了，才开始碰草
var _fly: Array[Dictionary] = []
var _bits: Array[Dictionary] = []
var _holes: Array[Dictionary] = []
var _pals: Array[Dictionary] = []      # 小青蛙、毛线球……
var _gifts := {}
var _over := Node2D.new()        # 铲子、飞着的草：在庭院最上面
var _ui := Node2D.new()          # 篮子、牌子：画面的坐标
var _button := false
var _wide := 0.0                 # 问要不要铲的时候镜头退后多少：0 平常，1 整块地看得到两边
var _wide_id := ""
var up := 0.0                    # 退后时画面最上面在庭院哪里；没退后是 0
var _more := Node2D.new()        # 退后多看到的天和草，也要染到当时的天色
var _rope := ""                  # 绳子围着哪一块
var _rope_a := 0.0               # 木桩冒出来多少
var _mark := Node2D.new()        # 后面的绳子和淡淡的光：画在草下面
var _mark_front := Node2D.new()  # 前面那一排绳子
var _tex := {}

static func _cost() -> Dictionary:
	var out := {}
	for b in GrowTable.LAND:
		out[b.id] = [b.at, b.price]
	return out

# ---------------------------------------------------------------- 存档
## 打开庭院时先问一次：以前的存档没有 land = 全部早就开着；new = 第一次玩，从中间开始
static func begin(new: bool) -> void:
	if not _yard().has("land"):
		if new and OS.get_environment("YARD_LAND") != "all":          # 自动检查可以要整个庭院
			_yard().land = []
		else:
			open_all()

static func _yard() -> Dictionary:
	if not GameSave.d.get("yard") is Dictionary:
		GameSave.d.yard = {}
	return GameSave.d.yard

static func land() -> Array:
	var y := _yard()
	if not y.get("land") is Array:
		y.land = []
	return y.land

static func started() -> Dictionary:
	var y := _yard()
	if not y.get("weeds") is Dictionary:
		y.weeds = {}
	return y.weeds

static func has(id: String) -> bool:
	return id == "" or land().has(id)

static func open_all() -> void:
	_yard().land = BLOCKS.keys()
	_yard().weeds = {}

## 上半开了，镜头和猫就去得到那里（猫照样走得进杂草）
static func left() -> float:
	return 0.0 if has("left2a") else BLOCKS.left1a.x[0] if has("left1a") else MID[0]

static func right(whole := 2940.0) -> float:
	return whole if has("right2a") else BLOCKS.right1a.x[1] if has("right1a") else MID[1]

## 这里还长着草，不能放东西
static func closed(p: Vector2) -> bool:
	if p.x < left() or p.x > right():
		return true
	for id: String in BLOCKS:
		var b: Dictionary = BLOCKS[id]
		if not has(id) and p.x >= b.x[0] and p.x <= b.x[1] and p.y >= b.y[0] and p.y <= b.y[1]:
			return true
	return false

## 这么大一块（东西的底）有没有压到杂草
static func covers(r: Rect2) -> bool:
	return closed(r.position) or closed(r.end) or closed(Vector2(r.end.x, r.position.y)) or closed(Vector2(r.position.x, r.end.y))

## 到了这一级，有没有一块刚好可以铲
static func ready(lv: int) -> bool:
	return BLOCKS.keys().any(func(id: String) -> bool: return int(COST[id][0]) == lv and not has(id) and has(BLOCKS[id].after))

## 镜头可以看到的左右边；正在铲的那块整块都看得到
func ends(whole: float, rest: float) -> Vector2:
	var l := left()
	var r := right(whole)
	if on != "":
		l = minf(l, BLOCKS[on].x[0])
		r = maxf(r, BLOCKS[on].x[1])
	return Vector2(rest if l <= 0.0 else maxf(rest, l - PEEK), whole - rest if r >= whole else minf(whole - rest, r + PEEK))

# ---------------------------------------------------------------- 种草
func setup(y: Node2D) -> void:
	yard = y
	kinds = JSON.parse_string(FileAccess.get_file_as_string(DIR + "kinds.json"))
	yard.ground.add_child(_mark)
	yard.world.add_child(_mark_front)
	yard.world.add_child(_over)
	_mark.draw.connect(_draw_rope.bind(false))
	_mark_front.draw.connect(_draw_rope.bind(true))
	_more_lawn()
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_more.material = add
	yard.sky.add_child(_more)
	_more.draw.connect(_draw_more)
	yard.hud.add_child(_ui)
	for n: CanvasItem in [_over, _ui]:
		n.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_over.draw.connect(_draw_over)
	_ui.draw.connect(_draw_ui)
	refresh()

## 镜头退后时草地要铺得更下面：同一张草地图倒过来接
func _more_lawn() -> void:
	for lawn: Node in yard.ground.get_children():
		if lawn is Sprite2D and lawn.region_enabled and lawn.position.y >= yard.size.y:
			lawn.region_rect = Rect2(0, yard.size.y - DEEP, lawn.region_rect.size.x, DEEP)

## 照存档重新长草（测试换存档也用这个）
func refresh() -> void:
	for id: String in clumps:
		for w: Dictionary in clumps[id]:
			if w.state != "gone":
				w.node.queue_free()
				w.shade.queue_free()
	clumps = {}
	for id: String in _gifts:
		_gifts[id].queue_free()
	_gifts = {}
	for q: Dictionary in _holes + _pals:
		q.node.queue_free()
	_holes = []
	_pals = []
	for id: String in BLOCKS:
		if has(id):
			_gift(id, false)
		else:
			_grow(id)

func _grow(id: String) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(id) + 11
	var gone: Array = started().get(id, []) if started().get(id, []) is Array else []
	var list: Array[Dictionary] = []
	var row := 0
	var y := 352.0
	while y < 902.0:
		var x: float = BLOCKS[id].x[0] + 34.0 + (59.0 if row % 2 else 0.0)
		while x < BLOCKS[id].x[1] - 20.0:
			var p := Vector2(x + rng.randf_range(-18, 18), y + rng.randf_range(-12, 12))
			var pic: String = ["weed1", "weed4", "weed2", "weed1", "weed4", "weed3"][rng.randi() % 6]
			var size := rng.randf_range(0.9, 1.1)
			var flip := rng.randf() < 0.5
			if y >= BLOCKS[id].y[0] and y < BLOCKS[id].y[1] - 20.0 and _room(p):
				list.append({"at": p, "pic": pic, "size": size, "flip": flip, "tough": false, "find": "", "state": "in", "pull": Vector2.ZERO, "t": 0.0, "bend": 0.0, "slip": 0.0})
			x += 118.0
		y += 70.0
		row += 1
	# 顽固的两丛、藏着惊喜的一丛、藏着金币的一丛。惊喜不放在离入口最近的，也不放最边
	var order := range(list.size())
	for i in range(order.size() - 1, 0, -1):
		var j := rng.randi() % (i + 1)
		var t: int = order[i]
		order[i] = order[j]
		order[j] = t
	var good := order.filter(func(i: int) -> bool: return list[i].at.y > BLOCKS[id].y[0] + 60.0 and list[i].at.y < 850.0)
	if good.size() > 1:
		list[good[0]].find = BLOCKS[id].find
		list[good[1]].find = "coin"
	var many := 0
	for i: int in order:
		if list[i].find == "" and list[i].pic != "weed3" and many < (2 if list.size() > 14 else 1):
			list[i].tough = true
			many += 1
	for i in list.size():
		var w := list[i]
		w.i = i
		if float(i) in gone or i in gone:                # JSON 读回来是小数
			w.state = "gone"
			continue
		w.node = _pic(w.pic, w.at, yard.stand)
		w.shade = _pic(w.pic + "_s", w.at, yard.shadows)
		w.node.scale = Vector2(-w.size if w.flip else w.size, w.size)
	clumps[id] = list

## 草不长在水里、草丛上、东西底下
func _room(p: Vector2) -> bool:
	for it: Dictionary in yard.items:
		if it.data.layer == "back" or it.kind == "tree":
			continue
		if it.kind == "pond":
			if ((p - it.foot) / Vector2(240, 152)).length() < 1.0:
				return false
			continue
		if not it.data.has("block"):
			if it.foot.distance_to(p) < 34.0:
				return false
			continue
		var b: Array = it.data.block
		if absf(p.x - it.foot.x) < b[0] + 14.0 and p.y > it.foot.y - (100.0 if it.data.has("hide") else float(b[1]) + 16.0) and p.y < it.foot.y + 22.0:
			return false
	return true

func _load(n: String) -> Texture2D:
	if not _tex.has(n):
		_tex[n] = load(DIR + n + ".png")
	return _tex[n]

func _at(n: String) -> Vector2:
	var base := n.trim_suffix("_s").trim_suffix("_b")
	var q: Array = kinds[base]["at" + n.substr(base.length())]
	return Vector2(q[0], q[1])

func _pic(n: String, at: Vector2, to: Node) -> Node2D:
	var o := Node2D.new()
	o.position = at
	var s := Sprite2D.new()
	s.texture = _load(n)
	s.centered = false
	s.scale = Vector2.ONE / 2.5
	s.position = _at(n)
	o.add_child(s)
	to.add_child(o)
	return o

func _gift(id: String, fresh: bool) -> void:
	if BLOCKS[id].gift.is_empty():
		return
	var p := Vector2(BLOCKS[id].gift[0], BLOCKS[id].gift[1])
	var n := _pic("flowers", p, yard.stand)          # 其他三块的礼物还没画，先都送小花
	_gifts[id] = n
	if fresh:
		n.scale = Vector2.ZERO
		var t := create_tween()
		t.tween_property(n, "scale", Vector2.ONE * 1.18, 0.28).set_ease(Tween.EASE_OUT)
		t.tween_property(n, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)

func left_in(id: String) -> int:
	return clumps.get(id, []).filter(func(w: Dictionary) -> bool: return w.state in ["in", "pull"]).size()

# ---------------------------------------------------------------- 手指
func _to(p: Vector2) -> Vector2:
	return (p - yard.world.position) / yard.world.scale.x

## 点到还没开的地方是哪一块；没有就是 ""
func block_at(p: Vector2) -> String:
	if p.y < 300.0:
		return ""
	for id: String in BLOCKS:
		if not has(id) and p.x >= BLOCKS[id].x[0] and p.x <= BLOCKS[id].x[1] and p.y < BLOCKS[id].y[1] + 24.0:
			return id
	return ""

## 庭院先把每一次按下、移动、放开给这里；true = 这里用掉了
func input(e: InputEvent) -> bool:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			_press = e.position
			_pressed = Time.get_ticks_msec()
			finger = e.position
			if on == "":
				_button = ask != "" and _rect().has_point(e.position)
				return ask != ""
			down = ending < 0.0
			_moving = false
			_caught = false
			_push = 0.0
			_pan = NAN
			return true
		var short: bool = _press.distance_to(e.position) < 12.0 * yard.talk.unit and Time.get_ticks_msec() - _pressed < SHORT
		_button = false
		if on != "":
			finger = e.position
			var was := down
			down = false
			if not held.is_empty():
				_let_go()
			if short and was:
				_tap(e.position)
			elif was:
				_drag_t = clock
			return true
		if ask != "":
			if short:
				if _rect().has_point(e.position):
					_buy()
				else:
					ask = ""
					yard.talk.play("close")
			return true
	elif e is InputEventMouseMotion and on != "":
		if down:
			finger = e.position
		return true
	return on != "" and e is InputEventMouseButton

## 庭院里点了一下（没有拖）：点到杂草地就开牌子
func tap(p: Vector2) -> bool:
	var id := block_at(_to(p))
	if id == "" or on != "":
		return false
	while not has(BLOCKS[id].after):
		id = BLOCKS[id].after              # 还没轮到这一半：给他看先要开的那一半
	if started().has(id):
		start(id)
	else:
		ask = id                       # 等级不够也看得到多大、多少钱，只是还按不下去
		yard.speed = 0.0
		yard.talk.play("open")
	return true

func _buy() -> void:
	var id := ask
	var price := int(COST[id][1])
	if YardGrow.level() < int(COST[id][0]):
		yard.talk.play("no")
		yard.talk.say("庭院 %d 级，就能铲这里" % COST[id][0])
		return
	if int(GameSave.d.coins) < price:
		yard.talk.play("no")
		yard.talk.say("还差 %d 金币" % (price - int(GameSave.d.coins)))
		return
	GameSave.d.coins = int(GameSave.d.coins) - price
	started()[id] = []
	GameSave.save()
	ask = ""
	yard.talk.play("jingle_buy")
	start(id)

func start(id: String) -> void:
	yard.stroke.stop()
	on = id
	ending = -1.0
	held = {}
	down = false
	hint = 0.0 if started()[id].is_empty() else 9.0
	yard.speed = 0.0
	yard._drag = false
	yard.talk.pick({})
	yard.talk.play("spade")
	yard.talk.toast_t = 99.0
	yard.cat.stay()
	# 镜头滑到还有草的地方，离中间最近的先铲
	var from := Vector2(INF, 0)
	var mid := (MID[0] + MID[1]) / 2.0
	for w: Dictionary in clumps[id]:
		if w.state == "in" and absf(w.at.x - mid) < absf(from.x - mid):
			from = w.at
	_pan = from.x + (-110.0 if from.x < mid else 110.0)
	tool = Vector2(from.x + (70.0 if from.x < mid else -70.0), (BLOCKS[id].y[0] + BLOCKS[id].y[1]) / 2.0)

## 短短点一下：点到草就帮忙拔那一丛，点旁边就离开（铲到哪里都留着）
func _tap(p: Vector2) -> void:
	var at := _to(p)
	for w: Dictionary in clumps[on]:
		if w.state == "in" and Rect2(w.at + Vector2(-30, -50), Vector2(60, 66)).has_point(at):
			tool = w.at + Vector2(0, 4)
			if w.tough:
				w.tough = false
				_slip(w)
			else:
				_pop(w)
			return
	if clock - _drag_t < 0.7 or Rect2(tool + Vector2(-46, -110), Vector2(120, 190)).has_point(at) or _basket().distance_to(p) < 90.0 * yard.talk.unit:
		return                                  # 刚拖完碰到、点到铲子或篮子，不算要走
	leave()

## 手指按在铲子、篮子上，或草还拿着
func tool_at(p: Vector2) -> bool:
	return not held.is_empty() or Rect2(tool + Vector2(-46, -110), Vector2(120, 190)).has_point(_to(p)) or _basket().distance_to(p) < 90.0 * yard.talk.unit

func leave() -> void:
	on = ""
	down = false
	held = {}
	yard.cat.hold = false
	yard.talk.play("close")
	yard.talk.say("剩下的下次再铲，不用再付钱")
	yard.talk.refresh()
	GameSave.save()

# ---------------------------------------------------------------- 拔
func _let_go() -> void:
	held.state = "in"
	held.t = 0.0
	held = {}

func _slip(w: Dictionary) -> void:
	w.slip = 1.0
	shake = 1.0
	yard.talk.play("rope")
	yard.talk.pop("好紧！", w.at + Vector2(0, -56))

func _pop(w: Dictionary) -> void:
	w.state = "gone"
	if not started()[on].has(w.i):
		started()[on].append(w.i)
	if is_same(held, w):
		held = {}
	w.shade.queue_free()
	w.node.queue_free()
	yard.talk.play("put_grass", 1.0 + randf_range(-0.08, 0.16))
	yard.talk.play("leaves", 1.15, 0.7)
	var h := _pic("hole", w.at, yard.ground)
	h.scale = Vector2.ONE * 0.5
	_holes.append({"node": h, "t": 0.0})
	_fly.append({"pic": w.pic + "_up", "from": w.at + w.pull, "t": 0.0, "size": w.size, "flip": w.flip, "spin": randf_range(-2.4, 2.4)})
	for i in 7:
		_bits.append({"at": w.at + Vector2(randf_range(-9, 9), -6), "v": Vector2(randf_range(-95, 95), randf_range(-210, -90)), "r": randf_range(1.6, 3.2), "floor": w.at.y + randf_range(0, 12), "t": 0.0, "fluff": false})
	if w.pic == "weed3":
		for i in 6:
			_bits.append({"at": w.at + Vector2(randf_range(-8, 8), -44), "v": Vector2(randf_range(8, 34), randf_range(-46, -20)), "r": randf_range(0.8, 1.1), "floor": INF, "t": randf_range(-0.2, 0.0), "fluff": true})
	if w.find != "":
		_found(w)
	GameSave.save()
	if left_in(on) == 0:
		ending = 0.0
		down = false

func _found(w: Dictionary) -> void:
	if w.find == "coin":
		GameSave.d.coins = int(GameSave.d.coins) + 5
		yard.talk.play("star")
		yard.talk.pop("+5", w.at + Vector2(0, -60))
		return
	if w.find == "frog":
		var f := _pic("frog", w.at, yard.stand)
		_pals.append({"node": f, "kind": "frog", "t": 0.0, "at": w.at, "to": w.at, "hop": 0})
		yard.talk.play("water", 0.7)
		yard.talk.pop("呱！", w.at + Vector2(0, -58))
		return
	var n := Node2D.new()
	n.position = w.at
	var s := Sprite2D.new()
	s.texture = ScoopKit.tex("find_" + w.find)
	s.scale = Vector2.ONE / 2.5
	s.position = Vector2(0, -14)
	n.add_child(s)
	yard.stand.add_child(n)
	_pals.append({"node": n, "kind": w.find, "t": 0.0, "at": w.at, "to": w.at, "hop": 0})
	yard.talk.play("star")
	yard.talk.pop({"yarn": "毛线球！", "bell": "叮铃！", "fish": "小鱼玩具！", "sock": "小袜子！"}[w.find], w.at + Vector2(0, -58))

# ---------------------------------------------------------------- 每一格
func live(d: float) -> void:
	clock += d
	var unit: float = yard.talk.unit
	tool_a = move_toward(tool_a, 1.0 if on != "" and ending < 0.0 else 0.0, d * 5.0)
	shake = move_toward(shake, 0.0, d * 3.0)
	hit = move_toward(hit, 0.0, d * 4.0)
	if on != "":
		_dig(d, unit)
	for id: String in clumps:
		var few := id == on and left_in(id) <= mini(4, clumps[id].size() / 3)
		for w: Dictionary in clumps[id]:
			if w.state == "gone":
				continue
			w.slip = move_toward(w.slip, 0.0, d * 2.2)
			var up: float = maxf(0.0, -w.pull.y)
			var side: float = w.pull.x
			var sway := 0.02 * sin(clock * 1.3 + w.at.x * 0.02)
			if few:                                  # 只剩几丛：自己摇一摇，不用找
				sway += 0.16 * sin(clock * 9.0 + w.at.x) * maxf(0.0, sin(clock * 2.2 + w.at.x))
			sway += 0.3 * w.slip * sin(w.slip * 26.0)
			var long := 1.0 + minf(up + absf(side) * 0.4, 46.0) / 60.0
			w.node.scale = Vector2((-w.size if w.flip else w.size) / sqrt(long), w.size * long)
			w.node.skew = 0.0
			w.node.rotation = sway + clampf(side * 0.018, -0.6, 0.6)
			if w.state == "in":
				w.pull = w.pull.lerp(Vector2.ZERO, 1.0 - exp(-14.0 * d))
	for q in _holes:
		q.t += d
		q.node.scale = Vector2.ONE * minf(1.0, 0.5 + q.t * 4.0)
		q.node.modulate.a = 1.0 - smoothstep(GREEN * 0.45, GREEN, q.t)
		if q.t >= GREEN:
			q.node.queue_free()
	_holes = _holes.filter(func(q: Dictionary) -> bool: return q.t < GREEN)
	for q in _fly:
		q.t += d / 0.5
		if q.t >= 1.0:
			hit = 1.0
	_fly = _fly.filter(func(q: Dictionary) -> bool: return q.t < 1.0)
	for b in _bits:
		b.t += d
		if b.t < 0.0:
			continue
		if b.fluff:
			b.at += (b.v + Vector2(14.0 * sin(b.t * 2.0 + b.r * 20.0), 0)) * d
		else:
			b.v.y += 620.0 * d
			b.at += b.v * d
			if b.at.y > b.floor:
				b.at.y = b.floor
				b.v = Vector2(b.v.x * 0.4, 0)
	_bits = _bits.filter(func(b: Dictionary) -> bool: return b.t < (3.2 if b.fluff else 0.9))
	_move_pals(d)
	_live_rope(d)
	_over.queue_redraw()
	_ui.queue_redraw()

func _dig(d: float, unit: float) -> void:
	hint += d if ending < 0.0 else 0.0
	if ending >= 0.0:
		_finish(d)
		return
	if not is_nan(_pan):                              # 开始时镜头自己滑过去
		var go: float = lerpf(yard.look_x, _pan, 1.0 - exp(-5.0 * d))
		yard._look(go)
		if absf(yard.look_x - _pan) < 2.0 or absf(yard.look_x - go) > 0.5:
			_pan = NAN
	if not down:
		# 铲子停在看得到的地方，等手指来拿
		var a := _to(Vector2.ZERO)
		var b := _to(yard.get_viewport_rect().size)
		tool = tool.lerp(tool.clamp(a + Vector2(60, 200), b - Vector2(70, 150)), 1.0 - exp(-6.0 * d))
		return
	# 短短点一下是要离开，铲子不可以先飞过去，还把路上的草拔掉
	if not _moving:
		_moving = _press.distance_to(finger) > 10.0 * unit or Time.get_ticks_msec() - _pressed > SHORT
		if not _moving:
			return
	var vs: Vector2 = yard.get_viewport_rect().size
	var edge := EDGE * vs.x
	var room := edge - 40.0 * unit                    # 离边 40 点就已经是最快
	var push := clampf((finger.x - vs.x + edge) / room, 0.0, 1.0) - clampf((edge - finger.x) / room, 0.0, 1.0)
	var half: float = vs.x / yard.zoom / 2.0          # 看得到这一块的边就停，不滑去还不能铲的草那里
	if push < 0.0 and yard.look_x - half < BLOCKS[on].x[0] - 80.0 or push > 0.0 and yard.look_x + half > BLOCKS[on].x[1] + 80.0:
		push = 0.0
		_push = 0.0
	_push = lerpf(_push, push * absf(push), 1.0 - exp(-7.0 * d))          # 慢慢起步，不会一下冲出去
	if absf(_push) > 0.004:
		yard._look(yard.look_x + _push * SLIDE * d)
	var above := UP * unit * clampf((vs.y - finger.y) / (90.0 * unit), 0.0, 1.0)      # 最下面慢慢贴近手指，不然拔不到
	var to := _to(finger - Vector2(0, above))
	var was := tool
	tool = tool.lerp(to, 1.0 - exp(-26.0 * d))
	tilt = lerpf(tilt, clampf((tool.x - was.x) / maxf(d, 0.001) / 900.0, -0.35, 0.35), 1.0 - exp(-9.0 * d))
	_caught = _caught or tool.distance_to(to) < 40.0
	if held.is_empty() and _caught:
		# 手指划得快，两格之间也要碰得到
		for w: Dictionary in clumps[on]:
			if w.state != "in" or w.slip > 0.35:
				continue
			var p := Geometry2D.get_closest_point_to_segment(w.at + Vector2(0, -8), was, tool)
			if absf(p.x - w.at.x) < REACH.x and absf(p.y - w.at.y + 8.0) < REACH.y:
				held = w
				w.state = "pull"
				w.t = 0.0
				hint = maxf(hint, 5.0)
				yard.talk.play("spade", 1.25, 0.5)
				break
	if not held.is_empty():
		var w := held
		w.t += d
		var by: Vector2 = tool - w.at
		w.pull = Vector2(by.x, minf(by.y, 0.0) - minf(w.t / EASY, 1.0) * 16.0)
		w.pull = w.pull.limit_length(62.0)
		var far := by.length()
		if w.tough:
			if far > TOUGH or w.t > 0.8:
				w.tough = false
				w.state = "in"
				held = {}
				_slip(w)
		elif far > PULL or w.t > EASY:
			_pop(w)

func _finish(d: float) -> void:
	var was := ending
	ending += d
	var id := on
	var mid := clampf((BLOCKS[id].x[0] + BLOCKS[id].x[1]) / 2.0, 0.0, yard.size.x)
	if ending > 0.5:
		yard._look(lerpf(yard.look_x, 760.0 if id.begins_with("left1") else mid, 1.0 - exp(-3.2 * d)))
	if was < 0.9 and ending >= 0.9:
		for q in _holes:
			q.t = maxf(q.t, GREEN * 0.45)
	if was < 1.3 and ending >= 1.3:
		if not land().has(id):
			land().append(id)
		started().erase(id)
		GameSave.save()
		_gift(id, true)
		yard.talk.play("jingle_level")
		var from := Vector2(clampf(yard.look_x, BLOCKS[id].x[0] + 60.0, BLOCKS[id].x[1] - 60.0), (BLOCKS[id].y[0] + BLOCKS[id].y[1]) / 2.0)
		if not BLOCKS[id].gift.is_empty():
			from = Vector2(BLOCKS[id].gift[0], BLOCKS[id].gift[1] - 20.0)
		for i in 16:
			_bits.append({"at": from + Vector2(randf_range(-20, 20), 0), "v": Vector2(randf_range(-46, 46), randf_range(-70, -30)), "r": 1.0, "floor": INF, "t": randf_range(-0.3, 0.0), "fluff": true})
	if was < 1.6 and ending >= 1.6:
		yard.talk.say("庭院变大了！这里可以放东西了")
	if ending >= 2.4:
		on = ""
		ending = -1.0
		yard.cat.hold = false
		opened.emit(id)
		yard.talk.refresh()

## 小青蛙一跳一跳去池塘边坐着；毛线球滚开；其他的蹦一下，留在那里
func _move_pals(d: float) -> void:
	for q in _pals:
		q.t += d
		match q.kind:
			"frog":
				if q.t > 1.5 and q.hop < 6:
					if q.t < 100.0 and q.at == q.to:
						var home := Vector2(812, 716)
						var step: Vector2 = (home - q.at).limit_length(64.0)
						if step.length() < 4.0:
							q.hop = 6
							q.t = 0.0
							continue
						q.to = q.at + step
						q.go = 0.0
					q.go += d / 0.34
					var k := minf(q.go, 1.0)
					q.node.position = (q.at as Vector2).lerp(q.to, k)
					q.node.get_child(0).position = _at("frog") + Vector2(0, -34.0 * sin(PI * k))
					var s := 1.0 + 0.14 * sin(PI * k)
					q.node.scale = Vector2(1.0 / s, s)
					if k >= 1.0:
						q.at = q.to
						q.hop += 1
						q.t = 1.25
				else:
					var b := 1.0 + 0.03 * sin(clock * 3.0)
					q.node.scale = Vector2(2.0 - b, b) * (1.0 + 0.25 * maxf(0.0, 1.0 - q.t * 3.0) if q.hop == 0 else 1.0)
			"yarn":
				var k := 1.0 - pow(1.0 - minf(q.t / 1.6, 1.0), 2.0)
				q.node.position = q.at + Vector2(92.0 * k, -absf(sin(k * PI * 2.0)) * 18.0 * (1.0 - k))
				q.node.get_child(0).rotation = k * 7.0
			_:
				q.node.position = q.at + Vector2(0, -absf(sin(minf(q.t, 0.9) / 0.9 * PI * 2.0)) * 30.0 * maxf(0.0, 1.0 - q.t))
		if q.kind != "frog" and q.t > 3.0:
			q.node.modulate.a = 1.0 - smoothstep(3.0, 3.8, q.t)
			if q.t > 3.8:
				q.node.queue_free()
	_pals = _pals.filter(func(q: Dictionary) -> bool: return q.kind == "frog" or q.t <= 3.8)

# ---------------------------------------------------------------- 这笔钱开多大：绳子围起来，镜头退后到看得到两边
func _live_rope(d: float) -> void:
	var want := ask if ask != "" else on if ending < 0.9 else ""
	if want != "" and want != _rope and _rope_a <= 0.0:
		_rope = want
	_rope_a = move_toward(_rope_a, 1.0 if want != "" and want == _rope else 0.0, d * (1.8 if want != "" else 3.0))
	if _rope_a > 0.0 or _mark.visible:
		var dark: Color = yard.world.modulate          # 晚上绳子亮一点，才看得清楚
		_mark.modulate = Color.WHITE.lerp(Color(1.0 / dark.r, 1.0 / dark.g, 1.0 / dark.b), 0.55)
		_mark_front.modulate = _mark.modulate
		_mark.visible = _rope_a > 0.0
		_mark_front.visible = _mark.visible
		_mark.queue_redraw()
		_mark_front.queue_redraw()
	if ask != "":
		_wide_id = ask
	var was := _wide
	_wide = move_toward(_wide, 1.0 if ask != "" else 0.0, d / 0.55)
	if _wide <= 0.0 and was <= 0.0:
		return
	up = 0.0
	yard._frame()
	if _wide > 0.0:
		_step_back(smoothstep(0.0, 1.0, _wide))
	yard.sky.transform = yard.world.transform
	_more.queue_redraw()

func _step_back(k: float) -> void:
	var vs: Vector2 = yard.get_viewport_rect().size
	var x: Array = BLOCKS[_wide_id].x
	var z: float = minf(yard.zoom, vs.x / (x[1] - x[0] + 76.0))
	var half := vs.x / z / 2.0
	var side: float = minf(yard.rest, maxf(0.0, yard.size.x / 2.0 - half))
	side = maxf(0.0, minf(side, minf(x[0], yard.size.x - x[1]) - 30.0))
	var mid: float = clampf((x[0] + x[1]) / 2.0, side + half, yard.size.x - side - half)
	var extra: float = vs.y / z - yard.size.y
	var top: float = lerpf(yard.top(), -minf(extra * 0.42, 290.0), smoothstep(1.0, 0.8, z / yard.zoom))
	var to := Transform2D(0.0, Vector2(z, z), 0.0, -Vector2(mid - half, top) * z)
	var from: Transform2D = yard.world.transform
	var s := lerpf(from.get_scale().x, z, k)
	yard.world.scale = Vector2(s, s)
	yard.world.position = from.origin.lerp(to.origin, k)
	_was_top = yard.top()
	up = -yard.world.position.y / s

var _was_top := 0.0
## 有月亮的时候天空照旧（星星的位置跟着画面最上面算，会跳），多出来的那条自己补
func night() -> bool:
	return yard.sky.now.moon > 0.02

func _draw_more() -> void:
	if up >= _was_top or _wide <= 0.0:
		return
	var now: Dictionary = yard.sky.now
	if night():
		_more.draw_rect(Rect2(0, up, yard.size.x, _was_top - up), now.warm)
	_more.draw_rect(Rect2(0, yard.size.y + yard.MORE, yard.size.x, DEEP - yard.MORE), now.wash)

## 木桩和绳子。先画后面和两边，前面那排另外画在草上面
func _draw_rope(front: bool) -> void:
	if _rope == "" or _rope_a <= 0.0:
		return
	var ci := _mark_front if front else _mark
	var box: Array = BLOCKS[_rope].x
	var a := Vector2(box[0] + 8.0, BLOCKS[_rope].y[0])
	var b := Vector2(box[1] - 8.0, BLOCKS[_rope].y[1])
	if not front:
		var glow := (0.2 + 0.05 * sin(clock * 2.4)) * smoothstep(0.3, 1.0, _rope_a) * (1.0 if on == "" else 0.35)
		for i in 3:                                   # 边上软一点
			ci.draw_rect(Rect2(a, b - a).grow(-7.0 * i), Color(1.0, 0.98, 0.78, glow / (1.0 if i == 2 else 2.4)))
		_line(ci, a, b * Vector2(1, 0) + Vector2(0, a.y))
		_line(ci, a, Vector2(a.x, b.y))
		_line(ci, Vector2(b.x, a.y), b)
	else:
		_line(ci, Vector2(a.x, b.y), b)

func _line(ci: Node2D, a: Vector2, b: Vector2) -> void:
	var n := maxi(2, roundi(a.distance_to(b) / 132.0))
	var tops: Array[Vector2] = []
	var up: Array[float] = []
	for i in n + 1:
		var k := clampf(_rope_a * 1.7 - 0.7 * i / n, 0.0, 1.0)
		k = k * (1.0 + 0.35 * sin(k * PI))             # 冒出来弹一下
		up.append(k)
		tops.append(a.lerp(b, float(i) / n) + Vector2(0, -27.0 * k))
	for i in n:
		var ok := minf(up[i], up[i + 1])
		if ok < 0.6:
			continue
		var line := PackedVector2Array()
		for j in 13:
			var t := j / 12.0
			line.append(tops[i].lerp(tops[i + 1], t) + Vector2(0, 4.0 * t * (1.0 - t) * 11.0))
		ci.draw_polyline(line, Color("c8936a"), 5.6, true)
		ci.draw_polyline(line, Color("f8e6c2"), 3.0, true)
	for i in n + 1:
		if up[i] <= 0.05:
			continue
		var foot := tops[i] + Vector2(0, 27.0 * up[i])
		var h := 36.0 * up[i]
		ci.draw_circle(foot + Vector2(4, 0), 7.0, Color(0.55, 0.6, 0.35, 0.16), true, -1, true)
		for w: Array in [[10.5, "c8936a", 0.0], [7.5, "e9c39b", 1.5]]:
			var r: float = w[0] / 2.0
			ci.draw_line(foot + Vector2(0, -r + w[2]), foot + Vector2(0, -h + r), Color(w[1]), w[0] - (0.0 if w[2] == 0.0 else 0.4), true)
			ci.draw_circle(foot + Vector2(0, -h + r), r, Color(w[1]), true, -1, true)
			ci.draw_circle(foot + Vector2(0, -r - w[2]), r, Color(w[1]), true, -1, true)

# ---------------------------------------------------------------- 画
func _basket() -> Vector2:
	var vs: Vector2 = yard.get_viewport_rect().size
	return Vector2(BASKET.x, vs.y / yard.talk.unit - BASKET.y - yard.talk.low * 0.5) * yard.talk.unit

func _put(ci: CanvasItem, n: String, p: Vector2, size: Vector2, turn: float, a := 1.0, dye := Color.WHITE) -> void:
	ci.draw_set_transform(p, turn, size)
	var t := _load(n)
	ci.draw_texture_rect(t, Rect2(_at(n), t.get_size() / 2.5), false, Color(dye, a))
	ci.draw_set_transform(Vector2.ZERO)

func _draw_over() -> void:
	for b in _bits:
		if b.t < 0.0:
			continue
		if b.fluff:
			_put(_over, "fluff", b.at, Vector2.ONE * b.r, 0.5 * sin(b.t * 2.0 + b.r * 30.0), 1.0 - smoothstep(2.0, 3.2, b.t))
		else:
			var a := 1.0 - smoothstep(0.6, 0.9, b.t)
			_over.draw_circle(b.at, b.r + 0.9, Color("c8936a", a), true, -1, true)
			_over.draw_circle(b.at, b.r, Color("d3ab86", a), true, -1, true)
	if tool_a > 0.0:
		var dark: Color = yard.world.modulate
		var wob := 0.16 * shake * sin(shake * 30.0)
		_put(_over, "trowel_big", tool + Vector2(-8, 6), Vector2.ONE * (0.8 + 0.2 * tool_a), 0.3 + tilt + wob, tool_a, Color.WHITE.lerp(Color(1.0 / dark.r, 1.0 / dark.g, 1.0 / dark.b), 0.2))      # 晚上铲子只亮一点点，才找得到

func _draw_ui() -> void:
	var unit: float = yard.talk.unit
	_ui.scale = Vector2.ONE * unit
	if tool_a > 0.0 or not _fly.is_empty() or ending >= 0.0:
		_draw_basket(unit)
	for q in _fly:
		var a: Vector2 = yard.screen(q.from) / unit
		var b := _basket() / unit + Vector2(0, -44)
		var k: float = q.t
		var p := a.lerp(b, smoothstep(0.0, 1.0, k)) + Vector2(0, -130.0 * sin(PI * k))
		var size: float = q.size * yard.world.scale.x / unit * lerpf(1.15, 0.85, k)
		_put(_ui, q.pic, p, Vector2(-size if q.flip else size, size), q.spin * k, 1.0, yard.world.modulate)
	if on != "" and ending < 0.0 and hint < 5.0:
		_strip("拖着小铲子，碰到杂草就拔起来", smoothstep(0.3, 0.6, hint) * (1.0 - smoothstep(4.6, 5.0, hint)))
	if ask != "":
		_draw_card(unit)

func _strip(s: String, a: float) -> void:
	var wide: float = yard.talk.wide
	Subtitle.put(_ui, s, Vector2(wide / 2.0, yard.talk.top + 81.0), a, Subtitle.SIZE, wide - 24.0)

func _draw_basket(unit: float) -> void:
	var p := _basket() / unit
	var id := on
	var all: int = maxi(1, clumps.get(id, []).size())
	var rest := left_in(id) if id != "" else 0
	var near: float = tool.distance_to(_to(_basket())) if down and _moving else INF
	var a := clampf(tool_a if ending < 0.0 else 1.0 - smoothstep(1.0, 1.4, ending), 0.0, 1.0) * lerpf(0.35, 1.0, smoothstep(60.0, 150.0, near))      # 铲到篮子后面：变淡，看得到草
	var size := Vector2(1.0 + 0.08 * sin(hit * PI), 1.0 - 0.1 * sin(hit * PI))
	var dye: Color = yard.world.modulate          # 篮子画在画面上，不在庭院里，夜色要自己染
	_put(_ui, "basket_s", p, size, 0.0, a, dye)
	_put(_ui, "basket_b", p, size, 0.0, a, dye)
	var many := ceili(9.0 * (all - rest) / all)
	for i in many:
		var x := [0, -16, 16, -8, 9, -22, 22, -3, 5][i] as float
		_put(_ui, "weed%d" % [2, 4, 1, 1, 4, 2, 4, 1, 2][i], p + Vector2(x, -23.0 - 2.6 * (i / 3)), Vector2.ONE * 0.8, x * 0.02, a, dye)
	_put(_ui, "basket", p, size, 0.0, a, dye)
	if rest > 0:
		ScoopKit.text(_ui, "还有 %d 丛" % rest, p + Vector2(0, 20), 16, Color(Color("fff6e2") if night() else ScoopKit.INK, a), true)

func _card_at() -> Vector2:
	var x: Array = BLOCKS[ask].x
	var p: Vector2 = yard.screen(Vector2((x[0] + x[1]) / 2.0, BLOCKS[ask].y[0] - 34.0)) / yard.talk.unit
	return Vector2(clampf(p.x - 118.0, 12.0, yard.talk.wide - 248.0), maxf(p.y - 132.0, yard.talk.top + 56.0))

func _rect() -> Rect2:
	var u: float = yard.talk.unit
	return Rect2((_card_at() + Vector2(15, 58)) * u, Vector2(206, 44) * u)

func _draw_card(_unit: float) -> void:
	var c := _card_at()
	var price := int(COST[ask][1])
	ScoopKit.put(_ui, "card", c)
	ScoopKit.text(_ui, "付一次，绳子里整块都开", c + Vector2(118, 34), 17, ScoopKit.INK, true)
	var r := Rect2(c + Vector2(15, 58), Vector2(206, 44))
	var k := 0.95 if _button else 1.0
	ScoopKit.put(_ui, "go", r.get_center() - r.size * k / 2.0, Vector2.ONE * k)
	var early := YardGrow.level() < int(COST[ask][0])
	var ink := Color(ScoopKit.INK, 0.5 if early else 1.0)
	var word := "%d 级才能铲" % COST[ask][0] if early else "铲开"
	var w := ScoopKit.text_w(word, 20)
	var x := r.get_center().x - (w + 40.0 + ScoopKit.text_w(str(price), 20)) / 2.0
	ScoopKit.text(_ui, word, Vector2(x, r.get_center().y), 20, ink)
	ScoopKit.put(_ui, "coin", Vector2(x + w + 22.0, r.get_center().y), Vector2.ONE * 0.72)
	ScoopKit.text(_ui, str(price), Vector2(x + w + 38.0, r.get_center().y), 20, ink)
