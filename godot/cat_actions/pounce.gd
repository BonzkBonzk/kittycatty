class_name PounceAction
extends CatAction
## 扑（逗猫棒、纸球、落叶共用）：站着 → 趴低盯着 → 屁股扭 → 往后一缩、扑出去 → 前脚先到，按住 → 看抓到没有 → 站好。
## 全部由跑步那副骨架摆姿势（cat_run.gd 的 strike），从头到尾没有换图，所以每一格都连得上。
##   输入（每一格）：toy = 东西在哪（猫的坐标），go = 可以扑了吗（false = 继续盯着），lost = 东西跑远了，不扑了，站起来
##   开始前决定：end = "hit" 抓到、"miss" 扑空、"flop" 扑空跌一跤（结束时坐着）；quick = 追着跑过来，不扭屁股；high = 往上跳去够
##   输出：pinned = 现在按着东西，grip = 按在哪；landed = 刚落地
## 脚：踩着地就跟地面走，不滑；身体的每个数字慢慢跟上目标（弹簧），所以怎么接都不会跳。

const BACK := 0.17                      # 往后一缩
const FLY := 0.36                       # 离地到前脚着地
const NEAR := 150.0                     # 最近、最远跳多远（猫的坐标）
const FAR := 620.0
const REACH := 118.0                    # 空中前脚伸在身体前面多远
const IDS: Array[String] = ["HN", "HF", "FN", "FF"]

## 姿势：身体、头移多少、头转多少、尾巴 [整条转, 每节弯]
const STAND := {"x": 0.0, "y": 0.0, "pitch": 0.0, "arch": 0.0, "long": 1.0, "hx": 0.0, "hy": 0.0, "hr": 0.0, "t0": 0.0, "t1": 0.0, "ear": 0.0, "amp": 0.0}
const LOW := {"x": -6.0, "y": 30.0, "pitch": 11.0, "arch": -6.0, "long": 1.07, "hx": 12.0, "hy": 34.0, "hr": -0.05, "t0": -0.78, "t1": -0.12, "ear": 0.0, "amp": 1.0}
const TIGHT := {"x": -34.0, "y": 44.0, "pitch": 6.0, "arch": 6.0, "long": 0.95, "hx": 4.0, "hy": 22.0, "hr": -0.02, "t0": -0.75, "t1": -0.12, "ear": 0.3, "amp": 1.0}
const PIN := {"x": 0.0, "y": 34.0, "pitch": 15.0, "arch": 7.0, "long": 0.97, "hx": 6.0, "hy": 22.0, "hr": 0.05, "t0": -0.25, "t1": 0.12, "ear": 0.0, "amp": 1.0}
const PEEK := {"x": -14.0, "y": 22.0, "pitch": 10.0, "arch": 5.0, "long": 0.97, "hx": -6.0, "hy": 24.0, "hr": 0.04, "t0": -0.5, "t1": 0.0, "ear": 0.0, "amp": 1.0}

var end := "hit":
	set(v):
		end = v
		to = "sit" if v == "flop" else "stand"
var quick := false
var high := false
var toy := Vector2(1330, 640)
var go := true
var lost := false
var pinned := false
var landed := false
var grip := Vector2.ZERO
var state := "down"
var far := 420.0                        # 这一跳多远

var _s := 0.0                           # 这一段过了多久
var _c := {}
var _v := {}
var _f := {}                            # 脚：x 离站的位置多远，y 离地，turn，还有正在走的一步
var _root := 0.0
var _to := Vector2.ZERO
var _face := {"open": 1.0, "oh": 0.0, "worry": 0.0, "joy": 0.0, "blush": 0.55, "smile": 0.0}
var _wob := 0.0
var _done := false
var _seed := 0.0
var _hop := 0.0                         # 跳多高

func _init() -> void:
	length = 60.0
	loop = true

