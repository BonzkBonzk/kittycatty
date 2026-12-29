class_name YardCat
extends Node2D
## 猫自己在庭院里过日子：现在该睡还是该玩、去哪里，问 CatRoutine（照真实时间）；这里只负责走过去、坐好、播动作。
## 这个节点的位置 = 站着时身体正下方的脚底点，跟物品的脚底线一起决定谁盖住谁。

const SCALE := 0.125             # cat drawing -> yard points: a sitting cat is about 130 points wide
const MID := 470.0               # in the cat drawing: middle of the standing cat, and the floor
const FLOOR := 872.0
const TEMPO := 1.6               # walking only
static var ROOM := Rect2(100, 335, 1760, 460)     # where it strolls; the front strip (y 755-795) is always free
static var HOME := Rect2(800, 610, 150, 100)   # 刚打开时猫在这一段（开场的画面中间），由摆放表给
const STEP := Vector2(40, 24)    # way-finding grid; one step sideways may go one row up or down
const STEEP := 0.7              # it is drawn from the side, so it never walks straight up or down
const LIE_AHEAD := 40.0          # 睡觉时身体中间比站着的位置往前多少
## 走去睡的几种睡姿；肚子朝天是很信任才会睡的，所以少一点（以后照好感度）
const BEDS := ["curl", "curl", "paws", "paws", "flat", "side", "side", "belly"]
const HALF := 56.0               # the cat needs this much floor to each side

var yard: Node2D
var body := CurveCat.new()
var player: CatPlayer
var kitten := false              # 小猫：同一套动作、自己的图。只有中猫才有的动作（跑、另外四种睡姿、奶凶）换成它会的，看 beds()、YardPet
var shade := Node2D.new()
var face := 1.0                  # 1 = looks right
var way: PackedVector2Array = []
var plan: Array[String] = ["wait 5", "stand", "stroll", "wait 2", "stroll", "sit"]
var wait := 0.0
var arrived := false             # this walk is over, the last step is still being finished
var turning := 0.0
var bed := ""                     # 正累累地走去睡觉：到了以后用哪种睡姿
var hide_in := {}                 # the thing it sits behind
var hide_at := ""                # 指定躲哪一种，"tree" 或 "bush"（测试版的按钮）；"" = 它自己选
var hold := false                # 玩家在搬东西：不做作息的事，坐着看
var goal_at := Vector2.ZERO      # 叫它去哪里（send）
var goal_face := 1.0
var trot := 0.0                  # 走快几倍（0 = 平常）：你在做小事，它赶着来看
var finding := false             # 刚被找到，正走出来跟你打招呼
var hid := 0.0                   # 躲好多久了
var called := false               # 有饭吃了：睡着也起来，不等睡够
var nudge := Vector2.ZERO        # 坐下时顺便补上走到盆边差的那几点
var rng := RandomNumberGenerator.new()
var blocks: Array[Rect2] = []    # the patches of floor the things stand on
var _grid := Paths.new()
var _cols := 0
var _rows := 0

func setup(y: Node2D) -> void:
	yard = y
	var s := OS.get_environment("YARD_SEED")
	if s != "":
		rng.seed = s.to_int()
	position = HOME.get_center()
	dress(grown())
	yard.shadows.add_child(shade)
	shade.draw.connect(_draw_shade)

func _ready() -> void:
	_play_on(body)
	_make_grid()                         # 身体放好了才知道吃饭坐哪里、盆边哪里不能走

## 存档里它长大了没有
func grown() -> bool:
	var c: Variant = GameSave.d.cats.get(id)
	return not c is Dictionary or c.get("age", "adult") != "kitten"

## 换成小猫或中猫的样子，从坐着开始
func dress(big: bool) -> void:
	if player != null:
		player.clear()
		body.queue_free()
		body = CurveCat.new()
	kitten = not big
	body.art = art(big)
	body.garden = kitten
	body.ready.connect(func() -> void: fit(body, SCALE, Vector2(-MID, -FLOOR) * SCALE))
	add_child(body)
	if player != null:
		_play_on(body)

func _play_on(b: CurveCat) -> void:
	player = CatPlayer.new(b)
	player.without = later(kitten)
	player.eat = CatEat.beside(b)
	player.eat.stays = true

## 小猫第三批（奶凶、四种躺着睡）我还没说可以，庭院先不用，照旧退后几步、蜷着睡；说可以就把这里清空
static func later(small: bool) -> Array[String]:
	var out: Array[String] = []
	if small:
		out.assign(["refuse", "sleep_paws", "sleep_flat", "sleep_side", "sleep_belly"])
	return out

static func art(big: bool) -> GDScript:
	return CurveArt if big else load("res://curve_art_kitten.gd")

## 中猫的图上 (0, 0) 放在 at、放大 k 的地方，这只猫该怎样放：照它自己的大小，脚踩同一条线，站着时中间也一样（curve_test.gd 也是这样放）
static func fit(b: CurveCat, k: float, at: Vector2) -> void:
	var s: float = b.mine.size
	b.scale = Vector2.ONE * k * s
	b.position = at + Vector2(500.0 * (1.0 - s), 888.6 - b.mine.foot * s) * k

## 它自己图上的点 → 离脚底点多远（庭院的点，面向右）
func off(p: Vector2) -> Vector2:
	return body.position + p * body.scale

## 坐下时往前走多少：矮的猫后脚踩得比较浅（跟 sit_down.gd 一样算）
func sit_step() -> float:
	return SIT_STEP * body.mine.size * CatAction.rest("sit", body.mine).paws.FN.off.x / CatAction.rest("sit").paws.FN.off.x

