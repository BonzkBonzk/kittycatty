class_name PostArt
extends RefCounted
## 信和小纸条共用的图和摆法。图由 tools/yard/post_art.py 画到 art/post/，每张的原点记在那里的 kinds.json。

const DIR := "res://art/post/"
const PX := 2.5
const INK := Color("8a5a3c")
const SOFT := Color("a57f61")
const NOTES := ["cream", "pink", "mint"]

static var _tex := {}
static var _at := {}

static func tex(n: String) -> Texture2D:
	if not _tex.has(n):
		_tex[n] = load(DIR + n + ".png")
	return _tex[n]

static func at(n: String) -> Vector2:
	if _at.is_empty():
		_at = JSON.parse_string(FileAccess.get_file_as_string(DIR + "kinds.json"))
	return Vector2(_at[n].at[0], _at[n].at[1])

## 画一张图，原点放在 p。base = 外面那一层已经转了多少（整张纸歪着的时候）
static func put(ci: CanvasItem, n: String, p: Vector2, k := 1.0, turn := 0.0, base := Transform2D.IDENTITY, col := Color.WHITE) -> void:
	ci.draw_set_transform_matrix(base * Transform2D(turn, Vector2(k, k), 0.0, p))
	ci.draw_texture_rect(tex(n), Rect2(at(n), tex(n).get_size() / PX), false, col)
	ci.draw_set_transform_matrix(base)

static func coins(ci: CanvasItem, n: int, c: Vector2, size: int, base := Transform2D.IDENTITY, col := INK) -> void:
	var w := 1.2 * size
	var x := c.x - (w + ScoopKit.text_w(str(n), size)) / 2.0
	var t := ScoopKit.tex("coin")
	ci.draw_set_transform_matrix(base * Transform2D(0.0, Vector2.ONE * 0.62 * size / 18.0, 0.0, Vector2(x + w * 0.4, c.y)))
	ci.draw_texture_rect(t, Rect2(ScoopKit.at("coin"), t.get_size() / ScoopKit.PX), false)
	ci.draw_set_transform_matrix(base)
	ScoopKit.text(ci, str(n), Vector2(x + w, c.y), size, col)

static func cross(ci: CanvasItem, c: Vector2) -> void:
	var t := YardShop.tex(YardShop.DIR + "round")
	ci.draw_texture_rect(t, Rect2(c - Vector2(0, 21) + YardShop.at("round"), t.get_size() / PX), false)
	for q in [-1.0, 1.0]:
		ci.draw_line(c + Vector2(-6.5, -6.5 * q), c + Vector2(6.5, 6.5 * q), INK, 2.6, true)

## 夹在树上的小纸条放哪里（离树脚的点）、多大。树粗了夹在刻的等级下面，树还小就夹在等级木牌上
static func bits(tree: YardTree, n: int) -> Array:
	var r: float = tree.now.carve[2] * tree.size
	var c := Vector2(tree.now.carve[0], tree.now.carve[1]) * tree.size
	var out := []
	var big := int(tree.now.stage) >= 10
	var k := clampf(r / 26.0, 0.72, 1.25) if big else 0.62
	for i in n:
		var side := i - (n - 1) / 2.0
		out.append({"pic": "bit%d" % (i + 1), "k": k, "at": c + (Vector2(side * 28.0 * k, r * 1.95 + absf(side) * -3.0) if big else Vector2(side * 14.0, r * 0.92))})
	return out
