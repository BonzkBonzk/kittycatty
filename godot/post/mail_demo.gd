extends "res://yard.gd"
## 每天的信的独立测试页 play/mail-test/：真的庭院，另一份存档。庭院的档案一行都没改，
## 这里 override 的就是接进庭院时要加的：_ready、_unhandled_input、_tap、_process。
## 画面下面的小按钮只有这页有：下一天、漏一天、重来。

const SAVE := "kittycatty_mail_test"
const NAMES := ["下一天", "漏一天", "重来"]
var mail := YardMail.new()
var _buttons := Node2D.new()
var _was := -1

func _ready() -> void:
	with_errand = false
	var k := OS.get_environment("YARD_SAVE")
	GameSave.key = k if k != "" else SAVE
	GameSave.fake_now = 0
	GameSave.load_all()
	if not (GameSave.d.get("mail_test") is float or GameSave.d.get("mail_test") is int):
		_fresh()
	_clock()
	super()
	_clock()
	add_child(mail)
	mail.setup(self)
	hud.add_child(_buttons)
	_buttons.draw.connect(_draw_buttons)
	_look(1470.0)

## 测试用的日子：真的时间再往后推几天
func _clock() -> void:
	var real := OS.get_environment("YARD_NOW")          # 截图用：假装是几点
	GameSave.fake_now = (int(real) if real != "" else int(Time.get_unix_time_from_system())) + int(GameSave.d.get("mail_test", 0)) * 86400

func _fresh() -> void:
	GameSave.fake_now = 0
	GameSave.d = GameSave.fresh()
	GameSave.d.mail_test = 0
	GameSave.d.coins = 100
	GameSave.d.yard = {"land": ["left1a"]}      # 池塘那块开了，才有金鱼可以换
	GameSave.d.poop.list = []
	YardGrow._open().lv = 12
	YardGrow._open().bowl = GameSave.now()
	GameSave.save()

func _go_on(days: int) -> void:
	GameSave.d.mail_test = int(GameSave.d.mail_test) + days
	_clock()
	GameSave.d.poop.list = []                 # 这页只看信，不让便便和空盆的聊天框来抢
	YardGrow._open().bowl = GameSave.now()
	GameSave.save()

func _unhandled_input(e: InputEvent) -> void:
	if mail.input(e):
		_drag = false
		return
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and _pressed_button(e):
		return
	super(e)

func _tap(p: Vector2) -> void:
	if near == 0.0 and not mover.on and mail.tap(p):
		return
	super(p)

func _process(d: float) -> void:
	_clock()
	super(d)
	mail.live(d)
	_buttons.queue_redraw()

# ---------------------------------------------------------------- 测试按钮
func _rects() -> Array[Rect2]:
	var out: Array[Rect2] = []
	for i in NAMES.size():
		out.append(Rect2(talk.wide / 2.0 - 156.0 + i * 106.0, talk.tall - talk.low - 46.0, 100, 38))
	return out

func _pressed_button(e: InputEventMouseButton) -> bool:
	var at := -1
	for i in NAMES.size():
		if near == 0.0 and not mover.on and scoop.state == "" and _rects()[i].has_point(e.position / talk.unit):
			at = i
	if e.pressed:
		_was = at
		return at >= 0
	var mine := _was >= 0
	if mine and at == _was:
		if at == 2:
			_fresh()
		else:
			_go_on(at + 1)
		get_tree().reload_current_scene()
	_was = -1
	return mine

func _draw_buttons() -> void:
	if near > 0.0 or mover.on or scoop.state != "":
		return
	_buttons.scale = Vector2.ONE * talk.unit
	for i in NAMES.size():
		var r := _rects()[i]
		ScoopKit.put(_buttons, "chip", r.position, r.size / Vector2(92, 40))
		ScoopKit.text(_buttons, NAMES[i], r.get_center(), 16, ScoopKit.INK, true)
