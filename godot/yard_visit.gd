class_name YardVisit
extends Node
## 你在庭院做小事的时候，猫有时来凑热闹：坐在旁边看（watch）、喵一声（meow）、跑进来坐在你正在做的地方（run）。
## 不会每次都来，也不会连着两次同一种。睡着、累了、正在吃、正在躲猫猫：不拉它过来。
## 猫只用现有的动作：走、坐下、喵、站起来。跑进来只会弄乱一点点，坐几秒就自己跑出去。

const KINDS: Array[String] = ["watch", "meow", "run"]
const CHANCE := 0.65             # 上次没来：这次来的机会
const AGAIN := 0.4               # 上次来过
const SOON := Vector2(1.5, 5.0)  # 开始做以后几秒才来
const MESS := {"leaves": 2, "twigs": 3, "lost_yarn": 1, "pond": 3, "fence": 1}      # 一趟最多弄乱几次
const HURRY := 2.8               # 走快几倍；照平常走，你做完了它还没到
const DASH := 3.1
const EDGE := 60.0               # 猫有多宽（离画面边多远才看不到）
const SIT := 2.0                 # 坐在正中间多久

var yard: Node2D
var chores: Node                 # YardChores
var kind := ""                   # 这一次来做什么；"" = 不来
var want := ""                   # 测试面板指定下一次
var state := ""                  # "" 没有在做事  wait 等一下才来  come 走过来  in 跑进来  out 让开  stay 坐着看
var last := ""
var area := Rect2()
var job := ""
var _left := 0                    # 这一趟还可以弄乱几次
var _wait := 0.0
var _step := Vector2.INF         # 跑进来：上一次弄乱东西是在哪里

func setup(y: Node2D, c: Node) -> void:
	yard = y
	chores = c

## 它现在有没有空过来
func idle() -> bool:
	var c: YardCat = yard.cat
	return not (c.player.act is LieAction or c.player.now == "doze" or c.bed != "" or c.busy_eating() or c.playing() or c.finding or c.petting() or CatRoutine.asleep(c.id) or CatRoutine.drowsy(c.id) > 0.5 or yard.food.waiting())

func begin(id: String, r: Rect2) -> void:
	job = id
	area = r
	state = ""
	kind = ""
	if not idle():
		return
	var c: YardCat = yard.cat
	c.hold = true
	state = "wait"
	_wait = randf_range(SOON.x, SOON.y)
	if want != "":
		kind = want
		want = ""
		_wait = 0.8
	elif randf() < (CHANCE if last == "" else AGAIN):
		kind = KINDS.filter(func(k: String) -> bool: return k != last).pick_random()
	last = kind
	c._drop()
	c.plan.assign(["seat"])
	if area.grow_individual(50, 5, 50, 100).has_point(c.position):          # 本来就在那里：先让开
		_aside()

## 做到一半，测试面板马上叫它来
func now(k: String) -> bool:
	if state == "" and not idle():
		return false
	yard.cat.hold = true
	kind = k
	last = k
	state = "wait"
	_wait = 0.0
	return true

func end() -> void:
	var c: YardCat = yard.cat
	if state != "" or c.hold:
		c.hold = false
		c.trot = 0.0
		c.player.watch = null
		if not c.petting() and not c.plan.has("pet") and not c.busy_eating():
			c.way = []
			c.plan.assign(["seat", "wait 2"])
	state = ""
	kind = ""

func live(d: float, tool: Vector2) -> void:
	if state == "":
		return
	var c: YardCat = yard.cat
	if c.petting() or c.plan.has("pet") or c.busy_eating():          # 你正在摸它
		c.trot = 0.0
		c.player.watch = null
		if state != "wait":
			state = "stay"
		return
	match state:
		"wait":
			_wait -= d
			if _wait <= 0.0 and kind != "" and c.plan.is_empty() and c.way.is_empty():
				_come()
			elif c.plan.is_empty() and c.way.is_empty() and yard.sees(c.position.x, 0.0):
				_look(tool)
		"come":
			if _idle():
				state = "stay"
				if kind == "meow":
					c.plan.assign(["wait 0.5", "meow"])
		"in":
			_mess()
			if _idle():
				_wait -= d
				_look(tool)
				if _wait <= 0.0:
					_aside()
					state = "out"
		"out":
			if _idle():
				state = "stay"
		"stay": _look(tool)

func _idle() -> bool:
	var c: YardCat = yard.cat
	return c.plan.is_empty() and c.way.is_empty() and c.player.now == "sit" and c.player.queue.is_empty()

