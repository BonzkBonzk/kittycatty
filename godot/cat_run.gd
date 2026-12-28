class_name CatRun
extends CurveCat
## 跑步（小样，还没定版）。小短腿一蹦一蹦：后脚蹬 → 四脚离地、身体伸长 → 前脚着地 → 身体缩起来、后脚跟上。
## 图、线条、头都是站着那只猫（curve_art.gd），这里只管脊椎、四条腿和头怎么动。
##   cyc = 0..1 一步；脚着地时跟地面同速往后走（SPEED），所以不会滑。

const PERIOD := 0.56
const SPEED := 940.0                    # 一步跑多远（猫坐标）
const MID := 0.5

## 每条腿：髋/肩、脚踝、脚底中间（站着时），比近侧早多少，画的时候往左挪多少
const LEG := {
	"HN": {"p": Vector2(170, 560), "a": Vector2(160, 786), "foot": Vector2(157, 861), "early": 0.0, "dx": 0.0},
	"HF": {"p": Vector2(322, 560), "a": Vector2(324, 775), "foot": Vector2(335, 835), "early": 0.11, "dx": -15.0},
	"FN": {"p": Vector2(590, 600), "a": Vector2(572, 797), "foot": Vector2(600, 888), "early": 0.0, "dx": 0.0},
	"FF": {"p": Vector2(748, 600), "a": Vector2(740, 797), "foot": Vector2(765, 872), "early": 0.10, "dx": -20.0}}
const BACK_LEG: Array[float] = [0, 0, 0, 0, 0, 0.0, 0.12, 0.42, 0.85, 1, 1, 1, 1, 1, 1, 1, 1, 0.95, 0.85, 0.7]

## 着地的时间：[脚碰地, 离地]
const HIND := [-0.02, 0.24]
const FORE := [0.50, 0.74]
## 脚在空中的路线：[时间, 离髋/肩多远（前为正）, 离地多高, 脚掌多转几度（正 = 脚底朝后）]
const HIND_AIR := [[0.24, 0, 0, 30], [0.34, -165, 62, 42], [0.46, -165, 112, 30], [0.62, -30, 112, 14], [0.78, 118, 76, -4], [0.90, 182, 34, -10], [0.98, 0, 0, 0]]
const FORE_AIR := [[0.74, 0, 0, 22], [0.84, -112, 56, 46], [0.98, -62, 66, 40], [1.12, 30, 72, 24], [1.26, 126, 92, 4], [1.39, 176, 60, -8], [1.50, 0, 0, 0]]
const HIND_LAND := 158.0
const FORE_LAND := 148.0

## 身体：[时间, 值]
const LIFT := [[0.0, -6], [0.12, -20], [0.24, 14], [0.37, 58], [0.50, 34], [0.62, -26], [0.74, 4], [0.87, 20]]
const PITCH := [[0.0, 3.5], [0.12, 0.5], [0.24, -7.0], [0.37, -4.0], [0.50, 4.5], [0.62, 8.5], [0.74, 7.5], [0.87, 5.5]]     # 度，正 = 头低屁股高
const ARCH := [[0.0, 15.0], [0.12, 9.0], [0.24, -2.0], [0.37, -7.0], [0.50, -3.0], [0.62, 6.0], [0.74, 14.0], [0.87, 18.0]]   # 度，正 = 弓背
const LONG := [[0.0, 0.93], [0.12, 0.96], [0.24, 1.05], [0.37, 1.10], [0.50, 1.06], [0.62, 0.97], [0.74, 0.92], [0.87, 0.90]]

## 尾巴中间的一节一节（站着时的位置），和每节带着哪几个外框点
const TAIL_BONE: Array[Vector2] = [Vector2(142, 403), Vector2(78, 365), Vector2(67, 298), Vector2(101, 248), Vector2(165, 226)]
const TAIL_ON := [[0, 11], [1, 10], [2, 9], [3, 8], [4, 5, 6, 7]]

const JOY: Array[float] = [0.6, 1.0, 0.4, 0.8, 0.5, 1.0]