func live(d: float) -> void:
	var fast := pace()
	player.step(d * fast)
	if trot > 0.0:
		player.clock -= d * (fast - 1.0)          # 走得快，眨眼和呼吸照平常
	var go := player.speed * body.scale.x * fast * d
	if player.walking() and not way.is_empty() and not arrived:
		_walk(go)
	else:
		position.x += face * go
	if called and player.act is LieAction:
		player.hurry()
		if player.queue.is_empty():
			player.play("idle")
	if nudge != Vector2.ZERO:                       # 坐下的头两秒脚本来就在挪，几点的差看不出来
		var part := nudge * minf(1.0, d * fast / maxf(d * fast, 2.0 - player.t)) if player.now == "sit_down" else nudge
		position += part
		nudge -= part
	if turning > 0.0:
		_turn(d)
	else:
		_think(d)
	_mew()
	_clue(d)
	visible = yard.near > 0.0 or yard.sees(position.x, 130.0)
	shade.visible = visible and not yard.goods.soft(position)          # 影子是草地的颜色，在垫子上不画
	var on := player.shadow()
	shade.position = position + Vector2(face * (off(Vector2(on.x, 0)).x + 25.0 * SCALE), 0)
	shade.scale.x = on.y * body.mine.size / 430.0

## 动作放快几倍：走路本来就快一点；玩家刚倒了猫粮，赶着来吃，起身、走、坐下都快
func pace() -> float:
	if trot > 0.0 and bed == "":
		return trot if player.walking() else 1.6 if player.now in ["stand_up", "sit_down"] else 1.0
	if player.walking():
		return (3.1 if position.distance_to(yard.food.spot) > 200.0 else 2.6) if eager and bed == "" else TEMPO          # 远的时候小跑，快到了就慢下来
	return 1.8 if eager and player.now in ["stand_up", "sit_down"] else 1.0

## 嘴一张开就出声。在画面外也听得到，小声一点
var _mews := 0
func _mew() -> void:
	var a := player.act as MeowAction
	if a == null or player.t < a.mews[0].at:
		_mews = 0
	elif _mews < a.mews.size() and player.t >= a.mews[_mews].at:
		yard.talk.play(YardSound.voice(a.mews[_mews].snd, kitten), 1.0, 1.0 if yard.sees(position.x, 60.0) else 0.35)
		_mews += 1

## 正在玩躲猫猫：从跑去躲，到被找到或自己走出来
func playing() -> bool:
	return not hide_in.is_empty() and not finding

## 躲好了没有
func hiding() -> bool:
	return not hide_in.is_empty() and player.now in ["sit", "doze"]

## 躲着的时候，前面的草丛会动一动；越久没找到动得越勤、越大。没有箭头，也没有声音
func _clue(d: float) -> void:
	if not hiding():
		hid = 0.0
		return
	var every := 5.0 if hid < 15.0 else 3.0
	if fmod(hid + 2.0, every) + d >= every:
		yard.touch.stir(hide_in, 0.6 if hid < 15.0 else 1.0)
	hid += d

## 被找到了：先抬头叫一声，再走出来坐好（坐下来又被挡住就再走一次）
func found() -> void:
	_tries = 0
	finding = true
	plan = ["seat", "meow", "pet_out", "pet_sit", "pet_out", "pet_sit", "wait 2", "found_end"]
	CatRoutine.touch(id)
	_drop()

# --- what next ------------------------------------------------------------------

func _think(d: float) -> void:
	_routine(d)
	if not way.is_empty():
		if not player.walking() and player.queue.is_empty():
			var dir := signf(way[0].x - position.x)
			if dir != 0.0 and dir != face:
				turning = 0.001
			else:
				player.play("walk_tired" if bed != "" else "walk")
				arrived = false
		return
	if player.now == "walk" and player.queue.is_empty() and not player.act.stopping:
		player.play("idle")            # 刚要起步就被叫去吃饭：没有要去的地方了，站住，不然会一直走出庭院
	if not player.now in ["sit", "idle"] or not player.queue.is_empty():
		return                         # busy
	if wait > 0.0:
		wait -= d
		return
	if plan.is_empty():
		_new_plan()
	var todo: String = plan.pop_front()
	match todo.get_slice(" ", 0):
		"up":
			hide_in = {}
			if player.now == "sit":
				player.play("stand_up")
		"seat":
			if player.now != "sit":
				plan.push_front("sit")
		"go":
			for i in 8:
				var to := _place(todo.get_slice(" ", 1))
				if plan.back().begins_with("bed") and position.distance_to(to) > 450.0:
					return                          # 想睡了，不走那么远，就在附近睡
				_go(to)
				if not way.is_empty() and _turns() < 2:
					return
		"there": CatRoutine.arrived(id)
		"nap":
			player.play("doze")                 # 一直打瞌睡，下一件事来了才醒
		"meow":
			player.play("meow")
		"wait": wait = todo.get_slice(" ", 1).to_float()
		"stand":
			hide_in = {}
			if player.now == "sit":
				player.play("stand_up")
		"stretch", "stretch_now":
			if todo == "stretch" and rng.randf() < 0.75:          # 附近有猫抓板就走过去伸
				var use: Dictionary = yard.goods.near("stretch", position, 420.0)
				if not use.is_empty() and _go_on(use.at, 0.0):
					plan.push_front("stretch_now")
					return
			if _free(position + Vector2(LIE_AHEAD * face, 0)):          # 伸完会往前一步
				player.play("stretch")
		"bed":
			bed = todo.get_slice(" ", 1)
			var soft: Dictionary = yard.goods.near(bed, position, 420.0) if rng.randf() < 0.65 else {}
			if not soft.is_empty() and _go_on(soft.at, 10.0):          # 附近有软坐垫、野餐垫
				return
			for i in 12:                  # 累了走不远，也不绕路
				_go(_spot(60.0, 130.0))
				if _turns() == 0 and not way.is_empty() and _room_to_lie():
					return
			way = []
			bed = ""
		"doze":
			player.play("doze")
			player.play("sit")                  # 打瞌睡会一直睡，后面有动作在等才会自己醒
		"sit":
			var x := position.x + face * 60.0        # sitting down takes a step forward
			if x < ROOM.position.x - 40.0 and face < 0.0 or x > ROOM.end.x + 40.0 and face > 0.0:
				turning = 0.001                      # not into the edge of the yard: first turn round
				plan.push_front("sit")
			elif hide_in.is_empty() and _free(position) and not _free(position + Vector2(sit_step() * face, 0)) and _free(position - Vector2(sit_step() * face, 0)):
				turning = 0.001                      # 坐下会往前一点：前面是盆就先转身
				plan.push_front("sit")
			else:
				if hide_in.get("kind", "") == "tree" and position.distance_to(_tree_stop(face)) < 16.0:
					nudge = _tree_stop(face) - position
					nudge.y = clampf(nudge.y, -absf(nudge.x), absf(nudge.x))          # 不会直直往上滑
				player.play("sit_down")
		"stroll":
			for i in 8:                   # a walk that turns back and forth looks lost: rather go somewhere else
				_go(_spot())
				if _turns() < 2:
					return
			way = []
		"eat_go": _to_bowl()
		"eat_sit":
			if face != eat_face:
				turning = 0.001
				plan.push_front("eat_sit")
			elif position.distance_to(_bowl_stop()) > 30.0:        # 没走到
				plan.push_front("eat_go")
			else:
				nudge = _bowl_stop() - position
				player.play("sit_down")
		"eat_now":
			var lv: Vector2 = yard.food.portion()
			if lv.y > lv.x:
				position = _bowl_seat()
				eager = false
				player.eat.turn_dish(eat_face != EAT_FACE)
				player.play_made("eat", EatAction.new(hunger, lv.x, lv.y))
				yard.food.eating = true
		"eat_done":
			yard.food.eaten()
		"eat_off":                             # 站起来以后离盆太近，先往外走，不踩过盆
			way = [position + Vector2(70.0 * -eat_face, 0)]
		"to":
			if position.distance_to(goal_at) > 12.0:
				_go(goal_at)
		"turn":
			if face != goal_face:
				turning = 0.001
		"pet_out": _come_out()
		"pet_sit":
			if player.now != "sit":
				plan.push_front("sit")
		"pet": yard.pet.play_pet()
		"found_end": finding = false
		"hide": _hide(todo.trim_prefix("hide").strip_edges())

