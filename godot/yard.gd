extends Node2D
## 庭院：一条长长的院子（2940 x 932 点，手机画面 430 x 932），手指左右滑着看。
## 每件东西 = 一张图 + 一份资料：东西长什么样在 art/yard/kinds.json（tools/yard/art.py 生成），摆在哪里在 yard_layout.json。
## 镜头：平时看整个庭院；点了会影响养成的东西（饭盆……）整个镜头推近（near），普通的东西镜头不动。
## 谁盖住谁由脚底线决定（y 越大越前面），所以以后玩家移动东西，前后会自己对。

const PX := 2.5                  # the pictures have 2.5 pixels per yard point

## 平常的镜头拉远几倍。我说「镜头太近了 拉远一点点」（12-28）；1.0 = 以前，刚好 932 点高。推近互动的镜头不跟着变
const FAR := [1.0, 1.15, 1.3]
static var far := 1.15
const UP := 60.0                # 拉远多出来的高度，上面最多分到这么多：再高就看到 20 级以上的树在画面外切断的地方
const MORE := 300.0              # 草地上下多铺这么多

const SHORT := 450               # 按下到放开不超过这么久（毫秒）才算点一下：点旁边会退出

var size := Vector2(1960, 932)
var glide := 2.6                 # how fast a swipe dies out: speed * e^(-glide * t)
var top_speed := 5200.0
var brake := 7.0                 # 小 = 离边更远就开始慢下来
var rest := 0.0                  # the camera comes to rest this far inside the ends; a finger can pull it out this far
var kinds := {}
var items: Array[Dictionary] = []
var world := Node2D.new()
var ground := Node2D.new()       # lawn, back trees, fence, flat things
var shadows := Node2D.new()
var stand := Node2D.new()        # everything that stands, and the cat: sorted by foot line
var hud := CanvasLayer.new()
var music := YardMusic.new()
var talk: YardTalk               # coins, name, bubbles, cards: everything written on top
var cat: YardCat
var food := CatBowlView.new()
var litter := YardLitter.new()
var tree := YardTree.new()          # 中央的大树，跟着等级长
var pet := YardPet.new()
var teach := YardTeach.new()         # 第一次玩：一句字幕教
var weeds := YardWeeds.new()         # 还没开的地方长着杂草，付钱铲开
var shop := YardShop.new()           # 围栏外的小店：棚子和面板
var goods := YardGoods.new()         # 小店买回来的东西
var mover := YardMove.new()          # 小铲子：玩家自己搬东西
var touch := YardTouch.new()       # small things that move when tapped
var sky := YardSky.new()             # 早上、白天、傍晚、晚上的光
var scoop := ScoopLayer.new()     # the scooping game: lies over the yard and moves its camera itself
var stroke := YardStroke.new()       # 不推近也能摸猫
var traces := YardTraces.new()       # 你不在的时候，猫留下的痕迹
var nails := YardNails.new()          # 剪指甲：盖在庭院上面，自己一个画面
var statue := YardStatue.new()       # 木头猫：猫来找你玩，点了盖上小游戏
var with_errand := true              # 小纸条、信的独立测试页自己接，那里关掉
var with_mail := true
var moment: YardMoment               # 庭院自己发生的小事件，只看不用做；独立测试页没有
var mail: YardMail                   # 每天的信；没接（小纸条测试页）就是 null
var errand := YardErrand.new()        # 小纸条的五件小事：直接冒在庭院里
var beside := YardPet.new()      # petting the cat that sits beside the box while scooping: the same rules
var _rest := Transform2D.IDENTITY  # yard points -> points of the scooping screen
var near := 0.0                  # 0 = the whole yard, 1 = the camera is close to `aim`
var goal := 0.0
var aim := Vector2.ZERO
var close := 2.0                 # how much bigger things are when close
var focus := ""                  # what it is close to
var zoom := 1.0
const TestPanel := preload("res://yard_test.gd")
var first_x := 915.0             # 第一屏看哪里（yard_layout.json 的 start）
var look_x := 915.0             # what the opening screen looks at
var speed := 0.0                 # yard points per second
var clock := 0.0
var _drag := false
var _trail: Array[Vector2] = []  # (time, finger x) of the last moments, to know how fast it let go
var _sway: Array[Dictionary] = []
var _press := Vector2.INF        # where the finger went down; INF once it has moved: then it is no tap
var _pressed := 0                # 几时按下去的（毫秒）
var _tick := 0.0

