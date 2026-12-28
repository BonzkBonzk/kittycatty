class_name YardMove
extends RefCounted
## 小铲子：点一下插在泥土里的园艺铲子，庭院的东西轻轻晃，拖到哪里就放哪里；再点铲子或「完成」就结束。不用长按，不花金币。
## 大树、围栏、池塘、木台、芦苇、铲子自己固定（kinds.json 的 fixed，和下面的 STAY）。
## 位置存在 GameSave.d.yard.moved = {名字: [x, y]}，只记搬过的；没有这一格（旧存档）就全部在原位。名字 = "bush5#1"（摆放表里第几个）、"litter"、"food"，小店的东西就是它的 id。
## 不能放的地方：别的东西的底、池塘、大树后面和两边（猫要躲）、草坪上有便便的那块；放下去会把猫关住也不行。放不下就变红，放手自己回去。

const STAY: Array[String] = ["trowel", "tree", "fence", "deck", "pond", "reeds", "goldfish"]
const EDGE := 52.0               # 手指离画面边多近（点），庭院跟着滑
const SLIDE := 420.0             # 滑多快
const UP := 58.0                 # 拖的时候脚底浮在手指上面多高（点），手指不会盖住它。跟开头故事一样
const RISE := 0.16               # 浮起来要几秒
const LAWN := Rect2(62, 350, 0, 556)          # 脚底可以在哪里；宽度看庭院多长
const POOP := Vector2(62, 46)    # 便便那块草，中间往两边多大

var yard: Node2D
var on := false
var held := {}                   # 正拖着的那一样
var ask := false                 # 「全部放回原位？」的提示框开着
var _from := Vector2.ZERO        # 拖之前在哪里
var _grip := Vector2.ZERO        # 按下去的时候，脚底离手指多远
var _start := Vector2.INF        # 按下去的地方；手指动了才浮起来，只点一下不会搬走
var _lift := 0.0                 # 浮起来多少
var _finger := Vector2.ZERO      # 手指在画面哪里
var _good := true
var _back := []                  # 放不下，正滑回去的 [哪一样, 从哪里, 到哪里, 过了多久]
var _t := 0.0

# ---------------------------------------------------------------- 存档
static func _saved() -> Dictionary:
	if not GameSave.d.get("yard") is Dictionary:
		GameSave.d.yard = {}
	if not GameSave.d.yard.get("moved") is Dictionary:
		GameSave.d.yard.moved = {}
	return GameSave.d.yard.moved

## 这样东西摆哪里：搬过就用存的，坏掉的资料当作没搬过
func spot(name_: String, usual: Vector2) -> Vector2:
	var q: Variant = _saved().get(name_)
	if q is Array and q.size() == 2 and (q[0] is float or q[0] is int) and (q[1] is float or q[1] is int):
		var p := Vector2(q[0], q[1])
		if p.is_finite() and _lawn().has_point(p):
			return p
	return usual

func _lawn() -> Rect2:
	return Rect2(LAWN.position, Vector2(yard.size.x - LAWN.position.x * 2.0, LAWN.size.y))

# ---------------------------------------------------------------- 什么能搬
func can(it: Dictionary) -> bool:
	return it.has("name") and not YardWeeds.closed(it.foot) and not it.kind in STAY and not it.data.get("fixed", false) and it.data.layer != "back" and (it.kind != "litter" or yard.litter.box() > 0)

## 底部占多大一块；平的东西（垫子、小花、石头）可以叠，回传空的
static func base(it: Dictionary, foot: Vector2) -> Rect2:
	if it.kind == "litter":
		return Rect2(foot.x - 60, foot.y - 88, 120, 92)
	if not it.data.has("block"):
		return Rect2(foot, Vector2.ZERO)
	var b: Array = it.data.block
	return Rect2(foot.x - b[0], foot.y - b[1], 2.0 * b[0], b[1] + (b[2] if b.size() > 2 else 4.0))

