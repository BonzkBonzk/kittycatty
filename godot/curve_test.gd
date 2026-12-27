extends Node2D
## Test stage for the curve cat. Every action can be looked at by itself (buttons in play/curve/index.html);
## "all" plays them one after the other. The actions live in cat_actions/, one file each.

const GROUND_Y := 885.0
const ALL: Array[String] = ["doze", "stand_up", "stretch", "walk", "run", "walk_tired", "sleep_curl"]

const BODIES := {"mid": null, "thin": preload("res://curve_art_thin.gd"), "fat": preload("res://curve_art_fat.gd"), "kitten": preload("res://curve_art_kitten.gd"), "old": preload("res://curve_art_old.gd")}

@onready var cat: CurveCat = $Cat
@onready var cam: Camera2D = $Camera
var player: CatPlayer
var t := 0.0
var scroll := 0.0
var bowl := 0.0             # 1 = room for the bowl (or for a hand: SniffAction.room)
var floor_x := 0.0          # how far the floor has moved in all
var last := "all"
var muddy := OS.get_environment("CAT_MUD") == "1"
var stop_at := INF
var poke_at := INF
var _js: JavaScriptObject
var _js_body: JavaScriptObject
var toy: CatToy             # 逗猫棒：猫在画面里走来走去，手指拖着羽毛（按钮「逗猫棒」）
var playing: CatPlaying
var finger := Vector2.INF   # 手指在画面哪里
var view_x := 500.0
var demo := OS.get_environment("CAT_TOY")      # 录影：照写好的路线走
var _stage: Node2D          # the cat and everything that belongs to it

func _ready() -> void:
	if OS.get_environment("CAT_SEED") != "":          # 录影：每次一样
		seed(OS.get_environment("CAT_SEED").to_int())
	get_viewport().size_changed.connect(_fit)
	player = CatPlayer.new(cat)
	player.eat = CatEat.beside(cat)
	player.props = CatProps.beside(cat)
	player.bare = OS.get_environment("CAT_PROPS") == "0"
	if OS.get_environment("CAT_BODY") != "":
		show_body(OS.get_environment("CAT_BODY"))
	RenderingServer.set_default_clear_color(Color("fdf5e8"))
	var env := OS.get_environment("CAT_PLAY")
	show_action(env if env != "" else "all")
	# recording: ask the walk to stop after some seconds, to see it come to rest
	if OS.get_environment("CAT_STOP") != "":
		stop_at = OS.get_environment("CAT_STOP").to_float()
	if OS.get_environment("CAT_POKE") != "":          # recording: touch the dozing cat after some seconds
		poke_at = OS.get_environment("CAT_POKE").to_float()
	if OS.has_feature("web"):
		_js = JavaScriptBridge.create_callback(func(a: Array) -> void: show_action(str(a[0])))
		JavaScriptBridge.get_interface("window").catPlay = _js
		_js_body = JavaScriptBridge.create_callback(func(a: Array) -> void: show_body(str(a[0])))
		JavaScriptBridge.get_interface("window").catBody = _js_body
	_step(0.0)
	_fit()

## another body: thin / fat / kitten / old / mid (the first cat). Same actions, its own drawing
func show_body(name: String) -> void:
	if not BODIES.has(name):
		return
	player.clear()          # the running / lying picture and the bowl of the cat before would stay on the floor
	if _stage:
		_stage.queue_free()
	_toy_away()
	_stage = Node2D.new()
	add_child(_stage)
	cat.queue_free()
	cat = CurveCat.new()
	if BODIES[name]:
		cat.art = BODIES[name]
	_stage.add_child(cat)
	var s: float = cat.mine.size
	_stage.scale = Vector2.ONE * s
	_stage.position = Vector2(500.0 * (1.0 - s), 888.6 - cat.mine.foot * s)      # same floor, same middle
	player = CatPlayer.new(cat)
	player.eat = CatEat.beside(cat)
	player.props = CatProps.beside(cat)
	player.bare = OS.get_environment("CAT_PROPS") == "0"
	bowl = 0.0
	if last != "all" and not player.can(last):
		last = "idle"
	show_action(last)
	_step(0.0)
	_fit()

