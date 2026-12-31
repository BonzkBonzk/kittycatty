class_name YardNails
extends CanvasLayer
## 庭院里的剪指甲：点猫推近后，指甲长了旁边才冒一个小框（YardTalk 画），点了盖上 NailGame。
## 还不熟的猫不肯，它自己走开几步，不写字解释（好感不让玩家知道）；这次推近就不再问。不剪不扣好感，也不给金币。
## 几天一次、熟到第几档：NailGame.EVERY、NailGame.TIER。

const FADE := 0.2                # 换画面时淡淡盖一下，几秒
var yard: Node2D
var game: NailGame
var on := false                  # 从点了小框到完全退回庭院
var _want := false               # 正要打开（true）还是正要关掉
var _cut := false                # 四个都剪完了，回庭院再加经验
var _no := false                 # 这次推近它已经不肯了
var _a := 0.0                    # 小框多清楚
var _cover := ColorRect.new()

func setup(y: Node2D) -> void:
	yard = y
	layer = 5
	_cover.color = Color("fff3dc")
	_cover.modulate.a = 0.0
	_cover.set_anchors_preset(Control.PRESET_FULL_RECT)
	_cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cover.z_index = 20
	add_child(_cover)
	get_viewport().size_changed.connect(_edges)

## 小框多清楚，0 = 没有。只有小猫有图；第一次还在教摸头时先不出现
func shown() -> float:
	return 0.0 if on else _a

func _asks() -> bool:
	return not on and not _no and yard.focus == "cat" and yard.goal == 1.0 and yard.near >= 1.0 and yard.cat.kitten \
		and yard.pet.petting() and yard.teach.now != "pet" and yard.talk.toast_t > 3.5 and NailGame.due(yard.cat.id)

func tap() -> void:
	var id: String = yard.cat.id
	if CatCare.tier(id) < NailGame.TIER or CatCare.sulking(id):
		_no = true
		yard.pet.refuse()
		return
	open()

func open() -> void:
	if on:
		return
	on = true
	_want = true
	yard.talk.play("open")
	yard.pet.release()

## 马上关掉，不淡（测试面板换存档时）
func shut() -> void:
	if not on:
		return
	_drop()
	on = false
	_want = false
	_cut = false
	_cover.modulate.a = 0.0

func _drop() -> void:
	if game != null:
		game.queue_free()
		game = null
		yard.talk.fit(yard.get_viewport_rect().size)          # 字的精细度（ScoopKit.fine）改回庭院的
		yard.pet.release()

func _start() -> void:
	game = NailGame.new()
	game.cat = yard.cat.id
	game.once = true
	add_child(game)
	game.finished.connect(func() -> void: _cut = true)
	game.closed.connect(func() -> void: _want = false)
	_edges()

func _edges() -> void:
	if game != null:
		var k: float = yard.talk.unit / game.unit
		game.roof = yard.talk.top * k
		game.floor_ = maxf(0.0, yard.talk.low * k - 14.0)

func _process(d: float) -> void:
	if yard.focus != "cat" and not on:
		_no = false
	_a = move_toward(_a, float(_asks()), d / 0.25)
	if not on:
		return
	_cover.color = Color("fff3dc") * yard.sky.now.tint
	var open_now := game != null
	if open_now != _want:                             # 先盖满，再换
		_cover.modulate.a = move_toward(_cover.modulate.a, 1.0, d / FADE)
		if _cover.modulate.a == 1.0:
			if _want:
				_start()
			else:
				_drop()
	else:
		_cover.modulate.a = move_toward(_cover.modulate.a, 0.0, d / FADE)
		if not _want and _cover.modulate.a == 0.0:
			on = false
			if _cut:
				yard.played("nails", yard.cat.middle() + Vector2(0, -70))
			_cut = false
	if game != null:
		var sky: Dictionary = yard.sky.now
		var c: Color = Color.WHITE.lerp(sky.tint, 1.0 - sky.cat) + sky.wash * 1.5          # 猫跟庭院里的猫一样亮、一样偏紫
		c = Color(c.r, c.g - 0.03 * sky.dark, c.b)
		game.tint(c, Color.WHITE.lerp(sky.tint, 0.85), Color(Color("7d7ac4"), 0.5 * sky.dark))
