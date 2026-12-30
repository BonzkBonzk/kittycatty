class_name YardTraces
extends Node2D
## 「你不在的时候」：打开庭院时，把猫留下的痕迹画出来，说一句。选哪一样、几时说在 game/away.gd，图在 art/traces/（tools/yard/trace_art.py）。
## 接法：庭院最后叫 setup(yard)、加进 ground；点到东西之前先问 tap(庭院的点)。其他什么都不用通知，玩家做过什么自己比出来。
## 加图、加档案要一起写进 export_presets.cfg 的 Yard，不然网页上看不到。
## 痕迹不挡路、不能清、不是任务：没有叹号，过几小时自己淡掉。点了会动一下。东西在画面外时，有一排小脚印从画面里带过去。

const DIR := "res://art/traces/"
const PICS := {"paw": preload("res://art/traces/paw.png"), "dent": preload("res://art/traces/dent.png"), "dent_soft": preload("res://art/traces/dent_soft.png"),
	"fur": preload("res://art/traces/fur.png"), "puddle": preload("res://art/traces/puddle.png"), "kibble": preload("res://art/traces/kibble.png"),
	"leaf_a": preload("res://art/post/leaf_a.png"), "leaf_b": preload("res://art/post/leaf_b.png"), "leaf_c": preload("res://art/post/leaf_c.png"),
	"twig": preload("res://art/post/twig2.png"), "ball": preload("res://art/post/ball.png")}
const PX := 2.5
const FLAT := 0.62                # 脚印贴在地上：看起来扁一点
const STEP := 27.0                # 两个脚印隔多远
const TRAIL := 34                 # 带路的脚印最多几个
const POND := Vector2(590, 600)   # 这两个跟 post/chore_spot.gd 一样
const FENCE := Vector2(24 * 43.4 + 5.6, 274.0)
const PICKET := Vector2(-12, 18)  # 那撮毛离木板的脚多远
const SOFT := {"cushion": Color(0.3, 0.53, 0.57, 0.85), "blanket": Color(0.72, 0.42, 0.36, 0.6)}
const FIXED: Array[String] = ["chest", "bush1", "bush3", "bush4", "bush5", "stone3", "food", "litter"]          # 搬过会说的

## 跟庭院里的小事长得像的痕迹：今天有那件小事就不说，不然会以为也是要做的
const LIKE := {"leaves": ["leaves", "leaf"], "twigs": ["twigs"], "lost_yarn": ["yarn"], "pond": ["wiped", "pond", "new_goldfish"], "fence": ["picket"]}

var yard: Node2D
var bits: Array[Dictionary] = []  # 画出来的每一样 {pic, at, k, turn, col, flat, t 被点了多久}
var q := {}                       # CatAway.now()
var spot := Vector2.INF           # 主要那一样在哪里
var _say := ""
var _a := 0.0
var _tick := 0.0
var _rng := RandomNumberGenerator.new()

func setup(y: Node2D) -> void:
	yard = y
	yard.ground.add_child(self)
	_look()
	if _say != "":
		yard.talk.say(_say)          # 比「正在小睡」先说
		_say = ""
	_a = 1.0

# ---------------------------------------------------------------- 几时出来
func _look() -> void:
	var gone := CatAway.back()
	if gone > 0:
		var got := CatAway.pick(can(gone), gone)
		if not got.is_empty():
			_put(got)
			_say = CatAway.words(got) if not bits.is_empty() else ""
			return
	var had := CatAway.now()
	if had != q:
		_put(had)

