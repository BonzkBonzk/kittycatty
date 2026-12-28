class_name CatPlayer
extends RefCounted
## Plays the independent actions of cat_actions/ on a CurveCat and links them.
##   play("walk")          one action; it starts as soon as the running one is finished
##   play("doze", true)    now, from its own start pose (to look at one action by itself)
## When an action ends and nothing is waiting, the cat rests in the pose the action ended in.
## Adding an action = one new file + one line here. The other actions stay untouched.

const ACTIONS := {
	"sit": preload("res://cat_actions/sit.gd"),
	"doze": preload("res://cat_actions/doze.gd"),
	"stand_up": preload("res://cat_actions/stand_up.gd"),
	"sit_down": preload("res://cat_actions/sit_down.gd"),
	"idle": preload("res://cat_actions/idle.gd"),
	"stretch": preload("res://cat_actions/stretch.gd"),
	"walk": preload("res://cat_actions/walk.gd"),
	"walk_tired": preload("res://cat_actions/walk_tired.gd"),
	"run": preload("res://cat_actions/run.gd"),
	"sleep_curl": preload("res://cat_actions/sleep_curl.gd"),
	"sleep_paws": preload("res://cat_actions/sleep_paws.gd"),
	"sleep_flat": preload("res://cat_actions/sleep_flat.gd"),
	"sleep_side": preload("res://cat_actions/sleep_side.gd"),
	"sleep_belly": preload("res://cat_actions/sleep_belly.gd"),
	"meow": preload("res://cat_actions/meow.gd"),
	"pet": preload("res://cat_actions/pet.gd"),
	"refuse": preload("res://cat_actions/refuse.gd"),
	"eat": preload("res://cat_actions/eat.gd"),
	"eat_hungry": preload("res://cat_actions/eat_hungry.gd"),
	"sniff": preload("res://cat_actions/sniff.gd"),
	"sniff_shy": preload("res://cat_actions/sniff_shy.gd"),
	"hide": preload("res://cat_actions/hide.gd"),
	"back_off": preload("res://cat_actions/back_off.gd"),
	"shake_off": preload("res://cat_actions/shake_off.gd"),
	"wash": preload("res://cat_actions/wash.gd"),
	"held": preload("res://cat_actions/held.gd"),
	"held_stand": preload("res://cat_actions/held_stand.gd"),
	"follow": preload("res://cat_actions/follow.gd"),
	"snack": preload("res://cat_actions/snack.gd"),
	"litter": preload("res://cat_actions/litter.gd"),
	"pounce": preload("res://cat_actions/pounce.gd"),
	"bat": preload("res://cat_actions/bat.gd"),
	"groom": preload("res://cat_actions/groom.gd"),
	"drink": preload("res://cat_actions/drink.gd"),
	"listen": preload("res://cat_actions/listen.gd"),
	"lie_down": preload("res://cat_actions/lie_down.gd"),
	"listen_stand": preload("res://cat_actions/listen_stand.gd"),
	"belly": preload("res://cat_actions/belly.gd"),
}
## the story of the first cat: made and checked for the kitten only
const KITTEN: Array[String] = ["sniff", "sniff_shy", "hide", "back_off", "shake_off", "wash", "litter", "snack", "follow", "pounce", "bat", "groom", "drink", "listen", "listen_stand", "lie_down", "belly"]
const WET := Color(0.955, 0.955, 0.95)        # wet fur is darker
const REST := {"sit": "sit", "stand": "idle", "tired": "sleep_curl"}          # 累到站不住，没人叫它做别的就睡

