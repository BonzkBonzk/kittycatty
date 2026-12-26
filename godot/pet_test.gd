extends Node2D
## 「被摸头」的试验台。平时：手指 / 鼠标在哪，猫就跟着反应。
## 录影：PET=love（熟了）或 PET=shy（第一次），手指照 PATHS 走，猫的反应还是即时算的。

const GROUND_Y := 885.0
## [秒, 手指位置, 有没有按着]
const PATHS := {
	"love": [[0.0, Vector2(980, -330), 0], [0.9, Vector2(980, -330), 0], [2.0, Vector2(610, -110), 0], [2.5, Vector2(590, -100), 0], [2.9, Vector2(470, 60), 1],
		[3.8, Vector2(330, 70), 1], [4.7, Vector2(560, 80), 1], [5.6, Vector2(310, 80), 1], [6.5, Vector2(540, 70), 1], [7.3, Vector2(680, 250), 1], [8.0, Vector2(680, 320), 1], [8.7, Vector2(675, 260), 1],
		[9.0, Vector2(690, 120), 0], [9.6, Vector2(800, -60), 0], [12.0, Vector2(810, -70), 0], [12.5, Vector2(500, 50), 1], [13.4, Vector2(360, 70), 1], [14.3, Vector2(540, 70), 1], [15.0, Vector2(440, 60), 1]],
	"shy": [[0.0, Vector2(1000, -300), 0], [0.8, Vector2(1000, -300), 0], [1.6, Vector2(700, -20), 0], [5.0, Vector2(690, 0), 0], [6.2, Vector2(620, 130), 1], [6.8, Vector2(615, 140), 1],
		[8.2, Vector2(560, 90), 1], [9.4, Vector2(450, 65), 1], [10.4, Vector2(380, 70), 1], [11.6, Vector2(500, 65), 1], [12.4, Vector2(500, 65), 1], [13.0, Vector2(760, -80), 0], [15.0, Vector2(780, -90), 0]]}
const HEART_LIFE := 1.9

@onready var cat: CurveCat = $Cat
@onready var cam: Camera2D = $Camera
var player: CatPlayer
var pet: PetAction
var mode := ""
var t := 0.0
var hearts := []
var _next := 0.6
var _rest := {}             # 平常坐姿的轮廓
var _top: Node2D

func _ready() -> void:
	RenderingServer.set_default_clear_color(Color("fdf5e8"))
	mode = OS.get_environment("PET")
	if OS.get_environment("CAT_BODY") == "kitten":
		cat.queue_free()
		cat = CurveCat.new()
		cat.art = preload("res://curve_art_kitten.gd")
		add_child(cat)
		cat.position.y = 888.6 - cat.mine.foot
	player = CatPlayer.new(cat)
	player.play("pet", true)
	pet = player.act
	pet.trust = 0.0 if mode == "shy" else 1.0
	pet.start()
	_top = Node2D.new()
	add_child(_top)
	_top.draw.connect(_draw_top)
	_process(0.0)

func _unhandled_input(e: InputEvent) -> void:
	if mode != "":
		return
	if e is InputEventMouseButton:
		pet.down = e.pressed
		pet.seen = e.pressed or not DisplayServer.is_touchscreen_available()
	if e is InputEventMouse:
		pet.finger = cat.get_global_transform().affine_inverse() * (get_canvas_transform().affine_inverse() * e.position)
		pet.seen = pet.seen or e is InputEventMouseMotion

func _process(d: float) -> void:
	d = minf(d, 0.05)
	t += d
	if PATHS.has(mode):
		var p: Array = PATHS[mode]
		pet.seen = t > p[1][0]
		for i in p.size() - 1:
			if t >= p[i][0]:
				pet.finger = p[i][1].lerp(p[i + 1][1], smoothstep(p[i][0], p[i + 1][0], t)) + pet.head - PetAction.HEAD
				pet.down = p[i][2] == 1 or (p[i + 1][2] == 1 and t > p[i + 1][0] - 0.12)
	player.step(d)
	if mode != "":
		var l := cat._lines()
		if _rest.is_empty():
			_rest = l
		var m := 0.0
		for n in ["back", "belly", "chest"]:
			for k in l[n].size():
				if not (n == "back" and k == 0) and not (n == "chest" and k == 4):       # 这两点藏在头底下
					m = maxf(m, l[n][k].distance_to(_rest[n][k]))
		print("BODY %.2f %.1f" % [t, m])
	# 很舒服时，头后面慢慢飘几颗小爱心
	_next -= d * pet.joy
	if _next <= 0.0 and pet.joy > 0.8:
		hearts.append([t, hearts.size()])
		_next = 1.15
	var vs := get_viewport_rect().size
	var z := minf(vs.x / 1330.0, vs.y / 1450.0)
	cam.zoom = Vector2(z, z)
	cam.position = Vector2(225, 330)
	queue_redraw()
	_top.queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(-3000, GROUND_Y - 48, 7000, 3000), Color("f9ecd9"))
	for k in 8:
		var pts := PackedVector2Array()
		for i in 48:
			pts.append(Vector2(75, GROUND_Y - 26) + Vector2.from_angle(TAU * i / 48.0) * Vector2(425.0 - k * 9.0, 48.0 - k * 4.0))
		draw_colored_polygon(pts, Color(0.66, 0.5, 0.42, 0.028))

func _draw_top() -> void:
	for h in hearts:
		var k: float = (t - h[0]) / HEART_LIFE
		if k < 1.0:
			_heart(Vector2(60.0 - 45.0 * k + 12.0 * sin(k * 5.0 + h[1]), 70.0 - 200.0 * k), [25.0, 18.0][h[1] % 2] * smoothstep(0.0, 0.2, k), 0.85 * smoothstep(0.0, 0.15, k) * (1.0 - smoothstep(0.55, 1.0, k)), 0.16 * sin(k * 4.0 + h[1]))
	if pet.seen and mode != "" and OS.get_environment("DOT") != "0":        # 录影才画：圆点 = 玩家的手指
		var r := 44.0 if pet.down else 50.0
		_top.draw_circle(cat.position + pet.finger, r, Color(0.45, 0.62, 0.80, 0.42 if pet.down else 0.22), true, -1.0, true)
		_top.draw_arc(cat.position + pet.finger, r, 0, TAU, 48, Color(0.36, 0.53, 0.72, 0.8), 5.0, true)

func _heart(c: Vector2, s: float, a: float, rot: float) -> void:
	if s < 2.0 or a < 0.02:
		return
	var p := PackedVector2Array()
	for i in 40:
		var u := TAU * i / 40.0
		p.append(c + (Vector2(16.0 * pow(sin(u), 3.0), -(13.0 * cos(u) - 5.0 * cos(2.0 * u) - 2.0 * cos(3.0 * u) - cos(4.0 * u))) / 16.0 * s).rotated(rot))
	_top.draw_colored_polygon(p, Color(Color("f6b3a2"), a))
	p.append(p[0])
	_top.draw_polyline(p, Color(Color("d98f7c"), a), 3.5, true)