func start() -> void:
	_c = STAND.duplicate()
	for k in STAND:
		_v[k] = 0.0
	for id in IDS:
		_f[id] = {"x": 0.0, "y": 0.0, "turn": 0.0, "from": 0.0, "goal": 0.0, "t": -1.0, "take": 0.16, "lift": 14.0}
	_seed = randf() * TAU

func over() -> bool:
	return _done

func at_rest() -> bool:
	return _done

func stop() -> void:
	lost = true

## 被人用力扯走了：按空，愣一下找
func slip() -> void:
	if state == "catch" and pinned:
		pinned = false
		_go_to("huh")

func _go_to(name: String) -> void:
	if name == "roll":
		_at0 = _c.duplicate()
		_was = 0.0
	state = name
	_s = 0.0

## 一只脚走一小步
func _step(id: String, goal: float, take := 0.16, lift := 14.0) -> void:
	var f: Dictionary = _f[id]
	f.from = f.x
	f.goal = goal
	f.t = 0.0
	f.take = take
	f.lift = lift * clampf(absf(goal - f.x) / 24.0, 0.35, 1.0)

func _feet(d: float, moved: float) -> void:
	for id in IDS:
		var f: Dictionary = _f[id]
		if f.t < 0.0:
			f.x -= moved
			continue
		f.t += d
		f.from -= moved
		var u := clampf(f.t / f.take, 0.0, 1.0)
		f.x = lerpf(f.from, f.goal, smoothstep(0.0, 1.0, u))
		f.y = f.lift * sin(PI * u)
		f.turn = 12.0 * sin(PI * u)
		if u >= 1.0:
			f.t = -1.0
			f.y = 0.0

## 每个数字像弹簧一样跟上目标；soft = 多弹
func _toward(goal: Dictionary, d: float, stiff := 170.0, soft := 0.8) -> void:
	var n := maxi(1, int(ceil(d / 0.008)))
	for i in n:
		for k in goal:
			_v[k] += ((goal[k] - _c[k]) * stiff - _v[k] * 2.0 * soft * sqrt(stiff)) * d / n
			_c[k] += _v[k] * d / n