var cat: CurveCat
var eat: Node2D            # the bowl and the eating body (CatEat.beside(cat)); only stages with a bowl set it
var props: CatProps        # things the action needs (a hand, …); only stages that show them set it
var without: Array[String] = []          # 画好了、但我还没说可以的动作：这里先当作不会
var bare := false          # for the automatic check: only the cat, nothing in front of it and not hiding
var now := ""
var act: CatAction
var t := 0.0
var queue: Array[String] = []
var speed := 0.0            # floor speed, for the stage
## what an awake cat does by itself, on top of every action: [from second, eyes to, head tilt, head shift]. Eyes go first, the head follows.
const LOOK_ROUND := 13.0
const LOOKS := [
	[0.0, Vector2.ZERO, 0.0, Vector2.ZERO],
	[1.1, Vector2(9, -3), 0.025, Vector2(5, -2)],
	[2.9, Vector2(-8, 1), -0.03, Vector2(-5, 1)],
	[4.6, Vector2(-3, -6), -0.055, Vector2(-3, -5)],
	[6.6, Vector2(2, 0), 0.0, Vector2.ZERO],
	[8.3, Vector2(8, 5), 0.06, Vector2(6, 5)],
	[10.2, Vector2(-6, -4), 0.035, Vector2(-2, -3)],
	[11.9, Vector2.ZERO, 0.0, Vector2.ZERO]]
const BLINKS: Array[float] = [1.0, 2.8, 5.4, 5.85, 8.2, 11.8]          # with the looks, once twice in a row
const EARS := [[2.0, -1], [4.75, 1], [4.98, 1], [7.4, -1], [7.62, -1], [9.6, 1]]      # -1 = left, 1 = right
var lively := 1.0           # 0 = no looking round, breathing or tail: exactly the resting pose (to hand over to another cat, main.gd)
var drowsy := 0.0           # 有多累 0 到 1，庭院给的：醒着的动作也垂着眼皮、低着头，偶尔撑不住合一下眼
var _dz := 0.0              # 慢慢跟上 drowsy，换动作时不会跳
const DROWSY_ON: Array[String] = ["sit", "idle", "walk", "stand_up", "sit_down", "meow"]
const DROOP := 6.3          # 几秒合一次眼
## 眼睛和头跟着什么看（猫的坐标；null = 照平常东张西望）。坐、站、走、跑、坐下、站起来都可以；自己会看东西的动作（扑、拍）不受影响
var watch: Variant = null
var _gaze := Vector2.ZERO
var _keen := 0.0
const WATCHING: Array[String] = ["sit", "idle", "walk", "run", "stand_up", "sit_down"]
var clock := 0.0            # breathing, tail, blinking: run on through every action

func _init(c: CurveCat) -> void:
	cat = c
	_begin("sit")

## an action that needs to know something first (how hungry, how full the bowl is) is made outside and handed over
var _made := {}
func play_made(name: String, a: CatAction, at_once := false) -> void:
	_made[name] = a
	play(name, at_once)

func play(name: String, at_once := false) -> void:
	if at_once:
		queue.clear()
		_begin(name)
	else:
		queue.append(name)

## may `name` follow without a jump?
func fits(name: String) -> bool:
	return ACTIONS[name].new().from == act.to

## running, eating and four of the sleeping poses are pictures of the middle cat only (cat_run.gd, cat_sleep.gd, cat_eat.gd); the other bodies sleep curled up. The kitten can eat and be petted too
func can(name: String) -> bool:
	if name in without:
		return false
	if name.begins_with("held"):          # 老猫不提
		return not str(cat.art.resource_path if cat.art else "").contains("curve_art_old")          # 不 preload：庭院没有老猫，不用跟着打包
	if name in KITTEN:
		return cat.mine.bed == "curl_kitten"
	return cat.art == CurveArt or (name == "sleep_curl" and cat.mine.bed != "") or not (name == "run" and not cat.mine.has("run") or (name.begins_with("sleep_") and not cat.mine.get("beds", {}).has(name.trim_prefix("sleep_"))) or (name.begins_with("eat") and cat.mine.eat.is_empty()) or (name == "pet" and cat.mine.ears.is_empty()) or (name == "refuse" and cat.mine.bed != "curl_kitten"))

