class_name YardMoment
extends Node2D
## 庭院自己发生的小事件：只看，不用做。没有叹号、没有奖励、不算任务，错过也没关系。
##   leaf 一片叶子掉在头上，它自己不知道，戴着走来走去，过一阵子才滑下来（你摸它也会掉）
##   wind 起风了，它追一片落叶；坐下来看，叶子又被吹走
##   yarn 毛线球自己滚过去，它跟上去，走到就碰一下，球又往前滚
## 一天最多 MOST 次，同一天不重复。猫醒着、坐着、在画面里、旁边够空，你也没有在做别的事，才会发生。
## 猫只用已经在庭院里的动作：坐、站、走、喵，眼睛跟着东西看。用手拍（bat）、跑（run）说可以了再换上。
## 你一碰猫、一开别的东西，就马上让开：猫还给庭院，叶子、球自己收掉。

const KINDS: Array[String] = ["leaf", "wind", "yarn"]
const MOST := 2                  # 一天几次
const FIRST := Vector2(40, 90)   # 打开庭院后几秒
const NEXT := Vector2(240, 480)  # 下一次再隔几秒
const TROT := 3.1                # 追的时候走快几倍，跟 YardVisit 跑进来一样
const WEAR := Vector2(24, 40)    # 叶子在头上留几秒
const PACE := {true: 39.0, false: 40.0}       # 小猫、中猫照 TROT 走，一秒几点（check_moment.gd 会量）
const BALL := 0.5                # 毛线球多大
const R := 13.0                  # 球的半径

var yard: Node2D
var now := ""                    # 正在发生哪一种
var step := ""
var t := 0.0                     # 这一步过了几秒
var _next := 0.0
var _look := 0.0
var _wind := YardWind.new()
var _pic := ""                   # 画什么，"" = 没有
var _at := Vector2.ZERO          # 东西在哪里（庭院的点）
var _up := 0.0                   # 离地多高
var _turn := 0.0
var _a := 1.0
var _k := 1.0                    # 多大
var _wear := 0.0
var _from := Vector2.ZERO
var _to := Vector2.ZERO
var _dir := 1.0
var _roll := 0.0                 # 球一秒滚多远
var _slow := 1.1                 # 球慢下来多快：自己滚来的慢慢停，被碰的一下就停
var _hop := 9.0                  # 球被碰以后几秒：弹一下
var pushes := 0                  # 这一次碰了几下
var _s := 0.0                    # 叶子在它那条路上第几秒
var _held := false               # 猫是这里叫停的
var _path: Array[Vector2] = []   # 追的那片叶子的路，每 1/30 秒一点
var _bed := Node2D.new()         # 地上的影子

func setup(y: Node2D) -> void:
	yard = y
	yard.stand.add_child(self)
	yard.shadows.add_child(_bed)
	_bed.draw.connect(_draw_shade)
	yard.add_child(_wind)
	yard.move_child(_wind, yard.sky.get_index())
	_wind.setup(yard)
	_wind.leaves = [["leaf_a", 0.5, 30.0, 0.7, 0.5, false]]          # 旁边只多一片，很快吹走，不会跟追的那片搞混
	_wind.way = func(s: float) -> Vector2: return yard.screen(_on_path(s)) / yard.talk.unit
	_next = randf_range(FIRST.x, FIRST.y)

## 今天发生过哪几种
static func today() -> Array:
	var q: Variant = GameSave.d.get("moment")
	if not q is Dictionary or not q.get("did") is Array or str(q.get("date", "")) != YardGrow._today():
		GameSave.d.moment = {"date": YardGrow._today(), "did": []}
	return GameSave.d.moment.did

func _process(d: float) -> void:
	if yard == null or not yard.is_processing():
		return
	position = _at
	d = minf(d, 0.05)
	t += d
	if now == "":
		_next -= d
		_look -= d
		if _next <= 0.0 and _look <= 0.0:
			_look = 1.0
			_try()
	elif _give_way():
		_stop()
	else:
		call("_play_" + now, d)
	_blow(d)
	visible = _pic != "" and _a > 0.0
	_bed.visible = visible
	if visible:
		queue_redraw()
		_bed.queue_redraw()

# ---------------------------------------------------------------- 几时发生
## 庭院平静、猫没有事做，也没有别的东西正在演
func _calm() -> bool:
	return yard.errand.calm() and yard.statue.state == "" and not yard.statue.on and not yard.errand._learning() and yard.errand.visit.idle() and yard.errand.visit.state == "" and yard.teach.now == "" and not yard.stroke.far() \
		and (yard.mail == null or not yard.mail.on and yard.mail.state != "fall")