func apply(o: Dictionary, t: float, d: float) -> void:
	for q in puffs:
		q[1] += d
	if _c.is_empty():
		start()
	_s += d
	landed = false
	var moved := 0.0
	var goal := STAND
	var face := {"open": 1.12, "oh": 0.0, "worry": 0.0, "joy": 0.0, "blush": 0.6, "smile": 0.0}
	var watch := 1.0                    # 头和眼睛多跟着东西
	var side := toy - Vector2(800.0 + _c.x, 330.0 + _c.y)
	var aim := Vector2(clampf(side.x / 420.0, -1.0, 1.0), clampf(side.y / 330.0, -1.0, 1.0))
	var extra := {"pitch": 0.0, "y": 0.0, "x": 0.0, "t0": 0.0, "t1": 0.0}
	match state:
		"down":                         # 先看一眼，前脚往前踩两小步，胸口下去，屁股跟着
			goal = LOW
			if _s - d <= 0.0:
				_step("FF", 34.0, 0.18)
			if _s >= 0.14 and _s - d < 0.14:
				_step("FN", 26.0, 0.18)
			if _s >= 0.30 and _s - d < 0.30:
				_step("HF", 14.0, 0.16, 8.0)
			_toward(goal, d, 90.0, 0.9)
			if lost and _s > 0.12:
				_go_to("up")
			elif _s > (0.32 if quick else 0.62):
				_go_to("fire" if quick else "stare")
		"stare":                        # 停着，只有尾巴尖抽一下、耳朵转一转
			_toward(LOW, d, 90.0, 0.9)
			extra.t1 = 0.16 * hump(0.15, 0.40, fmod(_s + 0.1, 0.9)) - 0.12 * hump(0.45, 0.62, fmod(_s + 0.1, 0.9))
			if lost:
				_go_to("up")
			elif go and _s > 0.75:
				_go_to("wiggle")
		"wiggle":                       # 屁股左右晃，越晃越快越小；后脚原地踩；头不动
			_toward(LOW, d, 90.0, 0.9)
			var u := _s / 1.05
			var ph := TAU * (2.2 * u + 1.9 * u * u)
			var a := ss(0.0, 0.12, u) * lerpf(1.0, 0.45, ss(0.35, 1.0, u)) * (1.0 - ss(0.93, 1.0, u))
			extra.rump = Vector2(27.0 * sin(ph), -8.0 + 7.0 * cos(ph * 2.0)) * a
			extra.t0 = 0.22 * sin(ph - 0.9) * a
			extra.t1 = 0.16 * sin(ph - 1.6) * a
			_f.HN.y = 9.0 * maxf(0.0, sin(ph)) * a
			_f.HF.y = 9.0 * maxf(0.0, -sin(ph)) * a
			face.open = 1.24
			if _s >= 1.05:
				_f.HN.y = 0.0
				_f.HF.y = 0.0
				if lost:
					_go_to("up")
				else:
					_go_to("fire")
		"fire":                         # 0.15 秒完全不动，再往后一缩
			_toward(LOW if _s < 0.13 and not quick else TIGHT, d, 420.0, 1.0)
			face.open = 1.28
			if _s >= 0.13 + BACK:
				_launch()
		"fly":
			moved = _fly(d)
			face.open = 1.30
			face.oh = 0.0
			face.smile = 0.9 * ss(0.05, 0.16, _s)
			watch = 1.0
		"catch":
			grip = Vector2(body.run.leg.FF.foot.x + _f.FF.x + 26.0, body.foot - 34.0)
			_toward(PIN, d, 260.0, 0.55)
			watch = 0.0
			_catch(face, extra, d)
		"huh":
			_toward(PEEK, d, 150.0, 0.7)
			watch = 0.0
			_huh(face, extra, d)
		"roll":
			moved = _roll(face, extra, d)
			watch = 0.0
			if state == "sit":         # 滚完那一格就换成坐着的，不多停一格
				_sat(o)
				o.speed = moved / d if d > 0.0 else 0.0
				return
		"sit":
			_sat(o)
			return
		"up":                           # 脚一只一只收回来站好
			var n := 0
			for id in ["FF", "HN", "FN", "HF"]:
				var at := 0.05 + 0.12 * n
				if _s >= at and _s - d < at:
					_step(id, 0.0, 0.17)
				n += 1
			_toward(STAND, d, 130.0, 0.95)
			watch = 1.0 - ss(0.1, 0.5, _s)
			var k := 1.0 - ss(0.2, 0.7, _s)
			for q in face:
				face[q] = lerpf({"open": 1.0, "blush": 0.55}.get(q, 0.0), face[q], k)
			if _s > 0.75:                 # 换回平常那只，呼吸、东张西望慢慢回来
				_c = STAND.duplicate()
				o.busy = 1.0 - ss(0.75, 1.05, _s)
				o.sleepy = o.busy
				_done = _s > 1.05
				return
	if state == "roll" and _s > 0.0:
		o.fwd = 1.0 - extra.turned      # 镜头、影子慢慢移到坐下的位置
		o.rise = o.fwd
	if not state in ["fly", "roll"]:
		_feet(d, 0.0)
	_root = moved
	o.speed = moved / d if d > 0.0 else 0.0
	# ---- 头慢半拍跟着东西 ----
	_to = _to.lerp(aim * watch, 1.0 - exp(-d * 9.0))
	for q in face:
		_face[q] = lerpf(_face[q], face[q], 1.0 - exp(-d * (30.0 if q in ["oh", "smile"] else 16.0)))
	o.look = Vector2(_to.x * 20.0, _to.y * 16.0) + extra.get("look", Vector2.ZERO)
	for q in ["open", "oh", "worry", "joy", "blush"]:
		o.face[q] = _face[q]
	o.face.open *= 1.0 - extra.get("shut", 0.0)
	o.face.wide = extra.get("wide", 0.0)
	o.face.at = Vector2(_to.x * 8.0, _to.y * 9.0) + extra.get("at", Vector2.ZERO)
	o.busy = ss(0.0, 0.15, t)
	o.sleepy = o.busy
	var rump: Vector2 = extra.get("rump", Vector2.ZERO)            # 屁股动、肩膀不动：转一点、缩一点，再移回来
	var span: float = body.get("run", {}).get("spine", 425.0)
	var p := {"amp": clampf(_c.amp, 0.0, 1.0), "x": _c.x + extra.x + rump.x * 0.5, "y": _c.y + extra.y + rump.y * 0.5, "pitch": _c.pitch + extra.pitch - rad_to_deg(rump.y / span), "arch": _c.arch, "long": _c.long - rump.x / span,
		"head": [Vector2(_c.hx + _to.x * 10.0, _c.hy + _to.y * 14.0) + extra.get("head", Vector2.ZERO), _c.hr + 0.10 * _to.y + extra.get("turn", 0.0)],
		"tail": [_c.t0 + extra.t0, _c.t1 + extra.t1], "ears": [_c.ear + extra.get("ear_l", 0.0), -_c.ear + extra.get("ear_r", 0.0)], "smile": _face.smile, "up": maxf(0.0, -_c.y), "spin": extra.get("spin", 0.0), "feet": {}}
	for id in IDS:
		p.feet[id] = [_f[id].x, _f[id].y, _f[id].turn]
	if _c.amp > 0.0 and t > 0.0:
		o.run = {"pose": p}

