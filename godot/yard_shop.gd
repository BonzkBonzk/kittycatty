class_name YardShop
extends Node2D
## 围栏外的小店：棚子和面板。价钱、等级、能不能买全部问 YardGrow，这里只管画和按。买了什么存在 GameSave.d.grow.own。
## 用法：shop.setup(yard) 放好棚子；点到棚子 hit(庭院的点) 就 open()；买到东西发 bought(id)，关掉发 closed。
## 没有画好的东西（grow_table.gd 的 ready 是 false）不会出现，不用在这里改。

signal bought(id: String)
signal closed

const DIR := "res://art/shop/"
const ITEMS := "res://art/items/"
const PX := 2.5
const INK := Color("8a5a3c")
const SOFT := Color("a57f61")
const TABS := [["cat", "猫会用"], ["look", "摆设"], ["plant", "植物"], ["wear", "戴的"], ["cloth", "衣服"], ["place", "庭院"]]
const CAT := ["crate", "cushion", "scratcher", "blanket", "wood_fence"]      # 猫现在真的会去用的；其他的等动作做好了再加进来
const CARD := Vector2(120, 176)
const STEP := Vector2(127, 185)
const SPOT := Vector2(1809, 262)          # 棚子的脚在庭院哪里：围栏后面，第一屏的右边外面（yard.gd open_at 不让它露一半）
const HALF := 106.0                       # 棚子中间到两边
const GAP := Vector2(1715, 1899.6)          # 高栅栏在这两个 x 切断：刚好贴着旁边两片木片
const LOW_X := 1720.5                     # 矮栅栏从哪里开始
const TOP := 272.0                        # 面板从哪里开始，上面留给棚子

static var _tex := {}
static var _at := {}
static var _kinds := {}

var yard: Node2D
var lights: Sprite2D             # 亮着的一圈小灯泡
var unit := 1.0
var wide := 430.0
var tall := 932.0
var on := false
var a := 0.0                              # 0 关着，1 开着
var tab := "cat"
var pick := ""                            # 正在看哪一样；"" = 看全部
var roll := 0.0                           # 往下滑了多少
var _speed := 0.0
var _down := ""
var _from := Vector2.INF
var _last := 0.0
var _moved := false
var _happy := 0.0                         # 刚买到，图跳一下
var _box := Control.new()                 # 只在这个框里看得到格子
var _list := Node2D.new()

static func tex(path: String) -> Texture2D:
	if not _tex.has(path):
		_tex[path] = load(path + ".png")
	return _tex[path]

static func _json(path: String) -> Dictionary:
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return d if d is Dictionary else {}

static func at(n: String) -> Vector2:
	if _at.is_empty():
		_at = _json(DIR + "kinds.json")
	return Vector2(_at[n].at[0], _at[n].at[1])

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_box.clip_contents = true
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_box)
	_box.add_child(_list)
	_list.draw.connect(_draw_list)
	visible = false

## 棚子放在围栏后面。fence = 围栏那几张图的第一张，棚子要排在它前面画
func setup(y: Node2D, fence: Node) -> void:
	yard = y
	var s := Sprite2D.new()
	s.texture = tex(DIR + "stall")
	s.centered = false
	s.scale = Vector2.ONE / PX
	s.position = SPOT + at("stall")
	fence.get_parent().add_child(s)
	fence.get_parent().move_child(s, fence.get_index())
	for id in ["lights", "lights_on"]:             # 绕着窗口一圈小灯泡；亮着的那张晚上由 yard_sky.gd 慢慢显出来
		var b := Sprite2D.new()
		b.texture = tex(DIR + id)
		b.centered = false
		b.scale = Vector2.ONE / PX
		b.position = SPOT + at(id)
		s.add_sibling(b)
		lights = b
	s.get_parent().move_child(lights, lights.get_index() + 1)
	lights.modulate.a = 0.0
	_lower(s)

