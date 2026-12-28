class_name YardTeach
extends Node
## 字幕教：看完开头故事、第一次玩庭院，一次只教一句，做到了就不再出现（句子在 GAME_STORY_AND_RULES.md 第二部分第 1 章「字幕教」）。
## 停着没动 2.5 秒，要点的地方才淡淡亮一下。没有圈、没有箭头、没有手。
## 教过哪些存在 GameSave.d.teach。没看过故事的存档（以前就在玩的）不教。

const WAIT := 2.5
const ORDER: Array[String] = ["slide", "scoop", "cat"]          # 在庭院里照这个顺序，草坪还干净就先跳过铲屎，等有了再教；"pet" 是点了猫、镜头推近以后才教
var yard: Node2D
var now := ""                    # 正在教哪一句
var _t := 0.0
var _from := INF
var _rubbed := 0.0
var _light := Sprite2D.new()

func setup(y: Node2D) -> void:
	yard = y
	var g := Gradient.new()
	g.colors = [Color(1.0, 0.95, 0.68, 0.95), Color(1.0, 0.94, 0.66, 0.5), Color(1.0, 0.93, 0.64, 0.0)]
	g.offsets = [0.0, 0.45, 1.0]
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 128
	t.height = 128
	_light.texture = t
	_light.modulate.a = 0.0
	yard.ground.add_child(_light)
	yard.ground.move_child(_light, yard.litter._lawn.get_index())          # 在便便后面

static func done() -> Array:
	if not GameSave.d.get("teach") is Array:
		GameSave.d.teach = []
	return GameSave.d.teach

func learned(id: String) -> void:
	if not done().has(id):
		done().append(id)
		GameSave.save()

func _want() -> String:
	if not GameSave.d.has("story") or yard.mover.on or yard.shop.on or yard.talk.card != "" or yard.scoop.state != "" or yard.cat.playing() or yard.weeds.on != "" or yard.weeds.ask != "" or yard.nails.on:          # 躲猫猫的时候不教，也不能照亮它躲在哪里
		return ""
	if yard.near > 0.0:
		return "pet" if yard.focus == "cat" and yard.goal == 1.0 and yard.near > 0.9 and not done().has("pet") and yard.pet.petting() else ""
	for id: String in ORDER:
		if not done().has(id):
			if id == "scoop" and yard.litter.list("lawn").is_empty():
				continue
			return id
	return ""

func _says() -> String:
	match now:
		"slide": return "左右滑，看看庭院"
		"scoop": return "草坪上有一坨，点一下铲起来"
		"cat": return "点一点 %s，看看它现在想做什么" % GameSave.cat_name(yard.cat.id)
		"pet": return "轻轻摸摸它的头"
	return ""

func _process(d: float) -> void:
	if not GameSave.d.has("story"):
		return
	# 自己先会了，也算
	if yard.scoop.state != "":
		learned("scoop")
	if yard.focus == "cat" and yard.goal == 1.0:
		learned("cat")
	if now == "slide":
		if _from == INF:
			_from = yard.look_x
		elif absf(yard.look_x - _from) > 90.0:
			learned("slide")
	if yard.stroke.on and yard.pet.petting():           # 没推近就先摸了
		learned("cat")
	if (now == "pet" or yard.stroke.on and yard.pet.petting()) and yard.pet.down and yard.pet.part != "":
		_rubbed += d
		if _rubbed > 1.2:
			learned("pet")
	var w := _want()
	if w != now:
		now = w
		_t = 0.0
		_from = INF
	yard.talk.lesson = _says()
	_t = _t + d if yard.talk.toast_t > 4.0 else 0.0
	var on := _t > WAIT and now in ["scoop", "cat"]
	if on:
		var at: Vector2 = yard.cat.middle() + Vector2(0, 8) if now == "cat" else yard.litter.first("lawn")
		_light.position = at
		_light.scale = Vector2(1.7, 1.35) if now == "cat" else Vector2(0.95, 0.75)
	var tint: Color = yard.world.modulate          # 晚上光不跟着变暗
	_light.modulate = Color(1.0 / tint.r, 1.0 / tint.g, 1.0 / tint.b, _light.modulate.a)
	_light.modulate.a = move_toward(_light.modulate.a, 0.6 + 0.2 * sin(_t * 2.4) if on else 0.0, d * 0.8)
