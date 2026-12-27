class_name YardLitter
extends Node2D
## 庭院里的猫砂盆和草坪上的便便，跟铲屎小游戏（scoop/scoop.gd）是同一套图：近景缩小放在庭院里，所以镜头拉近时两边对得上。
## 有几坨、是谁的、在盆里还是草坪，全部看 GameSave.d.poop.list；盆几级看 GameSave.d.own。没有盆（0 级）就什么盆都没有。

const FEET := Vector2(215, 845)         # 近景里，盆底中间在哪
const SIZE := {"box": 0.27, "lawn": 0.4}
static var lawn := Vector2(1078, 560)        # 草坪上的便便都在这附近（开场就看得到，离饭盆远，两个聊天框不会叠）
var spot := {"box": Vector2.ZERO, "lawn": Vector2.ZERO}       # 近景的左上角在庭院的哪里
var picked := {}                        # 点着的那一坨，跳一跳
var green := 0.0                        # 草坪刚浇过
var clock := 0.0
var _lawn := Node2D.new()
var ground_shade := Node2D.new()        # 地上的影子另外画：盆晚上会提亮，影子跟着亮就变成一圈光（yard_sky.gd 的 _clear）

## at = 盆底中间；这个节点站在那条脚底线上，猫走在前面或后面自己会对
func setup(at: Vector2, ground: Node2D) -> void:
	position = at
	spot.box = at - FEET * SIZE.box
	spot.lawn = lawn - (ScoopLayer.AREA.get_center()) * SIZE.lawn
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_lawn.texture_filter = texture_filter
	ground_shade.show_behind_parent = true
	add_child(ground_shade)
	ground_shade.draw.connect(func() -> void:
		if box() > 0:
			_put(ground_shade, "shade", "box", position))
	ground.add_child(_lawn)
	_lawn.draw.connect(_draw_lawn)

func live(d: float) -> void:
	clock += d
	queue_redraw()
	ground_shade.queue_redraw()
	_lawn.queue_redraw()

func box() -> int:
	return int(GameSave.d.own.box)

func at(q: Dictionary) -> Vector2:
	return spot[q.where] + ScoopLayer.where(q) * float(SIZE[q.where])

func list(place: String) -> Array:
	var l: Array = GameSave.d.poop.list.filter(func(q: Dictionary) -> bool: return q.where == place)
	l.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.v < b.v)
	return l

## 聊天框指着哪里：第一坨，没有就是没洗完的那一块
func first(place: String) -> Vector2:
	var l := list(place)
	if not l.is_empty():
		return at(l[0])
	var s := GameSave.left(place)
	return spot[place] + (Vector2(s[0][0], s[0][1]) if not s.is_empty() else ScoopLayer.AREA.get_center()) * float(SIZE[place])

## 手指点到哪一坨；没有就是 {}
func hit(p: Vector2, room: float) -> Dictionary:
	var best := room
	var got := {}
	for q: Dictionary in GameSave.d.poop.list:
		var far := p.distance_to(at(q) + Vector2(0, -6))
		if far < best:
			best = far
			got = q
	return got

## 点在盆上
func on_box(p: Vector2) -> bool:
	return box() > 0 and Rect2(position + Vector2(-54, -106), Vector2(108, 110)).has_point(p)

## 猫不能踩的地方：盆，和有便便的那块草
func blocks() -> Array[Rect2]:
	var out: Array[Rect2] = []
	if box() > 0:
		out.append(Rect2(position.x - 54 - YardCat.HALF, position.y - 92, 108 + YardCat.HALF * 1.6, 97))
	var l := list("lawn")
	if not l.is_empty():
		var r := Rect2(at(l[0]), Vector2.ZERO)
		for q: Dictionary in l:
			r = r.expand(at(q))
		out.append(r.grow_individual(YardCat.HALF * 0.6, 20, YardCat.HALF * 0.6, 14))
	return out

func _put(ci: CanvasItem, n: String, place: String, from: Vector2) -> void:
	ScoopKit.put(ci, n, spot[place] - from, Vector2.ONE * float(SIZE[place]))

func _draw() -> void:
	var b := box()
	if b == 0:
		return
	var s: float = SIZE.box
	var sand := int(GameSave.d.own.litter)
	if b == 4:
		for n in ["roof_b", "roof_f"]:
			ScoopKit.put(self, n, spot.box - position + Vector2(215, 452) * s, Vector2.ONE * s * 1.75)
	for n in ["sand%d" % sand, "box%d" % b]:
		_put(self, n, "box", position)
	_poops(self, "box", position, "mound%d" % sand, 1.15)

func _draw_lawn() -> void:
	var l := list("lawn")
	if l.is_empty() and green >= 1.0 and GameSave.left("lawn").is_empty():
		return
	ScoopKit.put(_lawn, "bald", spot.lawn, Vector2.ONE * float(SIZE.lawn), 0.0, Color(1, 1, 1, 1.0 - green))
	_poops(_lawn, "lawn", Vector2.ZERO, "", 1.0)

func _poops(ci: CanvasItem, place: String, from: Vector2, cover: String, k: float) -> void:
	var s := Vector2.ONE * float(SIZE[place])
	for q: Array in GameSave.left(place):
		ScoopKit.put(ci, "stain%d" % int(GameSave.d.own.litter) if place == "box" else "stain_g", spot[place] + Vector2(q[0], q[1]) * s - from, s, 0.0, Color(1, 1, 1, lerpf(0.6, 1.0, q[2])))
	for q: Dictionary in list(place):
		var p := at(q) - from
		var hop := absf(sin(clock * 5.0)) * 3.0 if is_same(q, picked) else 0.0
		ScoopKit.put(ci, ScoopLayer.pic(q), p - Vector2(0, hop), s * k)
		ScoopKit.put(ci, cover if cover != "" else ["grassy", "grassy2", "grassy3"][int(ScoopLayer.where(q).x) % 3], p + Vector2(0, 7) * s, s)
