extends "res://yard.gd"
## 铲杂草的独立测试页 play/weed-test/：真的庭院，另一份存档，从 7 级、100 金币开始。庭院的档案一行都没改，
## 这里 override 的几样就是接进庭院时要加的：_ends、_measure、_unhandled_input、_tap、_process、opened。
## 画面下面三个小按钮只有这页有：重来、换一块（跳到那块要的等级和金币）。

var weeds := YardWeeds.new()
var _buttons := Node2D.new()

func _ready() -> void:
	var k := OS.get_environment("YARD_SAVE")
	GameSave.key = k if k != "" else "kittycatty_weed_test"
	GameSave.load_all()
	if str(GameSave.d.get("weed_test", 0)) not in ["4", "4.0"]:          # 换了价钱就重来，不然旧的测试金币不够
		_fresh([])
	super()
	add_child(weeds)
	weeds.setup(self)
	weeds.opened.connect(_opened)
	hud.add_child(_buttons)
	_buttons.draw.connect(_draw_buttons)
	_look(1180.0)

## 新的测试存档；land = 已经开好的
func _fresh(land: Array) -> void:
	GameSave.d = GameSave.fresh()
	GameSave.d.weed_test = 4
	YardWeeds._yard().land = land
	var next: String = ORDER[mini(land.size(), 7)]
	GameSave.d.coins = int(YardWeeds.COST[next][1]) + 40
	YardGrow._open().lv = int(YardWeeds.COST[next][0])
	GameSave.d.own.box = 1
	GameSave.d.poop.list = []
	YardGrow._open().bowl = GameSave.now()
	GameSave.save()

func _ends() -> Vector2:
	var half := get_viewport_rect().size.x / zoom / 2.0
	if weeds.yard == null:
		return super()
	var e := weeds.ends(size.x, rest)
	return Vector2(e.x + half, maxf(e.x + half, e.y - half))

## 镜头退后时天空要铺到更上面
func top() -> float:
	return super() if weeds.up >= 0.0 or weeds.night() else minf(super(), weeds.up)

## 猫只在开好的地方走
func _measure(plan: Dictionary) -> void:
	super(plan)
	_cat_room()

func _cat_room() -> void:
	var l := maxf(100.0 + rest, YardWeeds.left() + 70.0)
	var r := minf(size.x - 100.0 - rest, YardWeeds.right(size.x) - 70.0)
	YardCat.ROOM.position.x = l
	YardCat.ROOM.size.x = r - l

func _opened(_id: String) -> void:
	_cat_room()
	cat.blocks = []
	cat._grid.clear()
	cat._make_grid()
	keep_off()

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and weeds.on == "" and _pressed_button(e):
		return
	if weeds.input(e):
		_drag = false
		return
	super(e)

func _tap(p: Vector2) -> void:
	if near == 0.0 and not mover.on and not cat.hit((p - world.position) / world.scale.x) and weeds.tap(p):
		return
	super(p)

func _process(d: float) -> void:
	super(d)
	weeds.live(d)
	_buttons.queue_redraw()

# ---------------------------------------------------------------- 测试按钮
var _was := -1
func _rects() -> Array[Rect2]:
	var y: float = talk.tall - talk.low - 46.0
	var out: Array[Rect2] = []
	for i in 2:
		out.append(Rect2(talk.wide / 2.0 - 106.0 + i * 110.0, y, 102, 38))
	return out

func _pressed_button(e: InputEventMouseButton) -> bool:
	var at := -1
	for i in 2:
		if _rects()[i].has_point(e.position / talk.unit):
			at = i
	if e.pressed:
		_was = at
		return at >= 0
	var hit := at >= 0 and at == _was
	var mine := _was >= 0
	_was = -1
	if hit:
		var land: Array = [] if at == 0 else YardWeeds.land().duplicate()
		if at == 1:
			var order := ORDER
			land = order.slice(0, (land.size() + 1) % 8)
		_fresh(land)
		get_tree().reload_current_scene()
	return mine

## 每天来、做 3 个任务，大约第几天开得到（grow_sim.gd 算的）
const DAY := {"left1a": 11, "left1b": 39, "left2a": 77, "left2b": 111, "right1a": 147, "right1b": 183, "right2a": 219, "right2b": 255}
const ORDER := ["left1a", "left1b", "left2a", "left2b", "right1a", "right1b", "right2a", "right2b"]

func _draw_buttons() -> void:
	if weeds.on == "" and near == 0.0 and not mover.on:
		for id: String in ORDER:
			if not YardWeeds.has(id):
				_buttons.scale = Vector2.ONE * talk.unit
				_note("测试用。真的玩要 %d 级，约第 %d 天" % [YardWeeds.COST[id][0], DAY[id]])
				break
	if weeds.on != "" or weeds.ask != "" or near > 0.0 or mover.on:
		return
	_buttons.scale = Vector2.ONE * talk.unit
	for i in 2:
		var r := _rects()[i]
		ScoopKit.put(_buttons, "chip", r.position, r.size / Vector2(92, 40))
		ScoopKit.text(_buttons, ["重来", "下一块"][i], r.get_center(), 16, ScoopKit.INK, true)

func _note(s: String) -> void:
	var w := ScoopKit.text_w(s, 16) + 34.0
	var at := Vector2((talk.wide - w) / 2.0, talk.top + 50.0)
	ScoopKit.put(_buttons, "hintbar", at, Vector2(w / 210.0, 0.86))
	ScoopKit.text(_buttons, s, at + Vector2(w / 2.0, 16.5), 16, ScoopKit.INK, true)