## 棚子前面那几片栅栏换成矮一半的，柜台才看得到。高的那条在两边切断，中间放 low_fence
func _lower(stall: Node) -> void:
	var ground := stall.get_parent()
	for n in ground.get_children():
		var s: Sprite2D = n.get_child(0) if n.get_child_count() > 0 and n.get_child(0) is Sprite2D else null
		if s == null or not s.texture.resource_path.ends_with("yard/fence.png"):
			continue
		var from: float = n.position.x + s.position.x
		var r := s.region_rect if s.region_enabled else Rect2(Vector2.ZERO, s.texture.get_size())
		if from > GAP.x or from + r.size.x / PX < GAP.y:
			continue
		var low := Sprite2D.new()
		low.texture = tex(DIR + "low_fence")
		low.centered = false
		low.scale = Vector2.ONE / PX
		low.position = Vector2(LOW_X, 274) + at("low_fence")
		ground.add_child(low)
		ground.move_child(low, n.get_index())          # 在地上的影子上面
		var right: Sprite2D = s.duplicate()
		var cut := (GAP.y - from) * PX
		s.region_enabled = true
		s.region_rect = Rect2(r.position, Vector2((GAP.x - from) * PX, r.size.y))
		right.region_enabled = true
		right.region_rect = Rect2(r.position + Vector2(cut, 0), Vector2(r.size.x - cut, r.size.y))
		right.position.x += cut / PX
		n.add_child(right)
		return

## 点到棚子了吗（庭院的点）
func hit(p: Vector2) -> bool:
	return Rect2(SPOT + Vector2(-104, -200), Vector2(208, 212)).has_point(p)

func open() -> void:
	on = true
	visible = true
	pick = ""
	roll = 0.0
	if not _tabs().any(func(t: Array) -> bool: return t[0] == tab):
		tab = _tabs()[0][0] if not _tabs().is_empty() else "cat"
	for it: Dictionary in YardGrow.shop():
		YardGrow.saw(it.id)
	yard.go_close("shop", SPOT + Vector2(0, 129), 1.45)

func close() -> void:
	on = false
	yard.go_close("")
	closed.emit()

# ---------------------------------------------------------------- 卖什么
static func tab_of(it: Dictionary) -> String:
	if it.get("on", "") != "":
		return "cloth" if it.on == "body" else "wear"
	if it.kind == "place":
		return "place"
	if it.id in CAT:
		return "cat"
	return "plant" if int(it.at) == 0 and not it.has("skin") and _plants() >= 4 else "look"          # 植物还很少的时候跟摆设放一起，不要空空一页

static func _plants() -> int:
	return GrowTable.LIST.filter(func(it: Dictionary) -> bool: return it.kind == "deco" and int(it.at) == 0 and not it.has("on") and not it.has("skin") and YardGrow._ready(it)).size()

## 图做好了的都摆出来：能买的在前面，还没到等级的在后面，一格一格看得到以后会有什么
static func goods(t := "") -> Array:
	var all := GrowTable.LIST.filter(func(it: Dictionary) -> bool: return YardGrow.sells(it) and YardGrow._ready(it) and (t == "" or tab_of(it) == t))
	return all.filter(func(it: Dictionary) -> bool: return YardGrow.open_for(it.id)) + all.filter(func(it: Dictionary) -> bool: return not YardGrow.open_for(it.id))

static func _tabs() -> Array:
	return TABS.filter(func(t: Array) -> bool: return not goods(t[0]).is_empty())

# ---------------------------------------------------------------- 位置（点）
func _fit() -> void:
	var vs := get_viewport_rect().size
	unit = minf(vs.x / 430.0, vs.y / 720.0)
	wide = vs.x / unit
	tall = vs.y / unit
	scale = Vector2(unit, unit)

func _panel() -> Rect2:
	var top := TOP * minf(1.0, tall / 932.0)
	return Rect2(wide / 2.0 - 203.0, top + 40.0 * (1.0 - a), 406, tall - top - maxf(10.0, yard.talk.low if yard else 10.0))

func _grid() -> Rect2:
	var p := _panel()
	return Rect2(p.position.x + 14, p.position.y + 72, 378, p.size.y - 72 - 90)

func _strip() -> Rect2:
	var p := _panel()
	return Rect2(p.position.x + 16, p.end.y - 80, 374, 66)

func _x() -> Rect2:
	var p := _panel()
	return Rect2(p.end.x - 58, p.position.y + 15, 42, 42)

