class_name DrinkAction
extends EatAction
## 喝水（坐着，小猫；盆跟吃饭的同一个，里面是水）：看到水 → 低头，停在水面前闻一下 → 舌头快快点水，一秒三下多，四五下停一停、吞一口 → 共三组，中间抬眼看你一次
## → 抬头，下巴挂着一滴水，舔掉。头不埋进盆里，只有舌头碰到水。
## 低头、抬头的路线跟吃饭一样（eat.gd 的 _reach），只是停得高一点。

const LAP := 3.4                        # 一秒舔几下
const DIP := 1.75                       # 开始喝
const LOWEST := 612.0                   # 鼻子停在多高（中猫的坐标，_own.dy 换成小猫的）

var _sets: Array = []                   # [几秒开始, 舔几下]
var _end := 0.0

func _init(many := 3) -> void:
	from = "sit"
	to = "sit"
	var at := DIP
	for i in many:
		var n: int = [5, 4, 6, 4][(i + randi() % 2) % 4]
		_sets.append([at, n])
		at += n / LAP + (0.75 if i < many - 1 else 0.15)
	_end = at
	length = _end + 3.35

func start() -> void:
	_own = body.get("eat", {})

func apply(o: Dictionary, t: float, _d: float) -> void:
	var w := t - _end
	var sit_nose: Vector2 = _own.get("nose", SIT_NOSE)
	var low: float = LOWEST + _own.get("dy", 0.0)
	var go := ss(DOWN, NEAR, t)
	var k := go * (1.0 - ss(0.0, 0.75, w))
	var lap := 0.0                         # 舌头伸多长
	var on := 0.0                          # 正在喝
	var gulp := 0.0                        # 停下来吞一口
	var rings: Array = []
	for i in _sets.size():
		var s: float = t - _sets[i][0]
		var long: float = _sets[i][1] / LAP
		if s >= 0.0 and s < long:
			var u := fmod(s * LAP, 1.0)
			lap = ss(0.0, 0.30, u) * (1.0 - ss(0.46, 0.86, u))
		on = maxf(on, ss(-0.18, 0.0, s) * (1.0 - ss(long - 0.05, long + 0.12, s)))
		gulp += hump(long + 0.10, long + 0.38, s)
		for j in _sets[i][1]:                # 舌头每点一下，水面一圈
			var g: float = (s - (j + 0.34) / LAP) / 0.75
			if g > 0.0 and g < 1.0:
				rings.append([646.0 - 12.0 * (j % 2), g])
	var smell := ss(NEAR - 0.1, NEAR + 0.05, t) * (1.0 - ss(DIP - 0.25, DIP - 0.1, t))
	var glance := 0.0                      # 第一组喝完，抬眼看你一下，嘴还在水边
	if _sets.size() > 1:
		var s: float = t - _sets[0][0] - _sets[0][1] / LAP
		glance = ss(0.28, 0.36, s) * (1.0 - ss(0.60, 0.68, s))
	var nose := Vector2(_own.get("x", NOSE_X) + 18.0, low - 16.0 * (1.0 - on) - 9.0 * gulp + 5.0 * lap)
	var at := sit_nose.lerp(nose, k) + Vector2(0, -12.0) * sin(PI * k) + Vector2(0, -9.0) * hump(0.1, 0.5, t) + Vector2(0, -8.0) * hump(0.65, 1.2, w)
	var rot := -0.10 * sin(PI * go) * float(t < NEAR) + 0.05 * hump(0.0, 0.75, w) + 0.022 * sin(t * 1.9) * on - 0.03 * gulp
	var e := {"bowl": 1.0, "level": 0.0, "body": float(k > SWAP), "cat": float(k <= SWAP), "low": clampf((k - SWAP) / (1.0 - SWAP), 0.0, 1.0), "tall": 1.0, "chin": ss(0.10, 0.35, k), "deep": 0.0, "wag": 0.0, "squash": 0.0,
		"sniff": smell * maxf(0.0, sin(TAU * 4.6 * (t - NEAR))), "lick": [0.0, 0.0], "bits": [], "water": rings, "lap": lap}
	at.y += 4.0 * e.sniff
	# ---- 抬头：一滴水挂在下巴，舔掉 ----
	for l in [[1.00, 1.55, 1.0], [1.62, 2.10, -1.0]]:
		if w > l[0] and w < l[1]:
			var u: float = (w - l[0]) / (l[1] - l[0])
			e.lick = [ss(0.0, 0.16, u) * (1.0 - ss(0.84, 1.0, u)), l[2] * lerpf(1.0, -1.0, ss(0.38, 0.66, u))]
			rot += 0.025 * l[2] * sin(PI * u)
			at.y -= 4.0 * sin(PI * u)
	o.head_rot = rot
	o.head_off = _reach(at, rot)
	# 远的前脚先往后一缩，盆马上长出来盖住（盆在的时候脚不能露出来）；两样都要快，没有盆却少一只脚的时间越短越好
	var tuck := ss(0.24, 0.39, t) * (1.0 - ss(length - _end - 0.89, length - _end - 0.74, w))
	o.paws.FF.off += Vector2(_own.get("tuck", TUCK) * tuck, -10.0 * (hump(0.24, 0.39, t) + hump(length - _end - 0.89, length - _end - 0.74, w)))
	e.bowl = ss(0.36, 0.49, t) * (1.0 - ss(length - _end - 1.02, length - _end - 0.89, w))
	var near := minf(1.0, SWAP / maxf(k, 0.001))
	e.sit = [_reach(sit_nose.lerp(nose, minf(k, SWAP)) + Vector2(0.0, -12.0) * sin(PI * minf(k, SWAP)), rot * near) if k > SWAP else o.head_off, rot * near]
	o.wag = 0.10 * sin(TAU * t / 2.4) * k
	o.ears = 0.05 * hump(0.05, 0.4, t) + 0.05 * gulp + 0.035 * hump(0.0, 0.5, fmod(maxf(0.0, t - DIP), 1.9)) * on
	o.droop = 0.02 * k
	o.busy = ss(0.0, 0.3, t) * (1.0 - ss(length - 0.5, length, t))
	# ---- 脸：专心看水 → 喝的时候眯着 → 抬头睁圆 → 舔嘴时笑 ----
	var easy := ss(DIP + 0.25, DIP + 0.32, t) * (1.0 - ss(-0.06, 0.01, w)) * (1.0 - glance)
	var glad := ss(0.95, 1.02, w) * (1.0 - ss(2.14, 2.21, w))
	o.face.joy = maxf(easy, glad)
	o.face.open = 1.0 + 0.12 * hump(0.05, 0.9, t) + 0.18 * maxf(glance, hump(0.3, 1.1, w))
	o.face.blush = 0.55 + 0.25 * maxf(easy, glad)
	o.face.at = Vector2(0, 14.0 * k + 44.0 * ss(NEAR, DIP, t) * (1.0 - ss(0.0, 0.35, w)) * (1.0 - glance))
	o.face.drool = 0.75 * ss(0.10, 0.45, w) * (1.0 - ss(1.12, 1.30, w))
	o.look = Vector2(lerpf(13.0, 2.0, k), lerpf(14.0, 22.0, k)) * ss(0.05, 0.2, t) * (1.0 - ss(0.1, 0.5, w)) * (1.0 - glance) + Vector2(-10, -6) * glance
	o.eat = e