func _new_plan() -> void:
	called = false
	eager = false
	if hold:
		plan.assign(["wait 1"] if player.now == "sit" else ["seat", "wait 1"])
		return
	if yard.food.waiting():                      # 盆里有还没吃的
		feed(yard.food.hungry())
		return
	if by_clock:
		var r := CatRoutine.now(id)
		var act: String = r.get("act", "")
		if r.get("n", -1) != _n and not busy_eating():      # 刚好这一刻换下一件事：留给 _routine 照步骤做，不然这一件会整件漏掉，躲着的猫要多等一轮才出来
			_ask = 0.0
			plan = ["wait 0.1"]
			return
		if act == "stroll":
			plan = ["up", "stroll", "wait 1.5"]
		elif act == "sleep":
			plan = _steps(r)
		elif act == "listen" and player.now == "idle":
			plan = ["wait 2"]
		else:
			plan = ["seat", "wait 3"]
		return
	if player.now == "idle":                     # 下面都从坐着开始
		plan = ["sit"]
		return
	plan = ["wait %.1f" % rng.randf_range(3, 8)]
	if hide_in.is_empty() and rng.randf() < 0.45:
		plan.append_array(["doze", "wait 2"] as Array[String])
	plan.append("stand")
	if rng.randf() < 0.4:
		plan.append("stretch")
	for i in rng.randi_range(1, 3):
		plan.append_array(["stroll", "wait %.1f" % rng.randf_range(0.6, 2.5)] as Array[String])
	if player.can("sleep_curl") and rng.randf() < 0.4:
		plan.append_array(["bed sleep_" + beds()[rng.randi() % beds().size()], "wait 1.5"] as Array[String])
	if rng.randf() < 0.4:
		plan.append("hide")
	plan.append("sit")

# --- eating ---------------------------------------------------------------------

const EAT_FACE := -1.0           # 盆照从右边吃、面向左的样子摆
var eat_face := EAT_FACE         # 这一次从哪边吃：它在哪边就从哪边，不绕过盆（_side）
var eager := false               # 玩家刚倒了猫粮：赶着来
const SIT_STEP := 250.0 * SCALE  # 坐下时往前走多少（sit_down.gd 的 TUCK）
const EAT: Array[String] = ["eat_go", "eat_sit", "eat_now", "eat_done", "wait 1.5", "stand", "eat_off", "wait 1", "stroll", "wait 1", "sit"]
var hunger := 0.0

## 小猫吃完会喵一声（我说的：「吃完猫粮 也喵一声」）
func _meal() -> Array[String]:
	var out := EAT.duplicate()
	if kitten:
		out.insert(out.find("eat_done") + 1, "meow")
	return out

## 这只猫会的睡姿
func beds() -> Array:
	return BEDS.filter(func(b: String) -> bool: return player.can("sleep_" + b))

## 作息说的睡姿它不会，就蜷着睡
func _bed(n: String) -> String:
	return n if player.can(n) else "sleep_curl"

# --- 照时间过日子 -----------------------------------------------------------------

var id := "c1"
var by_clock := true             # false = 不看时间，随便走走坐坐躲躲（check_yard.gd 用来快转查走路）
var _n := -1                     # 正在做 CatRoutine 的第几件事
var _ask := 0.0

