extends "res://tools/build_cat_soft.gd"
## 胖猫走路：骨架和节奏跟中等猫一样，只换图、脚的位置和步幅 → res://cat_soft_fat.tscn
## 图先用 tools/curve/prep_fat.py 拆好并 --import。
## Run:  godot --headless --path godot --script res://tools/build_cat_fat.gd

const FAT_STRIDE := 38.0          # 腿短：步子比中等（56）小
const WADDLE := 0.024             # 屁股一步一沉，走起来一摇一摇（弧度）
const TAIL_ROOT := Vector2(92, 335)
const TAIL_MID := Vector2(0, 285)
const SHAPE := {
	"HN": {"cx": 223.0, "hw": 84.0, "foot": 880.0, "p": Vector2(240, 560), "j1": Vector2(294, 700), "j2": Vector2(214, 806), "jyl": 752.0, "jy": 800.0, "band": 62.0, "curl": 0.10, "heel": 0.03, "lift": 38.0},
	"HF": {"cx": 393.0, "hw": 74.0, "foot": 867.0, "p": Vector2(394, 555), "j1": Vector2(452, 695), "j2": Vector2(384, 795), "curl": 0.10, "heel": 0.03, "lift": 22.0},
	"FN": {"cx": 637.0, "hw": 85.0, "foot": 888.0, "p": Vector2(640, 600), "j1": Vector2(578, 716), "j2": Vector2(638, 812), "jyl": 775.0, "jy": 806.0, "band": 62.0, "skin_x1": 765.0, "curl": 0.14, "heel": 0.05, "lift": 36.0},
	"FF": {"cx": 761.0, "hw": 76.0, "foot": 879.0, "p": Vector2(762, 590), "j1": Vector2(700, 706), "j2": Vector2(763, 803), "curl": 0.14, "heel": 0.05, "lift": 24.0}}
## 肚子的下缘（远侧两只脚从这里开始露出来）
const BELLY := [Vector2(300, 806), Vector2(354, 783), Vector2(420, 822), Vector2(500, 836), Vector2(700, 806), Vector2(780, 785), Vector2(890, 742)]

func build() -> void:
	origin = Vector2(150, 90)
	art_dir = "res://art/soft_fat/"
	out_path = "res://cat_soft_fat.tscn"
	period = 1.05
	build_rig()

func fit_legs() -> void:
	for L in LEGS:
		L.merge(SHAPE[L.id], true)
		L["wrist_band"] = 40.0

func belly_line() -> PackedVector2Array:
	return PackedVector2Array(BELLY)

func far_pin(by: float, y: float) -> float:
	return 1.0 - sstep(by - 5.0, by + 50.0, y)

func tail_weights(p: Vector2) -> Dictionary:
	var t2 := sstep(300.0, 230.0, p.y)
	return {"Hip/Tail1/Tail2": t2, "Hip/Tail1": 1.0 - t2}

func make_skeleton(root: Node2D) -> Skeleton2D:
	var skel := super(root)
	var t1: Bone2D = skel.get_node("Hip/Tail1")
	t1.position = TAIL_ROOT - HIP_P
	t1.rest = t1.transform
	var t2: Bone2D = t1.get_node("Tail2")
	t2.position = TAIL_MID - TAIL_ROOT
	t2.rest = t2.transform
	return skel

func foot(L: Dictionary, ph: float) -> Array:
	var f: Array = super(L, ph)
	f[0].x *= FAT_STRIDE / STRIDE
	f[0].x += {"FN": -10.0, "HF": 10.0}.get(L.id, 0.0)      # 前脚也往后蹬一点；远侧后脚往前一点，才不会全藏在肚子下
	return f

func pose(cyc: float, t: float, walk: float, crouch: float = 0.0) -> Dictionary:
	return super(cyc, t, walk, crouch - walk * WADDLE * cos(4.0 * PI * (cyc - 0.05)))