## dirty all over (with a leaf on its head), or clean. The mud stays on through every action until it is washed off (WashAction)
func dirty(on := true) -> void:
	cat.mud.clear()
	if on:
		cat.mud.resize(CurveCat.MUD.size())
		cat.mud.fill(1.0)
	cat.leaf = float(on)

## the player touches the cat; false = the running action does not care
func poke() -> bool:
	return act.poke()

## on its feet and going somewhere (also half asleep)
func walking() -> bool:
	return act is WalkAction

func _begin(name: String) -> void:
	now = name
	act = _made[name] if _made.has(name) else ACTIONS[name].new()
	_made.erase(name)
	act.body = cat.mine
	if act is WashAction and cat.muddy() > 0.0:
		act.wear(cat.mud)
	t = 0.0
	act.start()

func step(d: float) -> void:
	clock += d
	if act is WalkAction:
		d *= cat.mine.pace         # a kitten trots, an old cat takes its time; the paws still move exactly with the floor
	t += d
	if act.loop:
		if act.over():
			_next()
		elif not queue.is_empty():
			act.stop()
			if act.at_rest():
				_next()
	elif t >= act.length:
		_next()
	var o := CatAction.rest(act.from, cat.mine)
	act.apply(o, t, d)
	var awake: bool = now in DROWSY_ON or now == "doze" and act.get("end") < INF and not act.get("poked")
	_dz = move_toward(_dz, drowsy if awake else 0.0, d * 0.8)
	if watch != null or _keen > 0.001:
		_follow(o, d)
	if _dz > 0.0:
		_sag(o, smoothstep(0.0, 1.0, _dz))
	_show(o)

func _follow(o: Dictionary, d: float) -> void:
	var on: bool = watch != null and now in WATCHING
	_keen = lerpf(_keen, float(on), 1.0 - exp(-d * 10.0))
	if on:
		var side: Vector2 = watch - Vector2(lerpf(560.0, 800.0, o.fwd), 330.0)
		_gaze = _gaze.lerp(Vector2(clampf(side.x / 400.0, -1.0, 1.0), clampf(side.y / 320.0, -1.0, 1.0)), 1.0 - exp(-d * 9.0))
	var g := _gaze * _keen
	o.look = o.look * (1.0 - _keen) + Vector2(g.x * 20.0, g.y * 16.0)
	o.head_off += Vector2(g.x * 9.0, g.y * 12.0)
	o.head_rot += 0.08 * g.y
	o.face.at = o.face.get("at", Vector2.ZERO) + g * 7.0
	o.face.open = lerpf(o.face.open, maxf(o.face.open, 1.12) if o.face.open > 0.9 else o.face.open, _keen)
	if now in ["sit", "idle"]:
		o.sleepy = maxf(o.sleepy, _keen * 0.8)          # 盯着东西就不东张西望

func _sag(o: Dictionary, k: float) -> void:
	var u := fmod(clock, DROOP)
	var nod := smoothstep(3.6, 4.7, u) * (1.0 - smoothstep(5.5, 6.0, u)) * k
	o.face.open = minf(o.face.open, lerpf(1.0, 0.45, k)) * (1.0 - nod)
	o.face.slack = maxf(o.face.slack, 0.6 * k + 0.3 * nod)
	o.face.blush = maxf(o.face.blush, 0.7 * k)
	o.smile *= 1.0 - k
	o.head_off += Vector2(6, 26) * k + Vector2(3, 16) * nod
	o.head_rot += 0.04 * k + 0.04 * nod
	o.chest_y += 7.0 * k
	o.droop += 0.09 * k
	o.sleepy = maxf(o.sleepy, k)

func _next() -> void:
	var name: String = REST[act.to]
	if not queue.is_empty():
		name = queue.pop_front()
		if not fits(name):
			push_error("cat: %s cannot follow %s (it starts in another pose)" % [name, now])
	_begin(name)