## 别的身形自己的骨架（BODY 的 run）：髋在哪、脊椎多长、步子多大（中猫 1）、四条腿；没有写 = 中猫的
var rig := {"hip": HIP, "spine": SPINE, "stride": 1.0, "leg": LEG, "tail": TAIL_BONE}
var pose := {}                          # 不是跑步，是动作自己摆的姿势（strike()）；空的 = 跑步
var cyc := 0.0
var amp := 1.0                          # 0 = 跟站着一模一样，1 = 全速跑。起步和停下靠它（cat_actions/run.gd）
var step_x := {}                        # 起步、停下时每只脚的位置由动作决定 [前后, 离地]；空的 = 照跑步的路线
var running := false
var _b := {}                            # 这一格的身体
var _hx := Transform2D()
var _top := 0.0                         # 近侧前腿的线有多少藏在身体里
var up := 0.0                           # 离地多高，给影子用
var foot_y := {}

func _ready() -> void:
	super()
	rig.merge(mine.get("run", {}), true)
	_new.queue_free()
	_new = RunFace.new()
	add_child(_new)
	fwd = 1.0
	rise = 1.0
	running = true
	new_face = {"open": 1.0, "slack": 0.0, "gape": 0.0, "oh": 0.0, "blush": 0.8}

## 绕一圈的平滑曲线，经过每个点
static func key(k: Array, t: float) -> float:
	t = fposmod(t, 1.0)
	var n := k.size()
	for i in n:
		var a: Array = k[i]
		var b: Array = k[(i + 1) % n]
		var t1: float = b[0] + (1.0 if i == n - 1 else 0.0)
		if t >= a[0] and t < t1:
			var pr: Array = k[(i - 1 + n) % n]
			var nx: Array = k[(i + 2) % n]
			var tp: float = pr[0] - (1.0 if i == 0 else 0.0)
			var tn: float = nx[0] + (1.0 if i + 2 >= n else 0.0)
			return _hermite(tp, pr[1], a[0], a[1], t1, b[1], tn, nx[1], t)
	return k[0][1]

static func _hermite(tp: float, vp: float, t0: float, v0: float, t1: float, v1: float, tn: float, vn: float, t: float) -> float:
	var h := t1 - t0
	var m0 := (v1 - vp) / (t1 - tp) * h
	var m1 := (vn - v0) / (tn - t0) * h
	var u := (t - t0) / h
	var u2 := u * u
	var u3 := u2 * u
	return (2 * u3 - 3 * u2 + 1) * v0 + (u3 - 2 * u2 + u) * m0 + (3 * u2 - 2 * u3) * v1 + (u3 - u2) * m1

func _body(c: float) -> Dictionary:
	return {"y": -key(LIFT, c) * amp * rig.stride, "pitch": deg_to_rad(key(PITCH, c)) * amp, "arch": deg_to_rad(key(ARCH, c)) * amp, "long": lerpf(1.0, key(LONG, c), amp)}

func _dir(b: Dictionary, u: float) -> float:
	return b.pitch + b.arch * 2.0 * (clampf(u, 0.0, 1.0) - MID)

## 站着的猫身上一点，脊椎弯了以后在哪里。伸长就变细一点，缩短就变胖一点。
func _flex(b: Dictionary, p: Vector2) -> Vector2:
	var u: float = (p.x - rig.hip.x) / rig.spine
	var at: Vector2 = rig.hip + Vector2(rig.spine * MID + b.get("x", 0.0), b.y)
	var n := 12
	for i in n:
		at += Vector2.from_angle(_dir(b, lerpf(MID, u, (i + 0.5) / n))) * ((u - MID) * rig.spine * b.long / n)
	return at + Vector2(0, (p.y - rig.hip.y) * pow(b.long, -0.6)).rotated(_dir(b, u))

## 脚在哪里：[位置, 脚掌转多少]
func _paw(id: String) -> Array:
	var l: Dictionary = rig.leg[id]
	if not pose.is_empty():              # 从站着的位置算起
		var f: Array = pose.feet[id]
		foot_y[id] = f[1] / rig.stride
		return [l.foot + Vector2(f[0], -f[1]), deg_to_rad(f[2])]
	var way := path(id, cyc)
	way[0] *= rig.stride
	way[1] *= rig.stride
	if step_x.has(id):
		way = [step_x[id][0], step_x[id][1], way[2] * amp, way[3]]
	foot_y[id] = way[1] / rig.stride
	return [Vector2(lerpf(l.foot.x, l.p.x + l.dx, amp) + way[0], l.foot.y - way[1]), deg_to_rad(way[2])]

