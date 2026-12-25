extends "res://tools/build_cat_soft.gd"
## 瘦猫走路：骨架跟中等猫一样，只换图和脚的位置；步子大一点、快一点、脚抬高、身体弹一点 → res://cat_soft_thin.tscn
## 图先用 tools/curve/prep_thin.py 拆好并 --import。
## Run:  godot --headless --path godot --script res://tools/build_cat_thin.gd

const THIN_STRIDE := 66.0
const TAIL_ROOT := Vector2(150, 443)
const TAIL_MID := Vector2(43, 363)
const SHAPE := {
	"HN": {"cx": 176.0, "hw": 82.0, "foot": 885.0, "p": Vector2(195, 490), "j1": Vector2(240, 650), "j2": Vector2(165, 775), "jyl": 675.0, "jy": 765.0, "band": 70.0, "curl": 0.22, "heel": 0.05, "lift": 46.0},
	"HF": {"cx": 333.0, "hw": 64.0, "foot": 863.0, "p": Vector2(340, 485), "j1": Vector2(385, 640), "j2": Vector2(318, 758), "curl": 0.22, "heel": 0.05, "lift": 46.0},
	"FN": {"cx": 612.0, "hw": 112.0, "foot": 897.0, "p": Vector2(592, 560), "j1": Vector2(545, 690), "j2": Vector2(604, 810), "jyl": 725.0, "jy": 725.0, "band": 110.0, "skin_x1": 775.0, "curl": 0.12, "heel": 0.06, "lift": 34.0},
	"FF": {"cx": 770.0, "hw": 80.0, "foot": 881.0, "p": Vector2(765, 560), "j1": Vector2(722, 685), "j2": Vector2(765, 800), "curl": 0.12, "heel": 0.06, "lift": 34.0}}
## 肚子的下缘（远侧两条腿从这里开始露出来）
const BELLY := [Vector2(240, 760), Vector2(317, 693), Vector2(357, 702), Vector2(403, 720), Vector2(490, 733), Vector2(674, 733), Vector2(717, 726), Vector2(757, 715), Vector2(797, 695), Vector2(860, 650)]

func build() -> void:
	origin = Vector2(150, 90)
	art_dir = "res://art/soft_thin/"
	out_path = "res://cat_soft_thin.tscn"
	period = 0.8
	bob_amp = 8.0
	build_rig()

func fit_legs() -> void:
	for L in LEGS:
		L.merge(SHAPE[L.id], true)
		L["wrist_band"] = 45.0

func belly_line() -> PackedVector2Array:
	return PackedVector2Array(BELLY)

func far_pin(by: float, y: float) -> float:
	return 1.0 - sstep(by - 20.0, by + 130.0, y)

func tail_weights(p: Vector2) -> Dictionary:
	var t2 := sstep(400.0, 300.0, p.y)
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
	f[0].x *= THIN_STRIDE / STRIDE
	f[0].x += -22.0 if L.id == "FN" else 0.0               # 原画的前腿往前斜：整步往后挪，看得到往后蹬
	return f
