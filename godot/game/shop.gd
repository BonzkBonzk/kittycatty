class_name ShopPanel
extends Node2D
## 小店（先做好程式，样子等铲屎画面定了再细修）。每种只摆下一级：买了永久有效。
## 不写「好感」，只写「猫比较喜欢」之类的话。用法：panel.base = 点 → 萤幕；panel.open()；关掉时发 closed。

signal closed
signal bought(kind: String)

const KINDS: Array[String] = ["box", "litter"]
const TITLE := {"box": "猫砂盆", "litter": "猫砂"}
const TOP := 190.0
var base := Transform2D.IDENTITY
var clock := 0.0
var shake := {"box": 0.0, "litter": 0.0}

func _init() -> void:
	visible = false

func open() -> void:
	visible = true
	clock = 0.0

func _row(i: int) -> Rect2:
	return Rect2(38, TOP + 84 + i * 150, 354, 132)

func _next(kind: String) -> int:
	return int(GameSave.d.own[kind]) + 1

## 现在不能买的原因；空的 = 可以买
func blocked(kind: String) -> String:
	var n := _next(kind)
	if n >= ShopItems.LIST[kind].size():
		return "都买齐了"
	if kind == "litter" and n > int(GameSave.d.own.box):
		return "先换好一点的盆"
	if GameSave.d.coins < ShopItems.LIST[kind][n].price:
		return "金币还不够"
	return ""

func _process(dt: float) -> void:
	if visible:
		clock += dt
		transform = base
		for k in KINDS:
			shake[k] = maxf(0.0, shake[k] - dt * 3.0)
		queue_redraw()

func _input(e: InputEvent) -> void:
	if not visible:
		return
	if e is InputEventMouse or e is InputEventScreenTouch or e is InputEventScreenDrag:
		get_viewport().set_input_as_handled()
	if not (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT) or clock < 0.15:
		return
	var p: Vector2 = base.affine_inverse() * e.position
	for i in 2:
		if _button(i).has_point(p):
			if blocked(KINDS[i]) == "" and GameSave.buy(KINDS[i]):
				bought.emit(KINDS[i])
			else:
				shake[KINDS[i]] = 1.0
			return
	if not Rect2(20, TOP, 390, 400).has_point(p) or Rect2(150, TOP + 372, 130, 60).has_point(p):
		visible = false
		closed.emit()

func _button(i: int) -> Rect2:
	return Rect2(_row(i).end.x - 112, _row(i).end.y - 56, 96, 44)

func _draw() -> void:
	draw_set_transform(Vector2.ZERO)
	draw_rect(Rect2(-600, -600, 1700, 2200), Color(0.42, 0.32, 0.24, 0.32 * smoothstep(0.0, 0.2, clock)))
	ScoopKit.put(self, "sheet", Vector2(20, TOP))
	ScoopKit.text(self, "小店", Vector2(215, TOP + 40), 27, ScoopKit.INK, true)
	ScoopKit.put(self, "coin", Vector2(322, TOP + 40), Vector2(0.8, 0.8))
	ScoopKit.text(self, str(int(GameSave.d.coins)), Vector2(338, TOP + 40), 19)
	for i in 2:
		var k := KINDS[i]
		var r := _row(i)
		var x: float = sin(shake[k] * 26.0) * 4.0 * shake[k]
		ScoopKit.put(self, "row", r.position)
		var list: Array = ShopItems.LIST[k]
		var n := mini(_next(k), list.size() - 1)
		var c := r.position + Vector2(68, 66)
		if k == "box":
			var s := 0.24
			for t in ["sand%d" % int(GameSave.d.own.litter), "box%d" % n] if n > 0 else []:
				ScoopKit.put(self, t, c - Vector2(215, 625) * s, Vector2(s, s))
		else:
			ScoopKit.put(self, "mound%d" % n, c + Vector2(0, 16), Vector2(1.2, 1.2))
		ScoopKit.text(self, TITLE[k] + "：" + str(list[n].name), r.position + Vector2(130, 30), 19)
		ScoopKit.text(self, list[n].say, r.position + Vector2(130, 56), 14, ScoopKit.SOFT)
		var why := blocked(k)
		if why == "都买齐了":
			ScoopKit.text(self, why, r.position + Vector2(130, 98), 17, ScoopKit.SOFT)
			continue
		if why != "":
			ScoopKit.text(self, why, r.position + Vector2(130, 98), 14, ScoopKit.SOFT)
		var b := _button(i)
		ScoopKit.put(self, "chip_on" if why == "" else "chip", b.position + Vector2(x + 2, 2), Vector2.ONE, 0.0, Color(1, 1, 1, 1.0 if why == "" else 0.65))
		ScoopKit.put(self, "coin", b.position + Vector2(24 + x, 22), Vector2(0.72, 0.72), 0.0, Color(1, 1, 1, 1.0 if why == "" else 0.6))
		ScoopKit.text(self, str(list[n].price), b.position + Vector2(39 + x, 22), 19, ScoopKit.INK if why == "" else ScoopKit.SOFT)
	ScoopKit.put(self, "chip", Vector2(169, TOP + 384))
	ScoopKit.text(self, "关上", Vector2(215, TOP + 404), 18, ScoopKit.INK, true)