func _ready() -> void:
	_open_save()
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	RenderingServer.set_default_clear_color(Color("e6e9c0"))
	add_child(world)
	stand.y_sort_enabled = true
	for n in [ground, shadows, stand]:
		world.add_child(n)
	var plan := _json("res://yard_layout.json")
	_measure(plan)
	mover.yard = self
	for i in ceili(size.x / 1960.0):                   # the lawn picture, every second one mirrored so that the ends meet
		var lawn := Sprite2D.new()
		lawn.texture = load("res://art/yard/ground.png")
		lawn.centered = false
		lawn.flip_h = i % 2 == 1
		lawn.position.x = 1959.0 * i
		ground.add_child(lawn)
		_more_lawn(lawn)
	kinds = _json("res://art/yard/kinds.json")
	var pale := false
	var many := {}                                  # 每一种摆到第几个了
	for it in plan.get("items", []):
		many[it.kind] = many.get(it.kind, 0) + 1
		var home := Vector2(it.x, it.y)
		if kinds.has(it.kind) and not it.has("cut"):
			it.name = it.kind if it.kind in ["food", "litter"] else "%s#%d" % [it.kind, many[it.kind]]
			var p := mover.spot(it.name, home) if not it.kind in YardMove.STAY else home
			it.home = home
			it.x = p.x
			it.y = p.y
		if it.get("kind", "") == "fence" and not pale:          # everything behind the fence is paler: far away and quiet
			pale = true
			var haze := ColorRect.new()
			haze.color = Color(0.89, 0.915, 0.75, 0.42)
			haze.position.y = -MORE
			haze.size = Vector2(size.x, 274 + MORE)
			haze.mouse_filter = Control.MOUSE_FILTER_IGNORE
			ground.add_child(haze)
		if kinds.has(it.get("kind", "")):          # an unknown thing is skipped, it must not break the yard
			if it.kind == "food":
				_place_bowl(it)
			elif it.kind == "litter":
				litter.setup(Vector2(it.x, it.y), ground)
				stand.add_child(litter)
				items.append({"kind": "litter", "foot": litter.position, "flip": false, "data": {"layer": "low"}, "nodes": [litter] as Array[Node2D], "name": "litter", "home": it.home})
			elif it.kind == "tree":
				tree.setup(Vector2(it.x, it.y), kinds, shadows)
				stand.add_child(tree)
				items.append(tree.item)
			elif it.kind == "plate":
				if GameSave.named(food.id):          # 还没取名就先不挂，正式领养那天才挂
					_write(_place(it).nodes[0], GameSave.cat_name(food.id))
			else:
				_place(it)
	touch.yard = self
	ground.add_child(touch)
	for n in ground.get_children():                 # 棚子在淡色后面第一样东西（围栏）之前
		if n is ColorRect:
			shop.setup(self, ground.get_child(n.get_index() + 1))
			break
	goods.setup(self)
	cat = YardCat.new()
	cat.id = food.id
	cat.setup(self)
	stand.add_child(cat)
	_bowl_fits()
	if food.waiting():                               # 上次加了还没吃完就关掉
		cat.plan = ["wait 1.5"]
	_tell()
	pet.setup(cat, food.id)
	keep_off()
	cat.appear()
	add_child(sky)
	scoop.dress(cat.grown())
	add_child(scoop)
	scoop.done.connect(_scooped)
	beside.setup_scoop(self, scoop, food.id)
	scoop.mew.connect(func(n: String) -> void: talk.play(YardSound.voice(n, cat.kitten)))
	add_child(hud)
	talk = YardTalk.new()
	talk.yard = self
	hud.add_child(talk)
	hud.add_child(shop)
	add_child(nails)
	nails.setup(self)
	add_child(statue)
	statue.setup(self)
	add_child(stroke)
	stroke.setup(self)
	shop.bought.connect(_bought)
	music.cat = cat
	add_child(music)
	sky.setup(self)
	teach.setup(self)
	add_child(teach)
	add_child(weeds)
	weeds.setup(self)
	weeds.opened.connect(_opened)
	if with_errand:
		add_child(errand)
		errand.setup(self)
		moment = YardMoment.new()
		moment.setup(self)
	if with_mail:
		mail = YardMail.new()
		add_child(mail)
		mail.setup(self)
	if TestPanel.wanted():                  # 只有 play/yard-test/
		var t := TestPanel.new()
		t.yard = self
		add_child(t)
	_home_screen()
	get_viewport().size_changed.connect(_fit)
	_fit()
	open_at()
	traces.setup(self)

func _measure(plan: Dictionary) -> void:
	size.x = plan.get("long", 1960.0)
	rest = plan.get("rest", 0.0)
	first_x = plan.get("start", 915.0)
	look_x = first_x
	glide = plan.get("glide", glide)
	top_speed = plan.get("top_speed", top_speed)
	brake = plan.get("brake", brake)
	var up: float = plan.get("top", 335.0)                # 大树后面也走得过去
	YardCat.ROOM = Rect2(100 + rest, up, size.x - 200 - 2 * rest, 795.0 - up)
	_cat_room()
	var c: Array = plan.get("cat", [800, 950, 610, 710])
	YardCat.HOME = Rect2(c[0], c[2], c[1] - c[0], c[3] - c[2])
	var l: Array = plan.get("lawn", [1078, 560])
	YardLitter.lawn = Vector2(l[0], l[1])