func _tab_rect(i: int) -> Rect2:
	var p := _panel()
	var n := maxi(3, _tabs().size())
	var w := minf(100.0, 312.0 / n)
	return Rect2(p.position.x + 16 + i * w, p.position.y + 16, w - 6, 40)

func _longest() -> float:
	return maxf(0.0, ceilf(goods(tab).size() / 3.0) * STEP.y - (STEP.y - CARD.y) + 8.0 - _grid().size.y)

func _buttons() -> Dictionary:
	var out := {"x": _x()}
	var p := _panel()
	if pick != "":
		var y := p.end.y - 66
		var why := YardGrow.why_not(pick)
		if why == "" or why == "coins":
			out.go = Rect2(p.position.x + 20, y, 236, 48)
			out.back = Rect2(p.position.x + 270, y, 116, 48)
		else:
			out.back = Rect2(p.position.x + 145, y, 116, 48)
		return out
	for i in _tabs().size():
		out["tab " + _tabs()[i][0]] = _tab_rect(i)
	out.strip = _strip()
	return out

# ---------------------------------------------------------------- 按
func _input(e: InputEvent) -> void:
	if not visible:
		return
	if e is InputEventMouse or e is InputEventScreenTouch or e is InputEventScreenDrag:
		get_viewport().set_input_as_handled()
	if not on or a < 0.6:
		return
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		var p: Vector2 = e.position / unit
		if e.pressed:
			_from = p
			_last = p.y
			_moved = false
			_speed = 0.0
			_down = _what(p)
		elif _from != Vector2.INF:
			if not _moved and _down == _what(p):
				_press(_down)
			_from = Vector2.INF
			_down = ""
	elif e is InputEventMouseMotion and _from != Vector2.INF:
		var p: Vector2 = e.position / unit
		if p.distance_to(_from) > 12.0:
			_moved = true
			_down = ""
		if _moved and pick == "" and _grid().has_point(_from):
			_speed = lerpf(_speed, (_last - p.y) / maxf(get_process_delta_time(), 0.004), 0.5)
			roll = clampf(roll + _last - p.y, 0.0, _longest())
		_last = p.y
	elif e is InputEventMouseButton and e.pressed and pick == "":
		roll = clampf(roll + (60.0 if e.button_index == MOUSE_BUTTON_WHEEL_DOWN else -60.0 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 0.0), 0.0, _longest())

func _what(p: Vector2) -> String:
	var b := _buttons()
	for id: String in b:
		if b[id].grow(3).has_point(p):
			return id
	if pick == "" and _grid().has_point(p):
		var q := p - _grid().position + Vector2(0, roll)
		var i := int(q.y / STEP.y) * 3 + clampi(int(q.x / STEP.x), 0, 2)
		var l := goods(tab)
		return "item " + l[i].id if i < l.size() else "in"
	return "in" if _panel().has_point(p) else "out"

func _press(b: String) -> void:
	match b:
		"out", "x":
			yard.talk.play("close")
			close()
		"back":
			yard.talk.play("close")
			pick = ""
		"go":
			if YardGrow.why_not(pick) == "coins":
				yard.talk.play("toggle")
				YardGrow.aim("" if _wanted(pick) else pick)
			elif YardGrow.why_not(pick) == "" and yard.goods.why_not(pick) != "":          # 先说清楚，不收钱
				var why: String = yard.goods.why_not(pick)
				yard.talk.play("no")
				close()
				yard.talk.say(why)
			elif YardGrow.buy(pick):
				yard.talk.play("jingle_buy")
				_happy = 1.0
				bought.emit(pick)
		"strip":
			var g := _strip_item()
			if g != "":
				yard.talk.play("tab")
				pick = g
		_:
			if b.begins_with("tab "):
				yard.talk.play("tab")
				tab = b.substr(4)
				roll = 0.0
			elif b.begins_with("item "):
				yard.talk.play("tab")
				pick = b.substr(5)

static func _wanted(id: String) -> bool:
	return YardGrow.goal().get("id", "") == id

## 下面那一条点了看哪一样：想要的；没有标就是下一样会解锁的
static func _strip_item() -> String:
	var g := YardGrow.goal()
	if not g.is_empty() and YardGrow.sells(YardGrow.item(g.id)):
		return g.id
	var next := _next()
	return next.get("id", "")

