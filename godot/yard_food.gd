class_name CatBowlView
extends Node2D
## 庭院里的饭盆：盆和猫粮的图、盆里剩多少、猫该不该来吃。多少钱、几时空看 game/bowl.gd，饱不饱看 game/care.gd。
## 图、大小、位置跟吃饭动作（cat_eat.gd）画的盆一模一样，猫开始吃、盆换人画的时候看不出来，也不会有两个盆。

const MIDDLE := Vector2(668, 923)       # 吃饭动作的坐标里，盆底中间在哪
const EMPTY := 24.0
const MEALS: Array[float] = [0.0, 12.0, 21.0]     # 一盆分两次吃：满的、吃过一次、吃过两次

var spot := Vector2.ZERO                # 盆底中间在庭院哪里
var level := EMPTY                      # 猫粮在第几层，0 = 满
var eating := false
var id := ""                            # 哪只猫
var _food: Array[Sprite2D] = []
var ground_shade := Node2D.new()        # 地上的影子，晚上不跟盆一起提亮
var _skin := {}                         # back、bowl 两张图，换花色用

func setup(at: Vector2, flip: float) -> void:
	spot = at
	position = at
	fit(1.0, flip)
	ground_shade.show_behind_parent = true
	add_child(ground_shade)
	ground_shade.draw.connect(_draw_shade)
	for n in ["floor", "back", "food24", "bowl"]:
		_skin[n] = _pic(n)
	for i in CatEat.LEVELS - 1:
		_food.append(_pic("food%d" % i))
	refresh()
	level = _want
	_show()

## 小猫的盆小一号，跟它吃饭动作画的盆一样大
func fit(k: float, flip := YardCat.EAT_FACE) -> void:
	scale = Vector2(flip, 1.0) * YardCat.SCALE * k

func _pic(n: String) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load(CatEat.DIR + n + ".png")
	s.centered = false
	s.position = CatEat.AT[n].position - MIDDLE
	s.scale = CatEat.AT[n].size / s.texture.get_size()
	add_child(s)
	return s

## 换花色：两张图大小位置一样，直接换。吃饭动作画的盆在 live() 里一起换
var skin := ""
func dress(pre: String) -> void:
	skin = pre
	for n: String in ["back", "bowl"]:
		_skin[n].texture = load(_from(n))

func _from(n: String) -> String:
	return "res://art/items/%s%s.png" % [skin, n] if skin != "" else CatEat.DIR + n + ".png"

## 吃饭动作自己画盆的时候，这个收起来
func live(d: float, cat: YardCat) -> void:
	var e: CatEat = cat.player.eat
	if e.get_meta("skin", "") != skin:
		for c in e.get_children():
			if c is Sprite2D and c.texture:
				for n: String in ["back", "bowl"]:
					if c.texture.resource_path.get_file() in [n + ".png", "bowl_mint_" + n + ".png"]:
						c.texture = load(_from(n))
		e.set_meta("skin", skin)
	visible = not (e.visible and e.modulate.a >= 1.0)
	if not eating:
		level = move_toward(level, _want, d * 30.0)      # 倒猫粮：一层一层堆上来
	elif e.visible:
		_left = e._s.level
	elif cat.player.now != "eat" and not cat.player.queue.has("eat"):          # 吃完，换回地上的盆：剩多少要接得上，不然会闪一下满盆
		if _left >= 0.0:
			level = _left
			eaten()
		eating = false
	_show()

func _show() -> void:
	for i in _food.size():
		_food[i].visible = i == int(roundf(level))

func _draw_shade() -> void:                                # 盆在地上的影子，跟吃饭动作画的一样
	for k in 8:
		var pts := PackedVector2Array()
		for i in 48:
			pts.append(Vector2.from_angle(TAU * i / 48.0) * Vector2(285.0 - k * 9.0, 48.0 - k * 4.0))
		ground_shade.draw_colored_polygon(pts, Color(0.66, 0.5, 0.42, 0.028))

# ---- 盆里剩多少。存在 GameSave.d.yard.bowl = {of: 哪一次加的, n: 吃过几次} ----
func _note() -> Dictionary:
	var of := int(YardGrow._open().bowl)
	var b: Variant = GameSave.d.yard.get("bowl")
	if not b is Dictionary or int(b.get("of", 0)) != of:
		b = {"of": of, "n": 0}
		GameSave.d.yard.bowl = b
	var gone := (GameSave.now() - of) / 3600.0       # 不在的时候它自己会来吃
	b.n = clampi(maxi(int(b.get("n", 0)), 2 if gone > 9.0 else 1 if gone > 1.0 else 0), 0, 2)
	return b

var _want := EMPTY

## 盆现在该是什么样子：开游戏、加了、吃了、过了一阵子叫一次，不用每一格叫
func refresh() -> void:
	_want = EMPTY if CatBowl.empty() else MEALS[int(_note().n)]

## 刚加、还没吃过
func waiting() -> bool:
	return not CatBowl.empty() and int(_note().n) == 0

## 这一次从第几层吃到第几层
func portion() -> Vector2:
	var n := int(_note().n)
	return Vector2(level, MEALS[n + 1]) if n < 2 and not CatBowl.empty() else Vector2.ZERO

## 有多饿：饱肚 60 以上慢慢吃，见底了大口吃
func hungry() -> float:
	return _hunger

var _hunger := 0.4
var _left := -1.0                       # 正在吃：吃到第几层；-1 = 没在吃

func eaten() -> void:
	if _left < 0.0:                          # 这一次已经记过了，或没吃到
		return
	_left = -1.0
	if not CatBowl.empty():
		var b := _note()
		b.n = mini(2, int(b.n) + 1)
		refresh()
		level = _want
		GameSave.save()
	eating = false

## 加猫粮。回传 CatBowl.fill 的结果
func fill(price: int, sure := false) -> Dictionary:
	var full := 100.0
	var c := CatCare._open(id)
	if not c.is_empty():
		full = c.care.full
	var got := CatBowl.fill(price, sure)
	if got.ok:
		refresh()
		_hunger = clampf(1.0 - full / 60.0, 0.0, 1.0)
		for k: Variant in GameSave.d.cats:
			CatCare.feed(str(k))
		YardGrow.tend(GameSave.tidy(), GameSave.d.cats.values().map(func(x: Dictionary) -> Dictionary: return {"fed": true, "fit": x.get("body", "mid") == "mid"}))
	return got
