class_name YardGoods
extends RefCounted
## 小店买回来的东西摆在庭院哪里。每样只有一个固定的位置，散开摆；以后小铲子做好了玩家才能自己移动。
## 图和资料在 art/items/kinds.json，写法跟 art/yard/ 一样，所以前后遮挡、挡路、躲猫猫照庭院原本的做法。
## 买了哪些只看 GameSave.d.grow.own，这里不另外存。不认识的 id 跳过，不会弄坏庭院。

const DIR := "res://art/items/"
## id → [x, y]，脚底线正中间
const SPOTS := {
	"sunflower": [850, 730], "star_lights": [330, 372], "tent": [250, 690],
	"goldfish": [590, 600], "chime": [800, 420],
	"bench": [960, 420], "lamp": [1105, 400], "path": [1040, 565], "cushion": [1130, 700],
	"succulent": [1178, 404], "pinwheel": [1725, 430],
	"cat_grass": [1905, 400], "scratcher": [1825, 650], "crate": [2040, 490],
	"hammock": [2290, 390], "blanket": [2190, 700], "umbrella": [2360, 650],
	"cabin": [2555, 420], "wood_fence": [2545, 620], "fountain": [2730, 700],
	# 盆栽：图是 tools/yard/drawn.py 放进来的
	"violet": [575, 820], "gerbera": [2690, 390], "fern": [2190, 520], "crab_cactus": [2375, 865], "strawberry": [1085, 805], "cornflower": [110, 580],
	"bamboo": [2780, 790], "spider_plant": [1790, 505], "calathea": [2495, 535], "peperomia": [400, 790], "air_plant": [690, 405], "fittonia": [260, 460],
	"snapdragon": [2720, 550], "zinnia": [1985, 775], "moth_orchid": [690, 870], "camellia": [335, 865], "hibiscus": [1175, 865], "areca": [2840, 385], "banana": [2130, 385], "coconut": [1745, 865]}
## 猫不躲在里面：没有对应的动作，或躲了整只看不到
const NO_HIDE: Array[String] = ["hammock", "bench", "tent", "cabin"]
## 猫会用：走过去用现有的动作。[动作开头, 身体中间放哪里]
const USE := {"cushion": ["sleep_curl"], "blanket": ["sleep_curl", "sleep_paws", "sleep_flat", "sleep_side", "sleep_belly"], "scratcher": ["stretch"]}
const LIT: Array[String] = ["lamp", "star_lights"]
const FISH := [["goldfish1", Vector2(22, -62)], ["goldfish2", Vector2(100, 38)]]

var yard: Node2D
var kinds := {}
var placed := {}                  # id → yard.items 里的那一份
var _wait: Array[Dictionary] = [] # 刚摆好、猫还站在那里：等它走开才挡路
var _new := []                    # 刚买的 [那一份, 过了多久]：镜头到了才蹦出来
var _spin := {}                   # 会自己转、自己晃的 {节点: [哪一种, 被碰了多少]}
var _glow := {}                   # id → 灯光那张图
var _clock := 0.0
var _dark := night()              # 天黑、天亮那一刻灯自己开关，之后点了照你的

func setup(y: Node2D) -> void:
	yard = y
	kinds = yard._json(DIR + "kinds.json")
	for id: Variant in YardGrow._open().own:
		put(str(id))

## 照存档重新摆：买过的补上，存档里没有的拿掉（测试面板换存档用；平常买东西用 put）
func refresh() -> void:
	var own: Array = YardGrow._open().own
	for id: String in placed.keys():
		if not own.has(id):
			_take(id)
	for id: Variant in own:
		put(str(id))

func _take(id: String) -> void:
	var it: Dictionary = placed[id]
	placed.erase(id)
	_glow.erase(id)
	if id == "bowl":
		yard.food.dress("")
		return
	yard.items.erase(it)
	_wait.erase(it)
	_new = _new.filter(func(q: Array) -> bool: return q[0] != it)
	if it.data.has("block"):
		yard.cat.blocks.erase(yard.cat._patch(it))
	yard.touch.forget(it.nodes)
	for n: Node2D in _spin.keys():
		if it.nodes.has(n) or it.nodes.has(n.get_parent()):
			_spin.erase(n)
	for n: Node2D in it.nodes + ([it.shade] if it.has("shade") else []):
		n.queue_free()

## 摆出来。fresh = 刚买的，等镜头过来才出现
func put(id: String, fresh := false) -> void:
	if placed.has(id):
		return
	if id == "bowl":
		placed.bowl = {}
		yard.food.dress("bowl_mint_")
		return
	if not SPOTS.has(id):
		return
	var home := Vector2(SPOTS[id][0], SPOTS[id][1])
	var foot: Vector2 = home if id == "goldfish" else yard.mover.spot(id, home)
	var it := {}
	if id == "goldfish":
		var nodes: Array[Node2D] = []
		for f: Array in FISH:
			var n: Node2D = yard._sprite(f[0], kinds[f[0]].at, foot + f[1], false, 0.0, yard.ground, DIR)
			nodes.append(n)
			_spin[n] = ["fish", 0.0, n.position]
		yard.ground.move_child(yard.touch, -1)
		it = {"kind": id, "foot": foot, "flip": false, "data": {"layer": "ground"}, "nodes": nodes}
		yard.items.append(it)
	elif kinds.has(id):
		it = yard._place({"kind": id, "x": foot.x, "y": foot.y, "name": id, "home": home}, _data(id), DIR)
		if fresh or YardWeeds.closed(foot):
			yard.mover.room_for(it)
		yard.ground.move_child(yard.touch, -1)          # 水纹、咚都在新东西上面
		_extra(id, it)
	else:
		return
	placed[id] = it
	if it.data.has("block"):
		_wait.append(it)
	if fresh:
		_new.append([it, 0.0])
		_pop(it, 0.0)

