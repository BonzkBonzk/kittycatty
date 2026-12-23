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
	"idle": preload("res://cat_actions/idle.gd"),
	"stretch": preload("res://cat_actions/stretch.gd"),
	"walk": preload("res://cat_actions/walk.gd"),
}
const REST := {"sit": "sit", "stand": "idle"}

var cat: CurveCat
var now := ""
var act: CatAction
var t := 0.0
var queue: Array[String] = []
var speed := 0.0            # floor speed, for the stage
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

func _begin(name: String) -> void:
	now = name
	act = ACTIONS[name].new()
	t = 0.0
	act.start()

func step(d: float) -> void:
	clock += d
	t += d
	if act.loop:
		if not queue.is_empty():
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
	var still: float = 1.0 - o.amp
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
	cat.tail_wag = 0.10 * sin(TAU * clock / 2.6) * still + 0.16 * o.amp * sin(TAU * (o.cyc - 0.15))
	cat.blink = o.lid < 0.05 and o.yawn < 0.01 and fmod(clock, 3.7) > 3.58
	cat.head_rot = o.head_rot
	cat.head_off = o.head_off + Vector2(0, o.bob * 0.7 - 2.0 * cat.breath)
	speed = o.speed
	cat.refresh()