## 刚打开：猫已经在画面中间那一带做它的事了，不用从头演
func appear() -> void:
	if not by_clock:
		return
	var r := CatRoutine.now(id)
	if r.is_empty():
		return
	_n = r.n
	for i in 200:
		var p := Vector2(rng.randf_range(HOME.position.x, HOME.end.x), rng.randf_range(HOME.position.y, HOME.end.y))          # 不会被便便的聊天框挡住脸
		if _free(p) and _free(p + Vector2(LIE_AHEAD, 0)) and not _covered(p):
			position = p
			break
	plan = ["wait 4"]
	if r.asleep:
		player.play(_bed(r.do[0]), true)
		player.t = 8.0                          # 早就睡着了

func _routine(d: float) -> void:
	_ask -= d
	if not by_clock or _ask > 0.0 or petting() or finding or hold or yard.focus == "cat" or yard.stroke.far():
		return
	_ask = 0.5
	player.drowsy = CatRoutine.drowsy(id)
	var r := CatRoutine.now(id)
	if r.is_empty() or r.n == _n:
		return
	_n = r.n
	if busy_eating() or r.act == "eat" and not _food_left():          # 正在吃，或盆里这一份吃完了
		return
	var n := CatRoutine.news(id)
	near_you = n.with or n.tired or near_you and r.act == "sleep"
	_drop()
	plan = _steps(r)

## 陪你的时候、累了去睡的时候留在画面里，不然玩家看不到它累了
var near_you := false

## i = 第几次找位置：先只找画面里的，一直找不到才放宽
func _here(x: float, i: int) -> bool:
	return not near_you or i >= 60 or yard.sees(x, -90.0)

func _food_left() -> bool:
	var lv: Vector2 = yard.food.portion()
	return lv.y > lv.x