func _try() -> void:
	var did := today()
	if did.size() >= MOST or not _calm():
		return
	var c: YardCat = yard.cat
	if c.player.now != "sit" or not c.player.queue.is_empty() or not c.hide_in.is_empty() or not yard.sees(c.position.x, -50.0) or c._covered(c.position):
		return
	var can := KINDS.filter(func(k: String) -> bool: return not did.has(k) and _room(k))
	if not can.is_empty():
		_begin(can.pick_random())

## 旁边够不够空。顺便选好往哪里去
func _room(k: String) -> bool:
	if k == "leaf":
		return true
	if k == "yarn" and (yard.errand.chores.shown().has("lost_yarn") or yard.traces.q.get("id", "") == "yarn"):          # 已经有一个毛线球了
		return false
	var c: YardCat = yard.cat
	for dir: float in [1.0] if k == "wind" else [c.face, -c.face]:          # 风从左边吹来
		for far in range(180, 105, -5):
			for y: float in [0.0, 12.0, -12.0, 26.0, -26.0]:
				var to := c.position + Vector2(dir * far, y)
				var bowl: Vector2 = to - yard.food.spot
				if absf(bowl.x) < 100.0 and bowl.y > -20.0 and bowl.y < 140.0:          # 不要停在饭盆前面，像要去吃饭
					continue
				if not YardCat.ROOM.has_point(to) or not yard.sees(to.x, -64.0) or not c._free(to) or c._covered(to) or yard.errand.on_it(to) or not c._straight(c.position, to):
					continue
				if k == "yarn" and not _smooth(Vector2(yard.look_x - dir * _half() - dir * 30.0, _lane(to)), Vector2(to.x + dir * 80.0, _lane(to))):
					continue
				_to = to
				_dir = dir
				return true
	return false

func _half() -> float:
	return yard.get_viewport_rect().size.x / yard.zoom / 2.0

## 球滚的那条线：比猫的脚前面一点点
func _lane(p: Vector2) -> float:
	return maxf(p.y, yard.cat.position.y) + 9.0

## 这条线上没有东西挡着球
func _smooth(a: Vector2, b: Vector2) -> bool:
	for i in 41:
		var p := a.lerp(b, i / 40.0)
		if YardWeeds.closed(p) or yard.errand.on_it(p) or p.distance_to(yard.food.spot) < 44.0 or yard.litter.blocks().any(func(r: Rect2) -> bool: return r.has_point(p)):
			return false
		for it: Dictionary in yard.items:
			if it.data.has("block") and absf(p.x - it.foot.x) < it.data.block[0] + R + 4.0 and p.y > it.foot.y - it.data.block[1] - 6.0 and p.y < it.foot.y + 12.0:
				return false
	return true

func _begin(k: String) -> void:
	now = k
	today().append(k)
	GameSave.save()
	t = 0.0
	_a = 1.0
	_up = 0.0
	_turn = 0.0
	_hold_cat()
	match k:
		"leaf":
			step = "fall"
			_pic = "leaf_a"
			_k = 0.72
			_from = Vector2(randf_range(-46.0, 46.0), -250.0)
		"wind":
			step = "blow"
			_pic = "leaf_c"
			_k = 0.8
			_make_path()
			_s = -_wind.before
			_wind.last = _path.size() / 30.0
			_wind.begin()
			yard.talk.say("起风了")
		"yarn":
			step = "roll"
			_pic = "ball"
			_k = BALL
			_slow = 1.1
			pushes = 0
			_at = Vector2(yard.look_x - _dir * (_half() + 24.0), _lane(_to))
			_roll = absf(yard.cat.position.x + _dir * 100.0 - _at.x) * _slow
			yard.talk.say("咦，一个毛线球自己滚过来了")

func _hold_cat() -> void:
	var c: YardCat = yard.cat
	_held = true
	c.hold = true
	c._drop()
	c.plan.assign(["seat"])

## 猫还给庭院
func _free_cat() -> void:
	if not _held:
		return
	var c: YardCat = yard.cat
	_held = false
	c.trot = 0.0
	c.player.watch = null
	if not yard.mover.on and yard.errand.visit.state == "":
		c.hold = false