func live(d: float) -> void:
	_tick += d
	if _tick >= 1.0:
		_tick = 0.0
		if yard.scoop.state == "" and yard.near == 0.0 and not yard.mover.on and not yard.nails.on and not yard.errand.busy():
			_look()
		CatAway.here()
		_give_way()
	if _say != "" and yard.talk.toast_t >= 4.0 and yard.near == 0.0 and yard.scoop.state == "" and not yard.errand.busy():
		yard.talk.say(_say)
		_say = ""
	_a = move_toward(_a, 1.0, d / 0.8)
	var moving := _a < 1.0
	for b in bits:
		if b.t >= 0.0:
			b.t += d
			moving = true
			if b.t > 1.2:
				b.t = -1.0
				if b.pic == "fur":
					b.pic = ""
	if moving or modulate.a != _a:
		modulate.a = _a
		queue_redraw()

# ---------------------------------------------------------------- 现在画得出来的
func can(gone: int) -> Array:
	var out := []
	for w: String in ["long1", "long2", "leaves", "twigs", "yarn", "fed", "dawn", "night", "dew", "fence", "rub", "deck", "gate", "trowel", "bowl", "chest", "turn", "round", "run", "shop", "leaf", "seats", "mat"]:
		out.append([w, ""])
	for id: String in yard.goods.placed:
		if not YardGoods.SPOTS.has(id) or id == "goldfish" and YardWeeds.closed(POND):
			continue
		if yard.goods.placed[id].has("foot") and yard.errand.on_it(yard.goods.placed[id].foot + Vector2(0, -30)):          # 小事正摆在它上面
			continue
		out.append(["new_" + id if CatAway.LINES.has("new_" + id) else "new_any", id])
		if CatAway.LINES.has(id):
			out.append([id, id])
	for it: Dictionary in yard.items:
		if it.has("name") and not YardWeeds.closed(it.foot) and (yard.goods.placed.has(it.name) or it.kind in FIXED):
			out.append(["moved", it.name])
	if yard.litter.box() > 0:
		out.append(["box", ""])
	if not YardWeeds.closed(POND) and _pond_side(false) != Vector2.INF:
		out.append_array([["wiped", ""], ["pond", ""]])
	if not YardWeeds.closed(FENCE + Vector2(0, 80)) and not _behind(FENCE + PICKET):
		out.append(["picket", ""])
	if not YardWeeds.land().is_empty():
		out.append(["land", ""])
	if not _bush().is_empty():
		out.append(["found", ""])
	var bed := CatAway.bed(yard.cat.id, gone)
	var where: String = {"tree": "bed_tree", "flowers": "bed_flowers", "near": "bed_grass", "far": "bed_grass", "hide": "bed_hide"}.get(bed[0], "")
	if where == "bed_flowers" and _flower().is_empty() or where == "bed_hide" and _bush().is_empty():
		where = ""
	if where != "":
		out.append([where, ""])
		if where == "bed_grass" and bed[1] < CatAway.WARM and not CatRoutine.asleep(yard.cat.id):
			out.append(["warm", ""])
	var no := _like(YardGrow.jobs().map(func(j: Dictionary) -> String: return j.id))
	return out.filter(func(x: Array) -> bool: return not no.has(x[0]))

func _like(jobs: Array) -> Array:
	var out := []
	for id: Variant in jobs:
		out.append_array(LIKE.get(id, []))
	return out

## 庭院里冒出小事了：长得像的收起来，压到的小脚印让开
func _give_way() -> void:
	if bits.is_empty() or q.is_empty():
		return
	var n := bits.size()
	var today: Array = YardGrow.jobs().map(func(j: Dictionary) -> String: return j.id)
	if _like(yard.errand.chores.shown().filter(func(id: String) -> bool: return today.has(id))).has(q.id):
		bits.clear()
		_say = ""
	else:
		var rest := bits.filter(func(b: Dictionary) -> bool: return b.pic != "paw" or not yard.errand.on_it(b.at))
		if not rest.is_empty():
			bits = rest
	if bits.size() != n:
		queue_redraw()

## 小事不要摆在主要的痕迹上（YardErrand 问的）
func on(r: Rect2) -> bool:
	return spot != Vector2.INF and not bits.is_empty() and r.grow(30.0).has_point(spot)