## 全速跑时，一步的第 cycle 刻脚在哪：[离髋/肩多远, 离地多高, 脚掌转几度, 在地上吗]
static func path(id: String, cycle: float) -> Array:
	var hind := id.begins_with("H")
	var l: Dictionary = LEG[id]
	var st: Array = HIND if hind else FORE
	var land := HIND_LAND if hind else FORE_LAND
	var c: float = fposmod(cycle + l.early - st[0], 1.0) + st[0]
	var x: float
	var y := 0.0
	var turn := 0.0
	if c <= st[1]:
		x = land - SPEED * (c - st[0])
		turn = 30.0 * smoothstep(st[1] - 0.09, st[1], c) if hind else 22.0 * smoothstep(st[1] - 0.09, st[1], c)
	else:
		var k: Array = (HIND_AIR if hind else FORE_AIR).duplicate(true)
		var n := k.size()
		k[0][1] = land - SPEED * (st[1] - st[0])
		k[n - 1][1] = land
		for i in n - 1:
			if c >= k[i][0] and c <= k[i + 1][0]:
				var pr: Array = k[i - 1] if i > 0 else [k[0][0] - 0.1, k[0][1] + SPEED * 0.1, -20.0, k[0][3]]
				var nx: Array = k[i + 2] if i + 2 < n else [k[n - 1][0] + 0.1, land - SPEED * 0.1, 0.0, 0.0]
				var v := []
				for j in [1, 2, 3]:
					v.append(_hermite(pr[0], pr[j], k[i][0], k[i][j], k[i + 1][0], k[i + 1][j], nx[0], nx[j], c))
				x = v[0]
				y = maxf(0.0, v[1])
				turn = v[2]
	return [x, y, turn, c <= st[1]]

## 整条腿从髋/肩一起摆：上段藏在身体里会伸缩，脚掌的形状不变
func _swing(src: Array[Vector2], id: String, wl: Array[float], wp: Array[float]) -> PackedVector2Array:
	var l: Dictionary = rig.leg[id]
	var paw := _paw(id)
	var dx: float = l.dx * amp
	var hip := _flex(_b, l.p + Vector2(dx, 0))
	var ba := _dir(_b, (l.p.x - rig.hip.x) / rig.spine)
	var rest: Vector2 = l.a - l.p
	var ankle: Vector2 = paw[0] - (l.foot - l.a).rotated(paw[1])
	var deep := -INF                     # 踮脚时转到地面以下多少，整只脚就抬高多少，脚底不会被切平
	for i in src.size():
		if wp[i] > 0.9:
			deep = maxf(deep, (ankle + (src[i] - l.a).rotated(paw[1])).y)
	ankle.y -= maxf(0.0, deep - l.foot.y - 1.0)
	var turn := rest.angle_to(ankle - hip)
	var s: float = (ankle - hip).length() / rest.length()
	reach[id] = s
	var o := PackedVector2Array()
	for i in src.size():
		var q: Vector2 = src[i] - l.p
		var a := lerpf(ba, turn, wl[i])
		q.y *= lerpf(1.0, s, wl[i])
		q.x *= lerpf(1.0, clampf(pow(s, -0.35), 1.0, 1.12) * (1.0 + 0.12 * smoothstep(1.0, 1.12, s) if id == "FF" else 1.0), wl[i])
		var at := hip + q.rotated(a)
		var sole: Vector2 = ankle + (src[i] - l.a).rotated(paw[1])
		at = at.lerp(sole, wp[i])
		at = _flex(_b, src[i] + Vector2(dx, 0)).lerp(at, minf(1.0, wl[i] * 2.5))
		o.append(at)
	return o

func _head_xf() -> Transform2D:
	return _hx if running else super()

## 动作自己摆的姿势（扑、趴低…）：身体 {x, y, pitch, arch, long}，四只脚 feet = {腿: [离站着的位置多远, 离地多高, 脚掌转几度]}，
##   head = [移多少, 转多少]，tail = [整条转多少, 每一节再弯多少]，ears = [左, 右]，amp = 0 跟站着一模一样 .. 1
var chase := Vector2.ZERO               # 追东西时往哪看（cat_player.gd 的 watch）

