extends WalkAction
## 很累地走去睡觉：同一套走路，步子小、慢、脚抬不高；头低低的，越点越低又撑起来；眼睛一直要合上；嘴边挂着口水。
## 站着开始，叫停后站住，还是很累的样子（tired）——接着就趴下睡（lie.gd），中间不会醒过来。
const NOD := 3.4            # 几秒打一次盹
## 一次打盹里眼睛睁多大：撑着 → 慢慢合上 → 走着走着睡着 → 又撑开
const OPEN := [[0.0, 0.38], [0.35, 0.38], [0.9, 0.0], [2.45, 0.0], [2.9, 0.38], [3.4, 0.38]]
const DROOL := 5.3          # 口水越挂越长，又吸回去

var least := 5.0            # 至少走几秒才肯停；庭院要停在准确的地方，所以设 0
var _t := 0.0

func _init() -> void:
	super()
	to = "tired"
	stride = 40.0
	duty = 0.66
	period = 1.5
	high = 0.7

func stop() -> void:
	if _t >= least:
		super()

func at_rest() -> bool:
	return stopping and super()

func apply(o: Dictionary, t: float, d: float) -> void:
	_t = t
	super(o, t, d)
	o.smile = 0.0
	o.look = Vector2.ZERO
	o.bob *= 1.2
	var k := ss(0.0, 1.0, t)
	tire(o, k, body)
	var u := fposmod(t, NOD)
	var on: float = k * o.amp
	for i in range(1, OPEN.size()):
		if u <= OPEN[i][0]:
			o.face.open = lerpf(o.face.open, lerpf(OPEN[i - 1][1], OPEN[i][1], ss(OPEN[i - 1][0], OPEN[i][0], u)), on)
			break
	var nod := ss(0.8, 2.3, u) * (1.0 - ss(2.45, 3.0, u)) * on      # 睡着那几步，头越垂越低
	o.head_off += Vector2(5, 30) * nod * lerpf(0.4, 1.0, body.get("sink", 1.0))      # a small body cannot let its head hang that far
	o.head_rot += 0.05 * nod + 0.012 * sin(TAU * cyc) * on
	o.chest_y += 8.0 * nod
	o.droop += 0.06 * nod
	o.face.slack = lerpf(o.face.slack, 1.0, nod)
	o.face.drool += 0.4 * on * (ss(0.0, 0.75, fposmod(t / DROOL, 1.0)) * (1.0 - ss(0.88, 0.98, fposmod(t / DROOL, 1.0))) - 0.4)