# ---------------------------------------------------------------- 摆出来
func _put(got: Dictionary) -> void:
	bits.clear()
	spot = Vector2.INF
	q = got
	_a = 0.0
	yard.ground.move_child(self, -1)          # 后来才买的垫子不会盖住
	yard.ground.move_child(yard.touch, -1)
	queue_redraw()
	if got.is_empty():
		return
	_rng.seed = int(got.seed)
	var it := _item(str(got.thing))
	if got.thing != "" and it.is_empty():             # 东西不在了
		q = got
		return
	var tree: Vector2 = yard.tree.position
	var mid: float = clampf(yard.first_x, YardWeeds.left() + 150.0, YardWeeds.right(yard.size.x) - 150.0)
	match got.id:
		"long1", "long2":
			for i in 3:
				var y: float = [452.0, 650.0, 762.0][i]
				_walk(Vector2(mid - 250, y + _rng.randf_range(-10, 10)), Vector2(mid + 250, y + _rng.randf_range(-24, 24)), i % 2 == 1)
			spot = _free_near(Vector2(mid + 40, 700), 110)
			_bit("fur", spot)
		"new_cushion", "cushion", "new_blanket", "blanket":
			var c: Dictionary = yard.goods.kinds[it.kind].cat
			spot = it.foot + Vector2(c.x, c.y - (16.0 if it.kind == "blanket" else 14.0))
			_bit("dent_soft", spot, 1.15 if it.kind == "blanket" else 0.9, 0.0, SOFT[it.kind])
			if it.kind == "blanket":
				_bit("fur", spot + Vector2(30, 14))
		"new_path":
			spot = it.foot + Vector2(0, -22)
			_steps(it.foot + Vector2(-104, -20), it.foot + Vector2(104, -30), Color(0.62, 0.5, 0.42))
		"new_goldfish":
			spot = _pond_side(true)
			_bit("dent", spot, 0.9)
		"new_scratcher":
			spot = it.foot + Vector2(-112 if _rng.randf() < 0.5 else 112, -6)
			_bit("fur", spot)
		"new_any", "moved":
			spot = it.foot + Vector2(0, 14)
			_around(it)
		"leaves":
			spot = _free_near(Vector2(mid + _rng.randf_range(-90, 90), 700), 130)
			for i in 6:
				var a := TAU * i / 6.0 + _rng.randf_range(-0.3, 0.3)
				_bit("leaf_" + "abc"[i % 3], spot + Vector2(cos(a) * _rng.randf_range(20, 62), sin(a) * _rng.randf_range(12, 34)), 0.8, _rng.randf_range(0, TAU))
			_walk(spot + Vector2(-120, 22), spot + Vector2(120, -16))
		"twigs":
			spot = _free_near(Vector2(mid + _rng.randf_range(-100, 100), 700), 130)
			_bit("twig", spot, 1.0, _rng.randf_range(-0.5, 0.5))
			_walk(spot + Vector2(-150, 30), spot + Vector2(-34, 6))
		"yarn":
			spot = _free_near(tree + Vector2(_rng.randf_range(-20, 60), 140), 50)
			_bit("ball", spot + Vector2(0, -14))
		"wiped", "pond":
			spot = _pond_side(false)
			if spot == Vector2.INF:
				return
			_wet(spot)
		"picket":
			spot = FENCE + PICKET
			_bit("fur", spot)
		"fed":
			spot = yard.food.spot + Vector2(-46 if _rng.randf() < 0.5 else 46, 8)
			_bit("kibble", spot)
		"land":
			var b := _new_land()
			spot = b.get_center()
			_walk(Vector2(b.position.x + 50, spot.y + 30), Vector2(b.end.x - 50, spot.y - 20))
		"found", "bed_hide":
			var bush := _bush()
			if bush.is_empty():
				return
			spot = _free_near(bush.foot + Vector2(120 if bush.foot.x < mid else -120, 6), 60)
			if got.id == "found":
				_walk(spot + Vector2(-70, 24), spot + Vector2(70, 12))
				_walk(spot + Vector2(60, 46), spot + Vector2(-60, 44))
			else:
				_bit("dent", spot, 0.9)
		"bed_tree":
			spot = _free_near(tree + Vector2(110 if _rng.randf() < 0.5 else -90, 130), 90)
			_bit("dent", spot)
		"bed_flowers":
			var fl := _flower()
			if fl.is_empty():
				return
			spot = _free_near(fl.foot + Vector2(-84, 14), 50)
			_bit("dent", spot)
		"bed_grass", "warm":
			spot = _free_near(Vector2(mid + _rng.randf_range(-130, 130), _rng.randf_range(690, 740)), 90)
			_bit("dent", spot)
		"dawn", "night":
			var up := _rng.randf() < 0.5
			spot = Vector2(mid, 715)
			_walk(Vector2(mid - 240, 760 if up else 690), Vector2(mid + 240, 690 if up else 760), _rng.randf() < 0.5)
		"dew":
			spot = _free_near(Vector2(mid + _rng.randf_range(-130, 130), _rng.randf_range(690, 750)), 60)
			_bit("puddle", spot)
			_walk(spot + Vector2(40, 6), spot + Vector2(190, 34))
		"fence":
			spot = _free_near(Vector2(mid + (170 if _rng.randf() < 0.5 else -170), YardCat.ROOM.position.y + 14), 40)
			_bit("dent", spot, 0.85)
		"rub":
			spot = tree + Vector2(-yard.tree.now.half * yard.tree.size - 26.0, 12)
			_bit("fur", spot)
		"gate":
			spot = _free_near(Vector2(1240, YardCat.ROOM.position.y + 16), 40)
			_walk(spot + Vector2(150, 90), spot + Vector2(10, 14))
		"trowel":
			spot = yard.tree.beside() + Vector2(0, 26)
			_walk(spot + Vector2(-120, 60), spot + Vector2(-8, 2))
			_walk(spot + Vector2(14, 8), spot + Vector2(110, 70))
		"bowl", "chest":
			var one: Array = yard.items.filter(func(x: Dictionary) -> bool: return x.kind == ("food" if got.id == "bowl" else "chest"))
			if one.is_empty():
				return
			spot = one[0].foot + Vector2(0, 14)
			_around(one[0])
		"box":
			spot = yard.litter.position + Vector2(0, 14)
			_steps(spot + Vector2(-20, 8), spot + Vector2(-170, 120), Color.WHITE, true, 44.0)
		"turn":
			spot = _free_near(Vector2(mid, 705), 60)
			_walk(spot + Vector2(-200, 26), spot)
			_walk(spot + Vector2(18, -26), spot + Vector2(70, -150))
		"round":
			spot = _free_near(Vector2(mid + _rng.randf_range(-60, 60), 700), 80)
			_ring(spot, Vector2(62, 36))
		"run":
			spot = Vector2(mid, 715)
			_steps(Vector2(mid - 240, 690), Vector2(mid + 240, 752), Color.WHITE, true, 58.0)
		"shop":
			spot = Vector2(YardShop.SPOT.x, YardCat.ROOM.position.y + 18)
			_walk(spot + Vector2(-190, 70), spot + Vector2(50, 0))
		"leaf":
			spot = _free_near(Vector2(mid + _rng.randf_range(-100, 100), 700), 90)
			_bit("leaf_b", spot, 1.0, _rng.randf_range(0, TAU))
			_ring(spot, Vector2(54, 30), 0.55)
		"seats":
			spot = _free_near(Vector2(mid - 90, 705), 60)
			_bit("dent", spot, 0.72)
			var two := _free_near(spot + Vector2(200, 6), 80)
			_walk(spot + Vector2(56, 0), two - Vector2(56, 0))
			_bit("dent", two, 0.72)
		"mat":
			spot = Vector2(1468, 818) + Vector2(_rng.randf_range(-40, 40), 26)
			_bit("fur", spot)
		"deck":
			var deck: Array = yard.items.filter(func(x: Dictionary) -> bool: return x.kind == "deck")
			if deck.is_empty():
				return
			spot = deck[0].foot + Vector2(0, 34)
			_steps(spot + Vector2(-120, 26), spot + Vector2(96, -14), Color(0.66, 0.47, 0.36))
	_lead()