func strike(p: Dictionary) -> void:
	pose = p
	amp = p.amp
	_b = {"x": p.x, "y": p.y, "pitch": deg_to_rad(p.pitch), "arch": deg_to_rad(p.arch), "long": p.long}
	up = maxf(0.0, p.get("up", 0.0))
	_hx = Transform2D(_dir(_b, 1.0) * 0.6 + p.head[1], _flex(_b, NECK) + p.head[0]) * Transform2D(0.0, -NECK)
	ear_l = p.ears[0]
	ear_r = p.ears[1]
	_new.smile = p.get("smile", 0.0)
	if p.get("spin", 0.0) != 0.0:        # 翻跟斗：绕身体中间转，最低的地方一直贴着地
		var c := _flex(_b, Vector2(rig.hip.x + rig.spine * 0.62, rig.hip.y - 40.0))
		var turn := Transform2D(p.spin, c) * Transform2D(0.0, -c)
		var low := -INF
		for q in _hx * PackedVector2Array(art.HEAD_POLY):
			low = maxf(low, (turn * q).y)
		for i in art.BACK_PTS.size():
			low = maxf(low, (turn * _flex(_b, art.BACK_PTS[i])).y)
		for id in rig.leg:
			low = maxf(low, (turn * (rig.leg[id].foot + Vector2(p.feet[id][0], -p.feet[id][1]))).y)
		turn.origin.y += (mine.foot - low) * smoothstep(0.0, 0.35, absf(p.spin))
		transform = transform * turn
	refresh()

## 每一格由外面叫：c = 一步里的位置
func run(c: float) -> void:
	pose = {}
	var step := int(floor(fposmod(c, 6.0)))                 # 六步一轮，每一步的表情不完全一样
	var bt := fposmod(c, 6.0)
	var lid_up := 1.0
	for b in [1.58, 4.60, 4.98]:                           # 落地时眨眼，第二次连眨两下
		var d := absf(bt - b)
		if d < 0.08:                     # 半闭的眼停住会像不爽，所以直接闭上再睁开
			lid_up = 0.0
		elif d < 0.13:
			lid_up = 0.82
	cyc = fposmod(c, 1.0)
	_b = _body(cyc)
	up = maxf(0.0, -_b.y)
	var late := _body(cyc - 0.07)        # 头慢半拍，而且比身体稳
	var at := _flex(_b, NECK)
	at.y = lerpf(at.y, _flex(late, NECK).y, 0.75)
	at.y = lerpf(at.y, NECK.y - 14.0 * rig.stride, 0.25)
	at.x = lerpf(at.x, NECK.x + 14.0 * rig.stride, 0.45)
	_hx = Transform2D((_dir(late, 1.0) * 0.6 - 0.02) * minf(1.0, amp * 2.0), NECK.lerp(at, amp)) * Transform2D(0.0, -NECK)
	# 耳朵、尾巴再慢一点：往上冲时往后贴，落地时往前甩
	var vy := (key(LIFT, cyc - 0.06) - key(LIFT, cyc - 0.14)) / 40.0
	ear_l = (0.5 + 3.0 * vy) * amp * rig.stride
	ear_r = (-0.5 - 2.6 * vy) * amp * rig.stride
	var air := smoothstep(5.0, 50.0, key(LIFT, cyc - 0.03)) * amp
	var joy: float = lerpf(JOY[step], JOY[(step + 1) % 6], smoothstep(0.7, 1.0, fposmod(c, 1.0)))
	_new.smile = lerpf(0.12 + 0.2 * joy, 0.55 + 0.6 * joy, air) * amp
	new_face.open = lerpf(1.0, 1.0 + 0.25 * joy, air) * lerpf(1.0, lid_up, smoothstep(0.5, 0.9, amp))      # 快停下时不眨眼，免得换回平常那只时眼睛一下子睁开
	new_face.blush = lerpf(0.55, lerpf(0.7, 1.0, air * joy), amp)
	_new.sniff = 0.8 * air * (1.0 - joy)
	var glance := smoothstep(2.1, 2.3, bt) * (1.0 - smoothstep(3.7, 3.9, bt))      # 跑几步看你一眼，再看前面
	look = Vector2(10, -4).lerp(Vector2(-10, 3), glance) * amp
	if chase != Vector2.ZERO:            # 追着东西：一直盯着它
		look = look.lerp(Vector2(chase.x * 14.0, chase.y * 12.0), minf(1.0, chase.length() * 2.0))
	refresh()

