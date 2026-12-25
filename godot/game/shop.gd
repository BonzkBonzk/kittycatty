class_name ShopPanel
extends Node2D
## 小店（先做好程式，样子等铲屎画面定了再细修）。现在只卖下一级的猫砂盆，价钱和开放看 grow_table.gd：买了永久有效。
## 不写「好感」，只写「猫比较喜欢」之类的话。用法：panel.base = 点 → 萤幕；panel.open()；关掉时发 closed。

signal closed
signal bought

const TOP := 190.0
var base := Transform2D.IDENTITY
var clock := 0.0
var shake := 0.0

func _init() -> void:
	visible = false

func open() -> void:
	visible = true
	clock = 0.0

func _row() -> Rect2:
	return Rect2(38, TOP + 150, 354, 132)

## 现在卖的：下一个盆 {id, name, price}。猫砂照等级自动换上，不用买；其他装饰等画面做好才摆
func _next() -> Dictionary:
	var it := YardGrow.box_next()
	return it if not it.is_empty() else YardGrow.box_ahead()

## 现在不能买的原因；空的 = 可以买
func blocked() -> String:
	var it := YardGrow.box_next()
	if it.is_empty():
		it = YardGrow.box_ahead()
		return "都买齐了" if it.is_empty() else it.when
	return "金币还不够" if int(GameSave.d.coins) < int(it.price) else ""

func _process(dt: float) -> void:
	if visible:
		clock += dt
		transform = base
		shake = maxf(0.0, shake - dt * 3.0)
		queue_redraw()

func _input(e: InputEvent) -> void:
	if not visible:
		return
	if e is InputEventMouse or e is InputEventScreenTouch or e is InputEventScreenDrag:
		get_viewport().set_input_as_handled()
	if not (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT) or clock < 0.15:
		return
	var p: Vector2 = base.affine_inverse() * e.position
	if _button().has_point(p):
		if blocked() == "" and YardGrow.buy_box():
			bought.emit()
		else:
			shake = 1.0
		return
	if not Rect2(20, TOP, 390, 400).has_point(p) or Rect2(150, TOP + 372, 130, 60).has_point(p):
		visible = false
		closed.emit()

func _button() -> Rect2:
	return Rect2(_row().end.x - 112, _row().end.y - 56, 96, 44)

func _draw() -> void:
	draw_set_transform(Vector2.ZERO)
	draw_rect(Rect2(-600, -600, 1700, 2200), Color(0.42, 0.32, 0.24, 0.32 * smoothstep(0.0, 0.2, clock)))
	ScoopKit.put(self, "sheet", Vector2(20, TOP))
	ScoopKit.text(self, "小店", Vector2(215, TOP + 40), 27, ScoopKit.INK, true)
	ScoopKit.put(self, "coin", Vector2(322, TOP + 40), Vector2(0.8, 0.8))
	ScoopKit.text(self, str(int(GameSave.d.coins)), Vector2(338, TOP + 40), 19)
	var it := _next()
	var why := blocked()
	var r := _row()
	var n := int(str(it.id).trim_prefix("box")) if not it.is_empty() else int(GameSave.d.own.box)
	ScoopKit.put(self, "row", r.position)
	for t: String in ["sand%d" % int(GameSave.d.own.litter), "box%d" % n]:
		ScoopKit.put(self, t, r.position + Vector2(68, 66) - Vector2(215, 625) * 0.24, Vector2.ONE * 0.24)
	ScoopKit.text(self, "猫砂盆：" + str(it.name if not it.is_empty() else YardGrow.item("box%d" % n).name), r.position + Vector2(130, 30), 19)
	ScoopKit.text(self, ShopItems.BOX_SAY[n], r.position + Vector2(130, 56), 14, ScoopKit.SOFT)
	if why != "":
		ScoopKit.text(self, why, r.position + Vector2(130, 98), 14, ScoopKit.SOFT)
	if not it.is_empty():
		var x: float = sin(shake * 26.0) * 4.0 * shake
		var b := _button()
		ScoopKit.put(self, "chip_on" if why == "" else "chip", b.position + Vector2(x + 2, 2), Vector2.ONE, 0.0, Color(1, 1, 1, 1.0 if why == "" else 0.65))
		ScoopKit.put(self, "coin", b.position + Vector2(24 + x, 22), Vector2(0.72, 0.72), 0.0, Color(1, 1, 1, 1.0 if why == "" else 0.6))
		ScoopKit.text(self, str(int(it.price)), b.position + Vector2(39 + x, 22), 19, ScoopKit.INK if why == "" else ScoopKit.SOFT)
	ScoopKit.put(self, "chip", Vector2(169, TOP + 384))
	ScoopKit.text(self, "关上", Vector2(215, TOP + 404), 18, ScoopKit.INK, true)