func show_action(name: String) -> void:
	if name in ["dirty", "clean"]:             # the kitten of the story, before its bath
		muddy = name == "dirty"
		name = last
	stroke = ""
	if name.begins_with("pet_"):
		stroke = name.trim_prefix("pet_")
		name = "pet"
	if name == "sleep":                        # 累了去睡觉：随便一种睡姿
		name = "sleep_" + ["curl", "paws", "flat", "side", "belly"].filter(func(p: String) -> bool: return player.can("sleep_" + p)).pick_random()
	if name.begins_with("pounce_"):              # 指定结果
		var a := PounceAction.new()
		a.end = name.trim_prefix("pounce_")
		_toy_away()
		player.dirty(muddy)
		last = name
		player.play_made("pounce", a, true)
		_hang(Vector2(1000, 730))
		return
	if name != "all" and not (name == "toy" and player.can("pounce")) and not (CatPlayer.ACTIONS.has(name) and player.can(name)):
		return
	_toy_away()
	if name == "toy":
		last = name
		_toy_out()
		return
	player.dirty(muddy and cat.mine.bed == "curl_kitten")      # every button starts just as dirty again
	last = name
	var list: Array[String] = ALL if name == "all" else ([name] as Array[String])
	if name.begins_with("sleep_"):
		list.push_front("walk_tired")          # 睡觉以前先累累地走过去
	list = list.filter(player.can)
	player.play(list[0], true)
	for a in list.slice(1):
		player.play(a)
	if name in ["pounce", "bat"]:
		_hang(Vector2(1000, 730) if name == "pounce" else Vector2(705, 690))

const TOY_VIEW := 1560.0            # 玩的时候画面多宽
func _toy_out() -> void:
	playing = CatPlaying.new(player)
	playing.x = 330.0
	view_x = 500.0
	finger = Vector2.INF
	toy = CatToy.new()
	toy.floor_y = GROUND_Y + 6.0
	add_child(toy)
	toy.put(Vector2(980, 700))
	_stage.z_index = 1

## 单独看扑、拍的时候也吊着羽毛：猫留在原地，羽毛跟着地面走
func _hang(p: Vector2) -> void:
	if toy == null:
		toy = CatToy.new()
		add_child(toy)
	toy.floor_y = GROUND_Y + 6.0
	toy.visible = not player.bare
	toy.put(p)
	_stage.z_index = 1

func _hung(d: float) -> void:
	var a := player.act
	var gone: float = player.speed * cat.mine.size * d
	for k in ["want", "tip", "knot", "at"]:
		toy.set(k, toy.get(k) - Vector2(gone, 0))
	var pinned: bool = a is PounceAction and a.pinned
	toy.hold = _stage.transform * a.grip if pinned else null
	toy.step(d)
	if a is PounceAction or a is BatAction:
		a.toy = _stage.transform.affine_inverse() * toy.at
	if a is BatAction and a.hit:
		toy.push(a.power * 1500.0)

func _toy_away() -> void:
	if toy:
		toy.queue_free()
		toy = null
	if playing == null:
		return
	playing = null
	var s: float = cat.mine.size
	_stage.transform = Transform2D(Vector2(s, 0), Vector2(0, s), Vector2(500.0 * (1.0 - s), 888.6 - cat.mine.foot * s))
	_stage.z_index = 0

func _play_toy(d: float) -> void:
	if demo != "":
		toy.want = _path(t) + Vector2(view_x - 500.0, 0)
	elif finger != Vector2.INF:            # 羽毛浮在手指上面约 58 点，手指挡不到
		var see := get_viewport_rect().size
		var up := 58.0 * minf(see.x, see.y) / 390.0
		toy.want = get_canvas_transform().affine_inverse() * (finger - Vector2(0, up))
	toy.step(d)
	playing.toy = toy.at
	playing.pace = toy.pace
	playing.step(d)
	if playing.hit != Vector2.ZERO:
		toy.push(playing.hit)
	toy.hold = playing.grip
	if toy.tight >= 1.0 and player.act is PounceAction:      # 硬拉就滑走
		player.act.slip()
		toy.hold = null
	# 羽毛平常在猫前面；拍、扑的时候在脚和头后面，才像真的碰到。只在没叠着头的时候换，不会一下子跳
	var back := toy.hold != null or player.now in ["bat", "pounce"]
	var face_at := playing.world(Vector2(lerpf(540.0, 780.0, cat.fwd), 330.0))
	if toy.hold != null or toy.at.distance_to(face_at) > 235.0:
		toy.z_index = 0 if back else 2
	_stage.transform = playing.place()
	view_x = lerpf(view_x, clampf(playing.x + 120.0 * playing.face, -300.0, 1300.0), 1.0 - exp(-d * 1.6))