static func _next() -> Dictionary:
	for it: Dictionary in GrowTable.LIST:
		if YardGrow.sells(it) and YardGrow._ready(it) and it.at > YardGrow.level():
			return it
	return {}

func _process(d: float) -> void:
	if not visible:
		return
	_fit()
	a = move_toward(a, 1.0 if on else 0.0, d / 0.18)
	_happy = maxf(0.0, _happy - d / 0.5)
	if a == 0.0 and not on:
		visible = false
		return
	if _from == Vector2.INF and absf(_speed) > 5.0:
		roll = clampf(roll + _speed * d, 0.0, _longest())
		_speed *= exp(-4.0 * d)
	modulate.a = a
	_box.visible = pick == ""
	_box.position = _grid().position
	_box.size = _grid().size
	queue_redraw()
	_list.queue_redraw()

# ---------------------------------------------------------------- 画
static func _pic(ci: CanvasItem, path: String, p: Vector2, off: Vector2, k := 1.0, col := Color.WHITE, turn := 0.0) -> void:
	var t := tex(path)
	ci.draw_set_transform(p, turn, Vector2(k, k))
	ci.draw_texture_rect(t, Rect2(off, t.get_size() / PX), false, col)
	ci.draw_set_transform(Vector2.ZERO)

## 可以拉长的纸片：四边照原样，只拉中间
static func _paper(ci: CanvasItem, n: String, r: Rect2, base: Vector2, col := Color.WHITE) -> void:
	var t := tex(DIR + n)
	var size := t.get_size() / PX
	var m := (size - base) / 2.0
	var box := Rect2(r.position - m, r.size + m * 2.0)
	var e := minf(40.0, minf(size.y, box.size.y) / 2.0 - 1.0)
	var from := [0.0, e, size.y - e, size.y]
	var to := [0.0, e, box.size.y - e, box.size.y]
	for i in 3:
		ci.draw_texture_rect_region(t, Rect2(box.position + Vector2(0, to[i]), Vector2(box.size.x, to[i + 1] - to[i])), Rect2(0, from[i] * PX, size.x * PX, (from[i + 1] - from[i]) * PX), col)

## 一样东西由哪几张图叠起来：[图, 左上角]，从后面到前面
static func parts(id: String) -> Array:
	if _kinds.is_empty():
		_kinds = _json(ITEMS + "kinds.json")
	if id == "goldfish":
		return [[DIR + "water", at("water")], [ITEMS + "goldfish1", Vector2(-38, -20) + _v(_kinds.goldfish1.at)], [ITEMS + "goldfish2", Vector2(40, 10) + _v(_kinds.goldfish2.at)]]
	if id == "bowl":
		return [[ITEMS + "bowl_mint", -tex(ITEMS + "bowl_mint").get_size() / PX / 2.0]]
	var k: Dictionary = _kinds.get(id, {})
	if k.is_empty():
		return []
	var out := []
	for x in ["_s", "_b", ""]:
		if k.has("at" + x):
			out.append([ITEMS + id + x, _v(k["at" + x])])
	if id == "pinwheel":
		out.append([ITEMS + "pinwheel_wheel", _v(k.pivot) + _v(_kinds.pinwheel_wheel.at)])
	elif id == "chime":
		out.append([ITEMS + "chime_bell", _v(k.pivot) + _v(_kinds.chime_bell.at)])
	return out

static func _v(x: Array) -> Vector2:
	return Vector2(x[0], x[1])

## 画一样东西，放在框的中间，最多放大 most 倍
static func draw_item(ci: CanvasItem, id: String, box: Rect2, most: float, col := Color.WHITE) -> void:
	var l := parts(id)
	var r := Rect2()
	for q: Array in l:
		if not q[0].ends_with("_s"):
			var b := Rect2(q[1], tex(q[0]).get_size() / PX)
			r = b if r.size == Vector2.ZERO else r.merge(b)
	if r.size == Vector2.ZERO:
		return
	var k := minf(most, minf(box.size.x / r.size.x, box.size.y / r.size.y))
	var p := box.get_center() - r.get_center() * k
	for q: Array in l:
		_pic(ci, q[0], p, q[1], k, col)