## 一件事 → 要一步一步做什么
func _steps(r: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var what: String = r.do[0]
	if what in ["eat", "eat_hungry"]:
		hunger = yard.food.hungry()
		_tries = 0
		return _meal()
	if r.act == "wind":                       # 累了：先坐着撑一下，再打哈欠、点头
		if not yard.sees(position.x, -30.0):  # 你滑到别处了：先走过来
			out.assign(["up", "go near"])
		out.append_array(["seat", "wait 7", "nap"])
		return out
	if r.at == "hide" and not r.asleep:
		out.assign(["up", "hide " + hide_at, "seat", "there"])
		hide_at = ""
	elif r.at != "":
		out.assign(["up", "go " + r.at, "there"])
	for a: String in r.do:
		match a:
			"stretch": out.append_array(["up", "stretch", "seat"])
			"walk": out.append_array(["up", "stroll", "wait 1.5", "stroll", "wait 1", "stroll", "wait 1.5"])
			"idle": out.append_array(["up", "wait 20"])
			"sit": out.append("seat")
			"doze": out.append_array(["seat", "nap"])
			"meow": out.append_array(["seat", "meow"])
			_: out.append_array(["up", "bed " + _bed(a)])
	return out

## 放下手上的事，好去做下一件。睡着的慢慢醒，走着的停下来
func _drop() -> void:
	wait = 0.0
	if player.act is LieAction or bed != "":
		called = true                       # 不睡了；走去睡的路上：就地躺一下就起来（累累走只接得上躺下）
		if not way.is_empty() and not arrived:
			var near_ := position + Vector2(14.0 * face, 0)
			var on: Array[Vector2] = []
			var from := position
			if _hidden(near_) or _hidden(near_ + Vector2(40.0 * face, 0)):                 # 正走过树后面：照原路走，一走出来就躺；整条路都被挡住就走到底
				for p in way:
					var leg := p - from
					var far := 14.0
					while far < leg.length() and (_hidden(from + leg.normalized() * far) or _hidden(from + leg.normalized() * (far + 40.0))):          # 躺下还会往前一点
						far += 10.0
					if far < leg.length():
						on.append(from + leg.limit_length(minf(far + 14.0, leg.length())))
						break
					on.append(p)
					from = p
				way = on
			else:
				way = [near_]
		return
	way = []
	if player.now in ["idle", "stand_up", "stretch"] or player.walking():
		hide_in = {}                        # 还在走去躲的路上
	if player.walking() and player.queue.is_empty():
		player.play("idle")
	elif player.now == "doze" and player.queue.is_empty():
		player.act.nap = 0.0
		player.play("sit")

## 作息说的地方 → 庭院里的一个空位
func _place(at: String) -> Vector2:
	var foot := Vector2(yard.look_x, 0)
	var kinds: Array = CatRoutine.T.SPOTS[at]
	var best := INF
	for it in yard.items:
		if it.kind in kinds and it.foot.distance_to(position) < best and at != "fence":
			best = it.foot.distance_to(position)
			foot = it.foot
	for i in 80:
		var side := 1.0 if rng.randf() < 0.5 else -1.0
		var p := foot + Vector2(side * rng.randf_range(70, 200), rng.randf_range(-20, 70))
		match at:
			"near": p = Vector2(foot.x + rng.randf_range(-150, 150), rng.randf_range(690, 790))
			"far": p = Vector2(foot.x + rng.randf_range(-170, 170), rng.randf_range(ROOM.position.y, 460))
			"fence": p = Vector2(position.x + rng.randf_range(-260, 260), ROOM.position.y + rng.randf_range(0, 20))
			"pond": p = foot + Vector2(side * rng.randf_range(225, 290), rng.randf_range(-60, 80))
			"food": p = _bowl_stop() + Vector2(rng.randf_range(10, 90), rng.randf_range(-60, 10))
		if ROOM.has_point(p) and absf(p.x - position.x) > 70.0 and _here(p.x, i) and _free(p) and not _hidden(p) and not yard.errand.on_it(p):
			return p
	return _spot()
var _tries := 0

## 来吃饭。how = 有多饿 0 到 1，决定吃多快。随时可以叫：走着、坐着、躲着、打瞌睡、睡着
func feed(how: float) -> void:
	if busy_eating():
		return
	hunger = how
	eager = true
	finding = false
	CatRoutine.touch(id)                 # 睡着的被叫起来吃，晚点会补觉
	called = true
	_tries = 0
	wait = 0.0
	plan = _meal()
	if player.act is LieAction or bed != "":
		pass                                # 走去睡的路上：到了躺一下就起来
	elif player.walking():
		way = []
		if player.queue.is_empty():
			player.play("idle")
	else:
		way = []
		if player.now == "doze":
			player.poke()

## 玩家要搬东西：躲着的走出来，坐着看。睡着的不吵它
func stay() -> void:
	hold = true
	finding = false
	if player.act is LieAction or player.now == "doze" or bed != "":
		return
	_tries = 0
	plan = ["pet_out", "seat"]
	_drop()

## 去 seat 坐下，脸朝 dir（YardVisit）。seat = 坐好以后的脚底点；走不到就在原地坐着
func send(seat: Vector2, dir: float) -> void:
	goal_face = dir
	goal_at = seat - Vector2(sit_step() * dir, 0)
	if not ROOM.has_point(goal_at) or not _free(goal_at):
		goal_at = seat
	_drop()
	plan.assign(["up", "to", "turn", "seat"])

## 东西放到它站的地方：起来走开几步
func step_aside() -> void:
	if not (player.act is LieAction or player.now == "doze"):
		plan = ["up", "stroll", "seat"]

## 点了它：停下来、坐好，让人摸。睡着的会醒，躲在东西后面的会走出来
func come_pet() -> void:
	if petting():
		return
	_tries = 0
	finding = false
	plan = ["pet_out", "pet_sit", "pet"]
	CatRoutine.touch(id)
	if player.now == "doze":
		player.poke()                       # 坐着打瞌睡的会吓一跳
	_drop()

func petting() -> bool:
	return player.now in ["pet", "refuse"]

## 不摸了：坐一下再去做自己的事
func end_pet() -> void:
	if bed == "":
		way = []
	plan = ["wait 2"]
	CatRoutine.done(id)
	while "pet" in player.queue:                # 正退后躲开就走了：坐下就好
		player.queue.erase("pet")
	if petting() and not player.queue.has("sit"):
		player.queue.clear()
		player.play("sit")

func _come_out() -> void:
	_tries += 1
	if hide_in.is_empty() and not _covered(position) or _tries > 4:
		return
	if player.now == "sit":
		plan = (["stand", "pet_out"] as Array[String]) + plan
		return
	var best: PackedVector2Array = []
	var least := INF
	for i in 12:                               # 找不到不转弯的，就走最短的那条，不然会绕很久才出来
		_go(_spot(60.0, 200.0))
		if way.is_empty():
			continue
		var far := position.distance_to(way[0]) + 200.0 * _turns()
		for k in range(1, way.size()):
			far += way[k - 1].distance_to(way[k])
		if far < least:
			least = far
			best = way
		if _turns() == 0:
			break
	way = best
	plan.push_front("pet_out")

## 点到猫了没有（庭院的点）
func hit(p: Vector2) -> bool:
	if player.act is LieAction:
		return Rect2(position + Vector2(-72, -72), Vector2(144, 84)).has_point(p)
	return body.hit(body.get_global_transform().affine_inverse() * (yard.world.transform * p), 90.0)

## 镜头看着它的哪里
func middle() -> Vector2:
	if kitten:                           # 它小，坐、站、躺都差不多在脚底点中间
		return position + Vector2(0, -46.0 * body.mine.size)
	return position + Vector2(face * off(Vector2(player.view().x - 60.0, 0)).x, -46.0 * body.mine.size)

func busy_eating() -> bool:
	return plan.has("eat_done") or player.now == "eat"

## 吃的时候坐在哪里：吃饭动作画的盆，要刚好叠在庭院的盆上
func _bowl_seat(dir := eat_face) -> Vector2:
	return yard.food.spot - off(body.mine.eat.get("bowl", CatBowlView.MIDDLE)) * Vector2(dir, 1)

func _bowl_stop(dir := eat_face) -> Vector2:
	return _bowl_seat(dir) - Vector2(sit_step() * dir, 0)

## 从哪边吃：走过去再转好身，哪边快就哪边；被东西挡住的那边不算
func side() -> float:
	var best := EAT_FACE
	var least := INF
	var was := [way, eager]
	eager = true
	for dir: float in [EAT_FACE, -EAT_FACE]:
		var at := _bowl_stop(dir)
		if not ROOM.has_point(at) or not _free(at) or _covered(at):
			continue
		_go(at)
		if way.is_empty() and position.distance_to(at) > 4.0:
			continue
		var cost := _cost(way)
		if signf(at.x - (way[-2].x if way.size() > 1 else position.x)) == -dir:
			cost += 55.0          # 走到了还要转身
		if cost < least:
			least = cost
			best = dir
	way = was[0]
	eager = was[1]
	return best

func _to_bowl() -> void:
	if player.now != "idle":                 # 坐着：先站起来
		plan = (["stand", "eat_go"] as Array[String]) + plan
		return
	if _tries == 0 and not (yard.focus == "food" and yard.goal == 1.0):          # 镜头推近时已经选好了边（yard.gd open_bowl）
		eat_face = side()
	elif _tries == 2:                        # 这边走不到，换一边
		eat_face = -eat_face
	_tries += 1
	if _tries > 4:                           # 找不到路：算了，等一下再来，不要一直试
		called = false
		plan = []
		return
	var to := _bowl_stop()
	if position.distance_to(to) > 150.0 and not yard.on_screen(position, 90.0):
		for i in 60:                         # 画面看不到它，就从画面外近一点的地方走进来，不用等它走完整个庭院；先找最近的
			var p := to + Vector2(-eat_face * (100.0 + 4.0 * i), rng.randf_range(-70, 0))
			if ROOM.has_point(p) and _free(p) and not yard.on_screen(p, 80.0) and _straight(p, to):
				position = p
				face = eat_face
				scale = Vector2(face, 1)
				break
	if position.distance_to(to) > 4.0:
		_go(to)

## 躺下来身体会往前伸，前面也要有空位
func _room_to_lie() -> bool:
	var end := way[way.size() - 1]
	var front := end + Vector2(LIE_AHEAD * signf(end.x - (position.x if way.size() == 1 else way[way.size() - 2].x)), 0)
	return ROOM.has_point(front) and _free(front) and not _hidden(front) and not yard.errand.on_it(end)

func _spot(near := 140.0, far := 460.0) -> Vector2:
	for i in 100 if near_you else 40:
		var p := Vector2(clampf(position.x + rng.randf_range(near, far) * (1 if rng.randf() < 0.5 else -1), ROOM.position.x, ROOM.end.x), rng.randf_range(ROOM.position.y, ROOM.end.y))
		if absf(p.x - position.x) > minf(near, 100.0) and _here(p.x, i) and _free(p) and not _hidden(p) and not yard.errand.on_it(p):
			return p
	return position

## 走到一样平的东西上面，身体中间刚好在 at；ahead = 接下来的动作身体会往前多少。走不直就算了
func _go_on(at: Vector2, ahead: float) -> bool:
	var first := signf(at.x - position.x)
	for dir: float in [first, -first]:
		var to := at - Vector2(ahead * dir, 0)
		if absf(to.x - position.x) < 60.0 or not _here(to.x, 0) or not _free(to) or not _free(at) or _hidden(at):
			continue
		_go(to)
		if way.is_empty() or _turns() > 0:
			continue
		var from := position if way.size() == 1 else way[way.size() - 2]
		if signf(to.x - from.x) == dir:
			return true
	way = []
	return false

## 躲到附近的东西后面。kind = 只躲名字这样开头的，多远都去，先找最近的
var careful := false             # 找路时整片都找一遍，不靠运气
func _hide(kind := "") -> void:
	var bend := 2 if kind == "" else 5          # 平常转来转去才走得到的就不去
	var near: Array[Dictionary] = []
	for it in yard.items:
		if it.data.has("hide") and not it.data.get("no_hide", false) and it.kind.begins_with(kind) and not YardWeeds.closed(it.foot) and (kind != "" or absf(it.foot.x - position.x) < 700.0 and _here(it.foot.x, 0)) and _free(_hole(it)):
			near.append(it)
	near.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return absf(a.foot.x - position.x) < absf(b.foot.x - position.x) if kind != "" else a.kind == "tree" and b.kind != "tree")
	while not near.is_empty():
		var it: Dictionary = near.pop_at(0 if kind != "" or near[0].kind == "tree" and rng.randf() < 0.6 else rng.randi() % near.size())      # 最爱躲大树
		if it.kind == "tree":
			if _hide_tree(it, bend):
				return
			continue
		var at := _hole(it)
		careful = true
		_go(at)
		careful = false
		if way.is_empty() or _turns() > bend:
			way = []
			continue
		hide_in = it
		# it sits down a little behind where it stops, so walk on by that much
		var from := position if way.size() == 1 else way[way.size() - 2]
		way[way.size() - 1].x += 120.0 * body.scale.x * signf(at.x - from.x)
		return
	if kind == "tree":                          # 站在树正前面、左右都有盆，要转太多次：先往旁边走开一点，挑全程最短的
		var here := position
		var best: PackedVector2Array = []
		var least := INF
		for x: float in [-300.0, -210.0, -130.0, 130.0, 210.0, 300.0]:
			for y: float in [440.0, 500.0, 560.0]:
				var side := Vector2(yard.tree.position.x + x, y)
				_go(side)
				if way.is_empty() or _turns() > 2 or not _free(side):
					continue
				var out := way
				position = side
				if _hide_tree(yard.tree.item, bend):
					out.append_array(way)
					var far := here.distance_to(out[0])
					for k in range(1, out.size()):
						far += out[k - 1].distance_to(out[k]) + 60.0          # 转身也要时间
					if far < least:
						least = far
						best = out
				position = here
		way = best
		hide_in = yard.tree.item if not best.is_empty() else {}

