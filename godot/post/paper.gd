class_name PaperLetter
extends RefCounted
## 飘着的信：一张硬硬的卡通小信封。整张只有一个浅浅的弧度，颜色一整片，不做波浪、卷角、真实的光影。
## 翻面 = 横着压扁再打开，换成另一面；最窄也留一点宽，不会变成一条线。

const COLS := 12
const THIN := 0.13                 # 侧面对着你的时候，还剩几成宽
const SIDE := Color(0.93, 0.86, 0.80)     # 翻到一半，整张暗一点点

## at 中心，k 多大，turn 歪多少，face 翻到哪里（0 = 正面，PI = 背面），bend 弯多少（正 = 两头往上翘），
## tall 高一点还是扁一点（1 = 原样），col 庭院的颜色，cut 只画上面几成（下面已经进了信箱口）
static func draw(ci: CanvasItem, at: Vector2, k: float, turn: float, face: float, bend: float, tall: float, col: Color, cut := 1.0) -> void:
	var front := cos(face) >= 0.0
	var tex := PostArt.tex("letter" if front else "letter_back")
	var box := tex.get_size() / PostArt.PX
	var mid := PostArt.at("letter") + box / 2.0
	var wide := maxf(absf(cos(face)), THIN) / sqrt(tall)
	var lean := sin(face) * (1.0 if front else -1.0)
	var shade := col * Color.WHITE.lerp(SIDE, absf(sin(face)))
	shade.a = col.a
	var pose := Transform2D(turn, Vector2(k, k), 0.0, at) * Transform2D(0.0, Vector2(wide, tall), 0.0, mid)
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var tri := PackedInt32Array()
	for i in COLS + 1:
		var u := float(i) / COLS
		var a := -bend * (u - 0.5) * 2.0                          # 弧上这一条朝哪边
		var p := Vector2((u - 0.5) * box.x, 0.0)
		if absf(bend) > 0.001:
			var r := box.x / 2.0 / bend
			p = Vector2(-sin(a), cos(a) - (1.0 + cos(bend)) / 2.0) * r
		var high := box.y / 2.0 * (1.0 + 0.10 * lean * (u - 0.5) * 2.0)     # 翻的时候，近的那边高一点
		for v: float in [0.0, cut]:
			pts.append(pose * (p + Vector2(0, (v - 0.5) * 2.0 * high).rotated(a)))
			uvs.append(Vector2(u, v))
		if i > 0:
			var o := i * 2
			tri.append_array([o - 2, o, o + 1, o - 2, o + 1, o - 1])
	RenderingServer.canvas_item_add_triangle_array(ci.get_canvas_item(), tri, pts, PackedColorArray([shade]), uvs, PackedInt32Array(), PackedFloat32Array(), tex.get_rid())