## 你在做别的事了、它被叫去做别的事了
func _give_way() -> bool:
	if step == "off":
		return false
	var c: YardCat = yard.cat
	if yard.scoop.state != "" or yard.away() or c.player.act is LieAction or c.busy_eating() or c.petting() or c.plan.has("pet"):
		return true
	if step == "wear":                          # 戴着叶子照常过日子：推近看它也可以
		return c.bed != "" or c.playing()
	return yard.near > 0.0 or yard.goal > 0.0 or yard.mover.on or yard.shop.on or yard.errand.busy() or yard.weeds.on != "" or yard.weeds.ask != ""

func _stop() -> void:
	_free_cat()
	if now == "wind" and _wind.t >= 0.0:
		_wind.stop()
	_let_fall()

## 东西落到地上，躺一下，淡掉
func _let_fall() -> void:
	step = "off"
	t = 0.0
	_from = Vector2(_at.x, _up)

func _off(d: float) -> void:
	var k := smoothstep(0.0, 1.0, t / 1.1)
	if now == "yarn":
		_rolls(d)
	else:
		_at.x = _from.x + yard.cat.face * 16.0 * k + 7.0 * sin(t * 5.0) * (1.0 - k)
		_up = _from.y * (1.0 - k)
		_turn = lerpf(_turn, 0.2, 1.0 - exp(-3.0 * d))
	_a = 1.0 - smoothstep(4.0, 5.5, t)
	if t > 5.5:
		_done()

func _done() -> void:
	now = ""
	step = ""
	_pic = ""
	_next = randf_range(NEXT.x, NEXT.y)

func _go_to(s: String) -> void:
	step = s
	t = 0.0

## 眼睛跟着它
func _stare() -> void:
	var c: YardCat = yard.cat
	c.player.watch = c.body.get_global_transform().affine_inverse() * (yard.world.global_transform * (_at - Vector2(0, _up)))

func _seated() -> bool:
	var c: YardCat = yard.cat
	return c.plan.is_empty() and c.way.is_empty() and c.player.now == "sit" and c.player.queue.is_empty()

func _chase() -> void:
	var c: YardCat = yard.cat
	c.trot = TROT
	c.send(_to, _dir)

## 测试面板：马上发生。猫不管在做什么，先坐到有位子的地方（yard_test.gd 放好了才叫）。false = 这里不够空
func call_out(k: String) -> bool:
	halt()
	if not _room(k):
		return false
	_begin(k)
	return true

func halt() -> void:
	if now != "":
		_free_cat()
		_wind.stop()
		_done()

# ---------------------------------------------------------------- 头顶一片叶子
## 头顶在庭院的哪里，头歪了多少
func _head() -> Array:
	var c: YardCat = yard.cat
	var x: Transform2D = yard.world.global_transform.affine_inverse() * c.body.get_global_transform() * c.body._head_xf()
	return [x * (c.body.leaf_at + Vector2(-20, -70)), (x.x * signf(c.scale.x)).angle()]

func _put_on_head(off := Vector2.ZERO) -> void:
	var h := _head()
	var p: Vector2 = h[0] + off
	_at = Vector2(p.x, yard.cat.position.y + 0.5)
	_up = _at.y - p.y

func _play_leaf(d: float) -> void:
	var c: YardCat = yard.cat
	match step:
		"fall":                                       # 左右荡着落下来
			var k := minf(t / 3.0, 1.0)
			_put_on_head(Vector2(_from.x * (1.0 - k) + 26.0 * sin(k * TAU * 1.5) * (1.0 - k), _from.y * (1.0 - k)))
			_turn = 0.55 * cos(k * TAU * 1.5) * (1.0 - k) + _head()[1] - 0.12 * k
			_a = smoothstep(0.0, 0.25, t)
			if k >= 1.0:
				_go_to("wear")
				_wear = randf_range(WEAR.x, WEAR.y)
				yard.talk.say("一片叶子掉在 %s 头上，它好像不知道" % GameSave.cat_name(c.id))
		"wear":
			_put_on_head()
			var walk := float(c.player.walking())
			_turn = _head()[1] - 0.12 + 0.1 * walk * sin(t * 7.0)          # 走路时一颠一颠
			_up += 1.2 * walk * absf(sin(t * 7.0))
			if t > 3.5:
				_free_cat()
			if t > _wear and _calm():
				_hold_cat()
				_go_to("sit")
		"sit":                                        # 坐下来了，叶子才滑下来
			_put_on_head()
			_turn = _head()[1] - 0.12
			if _seated() and t > 0.8:
				_go_to("slip")
				_from = Vector2(_at.x, _up)
		"slip":
			var k := smoothstep(0.0, 1.0, t / 1.3)
			_at.x = _from.x + c.face * (46.0 * sin(k * PI / 2.0) + 7.0 * sin(k * TAU) * k)          # 先往前滑出去才往下掉，不会刮过眼睛
			_at.y = c.position.y + 8.0 * k + 0.5
			_up = _from.y * (1.0 - k * k)
			_turn = 0.5 * sin(k * TAU) * (1.0 - k) + 0.15 * k
			_stare()
			if t > 1.3 and t - d <= 1.3:
				yard.talk.play("leaves", 1.2, 0.25)
			if t > 2.6:
				_go_to("mew")
				c.plan.assign(["meow"])
		"mew":
			if _seated() and t > 1.0:
				_free_cat()
				_let_fall()
		"off": _off(d)