func _launch() -> void:
	far = clampf(toy.x - 860.0 - 20.0, NEAR, FAR)
	_hop = lerpf(46.0, 92.0, (far - NEAR) / (FAR - NEAR))
	if high:
		_hop = clampf(560.0 - toy.y, 120.0, 330.0)
	_from = _c.duplicate()
	for id in IDS:
		_f[id].t = -1.0
		_f[id].from = _f[id].x
	_gone = 0.0
	_down = {}
	puffs = [[330.0, 0.0, 0.8]]          # 蹬地的一小团灰
	_go_to("fly")

var _from := {}
var _gone := 0.0
var _down := {}
var puffs := []                         # 灰：[在哪, 几秒了, 多大]，画在地上（cat_player.gd）

## 飞：后脚蹬直 → 整只伸长，前脚往前张开 → 前脚先碰地，身体还往前，屁股最后下来
func _fly(d: float) -> float:
	var long: float = FLY * lerpf(0.86, 1.12, (far - NEAR) / (FAR - NEAR)) * (1.25 if high else 1.0)
	var u := _s / long                 # 1 = 前脚着地
	var over_ := 0.34                   # 前脚着地后身体还走多久
	var way := far * (0.90 * _ease_out(clampf(u, 0.0, 1.0)) + 0.10 * ss(1.0, 1.0 + over_, u))
	var moved := way - _gone
	_gone = way
	var arc := 4.0 * clampf(u, 0.0, 1.0) * (1.0 - clampf(u, 0.0, 1.0))
	var keys := [[0.0, _from], [0.28, {"x": 0.0, "y": -74.0, "pitch": -22.0, "arch": -9.0, "long": 1.13, "hx": 10.0, "hy": 8.0, "hr": -0.04, "t0": -0.75, "t1": -0.15, "ear": 0.55, "amp": 1.0}],
		[0.62, {"x": 0.0, "y": -16.0, "pitch": 0.0, "arch": -6.0, "long": 1.13, "hx": 12.0, "hy": 10.0, "hr": 0.0, "t0": -0.45, "t1": -0.05, "ear": 0.35, "amp": 1.0}],
		[1.0, {"x": 0.0, "y": 8.0, "pitch": 17.0, "arch": 2.0, "long": 1.03, "hx": 12.0, "hy": 16.0, "hr": 0.05, "t0": 0.0, "t1": 0.12, "ear": -0.1, "amp": 1.0}],
		[1.0 + over_, {"x": 0.0, "y": 30.0, "pitch": 17.0, "arch": 9.0, "long": 0.95, "hx": 8.0, "hy": 26.0, "hr": 0.05, "t0": -0.05, "t1": 0.15, "ear": -0.25, "amp": 1.0}]]
	for i in keys.size() - 1:
		if u >= keys[i][0]:
			var k := clampf((u - keys[i][0]) / (keys[i + 1][0] - keys[i][0]), 0.0, 1.0)
			for q in _c:
				var was: float = _c[q]
				_c[q] = lerpf(keys[i][1][q], keys[i + 1][1][q], smoothstep(0.0, 1.0, k))
				if d > 0.0 and i == keys.size() - 2:
					_v[q] = (_c[q] - was) / d
	_c.y -= _hop * arc
	for id in IDS:
		var f: Dictionary = _f[id]
		var hind := id.begins_with("H")
		var off := (0.20 if hind else 0.04) + (0.03 if id.ends_with("F") else 0.0)       # 几时离地
		var on := (1.0 + over_ * 0.75 if hind else 1.0) - (0.05 if id.ends_with("F") else 0.0)
		if u < off:
			f.x -= moved
			f.from = f.x
			f.turn = 26.0 * smoothstep(0.0, off, u) if hind else 0.0
		elif u < on:
			var k := (u - off) / (on - off)
			if hind:                   # 拖在后面，再从肚子下面收上来
				f.x = lerpf(lerpf(f.from, -44.0, ss(0.0, 0.25, k)), 26.0, ss(0.45, 1.0, k))
				f.y = (_hop * arc * 0.9 + 30.0 * sin(PI * k)) * (1.0 - ss(0.8, 1.0, k)) 
				f.turn = lerpf(24.0, 0.0, ss(0.4, 0.95, k)) * ss(-0.2, 0.2, k)
			else:                      # 往前上方张开，再一起按下去
				f.x = lerpf(f.from, REACH + (16.0 if id == "FF" else 0.0), ss(0.0, 0.62, k)) - 26.0 * ss(0.75, 1.0, k)
				f.y = _hop * arc + (84.0 if id == "FF" else 62.0) * ss(0.0, 0.16, k) * (1.0 - ss(0.62, 1.0, k))
				f.turn = (28.0 * hump(0.0, 0.4, k) - 20.0 * ss(0.15, 0.55, k)) * (1.0 - ss(0.8, 1.0, k))
		else:
			if end == "hit" and id == "FF":          # 脚一着地就按住了
				pinned = true
				grip = Vector2(body.run.leg.FF.foot.x + f.x + 26.0, body.foot - 34.0)
			if not _down.has(id):
				_down[id] = true
				landed = landed or id == "FN"
				f.y = 0.0
				f.turn = 0.0
			f.x -= moved
	if landed:
		puffs.append([690.0, 0.0, 1.0])
	for q in puffs:
		q[0] -= moved
	if u >= 1.0 + over_ * (1.0 if end != "flop" else 0.35):
		_go_to({"hit": "catch", "miss": "huh", "flop": "roll"}[end])
	return moved