## 猫只在开好的地方走（上半开了，下半的杂草它照样走得进去）
func _cat_room() -> void:
	var l := maxf(100.0 + rest, YardWeeds.left() + 30.0)
	var r := minf(size.x - 100.0 - rest, YardWeeds.right(size.x) - 30.0)
	YardCat.ROOM.position.x = l
	YardCat.ROOM.size.x = r - l

## 杂草铲完一块（或测试面板换了存档）：猫走得到的地方重新算
func _opened(id := "") -> void:
	if YardWeeds.BLOCKS.has(id):
		var b: Dictionary = YardWeeds.BLOCKS[id]
		played("land", Vector2(clampf(look_x, b.x[0] + 60.0, b.x[1] - 60.0), (b.y[0] + b.y[1]) / 2.0))
	_cat_room()
	cat.blocks = []
	cat._grid.clear()
	cat._make_grid()
	keep_off()

func _json(path: String) -> Dictionary:
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return d if d is Dictionary else {}

## the only save. A new player starts with the kitten of the story and an empty bowl. A cat without an age (older saves) is grown
func _open_save() -> void:
	if OS.get_environment("YARD_SAVE") != "":          # checks and recordings must not touch the real one
		GameSave.key = OS.get_environment("YARD_SAVE")
	if OS.get_environment("YARD_NOW") != "":
		GameSave.fake_now = OS.get_environment("YARD_NOW").to_int()
	GameSave.load_all()
	YardWeeds.begin(GameSave.d.cats.is_empty())
	if GameSave.d.cats.is_empty():
		GameSave.d.cats = {"c1": {"name": _story_name(), "age": "kitten", "body": "mid", "love": CatCare.START_LOVE}}
		GameSave.d.poop.last = GameSave.now()
		if GameSave.d.has("story"):          # 故事刚演完：草坪是干净的，过几分钟才有第一坨
			GameSave.d.poop.list = []
			GameSave.d.poop.first = GameSave.now() + GameSave.FIRST
	if int(YardGrow._open().get("bowl", 0)) <= 0:         # new, or a save from before there was a bowl: it starts empty
		YardGrow._open().bowl = GameSave.now() - (GrowTable.BOWL_HOURS + 1) * 3600
	YardGrow.open()
	CatCare.open_all()
	food.id = str(GameSave.d.cats.keys()[0])
	for q: Dictionary in GameSave.d.poop.list:           # the yard has one cat for now: the first poop is its own
		if q.cat == "":
			q.cat = food.id
	_saved = GameSave.save()

## 开头故事里取的名字。故事那一页演完写 GameSave.d.story = {name}，还没演过就用预设的
func _story_name() -> String:
	var s: Variant = GameSave.d.get("story")
	var n := str(s.get("name", "")).strip_edges() if s is Dictionary else ""
	if n == "" and s is Dictionary and s.get("foster"):          # 先暂时养着：正式领养那天才取名
		return ""
	return n.left(6) if n != "" else "奶油"

## 存档里的猫换了年纪：庭院、铲屎近景、饭盆一起换
func dress() -> void:
	if cat.kitten != cat.grown():
		return
	pet.leave()
	beside.leave()
	var bowl: Dictionary = items.filter(func(it: Dictionary) -> bool: return it.kind == "food")[0]
	cat.blocks.erase(cat._patch(bowl))
	cat.dress(cat.grown())
	cat.blocks.append(cat._patch(bowl))          # 吃饭坐的地方跟大小有关
	scoop.dress(cat.grown())
	pet.wear(cat.body)
	beside.wear(scoop._cat)
	_bowl_fits()

func _bowl_fits() -> void:
	food.fit(cat.body.mine.size * cat.body.mine.eat.get("bowl_size", 1.0))
	for it: Dictionary in items:
		if it.kind == "food":
			it.size = food.scale

var _saved := true

func _place_bowl(it: Dictionary) -> void:
	food.setup(Vector2(it.x, it.y), YardCat.EAT_FACE)
	stand.add_child(food)
	items.append({"kind": "food", "foot": food.spot, "flip": false, "data": kinds.food, "nodes": [food] as Array[Node2D], "size": food.scale, "name": "food", "home": it.home})

## 名牌上写猫的名字：先写大再缩小，推近看才不会糊；名字太长就写小一点。挂在牌子上，跟着一起摇
func _write(n: Node2D, s: String) -> void:
	var l := Label.new()
	l.add_theme_font_override("font", ScoopKit.font())
	var px := 76
	var w := ScoopKit.font().get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	if w > 232.0:
		px = int(px * 232.0 / w)
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", Color("7a4f35"))
	l.text = s
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.scale = Vector2.ONE / 4.0
	l.size = Vector2(272, 120)
	l.position = Vector2(-34, 12)
	n.add_child(l)

