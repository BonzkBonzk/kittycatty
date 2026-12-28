extends Node2D
## 木头猫的独立试玩页 play/statue-test/：没有存进度，碰不到庭院。光照手机时间，跟庭院一样；左上角的小按钮换白天、晚上来看。
## 颜色抄自 yard_sky.gd 的 LOOK（不直接用它，不然整个庭院都要一起打包）；check_statue.gd 会查两边一样。
const LOOK := {
	"morning": {"tint": Color(0.87, 0.93, 0.965), "cat": 0.5, "warm": Color(1.0, 0.36, 0.3, 0.2), "wash": Color(0.0, 0.0, 0.02)},
	"day": {"tint": Color(1, 1, 1), "cat": 0.0, "warm": Color(1.0, 0.8, 0.6, 0.0), "wash": Color(0, 0, 0)},
	"evening": {"tint": Color(0.985, 0.9, 0.87), "cat": 0.5, "warm": Color(1.0, 0.36, 0.42, 0.16), "wash": Color(0.0, 0.0, 0.03)},
	"night": {"tint": Color(0.56, 0.57, 0.77), "cat": 0.62, "warm": Color(0.42, 0.36, 1.0, 0.12), "wash": Color(0.035, 0.03, 0.12)},
	"late": {"tint": Color(0.45, 0.49, 0.68), "cat": 0.7, "warm": Color(0.1, 0.25, 0.8, 0.10), "wash": Color(0.0, 0.015, 0.09)}}
const FROM := {"late": 0, "morning": 6, "day": 10, "evening": 17, "night": 19.5}
const NAME := {"morning": "早上", "day": "白天", "evening": "傍晚", "night": "晚上", "late": "半夜"}

var game := StatueGame.new()
var part := "day"
var chip := Node2D.new()

func _ready() -> void:
	RenderingServer.set_default_clear_color(StatueGame.GROUND)
	var k := OS.get_environment("STATUE_SAVE")
	GameSave.key = k if k != "" else "kittycatty_statue_test"
	GameSave.load_all()
	var now := Time.get_time_dict_from_system()
	for id: String in FROM:
		if now.hour + now.minute / 60.0 >= FROM[id]:
			part = id
	add_child(game)
	add_child(chip)
	chip.draw.connect(_draw_chip)
	put(part)

func put(id: String) -> void:
	part = id
	game.light = LOOK[id]
	chip.queue_redraw()

func _process(_d: float) -> void:
	chip.queue_redraw()

func _rect() -> Rect2:
	return Rect2(10, 10, 66, 34)

func _draw_chip() -> void:
	chip.scale = Vector2.ONE * game.unit
	chip.position = Vector2(game.view.position.x, 0)
	Subtitle.button(chip, _rect(), NAME[part])

func _input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and _rect().has_point(chip.transform.affine_inverse() * e.position):
		var all: Array = NAME.keys()
		put(all[(all.find(part) + 1) % all.size()])
		get_viewport().set_input_as_handled()