func _draw() -> void:
	if not running:
		super()
		return
	var back := PackedVector2Array()
	var hn := _swing(art.BACK_PTS, "HN", BACK_LEG, BACK_PAW)
	for i in art.BACK_PTS.size():
		back.append(_flex(_b, art.BACK_PTS[i]) if BACK_LEG[i] == 0.0 else hn[i])
	# 膝盖往前、脚跟往后顶一点，腿缩起来时更明显
	var knee := (0.45 + 0.55 * smoothstep(1.05, 0.75, reach.HN)) * amp * float(rig.stride)
	var fore := ((back[14] + back[15]) * 0.5 - (back[9] + back[10]) * 0.5).normalized()
	back[16] += fore * 9.0 * knee
	back[17] += fore * 24.0 * knee
	back[18] += fore * 20.0 * knee
	var lifted := smoothstep(50.0, 100.0, foot_y.HN)      # 抬在半空时脚跟不再往后顶，不然后面有个小凹口
	back[9] -= fore * 5.0 * knee * (1.0 - lifted)
	back[10] -= fore * 13.0 * knee * (1.0 - lifted)
	var bel := PackedVector2Array()
	for p in art.BELLY_PTS:
		bel.append(_flex(_b, p))
	var chest := PackedVector2Array()
	for p in art.CHEST_PTS:
		chest.append(_flex(_b, p))
	var z: float = rig.stride
	# 肚子的线从大腿前面那条线接下来，后腿抬起来时中间不会空一块
	bel[0] = bel[0].lerp(Vector2(minf(minf(lerpf(back[17].x, back[16].x, smoothstep(60.0, 100.0, foot_y.HN)) - 16.0 * z, bel[0].x), bel[1].x - 24.0 * z), maxf(minf(bel[0].y, back[17].y + 12.0 * z), bel[1].y - 34.0 * z)), amp)
	var w_leg: Array[float] = [0.8, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 0.8]
	var hf := _swing(art.HF_PTS, "HF", w_leg, LEG_PAW)
	var ff := _swing(art.FF_PTS, "FF", w_leg, LEG_PAW)
	var fn := _swing(art.FN_PTS, "FN", w_leg, LEG_PAW)
	# 腿缩进身体时，最上面那点接在腿的方向上，线头才不会打勾
	for leg in [["FN", fn], ["FF", ff], ["HF", hf]]:
		var g: PackedVector2Array = leg[1]
		var tuck := smoothstep(1.0, 0.86, reach[leg[0]])
		var axis: Vector2 = ((g[2] + g[9]) * 0.5 - (g[4] + g[7]) * 0.5).normalized()
		for q in [[2, 1, 0], [9, 10, 11]]:
			g[q[1]] = g[q[1]].lerp(g[q[0]] + axis * 40.0, tuck)
			g[q[2]] = g[q[2]].lerp(g[q[1]] + axis * 42.0, tuck)
		if leg[0] == "FF":               # 腿伸直时，上端多藏一点进胸口，交接处才不会露一个小角
			for q in [0, 11]:
				g[q] += axis * 45.0 * (1.0 - tuck) * amp
			g[11] -= (g[11] - g[0]).normalized() * 18.0 * (1.0 - tuck) * amp
		elif leg[0] == "FN" and art != CurveArt:      # 腿往前伸直时，前面那条线要一直接到胸口
			g[11] += axis * 34.0 * (1.0 - tuck) * amp
		elif leg[0] == "HF" and art != CurveArt:      # 往后蹬时上端露出肚子的线：再往身体里藏
			for q in [0, 11]:
				g[q] += axis * 60.0 * amp
			for q in [1, 10]:
				g[q] += axis * 22.0 * amp
		match leg[0]:
			"FN": fn = g
			"FF": ff = g
			"HF": hf = g
	# 脖子上下两条线跟着头
	var nape: Vector2 = _hx * _nape[0] - back[0]
	var chin: Vector2 = _hx * _chin[0] - chest[4]
	back[0] += nape
	back[1] += nape * 0.45
	chest[4] += chin
	chest[3] += chin * 0.4
	if art != CurveArt:              # 小身体的胸口线短，头一仰，线尾会从下巴旁边露出来
		chest[4] += _hx.basis_xform(Vector2(-22, -34)) * amp

	# 尾巴
	var hang := back[TAIL_I]
	var tl := PackedVector2Array()
	var la := _body(cyc - 0.10)
	if not pose.is_empty():
		la = _b
	var ang: float = _dir(_b, 0.0) * 0.6 + _dir(la, 0.0) * 0.4 + (-0.20 + 0.14 * sin(TAU * (cyc - 0.30))) * amp      # 整条尾巴上下甩
	if not pose.is_empty():
		ang = _dir(_b, 0.0) * 0.5 + pose.tail[0]
	var n: int = art.TAIL_PTS.size()
	tl.resize(n)
	var at: Vector2 = hang + (rig.tail[0] - art.BACK_PTS[TAIL_I]).rotated(ang * 0.6)
	for k in rig.tail.size():           # 一节一节弯，越到尾尖越晚：腾空时松开，落地时卷起来
		var was := ang * 0.6 if k == 0 else ang
		if k > 0:
			at += (rig.tail[k] - rig.tail[k - 1]).rotated(ang)
			ang += (-0.05 + 0.17 * sin(TAU * (cyc - 0.32 - 0.07 * k))) * amp if pose.is_empty() else pose.tail[1] * k * 0.5
		for q in TAIL_ON[k]:
			tl[q] = at + (art.TAIL_PTS[q] - rig.tail[k]).rotated(ang if q in [5, 6] else (was + ang) * 0.5)
	var tc := _smooth(tl)
	_fill(PackedVector2Array([tl[0], tl[0] + Vector2(35, 45), tl[n - 1] + Vector2(55, 5), tl[n - 1]]), fill)
	_fill(tc, fill)
	_strip(tl, art.TAIL, art.TAIL_U, art.TAIL_IN, 0.03, 0.02)

	_limb_draw(hf, "HF", true)
	_limb_draw(ff, "FF", true)

	var trunk := _smooth(back.slice(0, 10))
	trunk.append_array(_smooth(bel))
	trunk.append_array(_smooth(chest).slice(1))
	_fill(trunk, fill)
	if foot_y.HN > 60.0 and back[17].y < bel[0].y - 8.0:                 # 后腿抬起来时，大腿和肚子之间的小空隙
		_fill(Geometry2D.convex_hull(PackedVector2Array([back[16], back[17], back[18], bel[0], bel[1]])).slice(1), fill)
	_strip(bel, art.BELLY, art.BELLY_U, art.BELLY_IN)
	_ease(bel, bel[0].x, -90.0)
	_strip(chest, art.CHEST, art.CHEST_U, art.CHEST_IN, 0.0, 0.15 if art == CurveArt or close_up else 0.4)
	_fill(_smooth(back), fill)
	# 原图在尾巴根那里没有线：借旁边一段毛边补上，两头淡出
	_strip(back.slice(3, 7), art.BACK, [0.20, 0.13, 0.07, 0.01] as Array[float], 16.0, 0.3, 0.3, 0.8)
	_strip(back, art.BACK, art.BACK_U, art.BACK_IN, 0.05, maxf(0.05 + 0.13 * smoothstep(0.98, 0.75, reach.HN), 0.22 * smoothstep(6.0, 26.0, bel[0].y - back[17].y)))
	var meet := _meets(fn, bel)
	_top = meet[1]
	_ease(bel, meet[0], 130.0)
	_limb_draw(fn, "FN", false)
	draw_set_transform_matrix(_hx)
	if close_up and not mine.jaw.is_empty():          # 下巴的软边后面垫一层毛色，草地才不会透出来
		var under := _smooth(PackedVector2Array([Vector2(700, 478)] + mine.jaw + [Vector2(888, 455), Vector2(914, 430)]))
		for i in range(under.size() - 1, -1, -1):
			under.append(under[i] - Vector2(0, 70))
			under[i].y -= _chin_in(under[i].x)
		_fill(under, fill)
		for q in Geometry2D.intersect_polygons(PackedVector2Array(art.HEAD_POLY), PackedVector2Array([Vector2(0, 190), Vector2(1400, 190), Vector2(1400, 900), Vector2(0, 900)])):
			for r in Geometry2D.offset_polygon(q, -7.0):
				_fill(r, fill)
	_head()
	draw_set_transform_matrix(Transform2D.IDENTITY)