## 买之前先问：现在摆不出来的原因；"" = 可以买
func why_not(id: String) -> String:
	if id == "goldfish" and YardWeeds.closed(Vector2(SPOTS.goldfish[0], SPOTS.goldfish[1])):
		return "池塘还长满杂草，先铲开才能养鱼"
	if not SPOTS.has(id) or not kinds.has(id) or id == "goldfish":
		return ""
	var home := Vector2(SPOTS[id][0], SPOTS[id][1])
	var saved: Variant = YardMove._saved().get(id)
	var ok: bool = yard.mover.room_for({"kind": id, "name": id, "foot": home, "flip": false, "data": _data(id), "nodes": []})
	if saved == null:
		YardMove._saved().erase(id)          # 只是问问，不记位置
	else:
		YardMove._saved()[id] = saved
	return "" if ok else "庭院快放不下了，先铲开一块杂草" if YardWeeds.land().size() < YardWeeds.BLOCKS.size() else "庭院放不下了，先搬开一些东西"

## 猫要坐在挡路范围的后面一点，不然它走不到那里；后面那层跟着退，所以猫还是夹在中间
func _data(id: String) -> Dictionary:
	var k: Dictionary = kinds[id].duplicate(true)
	k.no_hide = id in NO_HIDE
	if k.has("hide") and k.has("block") and not k.no_hide:
		k.hide.y = minf(k.hide.y, -k.block[1] - 2.0)
	return k

## 会动的部分、灯光
func _extra(id: String, it: Dictionary) -> void:
	var main: Node2D = it.nodes[-1]
	for q: Array in [["pinwheel", "pinwheel_wheel"], ["chime", "chime_bell"]]:
		if id == q[0]:
			var p: Array = kinds[id].pivot
			var n := _hang(q[1], main)
			n.position = Vector2(p[0], p[1])
			_spin[n] = [id, 0.0]
	if id in LIT:
		_glow[id] = _hang(id + "_glow", main)
		main.move_child(_glow[id], 0 if id == "lamp" else -1)
		it.lit = 0.0
		it.on = night()

func _hang(n: String, to: Node2D) -> Node2D:
	var o := Node2D.new()
	var s := Sprite2D.new()
	s.texture = load(DIR + n + ".png")
	s.centered = false
	s.scale = Vector2.ONE / yard.PX
	s.position = Vector2(kinds[n].at[0], kinds[n].at[1])
	o.add_child(s)
	to.add_child(o)
	return o

static func night() -> bool:
	var h: int = GameSave._local(GameSave.now()).hour
	return h >= 19 or h < 7

func live(d: float) -> void:
	_clock += d
	for it: Dictionary in _wait.duplicate():
		if yard.cat.block(it):
			_wait.erase(it)
	for q: Array in _new:
		if yard.near < 0.12:
			q[1] += d
		_pop(q[0], q[1])
	_new = _new.filter(func(q: Array) -> bool: return q[1] < 0.6)
	for n: Node2D in _spin:
		var s: Array = _spin[n]
		s[1] = maxf(0.0, s[1] - d / 2.2)
		match s[0]:
			"pinwheel": n.rotation += d * (0.5 + 11.0 * s[1] * s[1])
			"chime": n.rotation = sin(_clock * 1.3) * 0.03 + sin(_clock * 9.0) * 0.28 * s[1] * s[1]
			"fish": n.position = s[2] + Vector2(sin(_clock * 0.5 + s[2].x) * 9.0, sin(_clock * 0.8 + s[2].x) * 2.5)
	if _dark != night():
		_dark = night()
		for id: String in _glow:
			if placed.has(id):
				placed[id].on = _dark
	for id: String in _glow:
		var it: Dictionary = placed.get(id, {})
		if it.is_empty():
			continue
		it.lit = move_toward(it.lit, float(it.on), d / 0.4)
		_glow[id].modulate.a = it.lit * (0.9 + 0.1 * sin(_clock * 2.1))
		_glow[id].visible = it.lit > 0.0

## 蹦出来：从脚底长高，过一点再回来
func _pop(it: Dictionary, t: float) -> void:
	var k := clampf(t / 0.5, 0.0, 1.0)
	var c := 1.0 - pow(1.0 - k, 3.0) + 0.16 * sin(PI * k) * (1.0 if k < 1.0 else 0.0)
	for n: Node2D in it.nodes:
		n.scale = Vector2.ONE * maxf(c, 0.001)
	if it.has("shade"):
		it.shade.modulate.a = k

## 点到了：灯开关、风车转、风铃响
func tapped(it: Dictionary) -> void:
	if it.has("lit"):
		it.on = not it.on
	for n: Node2D in _spin:
		if _spin[n][0] == it.kind:
			_spin[n][1] = 1.0

## 附近猫可以用的东西：{it, act, at 身体中间}
func near(what: String, from: Vector2, far: float) -> Dictionary:
	for id: String in USE:
		if placed.has(id) and what in USE[id]:
			var it: Dictionary = placed[id]
			var c: Dictionary = kinds[id].cat
			var at: Vector2 = it.foot + Vector2(c.x, c.y)
			if at.distance_to(from) < far:
				return {"it": it, "at": at}
	return {}

## 脚下是垫子、抓板吗
func soft(p: Vector2) -> bool:
	for id: String in USE:
		if placed.has(id):
			var a: Array = kinds[id].at
			var foot: Vector2 = placed[id].foot
			if absf(p.x - foot.x) < absf(a[0]) * 0.8 and p.y < foot.y and p.y > foot.y + a[1]:
				return true
	return false
