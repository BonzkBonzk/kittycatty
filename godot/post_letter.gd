class_name PostLetter
extends Node2D
## 打开的信：信纸从信封里伸出来，上面贴 7 张邮票，来一天盖一个邮戳。规则全部问 YardGrow，这里只管画、只管手指点哪里。
## page 决定画哪一页：
##   day   今天盖第几格（cell、got），已经看过的也是这页
##   ask   断了，还补得回：补上 / 重新开始
##   full  集满：礼物和小总结
## warn = 换礼物的红色警告框，盖在 day 上面

const WIDE := 430.0
const LEFT := 32.0
const TALL := 506.0                # 从信纸顶到信封底
const WAIT := 0.45                 # 警告刚跳出来这么久以内，按什么都不算：手快连点两下才不会换掉
const STAMP := 0.75                # 打开后多久盖下去

var page := ""
var day := {}                      # {item, coins} 这张卡第 7 天送什么
var cell := 0                      # 已经盖到第几格
var got := 0                       # 今天拿到几个金币；0 = 今天的看过了
var ask := {}                      # YardGrow.broken()
var week := {}                     # 小总结：YardGrow.week() 再加 days（真的来了几天）
var more := false                  # 集满后面还有今天的一格要看（补签补到满）
var can_swap := false
var who := ""
var warn := false
var warn_t := 0.0
var down := ""                     # 手指按着哪个按钮
var t := 0.0                       # 这一页开了多久
var a := 0.0                       # 整封信出来多少
var top := 280.0
var shift := 0.0                   # 画面比 430 宽的时候往右多少
var _paper := Node2D.new()
var _front := Node2D.new()

func _init() -> void:
	add_child(_paper)
	add_child(_front)
	_paper.draw.connect(_draw_paper)
	_front.draw.connect(_draw_front)

## wide、tall = 画面多大（点）；low = 底下要留的
func fit(wide: float, tall: float, low: float) -> void:
	top = clampf(tall - low - TALL - 14.0, 62.0, 280.0)
	shift = (wide - WIDE) / 2.0

## 换一页。again = 信已经开着，只换上面的字
func turn(p: String, again := false) -> void:
	page = p
	warn = false
	t = 0.2 if again else 0.0
	down = ""

func stamping() -> bool:
	return page == "day" and got > 0 and t < STAMP

func live(d: float) -> void:
	t += d
	warn_t += d
	queue_redraw()
	_paper.queue_redraw()
	_front.queue_redraw()

func buttons() -> Dictionary:
	if a < 0.9:
		return {}
	if warn:
		return {"keep": Rect2(68, _box_y() + 166, 140, 44), "change": Rect2(222, _box_y() + 166, 140, 44)}
	var out := {"x": Rect2(359, top - 15, 42, 42)}
	var y := top + 303.0
	match page:
		"day":
			if can_swap and not stamping():
				out.swap = Rect2(284, y + 5, 96, 36)
		"ask":
			if ask.can:
				out.mend = Rect2(222, y, 154, 42)
			out.again = Rect2(54, y, 154, 42) if ask.can else Rect2(138, y, 154, 42)
		"full":
			out.take = Rect2(292, y, 88, 42)
	return out

func hit(p: Vector2) -> String:
	if warn and warn_t < WAIT:
		return ""
	var b := buttons()
	for id: String in b:
		if b[id].grow(4).has_point(p - Vector2(shift, 0)):
			return id
	return ""

## 警告框放高一点：两个按钮都离「换一样」很远
func _box_y() -> float:
	return top + 22.0

func ask_swap() -> void:
	warn = true
	warn_t = 0.0
	down = ""

## 信纸或信封上：点了不会关
func on_paper(p: Vector2) -> bool:
	return Rect2(LEFT - 20, top - 16, WIDE - 2 * LEFT + 40, TALL + 16).has_point(p - Vector2(shift, 0))

func _gift() -> String:
	var it: Dictionary = day.get("item", {})
	return str(it.name) if not it.is_empty() else "%d 金币" % int(day.get("coins", 0))

## 只剩一样礼物可以送的时候，重新开始也是同一样，不能说会换
func _anew() -> String:
	return "重新开始的话，从第 1 天算" + ("，礼物换一样" if YardGrow._gifts(YardGrow._open()).size() > 1 else "")