## 前腿后面那条线在哪里碰到肚子：[横坐标, 在腿的线上走了多少 0..1]
func _meets(leg: PackedVector2Array, line: PackedVector2Array) -> Array:
	var c := _smooth(line)
	var l := _smooth(leg)
	for k in l.size() / 2:
		for i in c.size() - 1:
			if l[k].x >= c[i].x and l[k].x < c[i + 1].x and l[k].y >= c[i].y:
				return [l[k].x, k / (l.size() - 1.0)]
	return [leg[0].x, 0.0]

## 肚子的影子靠近腿的地方慢慢淡掉（线留着），不然腿边会切出一条硬边
func _ease(line: PackedVector2Array, x: float, w: float) -> void:
	var c := _smooth(line)
	var pts := PackedVector2Array()
	var cs := PackedColorArray()
	var idx := PackedInt32Array()
	for i in c.size():
		var off := (x - c[i].x) * signf(w)
		var a := clampf(1.0 - off / absf(w), 0.0, 1.0) if off >= 0.0 else clampf(1.0 - (-off - 50.0) / 50.0, 0.0, 1.0)
		a = a * a * (3.0 - 2.0 * a)
		var d := (c[mini(i + 2, c.size() - 1)] - c[maxi(i - 2, 0)]).normalized()
		var inw := Vector2(d.y, -d.x)
		for e in [[10.0, 0.0], [24.0, 1.0], [110.0, 1.0], [170.0, 0.0]]:
			pts.append(c[i] + inw * e[0])
			cs.append(Color(fill, a * e[1]))
		if i < c.size() - 1:
			for j in 3:
				var k := i * 4 + j
				idx.append_array([k, k + 1, k + 4, k + 1, k + 5, k + 4])
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), idx, pts, cs)

