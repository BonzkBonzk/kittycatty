extends Node2D
## 剪指甲的独立测试页 play/nail-test/：自己一份存档，碰不到庭院。点旁边会离开，这里就出一张小卡，按了接着剪。

var game: NailGame
var card := Node2D.new()
var away := false

func _ready() -> void:
	RenderingServer.set_default_clear_color(Color("e6e9c0"))
	var k := OS.get_environment("NAIL_SAVE")
	GameSave.key = k if k != "" else "kittycatty_nail_test"
	GameSave.load_all()
	game = NailGame.new()
	add_child(game)
	add_child(card)
	card.z_index = 5
	card.draw.connect(_draw_card)
	game.closed.connect(_leave)

func _leave() -> void:
	away = true
	game.set_process(false)
	game.set_process_unhandled_input(false)
	game._purr.stop()
	game.hand.visible = false
	card.queue_redraw()

func _input(e: InputEvent) -> void:
	if away and e is InputEventMouseButton and e.pressed:
		away = false
		game.queue_free()
		game = NailGame.new()                       # 真的重新打开一次，看有没有记住剪到哪
		add_child(game)
		game.closed.connect(_leave)
		card.queue_redraw()
		get_viewport().set_input_as_handled()

func _draw_card() -> void:
	if not away:
		return
	card.scale = Vector2.ONE * game.unit
	card.draw_rect(Rect2(0, 0, game.wide, game.tall), Color(0.35, 0.28, 0.2, 0.35))
	var r := Rect2(game.wide / 2.0 - 120, game.tall / 2.0 - 56, 240, 112)
	var b := StyleBoxFlat.new()
	b.bg_color = Color("fffaf0")
	b.border_color = Color("c98d62")
	b.set_border_width_all(2)
	b.set_corner_radius_all(24)
	card.draw_style_box(b, r)
	var n := 4 - game.left()
	ScoopKit.text(card, "离开了，剪好的 %d 根有记住" % (n % 4), r.get_center() - Vector2(0, 16), 16, ScoopKit.INK, true)
	ScoopKit.text(card, "点一下继续", r.get_center() + Vector2(0, 18), 19, ScoopKit.INK, true)