func _bit(pic: String, at: Vector2, k := 1.0, turn := 0.0, col := Color.WHITE, flat := false) -> void:
	bits.append({"pic": pic, "at": at, "k": k, "turn": turn, "col": col, "flat": flat, "t": -1.0})

## 一排脚印：左右脚轮流；草地上走不到的地方（东西下面、便便、杂草）跳过
func _walk(a: Vector2, b: Vector2, back := false) -> void:
	_steps(b if back else a, a if back else b, Color.WHITE, true)

func _steps(a: Vector2, b: Vector2, col: Color, ask := false, far := STEP) -> void:
	var way := (b - a).normalized()
	var n := int(a.distance_to(b) / far)
	var bend := _rng.randf_range(-16, 16)
	for i in n + 1:
		var t := float(i) / maxi(1, n)
		var p := a.lerp(b, t) + Vector2(0, sin(t * PI) * bend) + way.orthogonal() * (6.0 if i % 2 else -6.0) * Vector2(1, 0.7)
		if not ask or open_at(p):
			_bit("paw", p, _paw(), way.angle() + PI / 2.0 + _rng.randf_range(-0.14, 0.14), Color(col, lerpf(0.62, 1.0, t)), true)

func _paw() -> float:
	return 0.95 if yard.cat.kitten else 1.2