var _shade := 1.0           # 地上的影子多浓：站在盆里就没有
func _show(o: Dictionary) -> void:
	_shade = o.get("shade", 1.0)
	var quiet: float = lively * (1.0 - o.get("busy", 0.0))      # an action can ask for quiet
	var still: float = (1.0 - o.amp) * quiet
	cat.fwd = o.fwd
	cat.rise = o.rise
	cat.tail_p = o.tail
	cat.paws = o.paws
	cat.bob = o.bob
	cat.belly = o.belly
	cat.hip_y = o.hip_y
	cat.chest_y = o.chest_y
	cat.lid = o.lid
	cat.yawn = o.yawn
	cat.tear = o.tear
	cat.bow = o.bow
	cat.tail_bow = o.tail_bow
	cat.breath = still * (0.5 - 0.5 * cos(TAU * clock / 2.8))
	cat.tail_wag = 0.10 * sin(TAU * clock / 2.6) * still + 0.16 * o.amp * sin(TAU * (o.cyc - 0.15)) + o.get("wag", 0.0)
	cat.blink = false
	var awake: float = (1.0 - smoothstep(0.05, 0.4, o.lid)) * (1.0 - smoothstep(0.0, 0.2, o.yawn)) * (1.0 - o.sleepy) * quiet      # a sleepy cat does not look around
	var calm: float = awake * (1.0 - o.bow) * lerpf(1.0, 0.5, o.amp)
	var c := fmod(clock, LOOK_ROUND)
	cat.look = _look(c, 1, 0.16) * lerpf(awake, calm, 0.5) + o.look
	cat.shut = _blink(c) * awake * (1.0 - o.happy) * (1.0 - smoothstep(0.0, 0.2, o.bow))
	cat.ear_l = _ear(c, -1) + (o.ears + o.droop) / 0.17      # ears: + = both go back; droop: + = both sink to the sides
	cat.ear_r = _ear(c, 1) - (o.ears - o.droop) / 0.17
	cat.ear_flat = o.get("flat", 0.0)
	cat.swat = o.get("swat", 0.0)
	cat.arm = o.get("arm", 0.0)
	cat.arms = o.get("arms", {})
	cat.fluff = o.get("fluff", 0.0)
	cat.lean = o.get("lean", 0.0)
	cat.arch = o.get("arch", Vector2.ZERO)
	cat.hang = o.get("hang", 0.0)
	cat.hang_wag = o.get("hang_wag", 0.0)
	cat.body_fat = 1.0 + o.get("fat", 0.0)
	if o.has("mud"):           # being washed: what is left of every patch
		cat.mud.assign(o.mud)
		cat.leaf = minf(cat.leaf, o.get("leaf", 1.0))
	cat.self_modulate = Color.WHITE.lerp(WET, o.get("wet", 0.0)) * Color.WHITE.lerp(CurveCat.DULL, cat.muddy())
	cat.hold = o.get("hold", 0.0)
	cat.new_face = o.face
	cat.new_face.open *= 1.0 - cat.shut
	cat.happy = o.happy
	cat.smile = o.smile
	cat.big = o.big
	cat.eyes = o.eyes
	cat.mouth = o.mouth
	cat.blush = o.blush
	cat.deep = o.deep
	cat.fx = o.fx
	cat.head_rot = o.head_rot + _look(c - 0.12, 2, 0.5) * calm
	cat.head_off = o.head_off + Vector2(0, o.bob * 0.7 - 2.0 * cat.breath * (1.0 + 2.5 * o.deep)) + _look(c - 0.12, 3, 0.5) * calm
	speed = o.speed * (cat.mine.pace if act is WalkAction else 1.0)
	_lay_down(o.get("lie", []))
	cat.sink(0.0 if bare else o.get("sink", 0.0))
	cat.carry(o.get("lift", Vector2.ZERO), o.get("swing", 0.0))
	cat.refresh()
	_run(o.get("run", {}))
	if eat:
		eat.show_eat(o.get("eat", {}))
	if props and not bare:
		props.show_props(o.get("props", {}))