## 躲大树要坐得准，不然不是整只不见就是整只露出来：坐下前要停在哪里
func _tree_stop(dir: float) -> Vector2:
	var at: Vector2 = yard.tree.hole(dir, _peek)
	if kitten and yard.tree.level >= 14 and not _peek:          # 小猫短，尾巴才露得出来
		at.x -= 66.0 * dir
	return at - Vector2(sit_step() * dir, 0)
var _peek := false

func _hide_tree(it: Dictionary, bend: int) -> bool:
	_peek = rng.randf() < 0.5
	var first := 1.0 if position.x < it.foot.x else -1.0
	for dir: float in [first, -first]:
		var at := _tree_stop(dir)
		_go(at)
		if way.is_empty() or _turns() > bend:
			continue
		var from := position if way.size() == 1 else way[way.size() - 2]
		if signf(at.x - from.x) == dir:
			hide_in = it
			return true
	for dir: float in [first, -first]:          # 走过去的方向不对：绕到另一边再走进来
		var at := _tree_stop(dir)
		var from := at - Vector2(110.0 * dir, 0)
		if not range(0, 111, 10).all(func(x: int) -> bool: return _free(from + Vector2(x * dir, 0))):
			continue
		_go(from)
		if not way.is_empty() and _turns() <= bend:
			way.append(at)
			hide_in = it
			return true
	way = []
	return false

