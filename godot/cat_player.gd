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
	"meow": preload("res://cat_actions/meow.gd"),
	"pet": preload("res://cat_actions/pet.gd"),
	"refuse": preload("res://cat_actions/refuse.gd"),
	"eat": preload("res://cat_actions/eat.gd"),
	"eat_hungry": preload("res://cat_actions/eat_hungry.gd"),
}
const REST := {"sit": "sit", "stand": "idle"}

var cat: CurveCat
var eat: Node2D            # the bowl and the eating body (CatEat.beside(cat)); only stages with a bowl set it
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
var clock := 0.0            # breathing, tail, blinking: run on through every action

func _init(c: CurveCat) -> void:
	cat = c
	_begin("sit")

func play(name: String, at_once := false) -> void:
	if at_once:
		queue.clear()
		_begin(name)
	else:
		queue.append(name)

## may `name` follow without a jump?
func fits(name: String) -> bool:
	return ACTIONS[name].new().from == act.to

## the player touches the cat; false = the running action does not care
func poke() -> bool:
	return act.poke()

func _begin(name: String) -> void:
	now = name
	act = ACTIONS[name].new()
	t = 0.0
	act.start()

func step(d: float) -> void:
	clock += d
	if now == "walk":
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
	var o := CatAction.rest(act.from)
	act.apply(o, t, d)
	_show(o)

func _next() -> void:
	var name: String = REST[act.to]
	if not queue.is_empty():
		name = queue.pop_front()
		if not fits(name):
			push_error("cat: %s cannot follow %s (it starts in another pose)" % [name, now])
	_begin(name)

func _show(o: Dictionary) -> void:
	var still: float = (1.0 - o.amp) * lively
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
	var awake: float = (1.0 - smoothstep(0.05, 0.4, o.lid)) * (1.0 - smoothstep(0.0, 0.2, o.yawn)) * (1.0 - o.sleepy) * lively      # a sleepy cat does not look around
	var calm: float = awake * (1.0 - o.bow) * lerpf(1.0, 0.5, o.amp)
	var c := fmod(clock, LOOK_ROUND)
	cat.look = _look(c, 1, 0.16) * lerpf(awake, calm, 0.5) + o.look
	cat.shut = _blink(c) * awake * (1.0 - o.happy) * (1.0 - smoothstep(0.0, 0.2, o.bow))
	cat.ear_l = _ear(c, -1) + (o.ears + o.droop) / 0.17      # ears: + = both go back; droop: + = both sink to the sides
	cat.ear_r = _ear(c, 1) - (o.ears - o.droop) / 0.17
	cat.ear_flat = o.get("flat", 0.0)
	cat.swat = o.get("swat", 0.0)
	cat.arm = o.get("arm", 0.0)
	cat.fluff = o.get("fluff", 0.0)
	cat.lean = o.get("lean", 0.0)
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
	speed = o.speed * (cat.mine.pace if now == "walk" else 1.0)
	cat.refresh()
	if eat:
		eat.show_eat(o.get("eat", {}))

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