## 放在 foot 可不可以。only_place = 只看位置，不看会不会关住猫（拖的时候每一格都问，不能慢）
func fits(it: Dictionary, foot: Vector2, only_place := false) -> bool:
	if not _lawn().has_point(foot):
		return false
	var mine := base(it, foot)
	var flat := mine.size == Vector2.ZERO
	if YardWeeds.covers(mine):
		return false                               # 还长着草
	if mine.position.x < 10.0 or mine.end.x > yard.size.x - 10.0:
		return false
	var tree: Vector2 = yard.tree.position
	if not flat and mine.intersects(Rect2(tree.x - 270, 270, 540, 92)) or flat and Rect2(tree.x - 130, 270, 260, 76).has_point(foot):
		return false
	if not flat and mine.intersects(Rect2(YardLitter.lawn - POOP, POOP * 2.0)):
		return false
	for other: Dictionary in yard.items:
		if is_same(other, it) or other.kind == "tree" or other.data.layer == "back" or other.kind == "litter" and yard.litter.box() == 0:
			continue
		var b := base(other, other.foot)
		if b.size == Vector2.ZERO:
			continue
		if flat and b.has_point(foot) or not flat and mine.grow(3.0).intersects(b):
			return false
	var cat: YardCat = yard.cat
	if cat != null and cat.player != null and (cat.player.act is LieAction or cat.player.now == "doze") and not flat and mine.grow(40.0).has_point(cat.position):
		return false                               # 不压到睡着的猫
	return only_place or flat and it.kind != "food" or _open_yard(it, foot)

## 放下去以后，猫还走得到饭盆、大树后面和差不多整个草地
func _open_yard(it: Dictionary, foot: Vector2) -> bool:
	var cat: YardCat = yard.cat
	var was: Vector2 = it.foot
	shift(it, foot - was)
	var keep := cat.blocks
	var later := cat._later
	cat.blocks = []
	cat._later = []
	for q: Dictionary in yard.items:
		if q.data.has("block") and q.kind != "litter":
			cat.blocks.append(cat._patch(q))
	cat.blocks.append_array(yard.litter.blocks())
	cat.blocks.append(yard.tree.block())
	var stop := cat._bowl_stop()
	var bowl := Rect2()                              # 饭盆自己那块不算，猫本来就贴着它坐
	for q: Dictionary in yard.items:
		if q.kind == "food":
			bowl = cat._patch(q)
	var good := YardCat.ROOM.grow(4.0).has_point(stop) and cat._free(stop) and not (cat.blocks.any(func(r: Rect2) -> bool: return r != bowl and r.has_point(cat._bowl_seat())))
	if good:
		var all := 0
		var seen := {}
		var todo: Array[int] = [_near(cat, stop)]
		seen[todo[0]] = true
		while not todo.is_empty():
			var id: int = todo.pop_back()
			var p := cat._grid.get_point_position(id)
			for n in cat._grid.get_point_connections(id):
				var q := cat._grid.get_point_position(n)
				if not seen.has(n) and cat._free(q) and cat._free(p.lerp(q, 0.33)) and cat._free(p.lerp(q, 0.67)):
					seen[n] = true
					todo.append(n)
		for id in cat._grid.get_point_ids():
			all += int(cat._free(cat._grid.get_point_position(id)))
		good = seen.size() >= all * 0.93 and seen.has(_near(cat, yard.tree.position + Vector2(-190, 6))) and seen.has(_near(cat, yard.tree.position + Vector2(190, 6)))
	cat.blocks = keep
	cat._later = later
	shift(it, was - foot)
	return good

static func _near(cat: YardCat, p: Vector2) -> int:
	var best := INF
	var got := 0
	for id in cat._grid.get_point_ids():
		var q := cat._grid.get_point_position(id)
		if q.distance_to(p) < best and cat._free(q):
			best = q.distance_to(p)
			got = id
	return got

