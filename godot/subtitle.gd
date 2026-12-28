class_name Subtitle
extends RefCounted
## 全游戏共用的字幕：手写字、左右各一个粉色猫掌、没有框。只负责画，几时出现、几时淡掉由各个画面决定。
##   Subtitle.put(self, "它有点怕……先摸摸它", Vector2(宽 / 2, 高 - 56), 透明度)      在 _draw() 里叫
## 单位是「点」（390 宽），跟 ScoopKit.text 一样；ScoopKit.fine 要先照画面大小设好，字才不会糊。
## 按钮：Subtitle.button(self, Rect2, "好了", 透明度, 有没有按着)，用游戏原本的 chip.png。

const INK := Color("6b3d25")
const EDGE := Color("fff8ec")
const PAW := Color("f4b5ae")
const PAW_LINE := Color("c79068")
const SIZE := 20
const LINE := 1.4                     # 两行字隔多开（几个字高）
const GAP := 1.25                     # 猫掌中间离字多远（几个字宽）
const TOES: Array[Vector3] = [Vector3(-13, -6, 4.5), Vector3(-5, -13, 4.5), Vector3(5, -13, 4.5), Vector3(13, -6, 4.5)]
const STOP := "，。！？、…～"          # 不可以放在一行的开头

static var _font: Font

static func font() -> Font:
	if _font == null:
		var f: FontFile = load("res://art/font/zcool-kuaile.woff2").duplicate()
		f.fallbacks = [load("res://art/font/fredoka.woff2")]
		_font = f
	return _font

static func width(s: String, size := SIZE) -> float:
	return font().get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x

## 太长就分成两行，尽量在标点后面断；自己写的 \n 照用
static func lines(s: String, room: float, size := SIZE) -> PackedStringArray:
	if "\n" in s or width(s, size) <= room:
		return s.split("\n")
	var best := -1
	var worst := INF
	for i in range(1, s.length()):
		if s[i] in STOP:
			continue
		var a := width(s.left(i), size)
		var b := width(s.substr(i), size)
		var cost := absf(a - b) + 1000.0 * maxf(0.0, maxf(a, b) - room) - (size * 9.0 if s[i - 1] in STOP else 0.0)
		if cost < worst:
			worst = cost
			best = i
	return PackedStringArray([s.left(best).trim_suffix("，"), s.substr(best)]) if best > 0 else PackedStringArray([s])

## 画一句字幕，mid = 整段的正中。room = 连猫掌最多多宽。回传占了哪里
static func put(ci: CanvasItem, s: String, mid: Vector2, a := 1.0, size := SIZE, room := 374.0) -> Rect2:
	var out := area(s, mid, size, room)
	if a <= 0.0 or s == "":
		return out
	var side := size * (GAP + 0.6)
	var all := lines(s, room - side * 2.0, size)
	var f := font()
	var y := mid.y - (all.size() - 1) * size * LINE / 2.0 + size * 0.36
	for edge: bool in [true, false]:                 # 先画完全部的边，才画字，两行才不会互相盖到
		for i in all.size():
			var at := Vector2(mid.x - width(all[i], size) / 2.0, y + i * size * LINE)
			if edge:
				ci.draw_string_outline(f, at, all[i], HORIZONTAL_ALIGNMENT_LEFT, -1, size, roundi(size * 0.36), Color(EDGE, a), TextServer.JUSTIFICATION_NONE, TextServer.DIRECTION_AUTO, TextServer.ORIENTATION_HORIZONTAL, ScoopKit.fine)
			else:
				ci.draw_string(f, at, all[i], HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(INK, a), TextServer.JUSTIFICATION_NONE, TextServer.DIRECTION_AUTO, TextServer.ORIENTATION_HORIZONTAL, ScoopKit.fine)
	paw(ci, Vector2(out.position.x + size * 0.6, mid.y + size * 0.13), size / 25.0, -0.31, a)
	paw(ci, Vector2(out.end.x - size * 0.6, mid.y - size * 0.13), size / 25.0, 0.28, a)
	return out

## 这句字幕会占哪里（连猫掌），要避开东西时用
static func area(s: String, mid: Vector2, size := SIZE, room := 374.0) -> Rect2:
	var side := size * (GAP + 0.6)
	var all := lines(s, room - side * 2.0, size)
	var w := 0.0
	for l in all:
		w = maxf(w, width(l, size))
	var r := Vector2(w + side * 2.0, size * (1.2 + LINE * (all.size() - 1)))
	return Rect2(mid - r / 2.0, r)

static func paw(ci: CanvasItem, p: Vector2, big: float, turn: float, a := 1.0) -> void:
	var t := Transform2D(turn, Vector2(big, big), 0.0, p)
	var was := [Vector4(0, 5, 11, 9)]
	for q in TOES:
		was.append(Vector4(q.x, q.y, q.z, q.z))
	for q: Vector4 in was:
		var l := PackedVector2Array()
		for k in 25:
			l.append(t * (Vector2(q.x, q.y) + Vector2.from_angle(TAU * k / 24.0) * Vector2(q.z, q.w)))
		ci.draw_colored_polygon(l.slice(0, 24), Color(PAW, a))
		ci.draw_polyline(l, Color(PAW_LINE, a), 2.0 * big, true)

## 按钮的底：手绘棕边那张 chip。两头不拉长，只拉中间，长按钮的边才不会变粗
static func chip(ci: CanvasItem, r: Rect2, a := 1.0, pic := "chip") -> void:
	var t := ScoopKit.tex(pic)
	var px := t.get_size()
	var k := r.size.y / 40.0 / ScoopKit.PX                # 这张图画的是 92x40 点，外面还有影子
	var at := r.position + ScoopKit.at(pic) * r.size.y / 40.0
	var cap := px.x * 0.42
	var end := r.end.x + (px.x / ScoopKit.PX + ScoopKit.at(pic).x - 92.0) * r.size.y / 40.0
	var mid := maxf(0.0, end - at.x - cap * k * 2.0)
	var col := Color(1, 1, 1, a)
	ci.draw_texture_rect_region(t, Rect2(at, Vector2(cap, px.y) * k), Rect2(0, 0, cap, px.y), col)
	ci.draw_texture_rect_region(t, Rect2(at + Vector2(cap * k, 0), Vector2(mid, px.y * k)), Rect2(cap, 0, px.x - cap * 2.0, px.y), col)
	ci.draw_texture_rect_region(t, Rect2(at + Vector2(cap * k + mid, 0), Vector2(cap, px.y) * k), Rect2(px.x - cap, 0, cap, px.y), col)

static func button(ci: CanvasItem, r: Rect2, s: String, a := 1.0, down := false, pic := "chip") -> void:
	if down:
		r = r.grow_individual(-r.size.x * 0.025, -r.size.y * 0.025, -r.size.x * 0.025, -r.size.y * 0.025)
	chip(ci, r, a, pic)
	ScoopKit.text(ci, s, r.get_center(), 18, Color(ScoopKit.INK, a), true)
