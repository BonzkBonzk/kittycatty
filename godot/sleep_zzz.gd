extends Node2D
## Zzz above a sleeping cat: a new Z every 1.3 s from this node's position (set per pose, above
## the head and clear of the ears), drifting up and right, growing, fading out. Always upright.

const Z_COL := Color("b45a2a")
@export var color := Z_COL
@export var quiet := Vector2(-1, -1)      # from .. to: it is awake for a moment, no Z
const EVERY := 1.3
const LIFE := 3.9

func _process(_d: float) -> void:
	queue_redraw()

func _t() -> float:
	var ap: AnimationPlayer = owner.get_node_or_null("Anim") if owner else null
	return ap.current_animation_position if ap and ap.is_playing() else Time.get_ticks_msec() / 1000.0

# one hand-drawn "Z": rounded pencil strokes in the outline colour
func _z(c: Vector2, s: float, a: float) -> void:
	var col := Color(color, a)
	var w := 0.14 * s
	var p := [c + Vector2(-s / 2, -s / 2), c + Vector2(s / 2, -s / 2), c + Vector2(-s / 2, s / 2), c + Vector2(s / 2, s / 2)]
	for i in 3:
		draw_line(p[i], p[i + 1], col, w, true)
	for q in p:
		draw_circle(q, w / 2.0, col)

func _draw() -> void:
	var t := _t()
	var loud := 1.0 - smoothstep(quiet.x - 0.25, quiet.x + 0.15, t) * (1.0 - smoothstep(quiet.y, quiet.y + 0.5, t))
	if loud < 0.01:
		return
	var first := int(floor((t - LIFE) / EVERY)) + 1
	for i in range(first, int(floor(t / EVERY)) + 1):
		var k := (t - i * EVERY) / LIFE
		if k < 0.0 or k > 1.0:
			continue
		var pos := Vector2(70 * k + 10 * sin(k * 5.0 + i), -230 * k)
		var a: float = min(1.0, k / 0.15) * (1.0 - smoothstep(0.65, 1.0, k))
		_z(pos, 36.0 + 34.0 * k, a * loud)