## 刚买的东西：平常的位置被占了、还长着草，就找最近放得下的地方。整个庭院都放不下 = false
func room_for(it: Dictionary) -> bool:
	if fits(it, it.foot, true):
		return true
	var from: Vector2 = it.foot
	from.x = clampf(from.x, YardWeeds.left() + 60.0, YardWeeds.right(yard.size.x) - 60.0)
	for far in range(0, 1100, 40):
		for k in 16 if far > 0 else 1:
			var p: Vector2 = from + Vector2(far, 0).rotated(TAU * k / 16.0) * Vector2(1.0, 0.6)
			if fits(it, p):
				shift(it, p - it.foot)
				_saved()[it.name] = [p.x, p.y]
				return true
	return false

## 摆在杂草里的东西搬去开着的地方（全部放回原位、换存档以后）。庭院原本就长在那里的不算
func out_of_weeds() -> void:
	for it: Dictionary in yard.items:
		if it.has("name") and not it.kind in STAY and YardWeeds.closed(it.foot):
			if not YardWeeds.closed(it.home):
				shift(it, it.home - it.foot)
				_saved().erase(it.name)
			elif yard.goods.placed.has(it.name):
				room_for(it)

func shift(it: Dictionary, by: Vector2) -> void:
	it.foot += by
	for n: Node2D in it.nodes:
		n.position += by
	if it.has("shade"):
		it.shade.position += by
	match it.kind:
		"food": yard.food.spot = it.foot
		"litter": yard.litter.spot.box += by

# ---------------------------------------------------------------- 开始、结束
## 点到铲子没有（庭院的点）
func on_trowel(p: Vector2) -> bool:
	return yard.items.any(func(it: Dictionary) -> bool: return it.kind == "trowel" and Rect2(it.foot + Vector2(-24, -66), Vector2(48, 78)).has_point(p))

func start() -> void:
	if yard.cat.busy_eating():
		yard.talk.say("让它先吃完吧")
		return
	yard.stroke.stop()
	on = true
	ask = false
	yard.talk.pick({})
	yard.talk.play("spade")
	yard.talk.say("拖一拖，就能搬东西")
	yard.cat.stay()

func stop() -> void:
	ask = false
	if not held.is_empty():
		drop()
	for q: Array in _back:
		shift(q[0], q[2] - q[0].foot)
	_back = []
	on = false
	for it: Dictionary in yard.items:
		if can(it):
			_calm(it)
	yard.cat.hold = false
	yard.talk.play("yes")
	yard.talk.say("摆好了")
	yard.talk.refresh()
	GameSave.save()

func _calm(it: Dictionary) -> void:
	for n: Node2D in it.nodes:
		n.skew = 0.0
		n.scale = it.size if it.kind == "food" else Vector2.ONE

## 全部放回原位：先跳提示框（YardTalk 画），在框里按「放回」才算
func reset() -> void:
	if not ask:
		ask = true
		yard.talk.play("open")
		return
	ask = false
	_saved().clear()
	for it: Dictionary in yard.items:
		if can(it):
			shift(it, it.home - it.foot)
	out_of_weeds()
	_settle()
	yard.talk.play("put_grass")
	yard.talk.say("全部放回原位了")
	GameSave.save()

## 挡路的地方重新算；猫站在上面的先不算，等它走开
func _settle() -> void:
	var cat: YardCat = yard.cat
	cat.blocks = []
	yard.goods._wait.clear()
	for it: Dictionary in yard.items:
		if it.data.has("block") and it.kind != "litter" and it.kind != "tree":
			if cat._patch(it).grow(30.0).has_point(cat.position):
				yard.goods._wait.append(it)
			else:
				cat.blocks.append(cat._patch(it))
	yard.keep_off()