## 录影用的路线：[几秒, 去哪]
func _path(s: float) -> Vector2:
	var keys: Array = {
		"slow": [[0.0, Vector2(980, 700)], [3.0, Vector2(1080, 790)], [9.0, Vector2(1120, 800)], [12.0, Vector2(700, 620)], [30.0, Vector2(720, 640)]],
		"fast": [[0.0, Vector2(900, 700)], [0.6, Vector2(1100, 780)], [1.6, Vector2(1200, 800)], [4.2, Vector2(1200, 800)], [4.8, Vector2(500, 700)], [5.4, Vector2(-180, 790)], [8.0, Vector2(-180, 800)], [8.6, Vector2(1150, 790)], [11.0, Vector2(1150, 790)], [11.6, Vector2(-150, 790)], [30.0, Vector2(-150, 800)]],
		"near": [[0.0, Vector2(640, 660)], [6.0, Vector2(690, 700)], [12.0, Vector2(620, 600)], [30.0, Vector2(660, 640)]],
		"play": [[0.0, Vector2(900, 700)], [1.0, Vector2(1150, 780)], [6.0, Vector2(1150, 790)], [6.6, Vector2(-150, 780)], [9.5, Vector2(-150, 790)], [10.5, Vector2(400, 640)], [13.0, Vector2(330, 660)], [16.0, Vector2(300, 640)], [17.0, Vector2(850, 330)], [20.0, Vector2(860, 300)], [21.0, Vector2(1000, 780)], [40.0, Vector2(1000, 780)]],
		"chase": [[0.0, Vector2(900, 700)], [0.4, Vector2(1230, 760)], [0.8, Vector2(1150, 640)], [1.2, Vector2(1230, 780)], [1.6, Vector2(1150, 660)], [2.0, Vector2(1230, 780)], [2.4, Vector2(1150, 660)], [2.8, Vector2(1230, 780)], [3.2, Vector2(1150, 660)], [3.6, Vector2(1230, 780)], [4.0, Vector2(1200, 790)], [60.0, Vector2(1200, 790)]],
		"still": [[0.0, Vector2(980, 700)], [60.0, Vector2(980, 700)]],
	}.get(demo, [[0.0, Vector2(980, 700)]])
	for i in keys.size() - 1:
		if s < keys[i + 1][0]:
			return keys[i][1].lerp(keys[i + 1][1], smoothstep(keys[i][0], keys[i + 1][0], s))
	return keys[-1][1]

func _fit() -> void:
	if playing:
		var see := get_viewport_rect().size
		var z := minf(see.x / TOY_VIEW, see.y / 1500.0)
		cam.zoom = Vector2(z, z)
		cam.position = Vector2(view_x, GROUND_Y - 0.06 * see.y / z)
		return
	var c := player.camera(get_viewport_rect().size, GROUND_Y, 190.0 * bowl)
	cam.zoom = Vector2(c.z, c.z)
	cam.position = Vector2(c.x + 160.0 * bowl, c.y)

## 被摸头：手指在哪，猫就跟着反应（PetAction）
func _pet(e: InputEvent) -> void:
	var a := player.act                     # PetAction 或 RefuseAction，手指的资料一样
	if e is InputEventMouseButton:
		a.down = e.pressed
		a.seen = e.pressed or not DisplayServer.is_touchscreen_available()
	if e is InputEventMouse:
		_touch_at(a, cat.get_global_transform().affine_inverse() * (get_canvas_transform().affine_inverse() * e.position))
		a.seen = a.seen or e is InputEventMouseMotion

