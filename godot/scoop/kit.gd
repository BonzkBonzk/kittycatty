class_name ScoopKit
extends RefCounted
## 铲屎画面的图、字、声音。每张图的原点记在 art/scoop/kinds.json（tools/scoop/art.py 生成）。

const DIR := "res://art/scoop/"
const PX := 2.5                       # 1 点 = 2.5 像素
const INK := Color("8a5a3c")
const SOFT := Color("b08a6c")

static var _tex := {}
static var _at := {}
static var _font: Font
static var _face: AtlasTexture

static func tex(n: String) -> Texture2D:
	if not _tex.has(n):
		_tex[n] = load(DIR + n + ".png")
	return _tex[n]

static func at(n: String) -> Vector2:
	if _at.is_empty():
		_at = JSON.parse_string(FileAccess.get_file_as_string(DIR + "kinds.json"))
	return Vector2(_at[n][0], _at[n][1])

## 猫砂盆用哪张图。样子和等级分开：几级、装几坨、多少金币只看 own.box，这里只决定画什么。
## 以后卖皮肤，就在这里照买的皮肤换图，规则一行都不用动
static func box_pic() -> String:
	return "box%d" % int(GameSave.d.own.box)

## 画一张图，原点放在 p
static func put(ci: CanvasItem, n: String, p: Vector2, size := Vector2.ONE, turn := 0.0, col := Color.WHITE) -> void:
	var t := tex(n)
	ci.draw_set_transform(p, turn, size)
	ci.draw_texture_rect(t, Rect2(at(n), t.get_size() / PX), false, col)
	ci.draw_set_transform(Vector2.ZERO)

## 1 点 = 几个萤幕像素。字照这个大小重新做，不是拿小字放大，iPhone 的 3 倍萤幕才不会糊
static var fine := 1.0

static func font() -> Font:
	if _font == null:
		var f: FontFile = load("res://art/font/fredoka.woff2")
		f.fallbacks = [load("res://art/font/zcool-kuaile.woff2")]
		_font = f
	return _font

static func text_w(s: String, size: int) -> float:
	return font().get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x

## 字：x = 左边（mid = 中间），y = 字的中线
static func text(ci: CanvasItem, s: String, p: Vector2, size: int, col := INK, mid := false) -> void:
	if mid:
		p.x -= text_w(s, size) / 2.0
	line(ci, s, p + Vector2(0, size * 0.36), size, col)

static func line(ci: CanvasItem, s: String, p: Vector2, size: int, col: Color) -> void:
	ci.draw_string(font(), p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col, TextServer.JUSTIFICATION_KASHIDA | TextServer.JUSTIFICATION_WORD_BOUND, TextServer.DIRECTION_AUTO, TextServer.ORIENTATION_HORIZONTAL, fine)

## 小头像：现在只有一只猫，以后照 id 换图
static func avatar(ci: CanvasItem, _cat: String, p: Vector2, r: float, a := 1.0) -> void:
	if _face == null:
		_face = AtlasTexture.new()
		_face.atlas = load(DIR + "face.png")
		_face.region = Rect2(Vector2.ZERO, _face.atlas.get_size())
	ci.draw_texture_rect(_face, Rect2(p - Vector2(r, r), Vector2(r, r) * 2.0), false, Color(1, 1, 1, a))

static func unknown(ci: CanvasItem, p: Vector2, r: float, a := 1.0) -> void:
	ci.draw_circle(p, r, Color(0.89, 0.82, 0.74, a))
	text(ci, "?", p, int(r * 1.3), Color(1, 1, 1, a), true)

static func who(ci: CanvasItem, cat: String, p: Vector2, r: float, a := 1.0) -> void:
	if GameSave.d.cats.has(cat):
		avatar(ci, cat, p, r, a)
	else:
		unknown(ci, p, r, a)
