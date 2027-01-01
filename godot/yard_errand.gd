class_name YardErrand
extends Node
## 小纸条的五件小事直接出现在庭院里：什么时候冒出来、放在哪里、冒小叹号、点了就做。怎么做在 post/chore_spot.gd，猫来凑热闹在 yard_visit.gd。
## 跟大树上的小纸条是同一件：今天有哪几件只问 YardGrow.jobs()，做完两边一起消失，金币只给一次。
## 庭院里最多两件（MOST），另外一件只在纸条上。没看到、不想做都没关系，不提醒、不扣东西。

const MOST := 2
const NEXT := Vector2(40, 80)    # 做完一件，几秒后才冒下一件；画面外的可以早一点
const EARLY := 12.0
const SIZE := Vector2(240, 170)  # 扫落叶、捡树枝、找毛线球要多大一块空草地
const FIXED: Array[String] = ["fence", "pond"]
## 空草地的正中间，从大树附近开始往外
const SITES: Array[Vector2] = [Vector2(1732, 600), Vector2(1186, 650), Vector2(1700, 716), Vector2(1220, 760), Vector2(1880, 560), Vector2(2190, 560), Vector2(2200, 720), Vector2(870, 560), Vector2(890, 640), Vector2(250, 540), Vector2(2560, 540), Vector2(2420, 760)]

var yard: Node2D
var chores := YardChores.new()
var visit := YardVisit.new()
var _next := 0.0
var _tick := 0.0
var _clue := Node2D.new()        # 毛线球那件：草丛前面掉了一截毛线，不说是哪一丛
var _at := {}                    # id → 摆在哪里

func setup(y: Node2D) -> void:
	yard = y
	add_child(chores)
	chores.setup(yard)
	add_child(visit)
	visit.setup(yard, chores)
	yard.ground.add_child(_clue)
	_clue.draw.connect(_draw_clue)
	chores.started.connect(func(id: String) -> void: visit.begin(id, chores.area(id)))
	chores.ended.connect(_ended)

func _ended(id: String, done: bool) -> void:
	visit.end()
	if done:
		_at.erase(id)
		_next = randf_range(NEXT.x, NEXT.y)

## 平常的画面、没有在做别的事
func calm() -> bool:
	return yard.near == 0.0 and yard.goal == 0.0 and yard.scoop.state == "" and not yard.mover.on and not yard.shop.on and not yard.nails.on and yard.weeds.on == "" and yard.weeds.ask == "" and chores.cur == null and not chores.open_

## 第一次玩还在字幕教的时候先不出现，一次只学一样
func _learning() -> bool:
	return GameSave.d.has("story") and not YardTeach.done().has("cat")

func marks() -> Array:
	return chores.shown().filter(func(id: String) -> bool: return _at.has(id)) if yard != null and calm() else []

func busy() -> bool:
	return chores.cur != null or chores.open_

func input(e: InputEvent) -> bool:
	return yard != null and chores.input(e)

func tap(p: Vector2) -> bool:
	return yard != null and chores.tap(p)

func mark(id: String) -> Vector2:
	return chores.mark(id)

func start(id: String) -> void:
	if calm() and chores.shown().has(id):
		chores.start(id)

func live(d: float) -> void:
	if yard == null:
		return
	_next -= d
	_tick -= d
	if _tick <= 0.0 and calm():
		_tick = 0.5
		_refresh()
	chores.live(d)
	_clue.queue_redraw()
	visit.live(d, chores.tool_spot())

func _draw_clue() -> void:
	var s: ChoreSpot = chores.spots.get("lost_yarn")
	if s == null or s._step != 0:
		return
	var line := PackedVector2Array()
	for i in 41:
		var t := i / 40.0
		line.append(s.lawn + Vector2(lerpf(-58.0, 50.0, t) + 13.0 * sin(t * TAU * 3.3), 26.0 + (10.0 - 5.0 * t) * cos(t * TAU * 3.3) + 14.0 * t * t))
	_clue.draw_polyline(line, Color(Color("c97d70"), s._seen()), 3.4, true)
	_clue.draw_polyline(line, Color(Color("eda89c"), s._seen()), 1.9, true)

