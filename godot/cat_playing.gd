class_name CatPlaying
extends RefCounted
## 猫自己玩一样会动的东西（逗猫棒；以后的纸球、落叶也用这份）：东西在哪、动多快 → 决定做什么。
##   近 → 坐下来拍；远、慢慢的 → 趴低、扭屁股、扑；远、很快 → 追过去，不扭了直接扑；在后面 → 转身；太高 → 抬头看，跳起来够；
##   一直没动 → 等一下、叫你、舔脚。同一种反应不连着来，扑中、扑空、跌一跤也是。
## 猫站在哪、面向哪边由这里管（place、face），舞台照着画。庭院以后直接用这一份。

const MID := 445.0                           # 猫的中间（猫的坐标）
const TURN := 0.18

var player: CatPlayer
var x := 0.0                                 # 猫的中间在场景哪里
var face := 1.0
var size := 0.78
var floor_y := 885.0
var foot := 702.5
var room := Vector2(-900, 1900)              # 可以走到哪
var toy := Vector2.ZERO                      # 场景坐标
var pace := 0.0
var hit := Vector2.ZERO                      # 这一格被拍了：往哪弹（场景坐标的速度）
var grip: Variant = null                     # 被按在哪（场景坐标）

var turning := 0.0
var _hub := 0.0                              # 转身绕哪里
var _still := 0.0
var _behind := 0.0
var _away := 0.0
var _last_end := ""
var _since_flop := 0
var _same := 0                               # 东西没动过，已经玩了几次
var _rest := 0.0
var _plan := ""

func _init(p: CatPlayer) -> void:
	player = p
	size = p.cat.mine.size
	foot = p.cat.mine.foot
	player.play("idle", true)

## 场景 → 猫的坐标
func local(p: Vector2) -> Vector2:
	return Vector2(MID + (p.x - x) / (size * face), foot - (floor_y - p.y) / size)

func world(p: Vector2) -> Vector2:
	return Vector2(x + (p.x - MID) * size * face, floor_y - (foot - p.y) * size)

func place() -> Transform2D:
	var w := face
	var at := x
	if turning > 0.0:
		w = face * cos(PI * minf(turning / TURN, 1.0))
		w = signf(w) * maxf(absf(w), 0.12)
		at = x + (_hub - MID) * size * (face - w)
	return Transform2D(Vector2(size * w, 0), Vector2(0, size), Vector2(at - MID * size * w, floor_y - foot * size))

func _middle() -> float:
	return player.shadow().x

func step(d: float) -> void:
	hit = Vector2.ZERO
	grip = null
	var to := local(toy)
	_still = _still + d if pace < 60.0 else 0.0
	if _still == 0.0:
		_same = 0
	player.watch = to if turning <= 0.0 else null
	if turning > 0.0:
		turning += d
		if turning >= TURN:
			x += (_hub - MID) * size * (face + face)      # 换边以后身体中间还在原地
			face = -face
			turning = 0.0
		player.step(d)
		return
	var mid := _middle()
	_behind = _behind + d if to.x < mid - 30.0 else 0.0
	match player.now:
		"idle", "sit": _think(to, mid, d)
		"bat": _batting(to, d)
		"pounce": _pouncing(to, d)
		"run": _chasing(to)
		"walk": _sneaking(to)
	var quick: float = {"sit_down": 1.75, "stand_up": 1.6}.get(player.now, 1.0)      # 小猫玩的时候坐下、站起来都快一点
	if player.act is PounceAction and player.act.state == "up":
		quick = 1.4
	player.step(d * quick)
	x += player.speed * quick * d * size * face
	x = clampf(x, room.x, room.y)
	var act := player.act
	if act is BatAction and act.hit:
		hit = Vector2(act.power.x * face, act.power.y) * 1500.0
	if act is PounceAction and act.pinned:
		grip = world(act.grip)