static func _ease_out(u: float) -> float:
	return 1.0 - pow(1.0 - u, 1.5) * (1.0 - 0.25 * u)

## 抓到了：两只前脚按着，低头看、咬两口，抬头得意地看你
func _catch(face: Dictionary, extra: Dictionary, _d: float) -> void:
	pinned = _s < 1.9
	var bite := ss(0.35, 0.5, _s) * (1.0 - ss(1.15, 1.35, _s))
	var proud := ss(1.25, 1.5, _s)
	extra.look = Vector2(8, 14) * (1.0 - proud) + Vector2(-4, -2) * proud
	extra.at = Vector2(6, 12) * (1.0 - proud)
	var in_ := ss(0.0, 0.28, _s)
	extra.head = Vector2(6, 16 + 9.0 * sin(_s * 21.0) * bite) * (1.0 - proud) * in_ + Vector2(-8, -34) * proud
	extra.turn = (0.05 * in_ + 0.07 * sin(_s * 10.5) * bite) * (1.0 - proud) - 0.05 * proud
	extra.wide = 0.55 * bite * (0.5 + 0.5 * sin(_s * 21.0))
	extra.t0 = 0.16 * sin(_s * 9.0) * ss(0.2, 0.5, _s)
	face.open = lerpf(1.2, 1.0, proud)
	face.joy = maxf(0.0, ss(1.35, 1.45, _s))
	face.blush = 0.95
	face.smile = 0.6 * proud
	if _s > 2.3:
		_go_to("up")