# ---------------------------------------------------------------- 拖
## 手指按下（画面的点）。抓到东西 = true
func grab(p: Vector2) -> bool:
	var at: Vector2 = (p - yard.world.position) / yard.world.scale.x
	var best := {}
	if on_trowel(at):
		return false                                # 点铲子 = 完成
	for it: Dictionary in yard.items:
		if can(it) and _over(it, at) and (best.is_empty() or yard.touch._front(it) >= yard.touch._front(best)):
			best = it
	if best.is_empty() or _back.any(func(q: Array) -> bool: return is_same(q[0], best)):
		return false
	var cat: YardCat = yard.cat
	if is_same(cat.hide_in, best):
		yard.talk.say("%s 还躲在后面" % GameSave.cat_name(cat.id))
		return false
	if cat.player.act is LieAction and yard.goods.soft(cat.position) and absf(best.foot.x - cat.position.x) < 120.0 and YardGoods.USE.has(best.kind):
		yard.talk.say("%s 在上面睡觉" % GameSave.cat_name(cat.id))
		return false
	held = best
	_from = best.foot
	_grip = best.foot - at
	_finger = p
	_start = p
	_lift = 0.0
	_good = true
	yard.talk.play("pick_up")
	return true

func _over(it: Dictionary, p: Vector2) -> bool:
	match it.kind:
		"litter": return yard.litter.on_box(p)
		"food": return Rect2(it.foot + Vector2(-46, -48), Vector2(92, 62)).has_point(p)
	return yard.touch._over(it, p)

## 手指在这个高度，东西浮多高（画面的像素）。靠近画面最下面就慢慢贴近手指，不然最下面放不到
func above(y: float) -> float:
	var unit: float = yard.talk.unit
	return UP * unit * clampf((yard.get_viewport_rect().size.y - y) / (90.0 * unit), 0.0, 1.0)

func move(p: Vector2) -> void:
	_finger = p

func drop() -> void:
	var it := held
	held = {}
	for n: Node2D in it.nodes:
		n.modulate = Color(1, 1, 1, n.modulate.a)
	if it.foot.distance_to(_from) < 1.0 or not fits(it, it.foot):
		if it.foot.distance_to(_from) >= 1.0:
			_back.append([it, it.foot, _from, 0.0])
			yard.talk.play("no")
		return
	_saved()[it.name] = [snappedf(it.foot.x, 0.1), snappedf(it.foot.y, 0.1)]
	yard.talk.play(YardSound.put(it.kind))
	_settle()
	if it.data.has("block") and yard.cat._patch(it).has_point(yard.cat.position):
		yard.cat.step_aside()
	GameSave.save()

func live(d: float) -> void:
	if not on:
		return
	_t += d
	if not held.is_empty():
		var w: float = yard.get_viewport_rect().size.x
		var edge: float = EDGE * yard.talk.unit
		var push := clampf((_finger.x - w + edge) / edge, 0.0, 1.0) - clampf((edge - _finger.x) / edge, 0.0, 1.0)
		if push != 0.0:
			yard._look(yard.look_x + push * SLIDE * d)
		if _start != Vector2.INF and _finger.distance_to(_start) > 8.0 * yard.talk.unit:
			_start = Vector2.INF
		if _start == Vector2.INF:
			_lift = minf(1.0, _lift + d / RISE)
		var grip := _grip.lerp(Vector2(_grip.x, -above(_finger.y) / yard.world.scale.x), smoothstep(0.0, 1.0, _lift))
		var to: Vector2 = (_finger - yard.world.position) / yard.world.scale.x + grip
		var box := _lawn()
		to = to.clamp(box.position, box.end - Vector2.ONE)
		if to != held.foot:
			shift(held, to - held.foot)
			_good = fits(held, to, true)
	for q: Array in _back:
		q[3] += d
		var k := smoothstep(0.0, 0.3, q[3])
		shift(q[0], (q[1] as Vector2).lerp(q[2], k) - q[0].foot)
	_back = _back.filter(func(q: Array) -> bool: return q[3] < 0.3)
	for it: Dictionary in yard.items:
		if not can(it):
			continue
		var mine := is_same(it, held)
		for n: Node2D in it.nodes:
			n.skew = 0.0 if mine else 0.022 * sin(_t * 9.0 + it.home.x)
			n.scale = (it.size if it.kind == "food" else Vector2.ONE) * (1.06 if mine else 1.0)
			if mine:
				n.modulate = Color(1, 1, 1, n.modulate.a) if _good else Color(1.0, 0.74, 0.7, n.modulate.a)