## one thing: shadow on the ground, back part, front part (the cat fits between the two)
func _place(it: Dictionary, k := {}, dir := "res://art/yard/") -> Dictionary:
	if k.is_empty():
		k = kinds[it.kind]
	var foot := Vector2(it.x, it.y)
	var flip: bool = it.get("flip", false)
	var flat: bool = k.layer != "stand"
	var nodes: Array[Node2D] = []
	var shade: Node2D = null
	if k.has("at_s"):
		shade = _sprite(it.kind + "_s", k.at_s, foot, flip, 0.0, ground if flat else shadows, dir)
		_cut(shade, it)
	if k.has("at_b"):
		nodes.append(_sprite(it.kind + "_b", k.at_b, foot, flip, k.hide.y - 1.0, stand, dir))
	var n := _sprite(it.kind, k.at, foot, flip, 0.0, ground if flat else stand, dir)
	_cut(n, it)
	if k.has("sway"):
		var up := Vector2(0, k.pivot * 1.4)
		n.position += up
		n.get_child(0).position -= up
		n.y_sort_enabled = false
		_sway.append({"node": n, "by": k.sway})
	nodes.append(n)
	var out := {"kind": it.kind, "foot": foot, "flip": flip, "data": k, "nodes": nodes}
	if shade:
		out.shade = shade
	if it.has("name"):
		out.name = it.name                       # 可以搬
		out.home = it.home
	items.append(out)
	return out

## "cut" = only these picture columns: two fences meet in the middle of a rail
func _cut(n: Node2D, it: Dictionary) -> void:
	if not it.has("cut"):
		return
	var s: Sprite2D = n.get_child(0)
	s.region_enabled = true
	s.region_rect = Rect2(it.cut[0], 0, it.cut[1] - it.cut[0], s.texture.get_height())
	s.position.x += it.cut[0] / PX

## the node sits on the line that decides who is in front; the picture hangs on it
func _sprite(name_: String, at: Array, foot: Vector2, flip: bool, line: float, to: Node2D, dir := "res://art/yard/") -> Node2D:
	var n := Node2D.new()
	n.position = foot + Vector2(0, line)
	var s := Sprite2D.new()
	s.texture = load(dir + name_ + ".png")
	s.centered = false
	s.scale = Vector2(-1 if flip else 1, 1) / PX
	s.position = Vector2(-at[0] if flip else at[0], at[1] - line)
	n.add_child(s)
	to.add_child(n)
	return n

# --- looking around -------------------------------------------------------------

func _fit() -> void:
	var vs := get_viewport_rect().size
	zoom = maxf(maxf(vs.y / size.y, vs.x / size.x) / far, vs.x / size.x)
	_look(look_x)
	talk.fit(vs)
	var k := maxf(minf(vs.x / 430.0, vs.y / 800.0), vs.y / 932.0)
	scoop.base = Transform2D(0.0, Vector2(k, k), 0.0, Vector2((vs.x - 430.0 * k) / 2.0, (vs.y - 932.0 * k) * 0.78))
	scoop.top = ((talk.top + 22.0) * talk.unit - scoop.base.origin.y) / k - 22.0

## 草地图上下再铺一段：同一张图倒过来接，接口对得上
func _more_lawn(lawn: Sprite2D) -> void:
	for up in [true, false]:
		var s := Sprite2D.new()
		s.texture = lawn.texture
		s.centered = false
		s.flip_h = lawn.flip_h
		s.flip_v = true
		s.region_enabled = true
		s.region_rect = Rect2(0, 0.0 if up else size.y - MORE, lawn.texture.get_width(), MORE)
		s.position = Vector2(lawn.position.x, -MORE if up else size.y)
		ground.add_child(s)

## 画面最上面是庭院的哪里
func top() -> float:
	var extra := get_viewport_rect().size.y / zoom - size.y
	var t := -minf(UP, extra * 0.55) if extra > 0.0 else -extra / 2.0
	return t if weeds.up >= 0.0 or weeds.night() else minf(t, weeds.up)          # 铲杂草问价钱时镜头退后，天空要铺到更上面

## 第一屏看哪里：小店要嘛整间，要嘛不出现，不露一半（我说的，12-28）。往比较近的那边挪
func open_at() -> void:
	var half := get_viewport_rect().size.x / zoom / 2.0
	var l := YardShop.SPOT.x - YardShop.HALF
	var r := YardShop.SPOT.x + YardShop.HALF
	var x := first_x
	if x + half > l and x + half < r:
		x = l - half if x + half - l < r - x - half else r - half
	_look(x)

