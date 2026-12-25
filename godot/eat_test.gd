extends Node2D
## 「吃饭」的试验台：坐着 → 吃 → 坐着，一直重播。还没接进 cat_player.gd，接的时候在 _show 里加一行 eat.show_eat(o.get("eat", {}))。

const GROUND_Y := 885.0
@onready var cat: CurveCat = $Cat
@onready var cam: Camera2D = $Camera
var player: CatPlayer
var eat: CatEat
var act: EatAction
var t := -0.8

func _ready() -> void:
	RenderingServer.set_default_clear_color(Color("fdf5e8"))
	player = CatPlayer.new(cat)
	act = EatAction.new()
	eat = CatEat.beside(cat)
	_process(0.0)

func _process(d: float) -> void:
	d = minf(d, 0.05)
	t += d
	player.clock += d
	if t > act.length + 1.0:
		t = -0.8
	var o := CatAction.rest("sit")
	act.apply(o, clampf(t, 0.0, act.length), d)
	player._show(o)
	eat.show_eat(o.eat)
	var vs := get_viewport_rect().size
	var z := minf(vs.x / 1480.0, vs.y / 1500.0)
	cam.zoom = Vector2(z, z)
	cam.position = Vector2(275, 400)
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(-3000, GROUND_Y - 48, 7000, 3000), Color("f9ecd9"))
	for s in [Vector3(75, GROUND_Y - 26, 425), Vector3(668, GROUND_Y + 38, 285)]:
		for k in 8:
			var pts := PackedVector2Array()
			for i in 48:
				pts.append(Vector2(s.x, s.y) + Vector2.from_angle(TAU * i / 48.0) * Vector2(s.z - k * 9.0, 48.0 - k * 4.0))
			draw_colored_polygon(pts, Color(0.66, 0.5, 0.42, 0.028))