## the next action is wanted now: a sleeping cat does not finish its nap first
func hurry() -> void:
	if act is LieAction:
		act.hurry()

## the cat goes away: so does everything drawn in its place
func clear() -> void:
	for n in [_runner, _bed, eat, props]:
		if n:
			n.queue_free()

## for the camera: [middle, how much must fit] of the cat as it is now, in the cat's own coordinates
func view() -> Vector2:
	var more := _reach_out()
	var sit_x: float = -385.0 + (cat.art.HEAD_SIT_AT.x - CurveArt.HEAD_SIT_AT.x) * 0.5          # the middle of the sitting cat
	var v := Vector2(500.0 + lerpf(sit_x, -65.0 if cat.mine.tail_arc else 0.0, cat.fwd) + (45.0 + 0.5 * more) * cat.bow, 1290.0 + more + 120.0 * cat.bow)
	if act is LieAction:
		v = v.lerp(Vector2(455, 1290) if act.pose in ["lie", "tip", "tummy"] else Vector2(450, 1740) if act.pose == "belly" and not cat.mine.bed else Vector2(455, 1500), act.laid())
	return v

## a body that reaches further in the stretch needs more room (all the time, or the picture would shrink on the way down)
func _reach_out() -> float:
	return maxf(0.0, 274.0 * (cat.mine.reach - 1.0) * cat.mine.size - 1290.0 * (1.0 - cat.mine.size)) + (130.0 if cat.mine.tail_arc else 0.0)

## where the camera must be: [x, y, zoom]. The floor stays where it is on the screen when more of the cat has to fit
## (extra = more room to the side, for a bowl)
func camera(screen: Vector2, ground: float, extra := 0.0) -> Vector3:
	var v := view() + Vector2(0, extra)
	var z := minf(screen.x / v.y, screen.y / 1500.0)
	return Vector3(v.x, ground - 325.0 * minf(screen.x / (1290.0 + _reach_out() + 120.0 * cat.bow + extra), screen.y / 1500.0) / z, z)

## the shadow on the floor: [middle, half width], and how far the cat is above the floor
func shadow() -> Vector3:
	var s := Vector3(lerpf(75.0, 445.0, cat.fwd) + 95.0 * cat.bow, lerpf(370.0, 430.0, cat.fwd) + 90.0 * cat.bow, 0.0)
	if _runner and _runner.visible and cat.art != CurveArt:
		s = Vector3((cat.mine.run.leg.HN.foot.x + cat.mine.run.leg.FF.foot.x) / 2.0, (cat.mine.run.leg.FF.foot.x - cat.mine.run.leg.HN.foot.x) / 2.0 + 100.0, 0.0)
		s.x += act.get("shift") if act.get("shift") else 0.0
	elif cat.art != CurveArt and not cat.report.is_empty():          # another body: from its rump to its far front paw
		var left: float = cat.report.back.reduce(func(m, p): return minf(m, p.x), INF)
		var right: float = cat.report.FF[2].x + 57.0
		s = Vector3((left + right) / 2.0 - 30.0 * (1.0 - cat.fwd), (right - left) / 2.0 + 40.0, 0.0)
	if act is LieAction:
		s = s.lerp(CatSleep.shadow(cat.mine, LieAction.FACE_X, act.pose) if cat.mine.bed else Vector3(480, 660, 0) if act.pose == "belly" else Vector3(520, 500, 0), act.laid())
	if _runner and _runner.visible:
		s.z = clampf(_runner.up / 50.0, 0.0, 1.0)
	return s

