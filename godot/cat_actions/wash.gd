class_name WashAction
extends CatAction
## 洗澡被擦（坐着）。脏印子、泡泡、海绵画在 CatProps，毛变湿是 o.wet，猫的图没有变。
## 心情看擦干净了多少（clean 0 到 1）：不情愿（缩着、耳朵压低、抬脚想走） → 认命（叹一口气） → 舒服（头靠过来）。擦到脸会挤紧眼睛。
##   demo = true   海绵自己照路线擦一遍（单独看这个动作、录影）
##   demo = false  像 PetAction：每一帧给 finger、down，猫即时反应；擦干净了 clean = 1，要结束就 stop()
##   脏小猫（player.dirty()）来洗：不用自己画的小脏点，擦的是它身上那 8 块大片（CurveCat.MUD），一块一块掉，叶子在擦到额头时掉。
##   tub = true    坐在大盆里：盆边挡住的脚和屁股下面手指擦不到，上面擦着就跟着泡干净
##   stay_wet      结束时毛还是湿的（接 ShakeOffAction.wet_now）

const TOUCH := 105.0                   # 海绵多近算擦到那块脏
const FACE_R := 125.0
## 脏在哪、多大、在头上吗（小猫坐着的坐标）
const SPOTS := [[Vector2(245, 560), 52.0, false], [Vector2(330, 480), 34.0, false], [Vector2(415, 590), 40.0, false], [Vector2(300, 640), 28.0, false],
	[Vector2(415, 372), 30.0, true], [Vector2(650, 385), 26.0, true], [Vector2(500, 170), 40.0, true], [Vector2(600, 200), 22.0, true]]
## 海绵的路线：第几秒在哪
## 脏小猫那 8 块坐着时在哪（CurveCat.mud_at）；盆边挡住的是后面几块
const COAT := [Vector2(455, 436), Vector2(695, 390), Vector2(422, 209), Vector2(172, 590), Vector2(318, 690), Vector2(428, 683), Vector2(546, 674), Vector2(72, 436)]
const UNDER := [4, 5, 6]
const PATH := [[0.35, Vector2(60, 470)], [0.8, Vector2(210, 520)], [1.2, Vector2(300, 610)], [1.6, Vector2(215, 545)], [2.0, Vector2(310, 480)], [2.4, Vector2(260, 620)], [2.8, Vector2(410, 600)], [3.2, Vector2(320, 490)], [3.7, Vector2(420, 590)],
	[4.2, Vector2(400, 395)], [4.55, Vector2(470, 418)], [4.9, Vector2(645, 402)], [5.25, Vector2(520, 420)], [5.6, Vector2(655, 400)],
	[6.1, Vector2(610, 190)], [6.5, Vector2(490, 150)], [6.9, Vector2(590, 175)], [7.3, Vector2(480, 155)], [7.7, Vector2(585, 170)], [8.1, Vector2(490, 150)], [8.6, Vector2(560, 160)], [9.1, Vector2(800, -20)]]
const COAT_PATH := [[0.35, Vector2(-40, 330)], [0.75, Vector2(40, 420)], [1.05, Vector2(120, 500)], [1.35, Vector2(60, 430)], [1.65, Vector2(210, 540)], [1.95, Vector2(130, 600)], [2.2, Vector2(330, 670)], [2.45, Vector2(240, 690)], [2.7, Vector2(350, 660)], [3.0, Vector2(410, 690)], [3.3, Vector2(560, 670)], [3.55, Vector2(470, 690)], [3.8, Vector2(570, 660)], [4.05, Vector2(440, 640)],
	[4.35, Vector2(410, 470)], [4.7, Vector2(490, 420)], [5.0, Vector2(430, 455)], [5.35, Vector2(645, 405)], [5.6, Vector2(745, 380)], [5.85, Vector2(645, 400)], [6.1, Vector2(735, 370)],
	[6.5, Vector2(480, 180)], [6.8, Vector2(380, 220)], [7.15, Vector2(490, 190)], [7.5, Vector2(390, 205)], [7.8, Vector2(490, 160)], [8.1, Vector2(585, 165)], [8.6, Vector2(560, 160)], [9.1, Vector2(800, -20)]]

var demo := true
var stay_wet := false
var tub := false
var coat := false                      # 洗的是脏小猫身上那几片
var finger := Vector2(-200, 500)
var down := false
var clean := 0.0

var _left: Array[float] = []           # 每块脏还剩多少
var _last := Vector2.INF
var _wet := 0.0
var _on := 0.0                         # 海绵正碰着猫
var _face := 0.0                       # 海绵在脸上
var _c := 0.0                          # 慢慢跟上 clean
var _sigh := 99.0
var _foam := 0.0
var _to := Vector2.ZERO
var _fade := 0.0
var _ears := 0.0
var _joy := 0.0