## where the cat sits when it hides in this thing: moves along with the thing
func _hole(it: Dictionary) -> Vector2:
	if it.kind == "tree":
		return _tree_stop(1.0 if position.x < it.foot.x else -1.0)
	return it.foot + Vector2(it.data.hide.x * (-1 if it.flip else 1), it.data.hide.y - (50.0 if kitten else 0.0))          # 小猫矮，坐后面一点，耳朵才露得出来

# --- walking --------------------------------------------------------------------

func _walk(go: float) -> void:
	var gap := way[0] - position
	var ends := way.size() == 1 or signf(way[1].x - way[0].x) != face       # stand still here, or turn round
	if gap.x * face > 0.0:
		position.y += clampf(gap.y * minf(go / absf(gap.x), 1.0), -1.07 * steep() * go, 1.07 * steep() * go)
	position.x += face * go
	var left := (way[0].x - position.x) * face
	var stops: bool = player.act.stopping or not player.queue.is_empty()
	if ends:
		if left < (3.0 if bed != "" else 7.0) and not stops:
			if bed != "":
				player.act.least = 0.0
				player.play(bed)               # 走到了：站住，就地趴下睡
				bed = ""
			player.play("idle")                # finishes its step, then stands
		if stops and player.act.amp < 0.02:
			way.remove_at(0)
			arrived = true
	elif left <= 0.0:
		way.remove_at(0)

## turns round on the spot: a small crouch, gathers itself, and is the other way round (never thin as paper)
func _turn(d: float) -> void:
	turning += d / 0.18
	var k := minf(turning, 1.0)
	var h := sin(PI * k)
	scale = Vector2(face * (1.0 if k < 0.5 else -1.0) * (1.0 - 0.22 * h), 1.0 - 0.08 * h)
	if k >= 1.0:
		face = -face
		scale = Vector2(face, 1)
		turning = 0.0

## 赶着来吃：可以走斜一点，少绕一段
func steep() -> float:
	return 0.82 if eager else STEEP

## how many times the way changes between left and right
func _turns() -> int:
	var n := 0
	var dir := 0.0
	var at := position
	for p in way:
		var s := signf(p.x - at.x)
		if s != 0.0 and s != dir:
			n += 1 if dir != 0.0 else 0
			dir = s
		at = p
	return n

func _go(to: Vector2) -> void:
	way = []
	if to == position:
		return
	var gap: Vector2 = position - yard.food.spot
	if gap.x != 0.0 and absf(gap.x) < 70.0 and absf(gap.y) < 20.0 and not _free(position):      # 就在盆边：先往外走，不跨过盆
		var here := position
		var out := Vector2(70.0 * signf(gap.x), 0)
		position += out
		_go(to)
		position = here
		if not way.is_empty():
			way.insert(0, here + out)
		return
	if _straight(position, to):
		way = [to]
		return
	# one corner is nicest: try some, keep the one with the fewest turns, then the shortest
	var best := INF
	var turn := 55.0 if eager else 150.0 if careful else 400.0          # 平常宁可走远一点也少转身
	var left := maxf(minf(position.x, to.x) - 260.0, ROOM.position.x)
	var right := minf(maxf(position.x, to.x) + 260.0, ROOM.end.x)
	for i in 750 if eager or careful else 150:
		var c := Vector2(rng.randf_range(left, right), rng.randf_range(ROOM.position.y, ROOM.end.y))
		if eager or careful:                 # 赶着来吃、要去躲：整片一格一格找，找到的一定是最短的那条
			c = Vector2(lerpf(left, right, (i % 30) / 29.0), lerpf(ROOM.position.y, ROOM.end.y, (i / 30) / 24.0))
		var cost := position.distance_to(c) + c.distance_to(to)
		if (c.x - position.x) * face < 0.0:
			cost += turn
		if (to.x - c.x) * (c.x - position.x) < 0.0:
			cost += turn
		if cost < best and absf(c.x - position.x) > 60.0 and absf(c.x - to.x) > 60.0 and _free(c) and _straight(position, c) and _straight(c, to):
			best = cost
			way = [c, to]
	if best < INF and not eager:
		return
	if careful or eager:
		var two := _two_corners(to, left, right, best)
		if not two.is_empty():
			way = two
			best = _cost(two)
			if not eager:
				return
	var one := way                          # 赶着来：绕一个弯的和一格一格找的，比哪条短
	way = []
	for id in _grid.get_point_ids():
		_grid.set_point_disabled(id, not _free(_grid.get_point_position(id)))
	var from := position
	if not _free(position + Vector2(0, 10)):      # behind something: first out along its back
		from.y -= STEP.y * 0.7
	var p := _grid.get_point_path(_first(from), _grid.get_closest_point(to))
	if p.is_empty():
		way = one
		return
	p[p.size() - 1] = to
	# straighten: from each point go to the farthest one that can be reached in one line
	var at := position
	var i := 0
	while i < p.size():
		var j := p.size() - 1
		while j > i and not _straight(at, p[j]):
			j -= 1
		at = p[j]
		way.append(at)
		i = j + 1
	if best < INF and _cost(way) >= best:
		way = one