func _look(x: float) -> void:
	var e := _ends()
	look_x = clampf(x, e.x, e.y)
	if look_x != x:
		speed = 0.0                        # the edge
	_frame()

## how far left and right the camera may rest
func _ends() -> Vector2:
	var half := get_viewport_rect().size.x / zoom / 2.0
	var e := weeds.ends(size.x, minf(rest, maxf(0.0, size.x / 2.0 - half)))          # 还长着草的地方只看得到边上一点
	return Vector2(e.x + half, maxf(e.x + half, e.y - half))

## the finger pulls the yard. Past the end it gives less and less, and never shows what is behind the yard
func _pull(by: float) -> void:
	var e := _ends()
	var over := maxf(e.x - look_x, look_x - e.y)
	if over > 0.0 and (by > 0.0) == (look_x > e.y):
		by *= pow(1.0 - minf(over / maxf(rest, 1.0), 1.0), 2.0) * 0.5
	elif over <= 0.0 and rest > 0.0:
		var room := e.y - look_x if by > 0.0 else look_x - e.x
		if absf(by) > room:
			by = signf(by) * (room + minf((absf(by) - room) * 0.4, rest * 0.5))
	look_x = clampf(look_x + by, e.x - _give(), e.y + _give())
	_frame()

func _give() -> float:
	return _ends().x - get_viewport_rect().size.x / zoom / 2.0

## puts the whole picture where the camera wants it. On the way in and out one point stands still: a straight zoom, no swing
func _frame() -> void:
	var vs := get_viewport_rect().size
	var from := -Vector2(look_x - vs.x / zoom / 2.0, top()) * zoom
	var big := maxf(vs.y / size.y, vs.x / size.x) * close          # 推近后跟拉远多少没有关系
	var z := zoom * pow(big / zoom, smoothstep(0.0, 1.0, near))
	world.scale = Vector2(z, z)
	world.position = from
	if near > 0.0:
		var to := vs * Vector2(0.5, 0.56) - aim * big
		to = to.clamp(vs - size * big, Vector2.ZERO)          # never past the edge of the yard
		world.position = from.lerp(to, (z - zoom) / (big - zoom))

## the camera goes close to a thing; "" = back to the whole yard
func go_close(what: String, at := Vector2.ZERO, bigger := 2.0) -> void:
	stroke.stop(what == "cat")
	if focus == "cat" and what != "cat":
		pet.release()
		cat.end_pet()
		if near >= 1.0:
			_keep_seen()
	focus = what
	goal = 1.0 if what != "" else 0.0
	speed = 0.0
	_drag = false
	if what != "":
		aim = at
		close = bigger

## after a look from close by: the whole yard is shown where that thing is
func _keep_seen() -> void:
	if absf(aim.x - look_x) > get_viewport_rect().size.x / zoom * 0.35:
		_look(aim.x)

## 点了右上角的猫：镜头滑去看它。手指一碰庭院就停
var _see: Tween
func go_see() -> void:
	if near > 0.0 or goal > 0.0:
		return
	speed = 0.0
	if _see:
		_see.kill()
	_see = create_tween()
	_see.tween_method(_look, look_x, clampf(cat.position.x, _ends().x, _ends().y), clampf(absf(cat.position.x - look_x) / 900.0, 0.35, 1.1)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func open_pet() -> void:
	if cat.busy_eating():
		talk.say("让它先吃完吧")
		return
	talk.play("tab")
	cat.come_pet()
	go_close("cat", cat.middle(), 2.5)

## a yard point on the screen
func screen(p: Vector2) -> Vector2:
	return world.position + p * world.scale.x

func on_screen(p: Vector2, wide: float) -> bool:
	var s := screen(p).x
	return s > -wide * world.scale.x and s < get_viewport_rect().size.x + wide * world.scale.x

func sees(x: float, wide: float) -> bool:
	return absf(x - look_x) < get_viewport_rect().size.x / zoom / 2.0 + wide

## 剪指甲、木头猫盖着整个画面
func away() -> bool:
	return nails.on or statue.on

func _unhandled_input(e: InputEvent) -> void:
	if away():                            # 手指都归小游戏
		return
	if mail and mail.input(e):
		_drag = false
		return
	if stroke.input(e):
		return
	if errand.input(e):
		_drag = false
		return
	if weeds.on != "" and e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed and not weeds.tool_at(e.position) and stroke.press(e.position):
		return
	if weeds.input(e):
		_drag = false
		return
	if e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed:
				if _see:
					_see.kill()
				_press = e.position
				_pressed = Time.get_ticks_msec()
				if talk.press(e.position):
					if talk.loose():                     # 从小聊天框、牌子上开始滑，也滑得动庭院
						_drag = true
						speed = 0.0
						_trail = [Vector2(clock, e.position.x)]
				elif focus == "cat":
					pet.press(e.position)
				elif mover.on and near == 0.0 and mover.grab(e.position):
					_press = Vector2.INF
				elif stroke.press(e.position):
					pass
				elif near == 0.0:
					_drag = true
					speed = 0.0
					_trail = [Vector2(clock, e.position.x)]
			else:
				if _drag:
					_let_go()
				_drag = false
				if not mover.held.is_empty():
					mover.drop()
				pet.release()
				if _press != Vector2.INF:
					_tap(e.position)
				talk.release()
		elif near > 0.0:
			return
		elif e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_LEFT]:
			speed = clampf(speed - 380.0, -1900.0, 1900.0)
		elif e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_RIGHT]:
			speed = clampf(speed + 380.0, -1900.0, 1900.0)
	elif e is InputEventMouseMotion and _press != Vector2.INF and e.position.distance_to(_press) > 12.0 * talk.unit:
		_press = Vector2.INF                       # a swipe, not a tap
		if _drag:
			talk.release()
	if e is InputEventMouseMotion:
		pet.move(e.position)
		mover.move(e.position)
	if e is InputEventMouseMotion and _drag:
		_pull(-e.relative.x / zoom)
		if _trail[-1].x == clock:
			_trail.pop_back()                 # several moves within one frame count as one
		_trail.append(Vector2(clock, e.position.x))
		while _trail.size() > 2 and _trail[-1].x - _trail[0].x > 0.1:
			_trail.pop_front()

