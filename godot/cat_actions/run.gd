extends CatAction
## 跑步：站着 → 缩一下、用力 → 越跑越快，跑到叫停为止 → 慢下来，每只脚落回原位 → 站好。
## 猫的样子由 cat_run.gd 画（我说可以的那只），这里只管快慢和脚。脚着地时跟地面同速，所以起步、停下也不会滑。
const READY := 0.34         # 起步前缩一下
const START := 0.55         # 多久到全速
const BRAKE := 0.65

var cyc := 0.30             # 从后脚蹬地开始
var amp := 0.0
var stopping := false
var chase := false          # 后面接着扑：煞车短一点，停好马上接，不等呼吸回来
var calm := 0.0             # 停好多久了：换回平常那只后，呼吸、东张西望慢慢回来
var legs := {}

func _init() -> void:
	length = CatRun.PERIOD
	loop = true

func start() -> void:
	for id in CatRun.LEG:
		legs[id] = {"x": 0.0, "y": 0.0, "from": 0.0, "gone": 0.0, "air": false}

func stop() -> void:
	stopping = true

func at_rest() -> bool:
	return calm >= (0.05 if chase else 0.3)

func _still() -> bool:
	return amp <= 0.0 and legs.values().all(func(l): return absf(l.x) < 0.5 and l.y < 0.5)

func apply(o: Dictionary, t: float, d: float) -> void:
	o.busy = ss(0.0, 0.28, t)
	o.bob = 16.0 * hump(0.04, READY, t)
	o.head_off = Vector2(4, 12) * hump(0.04, READY, t)
	o.head_rot = 0.04 * hump(0.04, READY, t)
	if t < READY:
		return
	amp = move_toward(amp, 0.0 if stopping else 1.0, d / (BRAKE * (0.6 if chase else 1.0) if stopping else START))
	var a := smoothstep(0.0, 1.0, amp)
	cyc += d / CatRun.PERIOD
	var big: float = body.get("run", {}).get("stride", 1.0)      # 步子多大
	o.speed = a * CatRun.SPEED * big / CatRun.PERIOD
	var feet := {}
	for id in legs:
		var L: Dictionary = legs[id]
		var way := CatRun.path(id, cyc)
		var goal: float = way[0] * a * big
		var y: float = way[1] * a * big
		if way[3]:                            # 在地上：跟地面一起走
			L.x = goal if a >= 1.0 and not L.air and absf(L.x - goal) < 1.0 else L.x - o.speed * d
			L.air = false
			L.gone = 0.0
		else:                                 # 在空中：从离地的地方，慢慢回到跑步的路线
			if not L.air:
				L.air = true
				L.from = L.x - goal
				L.gone = 0.0
			L.gone = minf(1.0, L.gone + d / CatRun.PERIOD / 0.62)
			L.x = goal + L.from * (1.0 - smoothstep(0.0, 1.0, L.gone))
			y = maxf(y, minf(absf(L.from), 60.0) * 0.4 * sin(PI * L.gone))
		L.y = y
		feet[id] = [L.x, y]
	if calm > 0.0 or stopping and _still():            # 停好了，换回平常那只
		calm += d
		o.busy = 1.0 - ss(0.0, 0.3, calm)
		return
	o.run = {"cyc": cyc, "amp": a, "feet": feet}
	o.busy = 1.0