## 转两次弯的路，从最短的开始试，要比 under 短。[] = 没有
func _two_corners(to: Vector2, left: float, right: float, under: float) -> PackedVector2Array:
	var a: Array[Vector2] = []           # 从这里直直走得到的
	var b: Array[Vector2] = []           # 从那里直直走得到目的地的
	for i in 28 * 16:
		var c := Vector2(lerpf(left, right, (i % 28) / 27.0), lerpf(ROOM.position.y, ROOM.end.y, (i / 28) / 15.0))
		if not _free(c):
			continue
		if absf(c.x - position.x) > 60.0 and _straight(position, c):
			a.append(c)
		if absf(c.x - to.x) > 60.0 and _straight(c, to):
			b.append(c)
	var all := []
	for p in a:
		for q in b:
			if absf(p.x - q.x) > 60.0 and absf(p.y - q.y) <= steep() * absf(p.x - q.x):
				var c := _cost([p, q, to])
				if c < under:
					all.append([c, p, q])
	all.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
	for one: Array in all:
		if _straight(one[1], one[2]):
			return [one[1], one[2], to]
	return []

## 照这条路走要多久：多长，加上转身
func _cost(path: PackedVector2Array) -> float:
	var at := position
	var look := face
	var sum := 0.0
	for p in path:
		sum += at.distance_to(p)
		if signf(p.x - at.x) == -look:
			look = -look
			sum += 55.0 if eager else 150.0 if careful else 400.0
		at = p
	return sum

## nearest free grid point that is not straight above or below the cat
func _first(from: Vector2) -> int:
	var best := INF
	var found := _grid.get_closest_point(from)
	for id in _grid.get_point_ids():
		var gap := _grid.get_point_position(id) - from
		var far := gap.length()
		if far < best and not _straight(from, _grid.get_point_position(id)):          # 不要跨过饭盆去接最近的格子
			far += 400.0
		if far < best and absf(gap.y) <= steep() * absf(gap.x) and not _grid.is_point_disabled(id):
			best = far
			found = id
	return found

func _straight(a: Vector2, b: Vector2) -> bool:
	if absf(b.y - a.y) > steep() * absf(b.x - a.x):
		return false
	var n := int(ceilf(absf(b.x - a.x) / 10.0))
	for i in range(1, n):
		if not _free(a.lerp(b, float(i) / n)):
			return false
	return true

## a flat thing can lie between two rows of the grid: do not step over it
class Paths extends AStar2D:
	var cat: YardCat
	func _compute_cost(a: int, b: int) -> float:
		var p := get_point_position(a)
		var q := get_point_position(b)
		return p.distance_to(q) if cat._free(p.lerp(q, 0.33)) and cat._free(p.lerp(q, 0.67)) else 1e6

func _make_grid() -> void:
	_grid.cat = self
	for it in yard.items:
		if it.data.has("block"):
			blocks.append(_patch(it))
	_cols = int(ROOM.size.x / STEP.x) + 1
	_rows = int((ROOM.size.y + 90.0) / STEP.y) + 1          # a little below the walkway, for the bushes in front
	for r in _rows:
		for c in _cols:
			_grid.add_point(r * _cols + c, ROOM.position + Vector2(c, r) * STEP)
			if c > 0:
				for q in [r, r - 1]:
					if q >= 0:
						_grid.connect_points(r * _cols + c, q * _cols + c - 1)
				if r > 0:
					_grid.connect_points(r * _cols + c - 1, (r - 1) * _cols + c)

func _patch(it: Dictionary) -> Rect2:
	var b: Array = it.data.block
	var down: float = b[2] if b.size() > 2 else 0.0
	var wide: float = b[0] + (HALF if b[0] > 40.0 else HALF * 0.6)      # it may brush past small things
	var r := Rect2(it.foot.x - wide, it.foot.y - b[1] + 0.1, 2.0 * wide, b[1] + down + 5.0)
	if it.kind == "food":                # 吃饭要站到盆的左边或右边
		var left := _bowl_stop(1.0).x + 6.0
		r = Rect2(left, r.position.y, _bowl_stop(-1.0).x - 6.0 - left, r.size.y)
	return r

## 新摆的东西从现在起挡路。猫站在那里、正要走过去、或在躲着，就先不算（false = 等一下再问）
func block(it: Dictionary) -> bool:
	var r := _patch(it)
	if r in blocks:
		return true
	if not way.is_empty() or r.grow(30.0).has_point(position):
		return false
	blocks.append(r)
	return true

## patches that come and go: the litter box, poop on the lawn. If the cat stands in one, only the part ahead of it counts, until it has moved on
func keep_off(list: Array[Rect2]) -> void:
	_later = []
	for r in list:
		if r.has_point(position):
			var left := r.position.x
			var right := r.end.x
			if position.x < r.get_center().x:
				left = position.x + 1.0
			else:
				right = position.x - 1.0
			r = Rect2(left, r.position.y, right - left, r.size.y)
		_later.append(r)

var _later: Array[Rect2] = []

## can the cat stand here? Each thing only blocks the patch of ground under it
func _free(p: Vector2) -> bool:
	for b in blocks + _later:
		if b.has_point(p):
			return false
	return true

## would something tall hide it here? (only wanted when it really hides)
## 选地方时用：离被挡住的边再远一点。走路会提早几点停，刚好选在边上就会停进去
func _hidden(p: Vector2) -> bool:
	return _covered(p) or _covered(p + Vector2(8, 0)) or _covered(p - Vector2(8, 0)) or _covered(p + Vector2(0, 6))          # 停下来会差几点，留一点空

func _covered(p: Vector2) -> bool:
	if yard.tree.covers(p):
		return true
	for it in yard.items:
		if it.kind == "tree":
			continue
		if it.data.layer == "stand" and it.foot.y > p.y and it.data.has("hide") and absf(p.x - it.foot.x) < 110.0 and it.foot.y - p.y < 130.0:
			return true
	return false

func _draw_shade() -> void:
	for k in 10:                       # soft edge
		var pts := PackedVector2Array()
		for i in 32:
			var a := TAU * i / 32.0
			pts.append(Vector2(cos(a) * (64.0 - k * 2.6), sin(a) * (11.0 - k * 0.7) - 1.0))
		shade.draw_colored_polygon(pts, Color("a9b878", 0.075))