## 绕着一样东西走一圈
func _around(it: Dictionary) -> void:
	var b: Array = it.data.get("block", [70, 24])
	var r := Vector2(float(b[0]) + 26.0, float(b[1]) * 0.5 + 26.0)
	var c: Vector2 = it.foot - Vector2(0, float(b[1]) * 0.5)
	var n := int(TAU * (r.x + r.y) * 0.5 / STEP)
	for i in n:
		var a := TAU * i / n
		var p := c + Vector2(cos(a) * r.x, sin(a) * r.y) * (1.06 if i % 2 else 0.95)
		if sin(a) > -0.45 and (open_at(p) or not YardWeeds.closed(p) and sin(a) > 0.2):          # 后面被它自己挡住
			_bit("paw", p, _paw(), Vector2(-sin(a) * r.x, cos(a) * r.y).angle() + PI / 2.0, Color.WHITE, true)

## 草地上走一圈；much = 走多少圈
func _ring(c: Vector2, r: Vector2, much := 1.0) -> void:
	var n := int(TAU * (r.x + r.y) * 0.5 * much / STEP)
	for i in n:
		var a := TAU * much * i / n + 0.6
		var p := c + Vector2(cos(a) * r.x, sin(a) * r.y) * (1.08 if i % 2 else 0.94)
		if open_at(p):
			_bit("paw", p, _paw(), Vector2(-sin(a) * r.x, cos(a) * r.y).angle() + PI / 2.0, Color.WHITE, true)

func _wet(p: Vector2) -> void:
	_bit("puddle", p)
	var way := signf(p.x - POND.x)
	_steps(p + Vector2(34 * way, 8), p + Vector2(130 * way, 40), Color(0.72, 0.95, 1.25), true)

## 东西在画面外：从画面里走一排脚印过去
func _lead() -> void:
	if spot == Vector2.INF:
		return
	var half: float = yard.get_viewport_rect().size.x / yard.zoom / 2.0
	var from: float = yard.look_x
	if absf(spot.x - from) < half - 40.0:
		return
	var way := signf(spot.x - from)
	var a := Vector2(from + way * (half - 150.0), 716)
	var b := Vector2(spot.x - way * 60.0, clampf(spot.y + 24.0, YardCat.ROOM.position.y, 760))
	if a.distance_to(b) > TRAIL * STEP:
		b = a + (b - a).normalized() * TRAIL * STEP
	_walk(a, b)