func _think(to: Vector2, mid: float, d: float) -> void:
	_rest -= d
	if _behind > (0.12 if pace > 500.0 else 0.35) and to.x < mid - 90.0:
		_hub = mid
		turning = 0.001
		_behind = 0.0
		return
	if _rest > 0.0 and pace < 300.0 or not player.queue.is_empty():
		return
	var sitting := player.now == "sit"
	_under = _under + d if to.x < mid + 130.0 and to.y > 60.0 else 0.0
	if _under > 0.7 or _dodge:
		_under = 0.0
		if sitting:
			_dodge = true
			player.play("stand_up")
			return
		_dodge = true
		if x + face * 700.0 < room.x or x + face * 700.0 > room.y:
			_hub = mid
			turning = 0.001
			return
		player.play("walk")
		return
	var gap := to.x - mid
	if to.x < mid - 90.0:                    # 刚到后面：马上要转身，先别坐下
		return
	if to.x < (800.0 if sitting else 920.0):                          # 近
		if to.y < 60.0:                      # 太高：抬头看着，坐着等它下来
			if not sitting and _still > 1.5:
				player.play("sit_down")
			return
		if not sitting:
			player.play("sit_down")
			return
		if _same >= 4:
			_bored()
			return
		var b := BatAction.new()
		player.play_made("bat", b)
		_same += 1
		return
	if sitting:
		if _same >= 4 and _still > 4.0:
			_bored()
			return
		player.play("stand_up")
		return
	var a := PounceAction.new()
	if gap > 1050.0 or (pace > 650.0 or _same == 0 and randf() < 0.35) and gap > 580.0:
		player.play("run" if gap < 1050.0 or pace > 400.0 or gap > 1350.0 else "walk")
		return
	if _same >= 3:
		_bored()
		return
	a.quick = pace > 800.0 or _same == 0 and randf() < 0.15
	_pounce(a)

func _pounce(a: PounceAction) -> void:
	# 结果：抓到最多；扑空、跌一跤不连着来
	var r := randf()
	_since_flop += 1
	a.end = "hit" if r < 0.55 or _last_end != "hit" and r < 0.8 else "miss"
	if a.end == "miss" and _since_flop > 2 and randf() < 0.6 or _since_flop > 6 and _last_end == "hit":
		a.end = "flop"
	if a.end == "flop" and (x + face * 900.0 < room.x or x + face * 900.0 > room.y):
		a.end = "miss"
	if a.end == "flop":
		_since_flop = 0
	_last_end = a.end
	_same += 1
	_away = 0.0
	player.play_made("pounce", a)

## 趴着的时候继续看东西在哪；跑掉了就站起来，突然变快就不扭了
func _pouncing(to: Vector2, d: float) -> void:
	var a := player.act as PounceAction
	a.toy = to
	match a.state:
		"down", "stare", "wiggle":
			_away = _away + d if to.x < 800.0 or to.x > 1750.0 else 0.0
			a.lost = _away > (0.12 if to.x < 700.0 or pace > 900.0 else 0.45)
			a.go = pace < 420.0 or a._s > 1.6
			a.high = to.y < 330.0
			if a.high:
				a.end = "miss"
		"huh": a.lost = to.x < MID + 60.0
		"fly":
			var land := 880.0 + a.far - a._gone
			if a.end == "hit" and a._s > 0.2 and (absf(to.x - land) > 330.0 or to.y < 330.0):
				a.end = "miss"                # 半路被抽走了

func _batting(to: Vector2, d: float) -> void:
	var b := player.act as BatAction
	b.toy = to
	_away = _away + d if not b.near() else 0.0
	if _away > 0.9 or b.pats >= 3 and _still > 1.0 and not b._on or b.pats >= 7:
		if player.queue.is_empty():
			_away = 0.0
			_rest = randf_range(0.2, 0.7)
			player.play("sit")

func _chasing(to: Vector2) -> void:
	if not player.queue.is_empty():
		return
	var r := player.act
	if to.x < 1130.0 or player.t > 0.6 and pace < 250.0 and to.x < 1400.0:
		if to.x > 700.0:
			r.chase = true
			var a := PounceAction.new()
			a.quick = true
			_pounce(a)
		else:
			player.play("idle")

func _sneaking(to: Vector2) -> void:
	if _dodge:
		if player.queue.is_empty() and (to.x < MID - 560.0 or to.x > MID + 500.0 or player.t > 5.0):
			_dodge = false
			player.play("idle")
		return
	if player.queue.is_empty() and (to.x < 1380.0 or pace > 900.0):
		player.play("idle")

## 羽毛就在头顶、耳朵旁边，拍不到也看不好：站起来往前走几步，再回头扑
var _under := 0.0
var _dodge := false
var _idea := 0
func _bored() -> void:
	if player.now == "sit":
		_same = 9
	if player.now == "idle":
		player.play("sit_down")
		return
	_idea += 1
	_rest = randf_range(2.0, 3.5)
	if _idea % 2 == 1:
		player.play("meow")
	else:
		var b := BatAction.new()
		b.play = false
		b.lick = true
		player.play_made("bat", b)
		player.play("sit")