## a finger that went down and up in the same place
func _tap(p: Vector2) -> void:
	if talk.tap(p):
		return
	if near == 0.0 and not mover.on and (mail and mail.tap(p) or errand.tap(p)):
		return
	if near > 0.0:
		if near >= 1.0 and Time.get_ticks_msec() - _pressed < SHORT and not (focus == "cat" and cat.hit((p - world.position) / world.scale.x)):
			go_close("")                          # beside everything: back
		return
	var at := (p - world.position) / world.scale.x
	if mover.on:
		if mover.on_trowel(at):
			mover.stop()
		return
	var on_cat := cat.hit(at) and not cat.hiding() and cat.position.y >= food.spot.y - 2.0          # 猫坐在盆旁边、挡在前面：点到的是猫
	if food_rect().has_point(p) and not (on_cat and not _on_bowl(at)):
		open_bowl()
		return
	if cat.hiding() and cat.hit(at):
		_found()
		return
	if cat.hit(at) and not (cat.hide_in.get("kind", "") == "tree" and touch.on_tree(at)):      # 躲在树后面：要点露出来的地方
		talk.pick({})
		litter.picked = {}
		open_pet()
		return
	var q := litter.hit(at, 26.0)
	if q.is_empty() and litter.on_box(at) and not litter.list("box").is_empty():
		q = litter.hit(at, 200.0)
	litter.picked = q
	talk.pick(q)
	if q.is_empty() and mover.on_trowel(at):
		mover.start()
		return
	if q.is_empty() and shop.hit(at) and not tree.covers(at):
		talk.play("shop_open")
		shop.open()
	elif q.is_empty() and not weeds.tap(p) and not traces.tap(at):
		touch.tap(at)

## 会变的东西：猫砂盆、便便、长大的树
func keep_off() -> void:
	for it: Dictionary in items:
		if it.kind == "trowel" and it.foot != tree.beside():
			cat.blocks.erase(cat._patch(it))
			mover.shift(it, tree.beside() - it.foot)
			cat.blocks.append(cat._patch(it))
	cat.keep_off(litter.blocks() + ([tree.block()] as Array[Rect2]))

## 买到了：小店关上，镜头退回来时直接停在新东西那里，看它蹦出来
func _bought(id: String) -> void:
	goods.put(id, true)
	await get_tree().create_timer(0.75).timeout
	if shop.on:
		shop.close()
	var at: Dictionary = goods.placed.get(id, {})
	look_x = clampf(at.foot.x if at.has("foot") else food.spot.x, _ends().x, _ends().y)
	_frame()

## what the cat should know when it decides what to do next
func _tell() -> void:
	CatRoutine.tell(food.id, {"tier": CatCare.tier(food.id), "hungry": CatCare.hungry(food.id), "bowl": not CatBowl.empty()})

func food_rect() -> Rect2:
	var c := screen(food.spot)
	return Rect2(c - Vector2(46, 48) * world.scale.x, Vector2(92, 62) * world.scale.x)

## 真的点在盆的图上（不是旁边留宽的那一圈）
func _on_bowl(at: Vector2) -> bool:
	return Rect2(food.spot + Vector2(-27, -26), Vector2(54, 28)).has_point(at)