func _limb_draw(p: PackedVector2Array, id: String, far: bool) -> void:
	var c := _smooth(p)
	if not far:                          # 腿的上端融进身体，不留一条硬边
		var m := p[0].lerp(p[11], 0.5)
		var r := p[0].distance_to(p[11]) * 0.5
		var pts := PackedVector2Array([m])
		var cs := PackedColorArray([fill])
		var idx := PackedInt32Array()
		var a0 := (p[0] - m).angle()
		for i in 25:
			for e in [[0.75, 1.0], [1.45, 0.0]]:
				pts.append(m + Vector2.from_angle(a0 + PI * i / 24.0) * r * e[0])
				cs.append(Color(fill, e[1] * smoothstep(0.0, 0.2, i / 24.0) * smoothstep(1.0, 0.8, i / 24.0)))
			if i < 24:
				var k := 1 + i * 2
				idx.append_array([0, k, k + 2, k, k + 1, k + 3, k, k + 3, k + 2])
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), idx, pts, cs)
	_fill(c, fill * FAR if far else fill)
	_fill(_smooth(p.slice(2, 10)), fill * FAR if far else fill)       # 腿缩短时外框会自己打结，脚掌另外填一次
	if far:                              # 身体的影子：腿的上面最深，跟着腿走
		var cols := PackedColorArray()
		var top := (p[0] + p[11]) * 0.5
		var ax := (p[5] - top)
		for q in c:
			cols.append(Color(SHADE, clampf(0.66 - 0.66 * (q - top).dot(ax) / ax.length_squared(), 0.0, 1.0)))
		if not Geometry2D.triangulate_polygon(c).is_empty():
			draw_polygon(c, cols)
	match id:
		"FN":                            # 藏在身体里的那段线慢慢淡掉，一碰到肚子的线就要是实的，不然像断线
			var tuck := smoothstep(1.0, 0.72, reach.FN)
			var ln := p.duplicate()
			if _top < 0.01:              # 腿往前伸：线从肚子那条线里面开始，接口不会缺一小角
				ln[0] = p[0].move_toward(p[1], -12.0)
			_strip(ln, art.FN, art.FN_U, art.FN_IN, maxf(0.005, _top - 0.02), lerpf(0.10, 0.26, tuck))
		"FF": _strip(p, art.FF, art.FF_U, art.FF_IN)
		"HF": _strip(p, art.HF, art.HF_U, art.HF_IN)

## 蹬地、落地时一小团灰。now = 跑到第几步，ground = 地面高度
static func dust(on: CanvasItem, now: float, ground: float, shift := 0.0) -> void:
	for ev in [[0.24, 60.0], [0.50, 740.0]]:
		var age := fposmod(now - ev[0], 1.0)
		if now < ev[0] or age > 0.42:
			continue
		var g := age / 0.42
		for q in 3:
			var o := Vector2(shift + ev[1] - SPEED * age * 0.55 - [0.0, 24.0, 40.0][q], ground - 6 - [10.0, 26.0, 8.0][q] * (0.4 + g))
			for ring in 5:
				on.draw_circle(o, [17.0, 21.0, 12.0][q] * (0.6 + 0.8 * g) * (1.0 - ring * 0.13), Color("e6c9a6", 0.20 * (1.0 - g)), true, -1.0, true)