# ---------------------------------------------------------------- 地方
## 草地上空着、看得到
func open_at(p: Vector2) -> bool:
	if not YardCat.ROOM.has_point(p) or YardWeeds.closed(p) or not yard.cat._free(p) or yard.cat._covered(p) or _behind(p):
		return false
	if (p - POND).length_squared() < 300.0 * 300.0 and ((p - POND) / Vector2(225, 142)).length() < 1.0:
		return false
	for it: Dictionary in yard.items:
		if it.kind in YardGoods.USE and absf(p.x - it.foot.x) < 100.0 and p.y < it.foot.y + 6.0 and p.y > it.foot.y - 90.0:
			return false
	if yard.errand.on_it(p):
		return false
	for x: Dictionary in yard.litter.list("lawn"):
		if yard.litter.at(x).distance_to(p) < 40.0:
			return false
	return true

## 前面有东西挡住，看不到
func _behind(p: Vector2) -> bool:
	for it: Dictionary in yard.items:
		var a: Array = [-75.0, -105.0] if it.kind == "litter" else it.data.get("at", []) if it.data.layer == "stand" and it.kind != "tree" else []
		if not a.is_empty() and it.foot.y > p.y and it.foot.y - p.y < -float(a[1]) and absf(p.x - it.foot.x) < absf(a[0]) + 8.0:
			return true
	return false

func _free_near(p: Vector2, far: float) -> Vector2:
	var most := -INF
	var best := p
	for i in 60:
		var c := p + Vector2(_rng.randf_range(-far, far), _rng.randf_range(-far, far) * 0.4) * minf(1.0, 0.2 + i / 30.0)
		var ok := 0.0
		for e: Vector2 in [Vector2.ZERO, Vector2(-44, 0), Vector2(44, 0), Vector2(0, 14), Vector2(0, -14)]:
			ok += float(open_at(c + e))
		ok -= 2.0 * float(absf(c.x - yard.cat.position.x) < 120.0 and absf(c.y - yard.cat.position.y) < 60.0)          # 不要压在猫下面
		for x: Dictionary in yard.litter.list("lawn"):                       # 也不要在便便的聊天框后面
			ok -= 2.0 * float((yard.litter.at(x) + Vector2(30, -30)).distance_to(c) < 85.0)
		ok -= 3.0 * float(_behind(c))
		if ok > most:
			most = ok
			best = c
		if ok >= 5.0:
			break
	return best

func _item(name_: String) -> Dictionary:
	if name_ == "goldfish":
		return yard.goods.placed.get("goldfish", {})
	for it: Dictionary in yard.items:
		if it.get("name", "") == name_ and not YardWeeds.closed(it.foot):
			return it
	return {}

func _near_kind(list: Array) -> Dictionary:
	var best := {}
	for it: Dictionary in yard.items:
		if it.kind in list and not YardWeeds.closed(it.foot) and it.foot.y < 800.0 and (best.is_empty() or absf(it.foot.x - yard.first_x) < absf(best.foot.x - yard.first_x)):
			best = it
	return best

func _bush() -> Dictionary:
	return _near_kind(["bush1", "bush3", "bush4", "bush5"])

func _flower() -> Dictionary:
	return _near_kind(["daisy_pink", "daisy_cream"])

func _pond_side(front: bool) -> Vector2:
	if front:
		return POND + Vector2(150, 126)
	for by: Vector2 in [Vector2(240, 40), Vector2(244, -20), Vector2(222, 82), Vector2(-244, 30), Vector2(-240, -30), Vector2(130, 138), Vector2(-130, 138), Vector2(20, 150)]:
		if not YardWeeds.closed(POND + by) and not yard.cat._covered(POND + by) and not _behind(POND + by):          # 石头边猫走不到，看得到就好
			return POND + by
	return Vector2.INF