## 手在猫身上的 p：摸到哪个部位、怎么反应（小猫先有；别的身形只看头）
func _touch_at(a: CatAction, p: Vector2) -> void:
	a.finger = p
	if a is PetAction and cat.mine.size < 0.8:
		a.where = p
		a.spot = PetAction.part_at(cat, p)
		if a.spot in ["back", "tail"]:
			a.finger = cat.mine.head + (p - cat.mine.head).limit_length(270.0)

func _unhandled_input(e: InputEvent) -> void:
	if playing:
		if e is InputEventMouseButton and e.pressed or e is InputEventMouseMotion and e.button_mask != 0:
			finger = e.position
		elif e is InputEventMouseButton:
			finger = Vector2.INF
		return
	if player.act is PetAction or player.act is RefuseAction or player.act is BellyAction:
		_pet(e)
		return
	if e is InputEventMouseButton and e.pressed and OS.get_environment("CAT_LOCK") != "1":
		if player.now in ["doze", "hide"] and cat.hit(cat.get_global_mouse_position()):
			player.poke()          # touching the dozing cat wakes it, the hiding one is found
		else:
			show_action(last)

func _process(delta: float) -> void:
	if cat.bad_fill > 0:
		push_error("curve cat: a shape could not be filled at t=%.2f" % t)
		cat.bad_fill = 0
	if OS.get_environment("CAT_CHECK") == "1" and not cat.report.is_empty():
		print("CHECK ", JSON.stringify({"t": t, "act": player.now, "by": player.shown(), "seen": cat.visible, "bowl": player.eat.modulate.a if player.eat.visible else 0.0, "feet": player.run_feet(), "floor": floor_x, "cam": [cam.zoom.x, cam.position.x, cam.position.y], "at": [cat.global_position.x, cat.global_position.y, cat.global_scale.x], "reach": cat.reach, "cat": _seen()}))
	if demo != "" and playing and Engine.get_process_frames() % 15 == 0:
		print("TOY %d %s %s toy %s pace %d x %d" % [Engine.get_process_frames(), player.now, player.act.get("state"), playing.local(toy.at).round(), toy.pace, playing.x])
	_step(minf(delta, 0.05))
	_fit()
	queue_redraw()

## the report with every line where it is seen: a cat that is carried swings a little ("at" only says where it is and how big)
func _seen() -> Dictionary:
	var turn := cat.carried.get_rotation()
	if cat.carried == Transform2D.IDENTITY:
		return cat.report
	var r := cat.report.duplicate()
	for k in r:
		if r[k] is Array and not r[k].is_empty() and r[k][0] is Vector2 and k != "head":
			var paw: bool = k in ["HN", "HF", "FN", "FF"]          # paws: how far off the floor they are matters too
			r[k] = r[k].map(func(p: Vector2) -> Vector2: return cat.carried * p if paw else p.rotated(turn))
	if r.has("head_at"):
		var h := Vector2(r.head_at[0], r.head_at[1]).rotated(turn)
		r.head_at = [h.x, h.y, r.head_at[2] + turn]
	return r

## 录「不给摸」用的手：[几秒, 离头中间多远, 有没有按着]。碰四次，猫一次比一次认真
const POKES := [[0.0, Vector2(360, -330), 0], [0.6, Vector2(360, -330), 0], [1.2, Vector2(20, -130), 1], [1.9, Vector2(30, -115), 1], [2.2, Vector2(190, -190), 0], [3.0, Vector2(190, -190), 0],
	[3.3, Vector2(20, -125), 1], [3.8, Vector2(20, -115), 1], [4.1, Vector2(230, -150), 0], [5.0, Vector2(230, -150), 0], [5.4, Vector2(30, -120), 1], [5.8, Vector2(30, -115), 1], [6.1, Vector2(230, -120), 0], [7.0, Vector2(230, -90), 0],
	[7.4, Vector2(130, -30), 1], [7.7, Vector2(170, 20), 1], [8.3, Vector2(260, 40), 0], [9.3, Vector2(360, -200), 0], [60.0, Vector2(360, -200), 0]]
func _poking() -> void:
	var a: RefuseAction = player.act
	a.seen = t > 0.4 and t < 9.2
	for i in POKES.size() - 1:
		if t >= POKES[i][0] and t < POKES[i + 1][0]:
			var u := smoothstep(POKES[i][0], POKES[i + 1][0], t)
			a.finger = cat.mine.get("head", RefuseAction.HEAD) + POKES[i][1].lerp(POKES[i + 1][1], u)
			a.down = POKES[i][2] == 1 or (POKES[i + 1][2] == 1 and u > 0.7)