func _init(d := true) -> void:
	from = "sit"
	to = "sit"
	demo = d
	loop = not d
	length = 10.4 if d else 2.0
	for s in SPOTS:
		_left.append(1.0)

func wear(mud: Array) -> void:
	coat = true
	_left.assign(mud)

## 还没擦到的那一块在哪（脏小猫，猫的坐标）；都擦干净了 = Vector2.INF。可以拿来提示玩家
func next_spot() -> Vector2:
	for i in _left.size():
		if _left[i] > 0.0 and not (coat and tub and i in UNDER):
			return COAT[i] if coat else SPOTS[i][0]
	return Vector2.INF

func at_rest() -> bool:
	return _fade <= 0.01

func _go(v: float, goal: float, up: float, dn: float, d: float) -> float:
	return lerpf(v, goal, 1.0 - exp(-d * (up if goal > v else dn)))

func _where(t: float) -> Vector2:
	var way := COAT_PATH if coat else PATH
	if t <= way[0][0]:
		return way[0][1]
	for i in way.size() - 1:
		if t < way[i + 1][0]:
			return (way[i][1] as Vector2).lerp(way[i + 1][1], smoothstep(0.0, 1.0, inverse_lerp(way[i][0], way[i + 1][0], t)))
	return way[way.size() - 1][1]

