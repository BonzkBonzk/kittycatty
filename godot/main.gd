extends Node2D
## 点画面换动作的网页。所有动作都是 cat_player.gd 用名字播的，跟 play/curve/、庭院同一套；动作之间真的走过去，不直接换图。
## 点一下：走 → 跑 → 站 → 5 种睡姿 → 打瞌睡（碰到猫 = 惊醒）→ 站起来、伸懒腰 → 又走路。没人点就停在那个动作。

const GROUND_Y := 885.0
## 每按一下要做的事；接不上的会自己先坐下或站起来；要睡觉就先累累地走过去
const ORDER := ["walk", "run", "idle", "sleep_curl", "sleep_belly", "sleep_side", "sleep_flat", "sleep_paws", "doze"]

@onready var cat: CurveCat = $wake
@onready var cam: Camera2D = $Camera
var player: CatPlayer
var at := 0
var scroll := 0.0
var taps: Array = []        # 录影用：CAT_TAPS=3,8 就在第 3、8 秒自动点一下
var clock := 0.0

func _ready() -> void:
	RenderingServer.set_default_clear_color(Color("fdf5e8"))
	player = CatPlayer.new(cat)
	get_viewport().size_changed.connect(_fit)
	var start := OS.get_environment("CAT_START")
	at = maxi(0, ORDER.find(start))
	player.play(ORDER[at], true)
	_after()
	if OS.get_environment("CAT_TAPS") != "":
		taps = Array(OS.get_environment("CAT_TAPS").split(",")).map(func(x): return x.to_float())
	player.step(0.0)
	_fit()

## 打瞌睡醒了以后自己站起来、伸懒腰、走开
func _after() -> void:
	if ORDER[at] == "doze":
		for a in ["stand_up", "stretch", "walk"]:
			player.play(a)

func _next() -> void:
	if player.now == "walk_tired":           # 正走去睡：再点一下就当场趴下
		player.act.least = 0.0
		return
	at = (at + 1) % ORDER.size() if player.now != "walk" else 1          # 打瞌睡后自己走开了，就当作在走路
	player.queue.clear()
	player.hurry()
	var goes: String = CatPlayer.ACTIONS[ORDER[at]].new().from
	if goes == "tired":
		if player.act.to == "sit":
			player.play("stand_up")
		player.play("walk_tired")
	elif player.act.to != goes:
		player.play("sit_down" if goes == "sit" else "stand_up")
	player.play(ORDER[at])
	_after()

func _unhandled_input(e: InputEvent) -> void:
	var tap: bool = e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT
	if tap and OS.get_environment("CAT_LOCK") != "1":            # CAT_LOCK=1：录影时不理会点击
		if player.now == "doze" and cat.hit(cat.get_global_mouse_position()):
			player.poke()
		else:
			_next()
		get_viewport().set_input_as_handled()

func _fit() -> void:
	var c := player.camera(get_viewport_rect().size, GROUND_Y)
	cam.zoom = Vector2(c.z, c.z)
	cam.position = Vector2(c.x, c.y)

func _process(delta: float) -> void:
	clock += delta
	if not taps.is_empty() and clock >= taps[0]:
		taps.pop_front()
		_next()
	player.step(minf(delta, 0.05))
	scroll = fmod(scroll + player.speed * minf(delta, 0.05), 160.0)
	_fit()
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(-3000, GROUND_Y - 48, 7000, 3000), Color("f9ecd9"))
	for i in range(-20, 22):
		var x := i * 160.0 - scroll
		draw_line(Vector2(x, GROUND_Y + 40), Vector2(x + 50, GROUND_Y + 40), Color("f0dfc8"), 6.0, true)
	player.draw_shadow(self, GROUND_Y)