static func _coins(ci: CanvasItem, n: int, c: Vector2, size: int, col := INK) -> void:
	var w := 24.0 * size / 20.0
	var x := c.x - (w + ScoopKit.text_w(str(n), size)) / 2.0
	ScoopKit.put(ci, "coin", Vector2(x + w * 0.4, c.y), Vector2.ONE * 0.62 * size / 18.0, 0.0, Color(1, 1, 1, col.a))
	ScoopKit.text(ci, str(n), Vector2(x + w, c.y), size, col)

func _draw_list() -> void:
	var l := goods(tab)
	for i in l.size():
		var it: Dictionary = l[i]
		var p := Vector2(2 + (i % 3) * STEP.x, 4 + (i / 3) * STEP.y - roll)
		if p.y > _box.size.y or p.y + CARD.y < 0:
			continue
		var c := p.x + CARD.x / 2.0
		var locked := not YardGrow.open_for(it.id)
		var have := YardGrow.has(it.id)
		var want := _wanted(it.id)
		_pic(_list, DIR + ("card_off" if locked else "card_want" if want else "card"), Vector2(c, p.y), at("card_off" if locked else "card_want" if want else "card"))
		var up := 3.0 if _down == "item " + it.id else 0.0
		draw_item(_list, it.id, Rect2(p + Vector2(12, 16 + up), Vector2(96, 86)), 1.0)
		if locked:                                       # 盖一层纸色变淡；直接调透明会看穿前后两层
			_list.draw_rect(Rect2(p + Vector2(7, 8), Vector2(106, 100)), Color(Color("f6efdf"), 0.45))
		ScoopKit.text(_list, it.name, Vector2(c, p.y + 124), 18, Color(INK, 0.75) if locked else INK, true)
		if have:
			ScoopKit.text(_list, "在庭院里了", Vector2(c, p.y + 150), 15, SOFT, true)
		elif locked:
			ScoopKit.text(_list, "%d 级会有" % it.at, Vector2(c, p.y + 150), 16, SOFT, true)
		else:
			_coins(_list, GrowTable.price(it), Vector2(c, p.y + 150), 18)
		if want:
			_pic(_list, DIR + "heart", p + Vector2(CARD.x - 21, 20), at("heart"))

	for q in [[0.0, 1.0], [_box.size.y, -1.0]]:          # 上下边淡出，不会像被剪断
		var y: float = q[0]
		var w := _box.size.x
		var c0 := Color("fffaf0")
		var c1 := Color(c0, 0.0)
		if (roll > 0.0) if y == 0.0 else (roll < _longest()):
			_list.draw_polygon(PackedVector2Array([Vector2(0, y), Vector2(w, y), Vector2(w, y + 22.0 * q[1]), Vector2(0, y + 22.0 * q[1])]), PackedColorArray([c0, c0, c1, c1]))

func _draw() -> void:
	_paper(self, "panel", _panel(), Vector2(406, 580))
	_round_x()
	if pick != "":
		_draw_one()
		return
	var t := _tabs()
	for i in t.size():
		var r := _tab_rect(i)
		_chip("chip_on" if t[i][0] == tab else "chip", r, t[i][1], 18, _down == "tab " + t[i][0])
	_draw_strip()

func _round_x() -> void:
	var c := _x().get_center()
	_pic(self, DIR + "round", c - Vector2(0, 21), at("round"))
	for q in [-1.0, 1.0]:
		draw_line(c + Vector2(-6.5, -6.5 * q), c + Vector2(6.5, 6.5 * q), INK, 2.6, true)

func _chip(n: String, r: Rect2, s: String, size: int, held := false) -> void:
	var base: Vector2 = {"go": Vector2(206, 44), "chip": Vector2(92, 40), "chip_on": Vector2(92, 40)}[n]
	var k := 0.95 if held else 1.0
	ScoopKit.put(self, n, r.get_center() - r.size * k / 2.0, r.size / base * k)
	ScoopKit.text(self, s, r.get_center(), size, INK, true)

func _bar(r: Rect2, part: float) -> void:
	var b := StyleBoxFlat.new()
	b.set_corner_radius_all(int(r.size.y / 2.0))
	b.bg_color = Color("f0d9bf")
	draw_style_box(b, r)
	b = b.duplicate()
	b.bg_color = Color("eeaa90")
	draw_style_box(b, Rect2(r.position, Vector2(maxf(r.size.y, r.size.x * clampf(part, 0.0, 1.0)), r.size.y)))

