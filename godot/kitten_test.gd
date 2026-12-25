extends Node2D
## 看小猫走路用：KIT_MODE=solo（只有小猫）/ duo（跟成年一起走，同一条地面、同一个比例尺、同一个速度）/ still（站着对原图）
const GROUND := 885.0
var scroll := 0.0
var speed := 0.0
var duo := OS.get_environment("KIT_MODE") == "duo"

func _ready() -> void:
	RenderingServer.set_default_clear_color(Color("fdf5e8"))
	var k: Node2D = load("res://cat_kitten.tscn").instantiate()
	k.position = Vector2(860 if duo else 0, GROUND - 884.0 * k.scale.y)
	add_child(k)
	k.get_node("Anim").play("idle" if OS.get_environment("KIT_MODE") == "still" else "walk")
	speed = 0.0 if OS.get_environment("KIT_MODE") == "still" else k.get_meta("ground_speed")
	if duo:
		var c: Node2D = load("res://cat_soft.tscn").instantiate()
		c.position.x = -250
		add_child(c)
		c.get_node("Anim").play("walk")
	var cam := Camera2D.new()
	add_child(cam)
	var z := get_viewport_rect().size.x / (1900.0 if duo else 860.0)
	cam.zoom = Vector2(z, z)
	cam.position = Vector2(655 if duo else 335, 440 if duo else 600)

func _process(d: float) -> void:
	scroll = fmod(scroll + speed * d, 160.0)
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(-3000, GROUND - 48, 7000, 3000), Color("f9ecd9"))
	for i in range(-20, 22):
		var x := i * 160.0 - scroll
		draw_line(Vector2(x, GROUND + 40), Vector2(x + 50, GROUND + 40), Color("f0dfc8"), 6.0, true)
	for s in ([[-250 + 470, 430.0], [860 + 300, 290.0]] if duo else [[300, 290.0]]):
		for k in 8:
			var p := PackedVector2Array()
			for i in 48:
				p.append(Vector2(s[0], GROUND - 22) + Vector2.from_angle(TAU * i / 48.0) * Vector2(s[1] + 40.0 - k * 9.0, 44.0 - k * 4.0))
			draw_colored_polygon(p, Color(0.66, 0.5, 0.42, 0.028))