## 录摸下巴、脸颊、背、尾巴用的手（CAT_PLAY=pet_chin …，CAT_TRUST=0 = 还不熟）：按住来回摸，停一停，拿开
var stroke := ""
var _dot: Node2D
func _stroking() -> void:
	var a: PetAction = player.act
	var h: Vector2 = cat.mine.head
	var u := 0.5 - 0.5 * cos(TAU * maxf(t - 1.0, 0.0) / 2.4)
	var rub := Vector2(26.0 * sin(t * 7.0), 0)
	var p := h + {"cheek": Vector2(105, 75) + 38.0 * Vector2(cos(t * 3.4), sin(t * 3.4)), "chin": Vector2(35, 150) + (rub if t < 4.6 else Vector2.ZERO), "tail": Vector2(-430, 260) + Vector2(24, 40) * sin(t * 2.3),
		"back": Vector2(lerpf(-110, -275, u), lerpf(95, 215, u)), "head": Vector2(10, -110) + rub * 2.0}[stroke] as Vector2
	if OS.get_environment("CAT_TRUST") != "":
		a.trust = OS.get_environment("CAT_TRUST").to_float()
	a.seen = t > 0.4 and t < 7.0
	a.down = t > 1.0 and t < 6.5
	_touch_at(a, p.lerp(Vector2(950, -100), 1.0 - smoothstep(0.4, 1.0, t) + smoothstep(6.5, 7.0, t)))

func _step(d: float) -> void:
	t += d
	if player.act is PetAction and stroke != "":
		_stroking()
	if player.act is BellyAction and OS.get_environment("CAT_LOCK") == "1":          # 录影：翻好了再伸手，一直摸到它抱住
		player.act.seen = t > 2.6 and t < 10.6
		player.act.down = t > 3.2 and t < 10.4
		player.act.finger = BellyAction.TUMMY + Vector2(60.0 * sin(t * 5.0), 0)
	if _dot == null and OS.get_environment("CAT_HAND") == "1":          # 录给人看时，用一个圆点代表手指
		_dot = Node2D.new()
		_dot.z_index = 50
		_dot.draw.connect(func() -> void:
			if player.act.get("seen"):
				_dot.draw_circle(Vector2.ZERO, 46.0 if player.act.down else 34.0, Color(0.35, 0.55, 0.85, 0.55 if player.act.down else 0.25)))
		add_child(_dot)
	if _dot and player.act.get("seen") != null:
		var w: Variant = player.act.get("where")
		_dot.position = cat.get_global_transform() * (w if w != null and stroke != "" else player.act.finger)
		_dot.queue_redraw()
	if player.act is RefuseAction and OS.get_environment("CAT_LOCK") == "1":
		_poking()
	var room: Variant = player.act.get("room")
	bowl = 1.0 if player.now.begins_with("eat") or player.now == "drink" else room if room != null else move_toward(bowl, 0.0, d * (3.0 if last.begins_with("eat") or last == "drink" else 1.2) * float(not player.eat.visible))
	if t >= stop_at:
		stop_at = INF
		player.hurry()
		player.play("sit" if player.act.to == "sit" else "idle")
	if t >= poke_at:
		poke_at = INF
		player.poke()
	if playing:
		_play_toy(d)
		return
	player.step(d)
	if toy:
		_hung(d)
	var s: float = cat.mine.size
	scroll = fmod(scroll + player.speed * s * d, 160.0)
	floor_x += player.speed * d

func _draw() -> void:
	draw_rect(Rect2(-3000, GROUND_Y - 48, 7000, 3000), Color("f9ecd9"))
	for i in range(-20, 22):
		var x := i * 160.0 - (scroll if playing == null else 0.0)
		draw_line(Vector2(x, GROUND_Y + 40), Vector2(x + 50, GROUND_Y + 40), Color("f0dfc8"), 6.0, true)
	draw_set_transform_matrix(_stage.transform if _stage else Transform2D.IDENTITY)
	player.draw_shadow(self, cat.mine.foot - 3.6)