## 眼睛跟着你手上的东西
func _look(p: Vector2) -> void:
	var c: YardCat = yard.cat
	c.player.watch = c.body.get_global_transform().affine_inverse() * (yard.world.transform * p) if c.player.now == "sit" and p.is_finite() else null

func _come() -> void:
	var c: YardCat = yard.cat
	c.player.watch = null
	var seat := _middle() if kind == "run" else _beside()
	if seat == Vector2.INF:
		if kind == "run":                        # 那里坐不下，就在旁边看
			kind = "watch"
			seat = _beside()
		if seat == Vector2.INF:
			kind = ""
			return
	c.trot = DASH if kind == "run" else HURRY
	_walk_in(seat)
	_go(seat)
	state = "in" if kind == "run" else "come"
	_wait = SIT
	_step = Vector2.INF
	_left = MESS.get(job, 1)

func _aside() -> void:
	yard.cat.trot = HURRY
	yard.cat.player.watch = null
	var c: YardCat = yard.cat
	for dir: float in [c.face, -c.face]:                     # 往前直直走出去，不转来转去
		for i in 12:
			var p := Vector2(area.get_center().x + dir * (area.size.x / 2.0 + 60.0 + 8.0 * i), c.position.y)
			if _ok(p) and c._straight(c.position, p):
				c.send(p, dir)
				return

func _go(seat: Vector2) -> void:
	yard.cat.send(seat, signf(area.get_center().x - seat.x) if absf(area.get_center().x - seat.x) > 8.0 else yard.cat.face)

## 坐得下、看得到
func _ok(p: Vector2) -> bool:
	var c: YardCat = yard.cat
	return YardCat.ROOM.has_point(p) and c._free(p) and not c._covered(p)

## 旁边哪里坐得下，还在推近的画面里、不挡住要做的东西。近的先
func _beside() -> Vector2:
	var c: YardCat = yard.cat
	var vs: Vector2 = yard.get_viewport_rect().size
	var big := maxf(vs.y / yard.size.y, vs.x / yard.size.x) * float(yard.close)
	var half := vs / big / 2.0
	var best := Vector2.INF
	var least := INF
	var gap := 14.0 if area.size.x < 120.0 else 34.0          # 栅栏那件推得很近，两边位子小
	for x in range(-240, 241, 10):
		for y in range(-130, 260, 13):
			var p := area.get_center() + Vector2(x, y + 0.5)
			if area.grow_individual(gap, 0, gap, 0).has_point(p) or p.y > area.end.y and p.y - 80.0 < area.end.y and absf(x) < area.size.x / 2.0 + gap:          # 坐在前面，头会挡住
				continue
			var off: Vector2 = p - yard.aim
			if absf(off.x) > half.x - 20.0 or off.y - 90.0 < -half.y * 0.95 or off.y > half.y * 0.66 or not _ok(p):          # 下面有「返回」
				continue
			var far := p.distance_to(c.position) * 0.3 + absf(x) * 0.5 + (60.0 if y > 0 else 0.0)
			if far < least:
				least = far
				best = p
	return best

func _middle() -> Vector2:
	var best := Vector2.INF
	for x in range(-int(area.size.x * 0.4), int(area.size.x * 0.4) + 1, 10):
		for y in range(-int(area.size.y / 2.0) - 4, int(area.size.y / 2.0) + 5, 4):
			var p := area.get_center() + Vector2(x, y)
			if area.grow(4).has_point(p) and _ok(p) and (best == Vector2.INF or p.distance_to(area.get_center()) < best.distance_to(area.get_center())):
				best = p
	return best

## 画面里看不到它，就从画面边走进来，不用等它走完整个庭院
func _walk_in(seat: Vector2) -> void:
	var c: YardCat = yard.cat
	if yard.on_screen(c.position, EDGE):
		return
	var side := 1.0 if c.position.x > seat.x else -1.0
	for s: float in [side, -side]:
		for i in 60:
			var p := seat + Vector2(s * (60.0 + 4.0 * i), [0.0, 14.0, -14.0, 40.0, -40.0][i % 5])
			if _ok(p) and not yard.on_screen(p, EDGE) and c._straight(p, seat):
				c.position = p
				c.face = -s
				c.scale = Vector2(-s, 1)
				c.player.play("idle", true)          # 看不到的时候已经站好了
				return

## 跑过去的时候踩到东西：每走一小段叫小事自己弄乱一点（最多几次由它挡）
func _mess() -> void:
	var c: YardCat = yard.cat
	if _left <= 0 or not c.player.walking() or not area.grow(12).has_point(c.position):
		return
	if _step == Vector2.INF or _step.distance_to(c.position) > 34.0:
		_step = c.position
		_left -= int(chores.bother(c.position, c.face))