func _new_land() -> Rect2:
	var id: String = str(YardWeeds.land()[-1]) if not YardWeeds.land().is_empty() else ""
	if not YardWeeds.BLOCKS.has(id):
		return Rect2(yard.first_x - 200, 660, 400, 80)
	var b: Dictionary = YardWeeds.BLOCKS[id]
	return Rect2(b.x[0], maxf(b.y[0], 380.0), b.x[1] - b.x[0], minf(b.y[1], 790.0) - maxf(b.y[0], 380.0))

# ---------------------------------------------------------------- 点
## 点到痕迹：动一下。true = 点到了
func tap(p: Vector2) -> bool:
	for i in range(bits.size() - 1, -1, -1):
		var b := bits[i]
		if b.pic == "" or b.pic == "paw" and b.at.distance_to(p) > 20.0 or b.at.distance_to(p) > 34.0:
			continue
		if b.t < 0.0:
			b.t = 0.0
			b.way = 1.0 if p.x < b.at.x else -1.0
			yard.talk.play({"puddle": "water", "leaf_a": "leaves", "leaf_b": "leaves", "leaf_c": "leaves", "twig": "crate", "paw": "tab"}.get(b.pic, "put_grass"))
		return true
	return false

# ---------------------------------------------------------------- 画
func _draw() -> void:
	for b in bits:
		if b.pic == "":
			continue
		var at: Vector2 = b.at
		var k: float = b.k
		var turn: float = b.turn
		var col: Color = b.col
		if b.t >= 0.0:
			var t: float = b.t
			var hop := sin(minf(t / 0.35, 1.0) * PI)
			match b.pic:
				"fur":                                   # 被风吹走
					at += Vector2(b.way * 60.0 * t + 8.0 * sin(t * 7.0), -70.0 * t)
					turn += 1.5 * t * b.way
					col.a *= 1.0 - smoothstep(0.5, 1.15, t)
				"ball":
					var go: float = smoothstep(0.0, 1.0, t / 1.2)
					at.x += b.way * 26.0 * sin(go * PI)
					turn += b.way * 1.5 * sin(go * PI)
				"puddle":
					for w in 2:
						var r := t - 0.25 * w
						if r > 0.0:
							draw_set_transform(at, 0.0, Vector2(1.0, 0.42))
							draw_arc(Vector2.ZERO, 6.0 + 24.0 * r, 0.0, TAU, 40, Color(1, 1, 1, 0.9 * maxf(0.0, 1.0 - r)), 2.4, true)
				"leaf_a", "leaf_b", "leaf_c", "twig":
					at.y -= 12.0 * hop
					turn += 0.8 * b.way * smoothstep(0.0, 0.35, t) * (1.0 - smoothstep(0.35, 1.2, t))
				_:
					k *= 1.0 + 0.16 * hop
		var x := Transform2D(turn, Vector2(k, k), 0.0, Vector2.ZERO)
		if b.flat:
			x = Transform2D(0.0, Vector2(1.0, FLAT), 0.0, Vector2.ZERO) * x
		x.origin = at
		draw_set_transform_matrix(x)
		var pic: Texture2D = PICS[b.pic]
		if b.pic == "ball":
			draw_set_transform(b.at + Vector2(at.x - b.at.x, 14), 0.0, Vector2(1.0, 0.3))
			draw_circle(Vector2.ZERO, 19.0, Color(0.62, 0.69, 0.42, 0.5), true, -1.0, true)
			draw_set_transform_matrix(x)
		draw_texture_rect(pic, Rect2(-pic.get_size() / PX / 2.0, pic.get_size() / PX), false, col)
	draw_set_transform(Vector2.ZERO)