# ---------------------------------------------------------------- 起风，追落叶
## 叶子的路：从画面左边飘进来，在它面前绕一小圈（它才来得及站起来），往前飞，落在草地上
func _make_path() -> void:
	var c: YardCat = yard.cat
	var pace: float = PACE[c.kitten]
	var tall := 1.0 if c.kitten else 1.7          # 不会刮过大猫的脸
	var a := Vector2(yard.look_x - _half() - 30.0, c.position.y - 120.0 * tall)
	var b := c.position + Vector2(74 if c.kitten else 88, -62)
	var end := _to + Vector2(78, 8)
	var keys := [[0.0, a], [0.9, a.lerp(b, 0.62) + Vector2(0, -26 * tall)], [1.5, b], [2.0, b + Vector2(36, -30)], [2.4, b + Vector2(12, -52)], [2.8, b + Vector2(-10, -22)], [3.2, b + Vector2(22, 2)]]
	var run := (end.x - b.x - 22.0) / pace
	var n := maxi(2, int(run / 0.45))
	for i in range(1, n + 1):
		var k := float(i) / n
		keys.append([3.2 + run * k, Vector2(lerpf(b.x + 22.0, end.x, k), lerpf(b.y + 2.0, end.y, k * k) + (-15.0 if i % 2 else 9.0) * float(i < n))])
	_path.clear()
	var last: float = keys[-1][0]
	for f in int(last * 30.0) + 1:
		var s := f / 30.0
		var i := 0
		while i < keys.size() - 2 and s > keys[i + 1][0]:
			i += 1
		var p := [keys[maxi(i - 1, 0)], keys[i], keys[i + 1], keys[mini(i + 2, keys.size() - 1)]]
		_path.append((p[1][1] as Vector2).cubic_interpolate_in_time(p[2][1], p[0][1], p[3][1], (s - p[1][0]) / (p[2][0] - p[1][0]), p[2][0] - p[1][0], p[0][0] - p[1][0], p[3][0] - p[1][0]))

func _on_path(s: float) -> Vector2:
	if _path.is_empty():
		return Vector2.ZERO
	var at := clampf(s * 30.0, 0.0, _path.size() - 1.0)
	var i := mini(int(at), _path.size() - 2)
	return _path[i].lerp(_path[i + 1], at - i)

func _blow(d: float) -> void:
	_wind.live(d, _wind.t + d if now == "wind" or _wind.t >= 0.0 else -1.0, 1.0 - clampf(yard.near / 0.3, 0.0, 1.0))

func _drift(p: Vector2, foot: float) -> void:
	_at = Vector2(p.x, foot)
	_up = foot - p.y

## 第 s 秒的叶子：越靠近最后，影子越靠近它
func _fly(s: float) -> void:
	var end := _path[-1]
	_drift(_on_path(s), lerpf(yard.cat.position.y, end.y, smoothstep(0.4, 1.0, s / _wind.last)) + 1.0)
	_turn = 0.6 * sin(s * 4.1) * (1.0 - smoothstep(_wind.last - 0.5, _wind.last, s)) + 0.15