func words() -> Array[String]:
	match page:
		"ask":
			var s := "漏了%s天，要用 %d 金币补上吗？" % ["一" if ask.missed == 1 else " %d " % ask.missed, ask.price]
			if not ask.can:
				return [s, "还差 %d 金币。" % (int(ask.price) - int(GameSave.d.coins)) + _anew()]
			return [s, "补上就集满了，马上送你" if ask.now else _anew()]
		"full":
			return ["集满了！这个星期送你：" + _gift(), ""]
	if got > 0:
		return ["第 %d 天，送你 %d 金币" % [cell, got], ""]
	return ["第 %d 天的信" % cell, "今天的已经收下了"]

# ---------------------------------------------------------------- 画
func _ease() -> float:
	return 1.0 - pow(1.0 - a, 3.0)

func _draw() -> void:
	var under := (1.0 - _ease()) * 620.0                    # 整个信封从下面上来
	PostArt.put(self, "flap", Vector2(215, top + 356 + under))
	var up := (1.0 - smoothstep(0.35, 1.0, a)) * 330.0      # 信纸再从信封里伸出来
	var tex := PostArt.tex("sheet")
	var at := PostArt.at("sheet")
	var show_ := clampf(top + 440.0 - (top + up + at.y), 0.0, tex.get_height() / PostArt.PX)
	draw_texture_rect_region(tex, Rect2(Vector2(215 + at.x, top + up + under + at.y), Vector2(tex.get_width() / PostArt.PX, show_)), Rect2(0, 0, tex.get_width(), show_ * PostArt.PX))

func _draw_front() -> void:
	var under := (1.0 - _ease()) * 620.0
	PostArt.put(_front, "pocket", Vector2(215, top + 356 + under))
	if a > 0.7:
		PostArt.cross(_front, Vector2(380, top + 6))
	if warn:
		_draw_warn()

const RED := Color("c94a3a")
func _draw_warn() -> void:
	var k := minf(warn_t / 0.16, 1.0)
	_front.draw_rect(Rect2(-2000, -2000, 5000, 5000), Color(0.35, 0.16, 0.12, 0.42 * k))
	var y := _box_y()
	var pop := Transform2D(0.0, Vector2.ONE * (0.86 + 0.14 * k + 0.05 * sin(PI * k)), 0.0, Vector2.ZERO)
	pop.origin = Vector2(215, y + 113) - pop * Vector2(215, y + 113)
	PostArt.put(_front, "warn_box", Vector2(215, y), 1.0, 0.0, pop, Color(1, 1, 1, k))
	PostArt.put(_front, "warn", Vector2(215, y + 34), 1.0, 0.09 * sin(warn_t * 34.0) * maxf(0.0, 1.0 - warn_t / 0.5), pop)
	ScoopKit.text(_front, "真的要换礼物吗？", Vector2(215, y + 74), 23, PostArt.INK, true)
	ScoopKit.text(_front, "会从第 1 天重新算", Vector2(215, y + 104), 19, RED, true)
	ScoopKit.text(_front, "前面盖好的 %d 个邮戳会不见" % (cell - 1) if cell > 1 else "一天只能换一次", Vector2(215, y + 130), 16, RED if cell > 1 else PostArt.SOFT, true)
	var b := buttons()
	for q: Array in [["keep", "不换了"], ["change", "换"]]:
		var r: Rect2 = b[q[0]]
		var c := r.get_center()
		var s := r.size / Vector2(92, 40) * (0.95 if down == q[0] else 1.0)
		if q[0] == "keep":
			ScoopKit.put(_front, "chip", c - Vector2(46, 20) * s, s)
		else:
			_front.draw_set_transform(c, 0.0, s)
			_front.draw_texture_rect(PostArt.tex("red"), Rect2(PostArt.at("red"), PostArt.tex("red").get_size() / PostArt.PX), false)
			_front.draw_set_transform(Vector2.ZERO)
		ScoopKit.text(_front, q[1], c, 19, PostArt.INK if q[0] == "keep" else Color("fffaf0"), true)

func _line(s: String, y: float, size: int, col := PostArt.INK, room := 330.0) -> void:
	while size > 12 and ScoopKit.text_w(s, size) > room:
		size -= 1
	ScoopKit.text(_paper, s, Vector2(215, y), size, col, true)

