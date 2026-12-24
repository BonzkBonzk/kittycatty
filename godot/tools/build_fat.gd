extends SceneTree
## 胖版走路猫：cat_soft.tscn 的骨架、动作、图、脸全部照用，只把网格的顶点往外推 → res://cat_soft_fat.tscn
## 推多少由 MOVES 定（猫坐标：[中等猫轮廓上的点, 胖猫的那一点]），点和点之间平滑过渡（thin plate spline）。
## 轮廓往里 INNER px 的地方跟轮廓一起移，所以线条粗细不变，拉开的只有里面没花纹的毛。脚掌几乎不动，才不会滑。
## 跑：godot --headless --path godot --script res://tools/build_fat.gd   （要先有 cat_soft.tscn）

const INNER := 34.0
const OUTER := 14.0                     # 背上的线往外也一样，不然会被压细
const MIDDLE := Vector2(480, 520)
const BODY := [
	[489, 299, 462, 274], [407, 289, 392, 251], [342, 288, 322, 229], [268, 306, 222, 240], [203, 348, 134, 280],
	[127, 422, 46, 364], [86, 487, -2, 452], [70, 563, -28, 556], [80, 658, -18, 655],
	[275, 697, 290, 750], [342, 721, 344, 789], [400, 736, 398, 803], [473, 744, 456, 796],
	[672, 734, 690, 793], [756, 704, 788, 764], [832, 665, 884, 712],
	[880, 607, 952, 640], [908, 549, 984, 564], [917, 498, 968, 506], [899, 443, 924, 447]]
const HEAD := [
	[447, 337, 412, 352], [493, 403, 452, 439], [560, 455, 546, 493], [700, 478, 708, 515], [880, 477, 906, 505],
	[965, 420, 990, 440], [1000, 310, 1024, 325]]
const STILL := [
	[66, 716, 8, 724], [71, 767, 38, 780], [94, 822, 74, 832], [178, 861, 172, 862], [242, 814, 262, 818], [234, 767, 268, 790],
	[482, 768, 464, 815], [503, 819, 488, 838], [544, 871, 534, 872], [614, 888, 614, 888], [662, 872, 670, 872], [683, 840, 700, 842], [662, 775, 696, 808],
	[460, 230, 456, 232], [560, 60, 560, 60], [680, 60, 680, 60], [740, 70, 740, 70], [870, 0, 870, 0], [930, 150, 930, 150],
	[985, 230, 988, 232], [580, 330, 580, 330], [700, 300, 700, 300], [814, 342, 814, 342], [900, 330, 900, 330], [814, 420, 814, 422]]
const TAIL := Vector2(-50, -60)         # 尾巴整条跟着屁股走，不变胖

var src := PackedVector2Array()
var kx := PackedFloat64Array()
var ky := PackedFloat64Array()

func _init() -> void:
	solve()
	var root: Node2D = (load("res://cat_soft.tscn") as PackedScene).instantiate()
	for n in root.get_children():
		if n is Polygon2D and not str(n.name).begins_with("Far"):     # 远侧的腿不变：上半截本来就藏在肚子后面，肚子大了自然只露一小截
			var v: PackedVector2Array = n.polygon
			for i in v.size():
				v[i] = v[i] + TAIL if n.name == "Tail" else warp(v[i])
			n.polygon = v
	var ps := PackedScene.new()
	ps.pack(root)
	print("cat_soft_fat.tscn saved err=%d" % ResourceSaver.save(ps, "res://cat_soft_fat.tscn"))
	quit()

func _u(r2: float) -> float:
	return 0.0 if r2 < 1e-9 else r2 * log(r2)

func warp(p: Vector2) -> Vector2:
	var n := src.size()
	var d := Vector2(kx[n] + kx[n + 1] * p.x + kx[n + 2] * p.y, ky[n] + ky[n + 1] * p.x + ky[n + 2] * p.y)
	for i in n:
		d += Vector2(kx[i], ky[i]) * _u((p - src[i]).length_squared() * 1e-6)
	return p + d

func solve() -> void:
	var mv := PackedVector2Array()
	for set in [BODY, HEAD, STILL]:
		for m in set:
			var a := Vector2(m[0], m[1])
			var d := Vector2(m[2], m[3]) - a
			src.append(a)
			mv.append(d)
			if set == BODY:
				for off in ([INNER, -OUTER] if a.y < 500.0 and a.x < 430.0 else [INNER]):
					src.append(a + (MIDDLE - a).normalized() * off)
					mv.append(d)
	var n := src.size()
	var m := []
	for i in n + 3:
		var row := PackedFloat64Array()
		row.resize(n + 5)
		if i < n:
			for j in n:
				row[j] = _u((src[i] - src[j]).length_squared() * 1e-6) + (2e-4 if i == j else 0.0)
			row[n] = 1.0
			row[n + 1] = src[i].x
			row[n + 2] = src[i].y
			row[n + 3] = mv[i].x
			row[n + 4] = mv[i].y
		else:
			for j in n:
				row[j] = 1.0 if i == n else (src[j].x if i == n + 1 else src[j].y)
		m.append(row)
	for c in n + 3:                      # Gauss-Jordan
		var best: int = c
		for r in range(c, n + 3):
			if absf(m[r][c]) > absf(m[best][c]):
				best = r
		var t = m[c]
		m[c] = m[best]
		m[best] = t
		for r in n + 3:
			if r != c and m[r][c] != 0.0:
				var f: float = m[r][c] / m[c][c]
				for k in range(c, n + 5):
					m[r][k] -= f * m[c][k]
	for i in n + 3:
		kx.append(m[i][n + 3] / m[i][i])
		ky.append(m[i][n + 4] / m[i][i])
