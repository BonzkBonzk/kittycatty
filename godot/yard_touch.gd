class_name YardTouch
extends Node2D
## 点庭院里普通的东西，镜头不动：草、花、树、衣服、秋千摇一摇（脚底不动，上面歪）；石头不动，只冒一个「咚」；池塘有一圈水纹。
## 哪样东西怎么动写在 HOW，新的东西加一行就好。没写的（围栏、木台）点了没反应。

## 名字开头 → [怎么动, 歪多少]
const HOW := {"bush": ["shake", 0.13], "tree": ["shake", 0.03], "back_": ["shake", 0.045], "reeds": ["shake", 0.10], "grass": ["shake", 0.28], "tuft": ["shake", 0.28],
	"daisy": ["shake", 0.20], "flowerbed": ["shake", 0.05], "pot_": ["shake", 0.08], "veg": ["shake", 0.02], "clothesline": ["shake", 0.035], "laundry": ["shake", 0.04],
	"swing": ["shake", 0.12], "chest": ["shake", 0.03], "trowel": ["shake", 0.16], "plate": ["shake", 0.10], "stone": ["dong", 0.0], "pond": ["ring", 0.0],
	# 小店买的
	"crate": ["shake", 0.03], "pinwheel": ["shake", 0.02], "cushion": ["shake", 0.04], "scratcher": ["shake", 0.03], "blanket": ["shake", 0.03], "path": ["dong", 0.0],
	"wood_fence": ["shake", 0.03], "cat_grass": ["shake", 0.12], "bench": ["shake", 0.02], "lamp": ["shake", 0.02], "succulent": ["shake", 0.08], "fern": ["shake", 0.08], "crab_cactus": ["shake", 0.08], "spider_plant": ["shake", 0.08], "bamboo": ["shake", 0.08], "violet": ["shake", 0.08], "gerbera": ["shake", 0.08], "air_plant": ["shake", 0.08], "fittonia": ["shake", 0.08], "calathea": ["shake", 0.08], "peperomia": ["shake", 0.08], "cornflower": ["shake", 0.08], "strawberry": ["shake", 0.08], "snapdragon": ["shake", 0.08], "zinnia": ["shake", 0.08], "moth_orchid": ["shake", 0.08], "camellia": ["shake", 0.08], "hibiscus": ["shake", 0.08], "areca": ["shake", 0.08], "banana": ["shake", 0.08], "coconut": ["shake", 0.08], "sunflower": ["shake", 0.09],
	"umbrella": ["shake", 0.05], "tent": ["shake", 0.03], "chime": ["shake", 0.01], "hammock": ["shake", 0.06], "cabin": ["shake", 0.015],
	"fountain": ["ring", 0.0], "star_lights": ["shake", 0.03], "goldfish": ["ring", 0.0]}
const LONG := 1.1
var yard: Node2D
var _on := []                    # 正在动的 [节点们, 歪多少, 过了多久]
var _rings := []                 # 水纹 [哪里, 过了多久]

## 点到什么就动什么；庭院的点。没点到东西 = false
func tap(p: Vector2) -> bool:
	var best := {}
	for it: Dictionary in yard.items:
		if not it.has("nodes") or how(it.kind).is_empty() or not _over(it, p):
			continue
		if best.is_empty() or _front(it) >= _front(best):
			best = it
	if best.is_empty():
		return false
	var h := how(best.kind)
	yard.goods.tapped(best)
	match h[0]:
		"dong":
			yard.talk.pop("咚", p + Vector2(0, -16))
			yard.talk.play("stone")
		"ring":
			_rings.append([p, 0.0])
			yard.talk.play("water")
		_:
			for o: Array in _on:
				if o[0] == best.nodes:
					o[2] = minf(o[2], 0.08)          # 还在摇就接着摇，不从头跳
					return true
			_on.append([best.nodes, h[1], 0.0])
			yard.talk.play(YardSound.of(best.kind))
	return true

## 有猫躲在后面：自己轻轻动一下，没有声音
func stir(it: Dictionary, much: float) -> void:
	if it.has("nodes") and not _on.any(func(o: Array) -> bool: return o[0] == it.nodes):
		_on.append([it.nodes, (how(it.kind) + ["", 0.03])[1] * much, 0.0])

static func how(kind: String) -> Array:
	for k: String in HOW:
		if kind.begins_with(k):
			return HOW[k]
	return []

## 点在大树上（不是旁边露出来的地方）
func on_tree(p: Vector2) -> bool:
	return _over(yard.tree.item, p)

func _front(it: Dictionary) -> float:
	return it.foot.y + {"stand": 2000.0, "ground": 1000.0}.get(it.data.layer, 0.0)

## 小东西整块都算；大东西要点到有颜色的地方
func _over(it: Dictionary, p: Vector2) -> bool:
	for n: Node2D in it.nodes:
		var s: Sprite2D = n.get_child(0)
		var q: Vector2 = s.get_global_transform().affine_inverse() * (yard.world.transform * p)
		var r := s.get_rect()
		if r.size.y < 150.0 and r.size.x < 260.0 or it.kind == "swing":
			if r.grow(20.0).has_point(q):
				return true
		elif r.has_point(q) and s.is_pixel_opaque(q):
			return true
	return false

## 东西被拿掉了：不要再摇它
func forget(nodes: Array) -> void:
	_on = _on.filter(func(o: Array) -> bool: return o[0] != nodes)

func live(d: float) -> void:
	for o: Array in _on:
		o[2] += d
		var t: float = o[2]
		var lean: float = o[1] * sin(t * 15.0) * smoothstep(0.0, 0.08, t) * pow(maxf(0.0, 1.0 - t / LONG), 1.6)
		for n: Node2D in o[0]:
			n.skew = lean
	_on = _on.filter(func(o: Array) -> bool: return o[2] < LONG)
	if not _rings.is_empty():
		for r: Array in _rings:
			r[1] += d
		_rings = _rings.filter(func(r: Array) -> bool: return r[1] < 1.4)
		queue_redraw()

func _draw() -> void:
	for r: Array in _rings:
		for k in 2:
			var t: float = r[1] - 0.22 * k
			if t > 0.0:
				var size := 8.0 + 26.0 * t
				draw_set_transform(r[0], 0.0, Vector2(1.0, 0.45))
				draw_arc(Vector2.ZERO, size, 0.0, TAU, 48, Color(1, 1, 1, 0.95 * clampf(1.0 - t / 1.1, 0.0, 1.0)), 3.0, true)
	draw_set_transform(Vector2.ZERO)