func apply(o: Dictionary, t: float, d: float) -> void:
	var ending := t > length - 0.75 if demo else _stop
	_fade = move_toward(_fade, 0.0 if ending else 1.0, d / 0.45)
	if demo:
		finger = _where(t)
		down = t > 0.7 and t < 8.7
	# ---- 擦 ----
	var moved := finger.distance_to(_last) if down and _last != Vector2.INF else 0.0
	_last = finger if down else Vector2.INF
	var sum := 0.0
	if coat and tub:
		var seen_left := 0.0
		for i in _left.size():
			seen_left += 0.0 if i in UNDER else _left[i] / (_left.size() - UNDER.size())
		for i in UNDER:
			_left[i] = minf(_left[i], seen_left)
	for i in SPOTS.size():
		if down and finger.distance_to(COAT[i] if coat else SPOTS[i][0]) < TOUCH:
			_left[i] = maxf(0.0, _left[i] - moved / (230.0 if coat else 330.0))
			if coat and _left[i] < 0.12:
				_left[i] = 0.0
		sum += _left[i]
	var before := clean
	clean = maxf(clean, 1.0 - sum / SPOTS.size())
	if before < 0.30 and clean >= 0.30:
		_sigh = 0.0
	_sigh += d
	_c = _go(_c, clean, 2.5, 2.5, d)
	var head: Vector2 = body.get("head", Vector2(505, 262))
	var nose := head + Vector2(64, 90)
	_on = _go(_on, float(down), 7.0, 4.0, d)
	_face = move_toward(_face, 1.0 if down and finger.distance_to(nose) < FACE_R else 0.0, d / 0.08)
	_wet = move_toward(_wet, clampf(clean * 2.2, 0.0, 1.0), d * 0.8)
	_foam = move_toward(_foam, 1.0 if clean > 0.75 and finger.distance_to(head) < 260.0 else _foam, d / 0.9)
	_to = _to.lerp(((finger - head) / 220.0).limit_length(1.0), 1.0 - exp(-d * 6.0))
	# ---- 心情 ----
	var no := (1.0 - ss(0.26, 0.42, _c)) * _fade                          # 不情愿
	var yes := ss(0.74, 0.90, _c) * _fade                                 # 舒服
	var meh := clampf(_fade - no - yes, 0.0, 1.0)                         # 认命
	var rub := sin(t * 6.0) * _on
	var sigh := hump(0.0, 1.5, _sigh)
	var up := ss(0.0, 0.45, _sigh) * (1.0 - ss(0.5, 0.95, _sigh))         # 先吸一口气，再整个垂下去
	var leave := hump(1.0, 1.75, t) + hump(2.05, 2.75, t) if demo else no * maxf(0.0, sin(t * 3.6))      # 抬脚想走
	leave *= no
	o.hold = _fade
	o.sleepy = _fade
	o.head_off = Vector2(-9, 24) * no + Vector2(-2, 12) * meh + Vector2(_to.x * 9.0, _to.y * 3.0 - 2.0) * yes + Vector2(0, -7.0 * up + 6.0 * (sigh - up))
	o.head_off += Vector2(3.0 * rub * no + 8.0 * rub * yes, -6.0 * absf(rub) * yes) + Vector2(-8.0 * _to.x, 4) * _face
	o.head_rot = -0.05 * no - 0.03 * meh + (0.15 * _to.x + 0.085 * rub) * yes - 0.05 * _to.x * _face - 0.04 * leave
	o.chest_y = 9.0 * no + 5.0 * meh - 6.0 * up
	o.hip_y = 4.0 * no + 1.5 * rub
	o.belly = 3.0 * rub * no
	o.lean = -0.010 * no + 0.012 * _to.x * yes - 0.012 * leave
	o.deep = 0.5 * yes
	o.paws.FF.off += Vector2(16, -42) * leave
	_ears = move_toward(_ears, 0.0 if ending else 1.0 if no > 0.45 else 0.5, d / 0.24)          # 中间一定经过半压，不直接跳；洗的时候不再竖起来
	o.flat = _ears
	o.wag = -0.12 * no + 0.14 * yes * sin(t * 3.0)
	# ---- 脸 ----
	var away := Vector2(-_to.x * 14.0, 8.0)
	o.look = away * no + Vector2(4, 12) * meh
	var b := fmod(t, 2.7)
	var blink := ss(0.0, 0.07, b) * (1.0 - ss(0.11, 0.28, b)) * (no + 0.5 * meh) * (1.0 - ss(0.12, 0.2, clean) * (1.0 - ss(2.0, 2.5, _sigh)))
	var shut := maxf(blink, maxf(_face, ss(0.42, 0.49, _sigh) * (1.0 - ss(1.0, 1.2, _sigh))))
	o.face.open = lerpf(1.0, 0.80, meh) * (1.0 + 0.12 * no) * (1.0 - shut)
	o.face.worry = 0.75 * no + 0.95 * meh + 0.3 * _face
	o.face.slack = 0.35 * meh
	o.face.puff = 0.7 * _face + 0.5 * no + 0.5 * (sigh - up)
	_joy = move_toward(_joy, 1.0 if yes > 0.45 and _face < 0.1 and not ending else 0.0, d / 0.09)
	o.face.joy = _joy
	o.face.blush = 0.55 + 0.4 * yes
	# ---- 脏、湿、泡泡、海绵 ----
	o.wet = _wet * (1.0 if stay_wet else _fade)
	var dirt := []
	var seen := ss(0.0, 0.25, t) if demo else 1.0
	if coat:
		o.mud = _left
		o.leaf = ss(0.55, 0.95, _left[2])                  # 擦到额头，叶子滑下来
	for i in 0 if coat else SPOTS.size():
		dirt.append([SPOTS[i][0], SPOTS[i][1], _left[i] * seen, SPOTS[i][2]])
	var foam := []
	var pop := ss(0.55, 1.0, _fade) if not stay_wet else 1.0
	foam.append([Vector2(492, 95), 62.0 * ss(0.0, 1.0, _foam) * pop, true])
	for q in [[Vector2(225, 540), 42.0, 1.1, false], [Vector2(290, 590), 34.0, 1.45, false], [Vector2(345, 520), 38.0, 2.1, false], [Vector2(250, 640), 36.0, 2.5, false], [Vector2(405, 595), 40.0, 2.9, false], [Vector2(330, 625), 30.0, 3.4, false],
			[Vector2(405, 385), 30.0, 4.3, true], [Vector2(600, 180), 34.0, 6.3, true]]:      # 擦过的地方留一点泡，慢慢消
		var life: float = ss(q[2], q[2] + 0.3, t) * (1.0 - ss(q[2] + 2.6, q[2] + 3.2, t)) if demo else 0.0
		foam.append([q[0], q[1] * life, q[3]])
	var drip := []
	for i in 6:                                                            # 水珠一颗一颗滑下来
		var u := fmod(t / 1.7 + i * 0.37, 1.0)
		drip.append([[Vector2(200, 500), Vector2(365, 540), Vector2(470, 540), Vector2(290, 520), Vector2(410, 170), Vector2(565, 95)][i], 75.0 * u * u, ss(0.0, 0.15, u) * (1.0 - ss(0.8, 1.0, u)) * ss(0.35, 0.7, _wet) * _fade, i > 3])
	o.props = {"dirt": dirt, "drip": drip, "foam": foam, "cloth": [finger + Vector2(0, 4) * rub, ss(0.35, 0.6, t) * (1.0 - ss(8.75, 9.05, t)) if demo else float(down), 0.12 * rub]}
	if ending and _fade <= 0.0:
		o.props = {}

var _stop := false
func stop() -> void:
	_stop = true
	down = false
