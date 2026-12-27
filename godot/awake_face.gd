extends Node2D
## 醒着趴着的脸：跟坐着、走路同一张（cat_face.gd），每一格由动作告诉它什么表情（cat_sleep.gd 的 "face"）。挂在 Head 骨头下面，跟着头转。

var drool := 0.0            # 睡姿的脸才用，留着让 cat_sleep.gd 一样地设
var calm := 1.0
var _face: CatFace
var _fx: CatFx
var _tip: Node2D             # 舌头
var _lick := 0.0            # 舔东西：舌头伸多长 0..1

func _ready() -> void:
	_face = CatFace.new()
	_face.roll = 0.0
	_face.turn = 0.0
	add_child(_face)
	_tip = Node2D.new()
	_tip.draw.connect(func() -> void:
		if _lick > 0.02:
			CatEat.tongue(_tip, Transform2D(Vector2(1, 0), Vector2(0, -1), Vector2(0, 46)), _lick, 0.2))          # 往下巴那边伸，不是往鼻子
	add_child(_tip)
	_fx = CatFx.new()
	add_child(_fx)

func wear(face: Dictionary) -> void:
	for k in face:
		_face.set(k, face[k])

## f = o.face 那一份；at = 五官在脸上移多少
func show_face(f: Dictionary, look: Vector2) -> void:
	for k in f:
		if k not in ["at", "lick"]:
			_face.set(k, f[k])
	_face.look = look
	_face.position = f.get("at", Vector2.ZERO)
	_face.queue_redraw()
	_lick = f.get("lick", 0.0)
	_tip.position = _face.position
	_tip.queue_redraw()

func _process(_d: float) -> void:
	pass