## 最下面一条：想要的那样还差多少；没有标就说下一样是什么
func _draw_strip() -> void:
	var r := _strip()
	_pic(self, DIR + "strip", Vector2(r.get_center().x, r.position.y), at("strip"))
	var id := _strip_item()
	if id == "":
		ScoopKit.text(self, "慢慢逛，不着急", r.get_center(), 18, INK, true)
		return
	var it := YardGrow.item(id)
	draw_item(self, id, Rect2(r.position + Vector2(14, 8), Vector2(62, 50)), 0.8)
	var x := r.position.x + 90
	if not _wanted(id):
		ScoopKit.text(self, "接下来会有%s" % it.name, Vector2(x, r.position.y + 24), 18)
		ScoopKit.text(self, "庭院 %d 级的时候" % it.at, Vector2(x, r.position.y + 46), 15, SOFT)
		return
	var short := YardGrow.short(id)
	_pic(self, DIR + "heart", Vector2(r.end.x - 24, r.position.y + 24), at("heart"))
	if short == 0:
		ScoopKit.text(self, "存够了！", Vector2(x, r.position.y + 24), 18)
		ScoopKit.text(self, "可以带%s回家了" % it.name, Vector2(x, r.position.y + 46), 16, SOFT)
		return
	ScoopKit.text(self, it.name, Vector2(x, r.position.y + 23), 18)
	ScoopKit.text(self, "还差 %d 金币" % short, Vector2(x + ScoopKit.text_w(it.name, 18) + 12, r.position.y + 23), 15, SOFT)
	_bar(Rect2(x, r.position.y + 41, 262, 10), 1.0 - float(short) / GrowTable.price(it))

func _draw_one() -> void:
	var p := _panel()
	var it := YardGrow.item(pick)
	var why := YardGrow.why_not(pick)
	var c := p.position.x + 203.0
	ScoopKit.text(self, it.name, Vector2(c, p.position.y + 37), 24, INK, true)
	var high := minf(300.0, p.size.y - 306.0)
	var pic := Rect2(p.position.x + 16, p.position.y + 72, 374, high)
	_paper(self, "big", pic, Vector2(374, 264))
	var hop := 14.0 * absf(sin(_happy * TAU)) * _happy
	draw_item(self, pick, Rect2(pic.position + Vector2(38, 30 - hop), Vector2(298, high - 60)), 1.6)
	if why == "locked":
		draw_rect(pic.grow(-14), Color(Color("e6e9c0"), 0.4))
	var y := pic.end.y + maxf(0.0, (p.size.y - 306.0 - high) / 2.0)
	ScoopKit.text(self, it.note, Vector2(c, y + 32), 18, INK, true)
	var b := _buttons()
	if why == "have":
		ScoopKit.text(self, "买好了，放在庭院里了" if _happy > 0.0 else "已经在庭院里了", Vector2(c, y + 76), 18, SOFT, true)
	elif why == "locked":
		_coins(self, GrowTable.price(it), Vector2(c, y + 74), 22)
		ScoopKit.text(self, "庭院 %d 级会有，现在 %d 级" % [it.at, YardGrow.level()], Vector2(c, y + 108), 17, SOFT, true)
	else:
		var want := _wanted(pick)
		if want:
			_pic(self, DIR + "heart", pic.position + Vector2(346, 30), at("heart"), 1.35)
		_coins(self, GrowTable.price(it), Vector2(c, y + 74), 24)
		if why == "coins":
			_bar(Rect2(c - 120, y + 96, 240, 12), float(GameSave.d.coins) / GrowTable.price(it))
			ScoopKit.text(self, "还差 %d 金币" % YardGrow.short(pick), Vector2(c, y + 126), 17, SOFT, true)
			_chip("chip" if want else "go", b.go, "先不想要了" if want else "标成想要", 20, _down == "go")
		else:
			ScoopKit.text(self, "存够了！可以带它回家了", Vector2(c, y + 108), 17, SOFT, true)
			_chip("go", b.go, "带回家", 21, _down == "go")
	_chip("chip", b.back, "再看看", 18, _down == "back")