func _refresh() -> void:
	var want: Array = YardGrow.jobs().map(func(j: Dictionary) -> String: return j.id)
	var out: Array = chores.shown()
	for id: String in out:
		if not want.has(id) or not FIXED.has(id) and _at.has(id) and not _clear(_at[id], id):          # 过了一天、纸条换了，或东西搬到它上面
			chores.hide(id)
			_at.erase(id)
	if _learning() or chores.shown().size() >= MOST or _next > NEXT.x - EARLY:
		return
	for id: String in want:
		if chores.shown().has(id) or _leaving(id):
			continue
		var at := spot(id)
		if at == Vector2.INF or _next > 0.0 and yard.sees(at.x, 130.0):
			continue
		put(id, at)
		return

## 上一次的还在慢慢淡掉：等它收好再摆（歪掉的栅栏要先装回去）
func _leaving(id: String) -> bool:
	return chores.get_children().any(func(n: Node) -> bool: return n is ChoreSpot and n.job == id and not chores.spots.values().has(n))

func put(id: String, at: Vector2) -> void:
	_at[id] = at
	chores.show(id, at)

## 放哪里。INF = 现在没有位子
func spot(id: String) -> Vector2:
	if id == "fence":
		return YardChores.FENCE
	if id == "pond":
		return YardChores.POND
	var ok := SITES.filter(func(p: Vector2) -> bool: return _clear(p, id))
	return ok.slice(0, 3).pick_random() if not ok.is_empty() else Vector2.INF

## 这块草地是空的：开好了、没有东西、没有便便、猫不在上面、也没有别的小事
func _clear(p: Vector2, id: String) -> bool:
	var r := Rect2(p - SIZE / 2.0, SIZE)
	for q: Vector2 in [r.position, r.end, Vector2(r.position.x, r.end.y), Vector2(r.end.x, r.position.y)]:
		if YardWeeds.closed(q):
			return false
	for it: Dictionary in yard.items:
		if (it.data.has("block") or it.kind == "trowel") and it.kind != "tree" and r.grow_individual(16, 6, 16, 16).has_point(it.foot):
			return false
	if r.intersects(Rect2(yard.food.spot - Vector2(60, 40), Vector2(120, 60))) or yard.litter.blocks().any(func(b: Rect2) -> bool: return b.intersects(r)):
		return false
	if not _at.has(id) and yard.traces.on(r):          # 猫留下的痕迹（yard_traces.gd）先让它看得到
		return false
	for other: String in _at:
		if other != id and not FIXED.has(other) and absf(_at[other].x - p.x) < SIZE.x + 60.0 and absf(_at[other].y - p.y) < SIZE.y + 40.0:
			return false
	return _at.has(id) or not r.grow(20).has_point(yard.cat.position)

## 猫自己散步、睡觉不会停在小事上面
func on_it(p: Vector2) -> bool:
	for id: String in _at:
		if Rect2(_at[id] - SIZE / 2.0, SIZE).grow_individual(20, 0, 20, 30).has_point(p) and not FIXED.has(id):
			return true
	return false

## 测试面板：马上叫出这一件，镜头滑过去。false = 池塘那块还没铲开
func call_out(id: String) -> bool:
	var g := YardGrow._open()
	g.day.jobs = ([id] + g.day.jobs.filter(func(x: String) -> bool: return x != id)).slice(0, 3)
	g.day.done = mini(int(g.day.done), GrowTable.JOB_MAX - GrowTable.JOB_SHOW)
	if not YardGrow.jobs().any(func(j: Dictionary) -> bool: return j.id == id):
		return false
	for x: String in chores.shown():
		chores.hide(x)
	_at.clear()
	_next = NEXT.y
	while _leaving(id):
		await get_tree().process_frame
	var at := spot(id)
	if at == Vector2.INF:
		return false
	put(id, at)
	yard._look(at.x)
	return true