func open_bowl() -> void:
	talk.play("open")
	talk.card = "" if cat.busy_eating() else "bowl"          # 正在来吃、正在吃：只推近看，不挡住它
	if not cat.busy_eating():
		cat.eat_face = cat.side()
	go_close("food", food.spot + Vector2(-50.0 * cat.eat_face, -56), 2.0)

## the scooping game at the box or on the lawn. One zoom only: it starts from the camera as it is now
func open_scoop(place: String) -> void:
	if scoop.state != "" or near > 0.0 or litter.list(place).is_empty() and GameSave.left(place).is_empty():
		return
	stroke.stop()
	talk.play("open")
	talk.pick({})
	litter.picked = {}
	speed = 0.0
	_drag = false
	_rest = scoop.base.affine_inverse() * world.transform
	scoop.open(_rest * (litter.spot[place] as Vector2), _rest.get_scale().x * float(YardLitter.SIZE[place]), place)

func _scooped() -> void:
	cat.modulate.a = 1.0
	litter.green = 1.0 if litter.list("lawn").is_empty() and GameSave.left("lawn").is_empty() else 0.0
	_frame()
	var had := litter.box()
	if GameSave.tidy():
		var got := YardGrow.did("clean")
		if got.xp > 0:
			var spot: Vector2 = litter.spot[scoop.place_] + ScoopLayer.where({"u": 0.5, "v": 0.5, "where": scoop.place_}) * float(YardLitter.SIZE[scoop.place_])
			talk.pop("+%d 经验" % got.xp, spot + Vector2(0, -70))
		YardGrow.tend(true, GameSave.d.cats.values().map(func(x: Dictionary) -> Dictionary: return {"fed": not CatBowl.empty(), "fit": x.get("body", "mid") == "mid"}))
	if litter.box() > had:
		talk.play("put_wood")
		talk.say("有一个旧纸箱了，以后它有地方上厕所" if litter.box() == 1 else "换了一个更大的猫砂盆")
	talk.refresh()
	_level_up(had)
	keep_off()

## 玩完一次：冒出加了多少经验，够了就升级。今天这一样给完了就什么都不写。at = 从庭院哪里冒
func played(what: String, at: Vector2) -> void:
	var had := litter.box()
	earned(YardGrow.played(what), at, had)

func earned(got: Dictionary, at: Vector2, had: int) -> void:
	if got.xp <= 0:
		return
	talk.pop("+%d 经验" % got.xp, at)
	_level_up(had)
	talk.refresh()

## 升级了就说一声。had = 之前的猫砂盆几级
func _level_up(had: int) -> void:
	if tree.refresh():
		talk.play("jingle_level")
		if YardWeeds.ready(tree.level):
			talk.say("庭院 %d 级了！可以铲开一块杂草了" % tree.level)
		else:
			talk.say("庭院 %d 级了！" % tree.level if litter.box() == had else "庭院 %d 级了！有纸箱给它上厕所了" % tree.level if litter.box() == 1 else "庭院 %d 级了！猫砂盆也变大了" % tree.level)
	keep_off()

## 躲猫猫：点到躲着的猫就算找到。没找到也没关系，它躲一阵子会自己走出来
func _found() -> void:
	var had := litter.box()
	talk.pick({})
	litter.picked = {}
	talk.play("star")
	touch.stir(cat.hide_in, 1.0)
	cat.found()
	for i in 4:
		pet._heart(0.3 + 0.16 * i, [-60.0, 40.0, -10.0, 80.0][i])
	var got := YardGrow.played("hide")
	talk.say("找到 %s 了！%s" % [GameSave.cat_name(cat.id), "+%d 经验" % got.xp if got.xp > 0 else ""])
	talk.pop("+%d 经验" % got.xp if got.xp > 0 else "！", cat.middle() + Vector2(0, -70))
	_level_up(had)
	talk.refresh()
	keep_off()

## the yard keeps the speed the finger had in its last tenth of a second; a finger that rested first gives none
func _let_go() -> void:
	var span := _trail[-1].x - _trail[0].x
	if span <= 0.0 or clock - _trail[-1].x > 0.08:
		return
	speed = clampf(-(_trail[-1].y - _trail[0].y) / span / zoom, -top_speed, top_speed)