func _draw_paper() -> void:
	_paper.modulate.a = smoothstep(0.8, 1.0, a)
	if a <= 0.8 or page == "":
		return
	var w := words()
	_line(w[0], top + (46 if w[1] == "" else 38), 25)
	if w[1] != "":
		_line(w[1], top + 64, 15, PostArt.SOFT)
	for i in GrowTable.LOGIN.size():
		_stamp(i)
	var b := buttons()
	match page:
		"day":
			ScoopKit.text(_paper, "第 7 天送你：" + _gift(), Vector2(LEFT + 24, top + 326), 19 if can_swap else 20)
			if b.has("swap"):
				_button(b.swap, "chip", "换一样", "swap", 16)
		"ask":
			_button(b.get("again", Rect2()), "chip", "重新开始", "again")
			if b.has("mend"):
				_button(b.mend, "chip_on", "补上", "mend")
		"full":
			ScoopKit.text(_paper, "你来了 %d 天，和 %s 过了好多时光" % [week.days, who], Vector2(LEFT + 24, top + 296), 15, PostArt.INK)
			ScoopKit.text(_paper, "这个星期一共赚了 %d 金币" % week.total, Vector2(LEFT + 24, top + 319), 15, PostArt.INK)
			var bits := PackedStringArray()
			for q: Array in [["login", "信"], ["scoop", "铲屎"], ["jobs", "小纸条"], ["level", "升级"]]:
				if int(week[q[0]]) > 0:
					bits.append("%s %d" % [q[1], week[q[0]]])
			ScoopKit.text(_paper, "，".join(bits), Vector2(LEFT + 24, top + 340), 13, PostArt.SOFT)
			_button(b.get("take", Rect2()), "chip_on", "收下", "take")

func _button(r: Rect2, pic: String, s: String, id: String, size := 18) -> void:
	if not r.has_area():
		return
	var k := 0.95 if down == id else 1.0
	var c := r.get_center()
	ScoopKit.put(_paper, pic, c - r.size * k / 2.0, r.size * k / Vector2(92, 40))
	ScoopKit.text(_paper, s, c, size, PostArt.INK, true)

func _stamp(i: int) -> void:
	var last := i == GrowTable.LOGIN.size() - 1
	var fresh := page == "day" and got > 0 and i == cell - 1 or page == "full" and last
	var hit_ := clampf((t - STAMP + 0.16) / 0.16, 0.0, 1.0) if fresh else 1.0         # 邮戳落下来：大 → 小
	var on := i < cell and hit_ >= 1.0
	var c := Vector2(LEFT + 57 + (i % 4) * 84.0, top + 128 + (i / 4) * 98.0)
	if last:
		c.x += 41.0
	PostArt.put(_paper, "stamp_big" if last else "stamp_on" if on else "stamp", c)
	var turn_: float = [-0.2, 0.14, -0.08, 0.22, -0.16, 0.1, -0.2][i]
	if last:
		PostArt.put(_paper, "crown", c + Vector2(62, -30), 1.0, 0.3)
		ScoopKit.text(_paper, str(i + 1), c + Vector2(-62, -24), 15, PostArt.SOFT, true)
		var it: Dictionary = day.get("item", {})
		var back := 1.0 + 0.16 * sin(PI * clampf((t - STAMP) / 0.4, 0.0, 1.0)) if page == "full" else 1.0
		if it.is_empty():
			PostArt.coins(_paper, int(day.get("coins", 0)), c, 24)
		else:
			YardShop.draw_item(_paper, it.id, Rect2(c - Vector2(50, 34) * back, Vector2(100, 68) * back), 1.0 * back)
			_paper.draw_set_transform(Vector2.ZERO)
		if i < cell and hit_ > 0.0:
			PostArt.put(_paper, "mark", c + Vector2(46, 16), 0.8 * lerpf(1.9, 1.0, hit_), turn_, Transform2D.IDENTITY, Color(1, 1, 1, hit_))
		return
	ScoopKit.text(_paper, str(i + 1), c + Vector2(-22, -24), 15, PostArt.SOFT, true)
	if i < cell and hit_ > 0.0:
		PostArt.put(_paper, "mark", c + Vector2(4, -7), 0.98 * lerpf(1.9, 1.0, hit_), turn_, Transform2D.IDENTITY, Color(1, 1, 1, hit_))
	PostArt.coins(_paper, GrowTable.LOGIN[i], c + Vector2(0, 25 if on else 4), 14 if on else 18)
