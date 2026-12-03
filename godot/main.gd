extends Node2D
## Test stage: cat walks in place, ground marks scroll. Tap anywhere = walk / stop.

const STRIDE := 84.0
const DUTY := 0.6
const PERIOD := 0.9
const GROUND_Y := 885.0

@onready var cat: Node2D = $Cat
@onready var anim: AnimationPlayer = $Cat/Anim
@onready var cam: Camera2D = $Camera
var walking := true
var speed := 0.0
var scroll := 0.0

func _ready() -> void:
	get_viewport().size_changed.connect(_fit)
	_fit()
	anim.play("walk")

func _fit() -> void:
	var vs := get_viewport_rect().size
	var z: float = min(vs.x / 1150.0, vs.y / 1400.0)
	cam.zoom = Vector2(z, z)
	cam.position = Vector2(500, 560)

func _unhandled_input(e: InputEvent) -> void:
	var tap: bool = e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT
	if tap:
		walking = not walking
		anim.play("walk" if walking else "idle", 0.35)
		get_viewport().set_input_as_handled()

func _process(delta: float) -> void:
	var target := STRIDE / (DUTY * PERIOD) if walking else 0.0
	speed = move_toward(speed, target, delta * 400.0)
	scroll = fmod(scroll + speed * delta, 160.0)
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(-2000, GROUND_Y + 8, 5000, 2000), Color(0.91, 0.86, 0.79))
	for i in range(-14, 16):
		var x := i * 160.0 - scroll
		draw_line(Vector2(x, GROUND_Y + 40), Vector2(x + 50, GROUND_Y + 40), Color(0.84, 0.78, 0.7), 6.0, true)
	var pts := PackedVector2Array()
	for i in 48:
		var a := TAU * i / 48.0
		pts.append(Vector2(470, GROUND_Y + 4) + Vector2(cos(a) * 430, sin(a) * 26))
	draw_colored_polygon(pts, Color(0.55, 0.4, 0.3, 0.18))
