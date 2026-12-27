class_name YardTree
extends Node2D
## 庭院中央的大树：跟着庭院等级（YardGrow.level）从小树枝长成老树。每个阶段一张图（tools/yard/art.py 的 TREE），阶段中间一点点放大。
## 等级写在旁边的猫耳木牌上，10 级起刻在树干；下面 5 片叶子 = 离下一级多近。50 级以后不再变粗，只加青苔、蘑菇。
## 猫会躲在后面。树还小的时候它也以为自己藏好了。

const LEAF := Color("c6d49c")
const LEAF_OLD := Color("c0895f")
const EDGE := Color("a8734f")
const CARVED := Color("8c5a3c")
var level := 0
var stages: Array[Dictionary] = []      # 照等级排好的资料（kinds.json）
var now := {}                           # 现在这个阶段
var size := 1.0
var item := {}                          # 庭院物品表里的那一格
var _pic := Sprite2D.new()
var _shade := Sprite2D.new()
var _mark := Node2D.new()
var _pop := 9.0

func setup(at: Vector2, kinds: Dictionary, shadows: Node2D) -> void:
	position = at
	for k: String in kinds:
		if kinds[k].has("stage"):
			stages.append(kinds[k])
	stages.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.stage < b.stage)
	for s: Sprite2D in [_pic, _shade]:
		s.centered = false
	add_child(_pic)
	add_child(_mark)
	_mark.draw.connect(_draw_mark)
	shadows.add_child(_shade)
	item = {"kind": "tree", "foot": at, "flip": false, "data": {"layer": "stand", "hide": {"x": 0, "y": -20, "shows": "tail"}}, "nodes": [self]}
	refresh()

## 等级变了就换图、长大一点。回传有没有长大
func refresh() -> bool:
	var lv := YardGrow.level()
	var grew := lv > level and level > 0
	if lv != level:
		level = lv
		var i := 0
		while i + 1 < stages.size() and int(stages[i + 1].stage) <= lv:
			i += 1
		now = stages[i]
		var ahead: float = stages[i + 1].stage if i + 1 < stages.size() else now.stage + 1.0
		size = lerpf(1.0, now.to, clampf((lv - now.stage) / (ahead - now.stage), 0.0, 1.0))
		_put(_pic, "tree%d" % now.stage, now.at, Vector2.ZERO)
		_put(_shade, "tree%d_s" % now.stage, now.at_s, position)
		if grew:
			_pop = 0.0
	_mark.queue_redraw()
	return grew

func _put(s: Sprite2D, n: String, at: Array, from: Vector2) -> void:
	s.texture = load("res://art/yard/%s.png" % n)
	s.scale = Vector2.ONE * size / 2.5
	s.position = from + Vector2(at[0], at[1]) * size

func live(d: float) -> void:
	if _pop < 1.2:                          # 长大的时候伸一伸
		_pop += d
		var k := sin(_pop * 11.0) * exp(-_pop * 4.0) * 0.07
		scale = Vector2(1.0 - k, 1.0 + k) if _pop < 1.2 else Vector2.ONE

## 猫不能站的地方：树干脚下
func block() -> Rect2:
	var half: float = now.half * size + YardCat.HALF * 0.6
	var right := half if now.stage >= 10 else maxf(half, 62.0 * size + 24.0)     # 右边还有木牌
	return Rect2(position.x - half, position.y - 14.0, half + right, 14.0 + (6.0 if now.stage >= 10 else 24.0))

## 猫坐在哪里躲，dir = 坐着时面向哪边。小树挡不住，大半只都看得到；树干粗了就露尾巴，或露一只耳朵一只眼睛（peek）
func hole(dir: float, peek: bool) -> Vector2:
	var half: float = now.half * size
	if level < 10:
		return position + Vector2((20.0 if level < 5 else 6.0) * dir, -18.0 if level < 5 else -22.0)
	if half < 45.0:
		return position + Vector2(-18.0 * dir, -28.0)
	return position + Vector2((half - 5.0 if peek else minf(-18.0, 52.0 - half)) * dir, -30.0)

## 小铲子插在树的左边，靠着围栏，不挡庭院中间。树粗了跟着往外让，留出猫躲着露尾巴的地方
func beside() -> Vector2:
	return position + Vector2(-(now.half * size + 104.0), 16.0)

## 整只猫站在这里会被树挡住
func covers(p: Vector2) -> bool:
	return p.y < position.y and position.y - p.y < 130.0 and absf(p.x - position.x) < now.half * size + 70.0

func _draw_mark() -> void:
	var r: float = now.carve[2] * size
	var c := Vector2(now.carve[0], now.carve[1]) * size
	var s := str(level)
	var on_sign := int(now.stage) < 10
	var px := int(r * (0.98 if on_sign else 1.15 if s.length() < 3 else 0.8))
	var f := ScoopKit.font()
	# 字先画大再缩小，推近看才不会糊
	_mark.draw_set_transform(c + Vector2(0, r * (-0.16 if on_sign else 0.02)), 0.0, Vector2.ONE / 4.0)
	_mark.draw_string(f, Vector2(-f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px * 4).x / 2.0, px * 4 * 0.36), s, HORIZONTAL_ALIGNMENT_LEFT, -1, px * 4, CARVED)
	_mark.draw_set_transform(Vector2.ZERO)
	var on := int(floorf(YardGrow.part() * 5.0 + 0.001))
	for i in 5:
		var at := c + Vector2((i - 2) * r * (0.3 if on_sign else 0.44), r * (0.52 if on_sign else 1.32) - absf(i - 2) * r * 0.05)
		var k := r * (0.16 if on_sign else 0.23)
		var leaf := PackedVector2Array()
		for j in 25:
			var t := TAU * j / 24.0
			leaf.append(at + Vector2(sin(t) * k * 0.66 * (1.0 - 0.25 * cos(t)), -cos(t) * k))
		_mark.draw_colored_polygon(leaf.slice(0, 24), LEAF if i < on else LEAF_OLD)
		_mark.draw_polyline(leaf, EDGE, maxf(0.9, r * 0.035), true)