func draw_shadow(on: CanvasItem, ground: float) -> void:
	var s := shadow()
	s.y -= 110.0 * s.z
	for k in 8:                         # soft edge
		var pts := PackedVector2Array()
		for i in 48:
			var a := TAU * i / 48.0
			pts.append(Vector2(s.x, ground - 26) + Vector2(cos(a) * (s.y + 55.0 - k * 9.0), sin(a) * (48.0 - k * 4.0) * (1.0 - 0.3 * s.z)))
		on.draw_colored_polygon(pts, Color(0.66, 0.5, 0.42, (0.028 - 0.009 * s.z) * _shade))
	for q in act.get("puffs") if act.get("puffs") else []:
		var g: float = q[1] / 0.42
		for k in 3 if g < 1.0 else 0:
			var at := Vector2(q[0] - [0.0, 34.0, 60.0][k] * (0.6 + g), ground - 6 - [12.0, 30.0, 8.0][k] * (0.4 + g))
			for ring in 5:
				on.draw_circle(at, q[2] * [20.0, 25.0, 14.0][k] * (0.6 + 0.8 * g) * (1.0 - ring * 0.13), Color("e6c9a6", 0.20 * (1.0 - g)), true, -1.0, true)
	if now == "run" and act.amp >= 1.0:
		CatRun.dust(on, act.cyc, ground)

## the running cat is drawn by cat_run.gd; at amp 0 it looks exactly like the standing one
var _runner: CatRun
func _run(r: Dictionary) -> void:
	if _runner == null:
		if r.is_empty():
			return
		_runner = CatRun.new()
		_runner.art = cat.art
		_runner.close_up = cat.close_up
		cat.add_sibling(_runner)
	_runner.visible = not r.is_empty()
	_runner.transform = cat.transform
	if _runner.visible:
		cat.visible = false
		if r.has("pose"):
			_runner.new_face = cat.new_face
			_runner.look = cat.look
			_runner.fx = cat.fx
			_runner.strike(r.pose)
			return
		_runner.amp = r.amp
		_runner.step_x = r.feet
		_runner.chase = _gaze * _keen if watch != null else Vector2.ZERO
		_runner.run(r.cyc)

## lying down = the pictures of cat_sleep.gd in the place of the drawn cat; both show for a moment while one becomes the other
var _bed: CatSleep
func _lay_down(list: Array) -> void:
	var full: bool = list.reduce(func(sum, p): return sum + p.show, 0.0) > 0.97
	cat.visible = not full
	if _bed == null:
		if list.is_empty():
			return
		_bed = CatSleep.new()
		_bed.wear(cat.mine)
		cat.add_sibling(_bed)
	_bed.visible = not list.is_empty()
	_bed.transform = cat.transform
	if _bed.visible:
		_bed.show_list(list)

## who is on the screen now, for the automatic check: the drawn cat, the running one, or a sleeping picture
func shown() -> String:
	if _runner and _runner.visible:
		return "run"
	return "pic" if _bed and _bed.visible else "cat"

## where the running paws are: {leg: [x, how high]}
func run_feet() -> Dictionary:
	return _runner.step_x if shown() == "run" else {}

## where the look is at second c; col = column of LOOKS, take = how long a change takes
func _look(c: float, col: int, take: float) -> Variant:
	var v: Variant = LOOKS[0][col]
	for l in LOOKS:
		v = lerp(v, l[col], smoothstep(0.0, take, c - l[0]))
	return v

## shuts fast, opens slower
func _blink(c: float) -> float:
	var m := 0.0
	for b in BLINKS:
		var u := c - b
		if u > 0.0 and u < 0.30:
			m = maxf(m, smoothstep(0.0, 0.07, u) * (1.0 - smoothstep(0.11, 0.30, u)))
	return m

func _ear(c: float, side: int) -> float:
	var m := 0.0
	for e in EARS:
		var u: float = c - e[0]
		if e[1] == side and u > 0.0 and u < 0.22:
			m += sin(PI * u / 0.22)
	return m