## 没抓到：愣住 → 抬起一只脚看看下面 → 左右找
func _huh(face: Dictionary, extra: Dictionary, _d: float) -> void:
	var peek := hump(0.45, 1.05, _s)
	var find := ss(1.05, 1.2, _s) * (1.0 - ss(2.2, 2.4, _s))
	_f.FF.y = 30.0 * peek
	_f.FF.turn = -14.0 * peek
	extra.look = Vector2(6, 15) * ss(0.1, 0.25, _s) * (1.0 - ss(1.0, 1.12, _s)) + Vector2(16.0 * signf(sin((_s - 1.1) * 5.6)), -4) * find
	extra.head = Vector2(0, 14.0 * peek - 22.0 * find) + Vector2(7.0 * sin((_s - 1.2) * 5.6), 0) * find
	extra.turn = 0.10 * peek + 0.05 * sin((_s - 1.2) * 5.6) * find
	extra.ear_l = 0.7 * hump(1.3, 1.5, _s)
	extra.ear_r = -0.7 * hump(1.8, 2.0, _s)
	extra.shut = hump(0.18, 0.34, _s) + hump(1.62, 1.80, _s)
	face.open = 1.25
	face.oh = 0.55 * ss(1.05, 1.2, _s) * (1.0 - ss(2.0, 2.2, _s))
	face.worry = 0.4 * find
	if _s > 2.45 or lost and _s > 0.45 and _s < 1.2:       # 已经在后面了：不找了，马上站好转身
		_go_to("up")

# ---- 扑空跌一跤（小猫） ----
const ROLL := 0.40
const SIT_X := -238.0                   # 坐着的猫，头比站着往后这么多
const SPUN := 3.95                      # 转到这里就换成坐着那只，剩下的一点由坐着的身体晃回来
const DAZED := 4.0

## 前脚按空，屁股翻过头，缩成一团往前滚一圈
func _roll(face: Dictionary, extra: Dictionary, d: float) -> float:
	var u := clampf(_s / ROLL, 0.0, 1.0)
	var k := ss(0.0, 0.25, u)
	var ball := {"x": 0.0, "y": 4.0, "pitch": 13.0, "arch": 13.0, "long": 0.86, "hx": -26.0, "hy": 16.0, "hr": 0.10, "t0": 0.7, "t1": 0.25, "ear": -0.3, "amp": 1.0}
	var open_ := {"x": 0.0, "y": 6.0, "pitch": 0.0, "arch": 10.0, "long": 0.68, "hx": -14.0, "hy": -4.0, "hr": 0.62, "t0": 1.7, "t1": 0.3, "ear": 0.0, "amp": 1.0}
	for q in _c:
		_c[q] = lerpf(lerpf(_at0[q], ball[q], k), open_[q], ss(0.55, 1.0, u))
	for id in IDS:
		var f: Dictionary = _f[id]
		var hind := id.begins_with("H")
		f.x = lerpf(f.x, lerpf(26.0, 105.0, ss(0.5, 1.0, u)) if hind else lerpf(-30.0, -135.0 if id == "FN" else -150.0, ss(0.5, 1.0, u)), k)
		f.y = lerpf(f.y, lerpf(34.0, 60.0, ss(0.5, 1.0, u)) if hind else lerpf(26.0, 44.0, ss(0.5, 1.0, u)), k)
		f.turn = lerpf(f.turn, -40.0 * ss(0.5, 1.0, u) if hind else 55.0 * ss(0.5, 1.0, u), k)
	var turn := u * u * (3.0 - 2.0 * u) * 0.45 + u * 0.55
	extra.spin = SPUN * turn
	extra.turned = turn
	shift = SIT_X * turn
	extra.x = SIT_X * turn
	face.open = 1.3                     # 眼睛瞪大，不知道发生什么事
	face.oh = 0.6
	face.blush = 0.8
	var moved := (430.0 * (turn - _was)) if d > 0.0 else 0.0
	_was = turn
	for q in puffs:
		q[0] -= moved
	if u >= 1.0:
		puffs.append_array([[190.0, 0.0, 1.3], [470.0, 0.0, 1.1]])
		_go_to("sit")
	return moved