func _play_wind(d: float) -> void:
	var c: YardCat = yard.cat
	_s += d
	match step:
		"blow":
			if _s < 0.0:                                 # 风先到，叶子还没来
				_a = 0.0
				return
			_a = 1.0
			_fly(_s)
			_stare()
			if _s > 1.5:                                 # 从面前飞过去了
				_chase()
				_go_to("chase")
		"chase":
			_fly(_s)
			_stare()
			if _s > _wind.last and _seated():
				c.trot = 0.0
				_go_to("look")
			elif t > 14.0:
				_stop()
		"look":                                       # 盯着看：叶子抖一下，又被吹走
			_stare()
			_turn = 0.15 + 0.2 * sin(t * 22.0) * smoothstep(0.5, 0.8, t)
			if t > 1.2:
				_from = _at
				yard.talk.play("leaves", 1.2, 0.3)
				_go_to("gone")
		"gone":
			_at.x = _from.x + 46.0 * t + 34.0 * t * t          # 慢慢起飞，看得到它是被吹走的
			_up = 42.0 * t * t + 9.0 * sin(t * 7.0) * minf(t, 1.0)
			_turn = 0.15 + 3.0 * t
			_a = 1.0 - smoothstep(1.9, 2.5, t)
			_stare()
			if t > 2.5:
				c.plan.assign(["meow"])
				_go_to("mew")
		"mew":
			if t > 1.0 and _seated():
				_free_cat()
				_done()
		"off": _off(d)

# ---------------------------------------------------------------- 毛线球
func _rolls(d: float) -> void:
	_at.x += _dir * _roll * d
	_turn += _dir * _roll * d / R
	_hop += d
	_up = 8.0 * sin(PI * minf(_hop / 0.28, 1.0)) + 2.5 * sin(PI * clampf((_hop - 0.28) / 0.16, 0.0, 1.0))
	_roll *= exp(-_slow * d)
	if _roll < 5.0:
		_roll = 0.0

func _play_yarn(d: float) -> void:
	var c: YardCat = yard.cat
	match step:
		"roll":                                       # 从它面前滚过去，它先用眼睛跟着
			_rolls(d)
			_stare()
			if (_at.x - c.position.x) * _dir > 60.0 and _seated():
				_chase()
				_go_to("chase")
		"chase":
			_stare()
			if c.player.walking() and (_at.x - c.position.x) * _dir < _nose():          # 走到了，碰一下，又滚走
				var left := (_to.x - _at.x) * _dir + 66.0
				if left > 30.0:
					var n := maxi(1, roundi(left / 80.0))
					_slow = 3.0
					_roll = maxf(_roll, left / n * _slow)
					pushes += 1
					_hop = 0.0
					yard.talk.play("put_grass", 1.35, 0.3)
				else:                                    # 快坐下了：不会踩过去
					_roll = maxf(_roll, PACE[c.kitten])
			_rolls(d)
			if t > 1.0 and _seated():
				c.trot = 0.0
				_go_to("sit")
			elif t > 14.0:
				_stop()
		"sit":
			_rolls(d)
			_stare()
			if t > 1.2 and t - d <= 1.2:
				c.plan.assign(["meow"])
			if t > 2.4 and _seated():
				_free_cat()
				_let_fall()
		"off": _off(d)

## 前脚碰得到多远
func _nose() -> float:
	return 48.0 if yard.cat.kitten else 58.0

# ---------------------------------------------------------------- 画
func _draw() -> void:
	if _pic == "":
		return
	var tex := PostArt.tex(_pic)
	var box := tex.get_size() / PostArt.PX * _k
	var c := Color(yard.cat.modulate, _a)                  # 晚上跟猫一样亮一点点
	var mid := Vector2(0, -_up - (R if _pic == "ball" else 0.0))
	if _pic == "ball":                                     # 后面拖着一截毛线，滚得快拉得直
		var line := PackedVector2Array()
		var loose := 1.0 - clampf(_roll / 120.0, 0.0, 0.75)
		for i in 19:
			var u := i / 18.0
			line.append(Vector2(-_dir * u * (34.0 + 12.0 * (1.0 - loose)), -1.5 + 4.5 * loose * sin(u * TAU * 1.4) * u))
		draw_polyline(line, Color("c97d70") * c, 2.6, true)
		draw_polyline(line, Color("eda89c") * c, 1.4, true)
	draw_set_transform(mid, _turn)
	draw_texture_rect(tex, Rect2(-box / 2.0, box), false, c)

func _draw_shade() -> void:
	if now == "leaf" and not step in ["slip", "mew", "off"]:          # 还在头上
		return
	var k := 1.0 - clampf(_up / 160.0, 0.0, 0.8)
	var w: float = (15.0 if _pic == "ball" else 11.0) * (0.7 + 0.3 * k)
	for i in 4:
		var pts := PackedVector2Array()
		for j in 20:
			var g := TAU * j / 20.0
			pts.append(_at + Vector2(cos(g) * (w - i * 2.0), sin(g) * (w * 0.3 - i * 0.7)))
		_bed.draw_colored_polygon(pts, Color("a9b878", 0.16 * k * _a))