func _process(delta: float) -> void:
	clock += delta
	var home := clampf(look_x, _ends().x, _ends().y)
	if not _drag and home != look_x:                                   # pulled past the end: it springs back
		speed = 0.0
		look_x = home if absf(home - look_x) < 0.3 else lerpf(look_x, home, 1.0 - exp(-9.0 * delta))
		_frame()
	elif not _drag and speed != 0.0:
		var ends := _ends()
		var room := maxf(0.0, ends.y - look_x if speed > 0.0 else look_x - ends.x)
		speed = signf(speed) * minf(absf(speed), room * brake + 12.0)      # comes softly to rest at the edge
		var k := exp(-glide * delta)
		_look(look_x + speed * (1.0 - k) / glide)
		speed *= k
		if absf(speed) < 6.0:
			speed = 0.0
	for s in _sway:
		s.node.rotation = deg_to_rad(s.by) * sin(clock * 1.5) * (0.7 + 0.3 * sin(clock * 0.37))
	litter.live(delta)
	tree.live(delta)
	touch.live(delta)
	goods.live(delta)
	sky.live(delta)
	mover.live(delta)
	if away():
		return
	if scoop.state != "":
		world.transform = scoop.view * _rest
		cat.modulate.a = 1.0 - smoothstep(0.0, 0.4, scoop.zoom)          # it sits beside the box in the close picture: never two cats
		if scoop.state in ["clean", "end"] and scoop.box == 0:
			litter.green = 1.0
		return
	stroke.live(minf(delta, 0.05))
	cat.live(minf(delta, 0.05))
	pet.live(minf(delta, 0.05))
	food.live(delta, cat)
	if focus == "cat" and near > 0.0:
		aim = aim.lerp(cat.middle(), 1.0 - exp(-4.0 * delta))          # it may still be walking or sitting down
		_frame()
	if near != goal:
		near = move_toward(near, goal, delta / 0.7)
		_frame()
		if near == 1.0:
			_keep_seen()                         # so that it is still on the screen when the camera goes back
	weeds.live(delta)
	errand.live(delta)
	statue.live(delta)
	traces.live(delta)
	if weeds.on == "":
		_hide_news()
		_news(delta)
	_tick += delta
	if _tick > 20.0:                          # real time goes on: hungry, a new day
		_tick = 0.0
		GameSave.settle()
		CatCare.open_all()
		keep_off()
		_tell()
		food.refresh()
		talk.refresh()

## 躲猫猫要让玩家知道：跑去躲的时候说一句，整段时间名字下面写着「躲猫猫中」（YardStatus），没找到自己走出来也说一句。
## 还不熟、怕生躲起来的也说一样的话，不然就猜得到好感了
var _playing := false
var _lost := false               # 走出来了，等画面上没有别的字再说
func _hide_news() -> void:
	var who := GameSave.cat_name(cat.id)
	if cat.playing() != _playing:
		_playing = cat.playing()
		_lost = not _playing and not cat.finding and not cat.petting() and not cat.busy_eating() and not cat.hold and not cat.plan.has("pet")
		if _playing:
			talk.say("%s 想玩躲猫猫，跑去躲起来了" % who)
	if _lost and talk.toast_t >= 4.0:
		_lost = false
		talk.say("%s 自己走出来了，下次再找它" % who)

## 猫的作息用旁白小字说一句。每一种一次陪伴只说一次；画面上还有别的字、在铲屎时先等一下
var _heard := {"visit": 0, "woke": 0, "tired": false}
var _listen := 0.0
func _news(d: float) -> void:
	_listen -= d
	if _listen > 0.0 or not cat.by_clock or cat.busy_eating() or talk.toast_t < 4.5 or scoop.state != "" or talk.credits or shop.visible or mover.on or errand.busy() or mail and mail.on:
		return
	_listen = 0.5
	var n := CatRoutine.news(food.id)
	var who := GameSave.cat_name(food.id)
	if n.is_empty():
		return
	if n.visit != _heard.visit:                    # 刚打开，或离开很久才回来
		_heard.visit = n.visit
		_heard.woke = n.woke
		if n.asleep:
			talk.say("现在是 %s 的睡觉时间" % who if n.deep else "%s 正在小睡" % who)
	elif n.woke != _heard.woke:
		_heard.woke = n.woke
		_heard.tired = false
		if not n.asleep and GameSave.now() - n.woke < 20:
			talk.say("%s 被叫醒了，陪你玩一下" % who)
	elif n.tired and not _heard.tired:
		_heard.tired = true
		talk.say("%s 困了，想去睡觉" % who)
	elif n.asleep:
		_heard.tired = false

func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_IN, NOTIFICATION_WM_WINDOW_FOCUS_IN]:
		_tick = 100.0                            # back from another app: catch up at once

## iPhone, opened from the home screen: the system blurs the top of the page (status bar + about 40 points), so the
## coins and the name go below that (--blur). The page also starts one status bar too short, until it asks for 100vh
func _home_screen() -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.eval("if (navigator.standalone) { const s = document.createElement('style'); s.textContent = ':root{--blur:40px} html,body{min-height:100vh}'; document.head.append(s); }")

## iPhone: space kept free for the notch and the home bar, as a part of the screen height
func notch(side: String) -> float:
	if not OS.has_feature("web"):
		return 0.0
	var v: Variant = JavaScriptBridge.eval("(parseFloat(getComputedStyle(document.documentElement).getPropertyValue('%s'))||0)/window.innerHeight" % side)
	return float(v) if v != null else 0.0
