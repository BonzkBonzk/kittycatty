extends Node2D
## 「不给摸」的试验台：手指 / 鼠标去摸头，猫一次比一次认真（RefuseAction）。录影：PET=no，手指照 PATH 走，猫的反应是即时算的。
const GROUND_Y := 885.0
## [秒, 手指位置, 有没有按着]
const PATH := [[0.0, Vector2(960, -300), 0], [0.5, Vector2(960, -300), 0], [1.3, Vector2(505, 30), 1], [1.8, Vector2(515, 50), 1], [2.1, Vector2(700, -60), 0], [2.9, Vector2(710, -50), 0],
	[3.3, Vector2(510, 40), 1], [3.7, Vector2(520, 45), 1], [3.95, Vector2(760, -20), 0], [5.0, Vector2(750, -10), 0],
	[5.4, Vector2(515, 45), 1], [5.7, Vector2(525, 50), 1], [5.95, Vector2(790, 10), 0], [7.0, Vector2(780, 60), 0],
	[7.4, Vector2(600, 250), 1], [7.6, Vector2(680, 390), 1], [7.8, Vector2(700, 445), 1], [8.1, Vector2(700, 445), 0], [8.5, Vector2(960, 330), 0], [9.6, Vector2(1100, 100), 0], [30.0, Vector2(1100, 100), 0]]

@onready var cat: CurveCat = $Cat
@onready var cam: Camera2D = $Camera
var player: CatPlayer
var no: RefuseAction
var film := false
var t := 0.0
var _hits := 0
var _knock := 99.0           # 被拍到多久了：手指弹开一下
var _top: Node2D

func _ready() -> void:
	RenderingServer.set_default_clear_color(Color("fdf5e8"))
	film = OS.get_environment("PET") == "no"
	player = CatPlayer.new(cat)
	player.play("refuse", true)
	no = player.act
	_top = Node2D.new()
	add_child(_top)
	_top.draw.connect(_dot)
	_process(0.0)

func _unhandled_input(e: InputEvent) -> void:
	if film:
		return
	if e is InputEventMouseButton:
		no.down = e.pressed
		no.seen = e.pressed or not DisplayServer.is_touchscreen_available()
	if e is InputEventMouse:
		no.finger = get_canvas_transform().affine_inverse() * e.position
		no.seen = no.seen or e is InputEventMouseMotion

func _process(d: float) -> void:
	d = minf(d, 0.05)
	t += d
	if film:
		no.seen = t > 0.5 and t < 9.6
		for i in PATH.size() - 1:
			if t >= PATH[i][0]:
				no.finger = PATH[i][1].lerp(PATH[i + 1][1], smoothstep(PATH[i][0], PATH[i + 1][0], t))
				no.down = PATH[i][2] == 1 or (PATH[i + 1][2] == 1 and t > PATH[i + 1][0] - 0.12)
	player.step(d)
	if no.hits != _hits:
		_hits = no.hits
		_knock = 0.0
	_knock += d
	if film:
		print("MOOD %.2f %s" % [t, no.mood])
	var vs := get_viewport_rect().size
	var z := minf(vs.x / 1330.0, vs.y / 1450.0)
	cam.zoom = Vector2(z, z)
	cam.position = Vector2(225, 330)
	_top.queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(-3000, GROUND_Y - 48, 7000, 3000), Color("f9ecd9"))
	for k in 8:
		var pts := PackedVector2Array()
		for i in 48:
			pts.append(Vector2(75, GROUND_Y - 26) + Vector2.from_angle(TAU * i / 48.0) * Vector2(425.0 - k * 9.0, 48.0 - k * 4.0))
		draw_colored_polygon(pts, Color(0.66, 0.5, 0.42, 0.028))

func _dot() -> void:
	if no.seen and film and OS.get_environment("DOT") != "0":        # 圆点 = 玩家的手指
		var at := no.finger + Vector2(80, 40) * sin(PI * minf(_knock / 0.22, 1.0))
		var r := 44.0 if no.down else 50.0
		_top.draw_circle(at, r, Color(0.45, 0.62, 0.80, 0.42 if no.down else 0.22), true, -1.0, true)
		_top.draw_arc(at, r, 0, TAU, 48, Color(0.36, 0.53, 0.72, 0.8), 5.0, true)
