class_name PaperLetter
extends RefCounted
## 会弯的信：把一张图切成很多小格，每一格照纸的弯度算在哪里、有多亮，所以会飘、会翻面、看得到折痕。
## 中间那两道折痕是硬的（左右两片像翅膀一样开合），其他地方是软的波浪。

const COLS := 18                   # 折痕刚好落在格子边上：6 格一片
const ROWS := 8
const PANEL := 6                    # 两道折痕中间几格
const SIZE := Vector2(44, 31)
const DARK := Color(0.80, 0.66, 0.58)     # 背光那面往暖棕色暗下去，不用灰

## at 中心，k 多大，turn 平面上歪多少，flip 往前翻多少，roll 左右侧多少，soft 纸有多软（0 = 平的），
## t 时间，col 庭院的颜色，cut 只画上面几成（下面已经进了信箱口）
static func draw(ci: CanvasItem, at: Vector2, k: float, turn: float, flip: float, roll: float, soft: float, t: float, col: Color, cut := 1.0) -> void:
	var tex := PostArt.tex("letter")
	var box := tex.get_size() / PostArt.PX
	var from := PostArt.at("letter")
	var spin := Basis(Vector3.BACK, turn) * Basis(Vector3.UP, roll) * Basis(Vector3.RIGHT, flip)
	var fold := soft * (0.5 + 0.34 * sin(t * 3.1))             # 两片翅膀开合
	var p := PackedVector3Array()
	for j in ROWS + 1:
		var v := cut * j / ROWS
		var row: Array[Vector2] = [Vector2.ZERO]               # 照弯度一小段一小段接过去，纸不会被拉长
		var step := box.x / COLS
		for i in COLS:
			var u := (i + 0.5) / COLS
			var bend := soft * 0.62 * cos(u * 5.2 - t * 5.4 + v * 1.7)
			bend += fold if i < PANEL else -fold if i >= PANEL * 2 else 0.0
			row.append(row[i] + Vector2(cos(bend), sin(bend)) * step)
		var mid := (row[PANEL] + row[PANEL * 2]) / 2.0
		var curl := soft * 3.4 * sin(v * 3.6 - t * 4.3)          # 上下也有一点波浪
		for i in COLS + 1:
			var q := row[i] - mid
			var w := spin * Vector3(q.x + from.x + box.x / 2.0, from.y + box.y * v, q.y + curl)
			p.append(w)
	var light := Vector3(-0.42, -0.62, 0.66).normalized()
	var face := PackedVector3Array()                           # 每一格朝哪边
	for j in ROWS:
		for i in COLS:
			var o := j * (COLS + 1) + i
			face.append((p[o + COLS + 2] - p[o]).cross(p[o + COLS + 1] - p[o + 1]).normalized())
	for side in 2:                                             # 先画背面，再画正面
		var pts := PackedVector2Array()
		var uvs := PackedVector2Array()
		var cols := PackedColorArray()
		var tri := PackedInt32Array()
		for j in ROWS:
			for i in COLS:
				if (face[j * COLS + i].z >= 0.0) != (side == 1):
					continue
				var a := p[j * (COLS + 1) + i]
				var b := p[j * (COLS + 1) + i + 1]
				var c := p[(j + 1) * (COLS + 1) + i + 1]
				var d := p[(j + 1) * (COLS + 1) + i]
				var o := pts.size()
				for q: Array in [[a, i, j], [b, i + 1, j], [c, i + 1, j + 1], [d, i, j + 1]]:
					var w: Vector3 = q[0]
					var n := _normal(face, q[1], q[2], i / PANEL) * (1.0 if side == 1 else -1.0)
					var lit := clampf(1.0 - 1.25 * (light.z - n.dot(light)), 0.0, 1.0)     # 平放 = 原来的颜色
					var shade := col * DARK.lerp(Color.WHITE, lit)
					shade.a = col.a
					pts.append(at + Vector2(w.x, w.y) * k * (1.0 + w.z / 240.0))
					var x := float(q[1]) / COLS
					var y: float = cut * q[2] / ROWS
					uvs.append(Vector2(x, y if side == 1 else 1.0 - y))      # 往前翻过来，背面的字也是正的
					cols.append(shade)
				tri.append_array([o, o + 1, o + 2, o, o + 2, o + 3])
		if not tri.is_empty():
			RenderingServer.canvas_item_add_triangle_array(ci.get_canvas_item(), tri, pts, cols, uvs, PackedInt32Array(), PackedFloat32Array(), (tex if side == 1 else PostArt.tex("letter_back")).get_rid())

## 一个角的朝向 = 旁边几格平均，明暗才会顺；隔着折痕的不算，折痕才是一条清楚的线
static func _normal(face: PackedVector3Array, i: int, j: int, panel: int) -> Vector3:
	var n := Vector3.ZERO
	for y in [j - 1, j]:
		for x in [i - 1, i]:
			if y >= 0 and y < ROWS and x >= panel * PANEL and x < (panel + 1) * PANEL:
				n += face[y * COLS + x]
	return n.normalized()