var _was := 0.0
var shift := 0.0                        # 影子跟着身体移
var _at0 := {}

## 坐着，晕晕的 → 左右看有没有人看到 → 装没事，舔一下脚
func _sat(o: Dictionary) -> void:
	var r := rest("sit", body)
	for k in r:
		o[k] = r[k]
	o.run = {}
	var u := _s
	var rock := exp(-u * 7.0) * cos(u * 10.0) * (1.0 - ss(0.6, 0.8, u))      # 四脚朝天坐起来，坐过头一点再晃回来
	o.swing = -1.6 * (rock if rock > 0.0 else rock * 0.2)
	var hip: Vector2 = Vector2(240.0, body.foot) - body.lift_at      # 绕屁股着地的那一点摇，坐着的地方不滑
	o.lift = hip - hip.rotated(o.swing)
	var low := 0.0
	for q in [Vector2(-113, -126), Vector2(-96, -56), Vector2(-53, -18), Vector2(-98, -181), Vector2(-45, -243), Vector2(-20, -330), Vector2(0, -400), Vector2(50, -502), Vector2(90, -592)]:      # 屁股圆圆的那几点，最低的贴着地
		low = maxf(low, q.rotated(o.swing).y)
	o.lift.y -= low
	var dizzy := ss(0.0, 0.1, u) * (1.0 - ss(1.0, 1.25, u))
	o.head_off = Vector2(9.0 * sin(u * 9.0), 5.0 * cos(u * 9.0)) * dizzy
	o.head_rot = 0.09 * sin(u * 9.0 + 0.6) * dizzy
	for i in 3 if u > 0.12 else 0:
		var at := fmod(u - 0.12 + 0.3 * i, 0.9)
		if u < 1.15 and at < CatFx.STAR_LIFE:
			o.fx.append(["star", at, i % 2])
	var left := ss(1.30, 1.42, u) * (1.0 - ss(1.80, 1.92, u))
	var right := ss(1.80, 1.92, u) * (1.0 - ss(2.25, 2.40, u))
	o.look = Vector2(-20, -1) * left + Vector2(20, -2) * right
	o.face.at = Vector2(-13, 1) * left + Vector2(9, 0) * right
	o.head_off += Vector2(-7, 3) * left + Vector2(7, 3) * right
	o.head_rot += -0.04 * left + 0.04 * right
	o.ears = 0.03 * hump(1.35, 1.6, u) - 0.03 * hump(1.85, 2.1, u)
	o.sleepy = ss(0.0, 0.01, u) * (1.0 - ss(DAZED - 0.3, DAZED, u))
	o.face.open = (1.28 - 1.28 * ss(0.03, 0.17, u) * (1.0 - ss(0.40, 0.56, u))) if u < 1.2 else 1.25 - 0.25 * ss(2.3, 2.45, u)
	o.face.oh = lerpf(0.6, 0.85, ss(0.40, 0.56, u)) * (1.0 - ss(1.1, 1.25, u))
	o.face.worry = 0.5 * maxf(left, right)
	o.face.blush = 0.55 + 0.45 * ss(1.2, 1.5, u) * (1.0 - ss(3.4, 3.9, u))
	LickPaw.lick(o, u - 2.45, 1.35, 2)
	if u >= DAZED:
		_done = true
