class_name LitterAction
extends WalkAction
## 上猫砂盆：走进盆，低头闻一闻 → 前脚左右轮流挖几下，砂往后飞 → 屁股蹲低、尾巴翘高，看着远处很认真 → 用力眯眼、尾巴抖一下，掉下来 → 轻松了
## → 低头闻一下，把砂盖回去 → 走出盆，甩一甩后脚。站着开始，站着结束。
## 蹲 = 借用「坐下」的前半段（sit_down.gd），脚照它的步子踩进去，停在一半，尾巴不放下；站起来就照原路走回去。
##   tidy    = false：好感低时不挖也不盖
##   poop    = false：只是尿尿，没有掉东西
##   own_box = 要不要自己带一个盆（庭院里已经有盆就不用；那时候 near、away 设成要走多远）
##   dropped = 这一刻掉了（庭院用来在盆里加一坨）

const SQUAT := 1.36                     # 坐下的动作走到第几秒
const DIG := 0.42                       # 挖一下几秒
const BOX_X := 470.0                    # 走到了，盆的中间在哪

const RIM := 430.0                      # 盆边离盆中间多远
const PAW_X := {"HN": 318.0, "HF": 455.0, "FN": 610.0, "FF": 805.0}        # 站着时四只脚在哪

var tidy := true
var poop := true
var own_box := true
var near := 1000.0
var away := 1040.0
var dropped := false
var room := 0.45                        # 镜头多留一点地方（试验台用）
var state := "go"                       # go → sniff → dig → down → hold → up → check → cover → out → shake → done
var gone := 0.0                         # 走了多远
var _t := 0.0
var _all := 0.0
var _drop := 99.0                       # 掉下来以后几秒
var _heap := 0.0                        # 盖了多少砂
var _sit := preload("res://cat_actions/sit_down.gd").new()
var _s := 0.0

func _init() -> void:
	super()
	stride = 56.0
	period = 0.52
	duty = 0.58
	high = 1.5

func start() -> void:
	super()
	_sit.body = body
	_sit.start()
	_go("go")

func _go(s: String) -> void:
	state = s
	_t = 0.0

func at_rest() -> bool:
	return state == "done"

func over() -> bool:
	return state == "done"

func _trot(o: Dictionary, d: float, far: float) -> bool:
	stopping = far - gone <= stride / (duty * period) * 0.30 and amp > 0.0 or stopping
	super.apply(o, 0.0, d)
	gone += o.speed * d
	o.bob *= 0.6
	for id in PAW_X:                     # 盆边经过哪只脚，那只脚就抬高跨过去
		var high_up := 0.0
		for side in [-1.0, 1.0]:
			var gap: float = absf(BOX_X + near - gone + side * RIM - PAW_X[id] - o.paws[id].off.x)
			high_up = maxf(high_up, 52.0 * maxf(0.0, 1.0 - gap * gap / 27000.0))
		o.paws[id].off.y = minf(o.paws[id].off.y, -high_up)
	return stopping and super.at_rest()

## 蹲到 s：每一格都照「坐下」的位置，地板也跟着走
func _squat(o: Dictionary, s: float, d: float) -> void:
	_sit.apply(o, s, d)
	_s = s
	gone += o.speed * d
	o.tail = 1.0
	o.happy = 0.0
	o.smile = 0.0
	o.face.open = 1.0
	o.look = Vector2.ZERO

## 前脚左右轮流往后拨；往前伸时抬起来，往后拨时贴着砂
func _paw(o: Dictionary, n: int) -> void:
	var i := int(_t / DIG)
	if i >= n:
		return
	var u := fmod(_t / DIG, 1.0)
	var id := "FN" if i % 2 == 0 else "FF"
	var reach := ss(0.05, 0.40, u) * (1.0 - ss(0.42, 0.75, u)) * 76.0 - 56.0 * ss(0.42, 0.75, u) * (1.0 - ss(0.78, 0.92, u))
	var lift := hump(0.0, 0.42, u) * 36.0 + 13.0 * ss(0.3, 0.42, u) * (1.0 - ss(0.92, 1.0, u))
	o.paws[id].off += Vector2(reach, -lift)
	o.paws[id].turn += 0.35 * hump(0.0, 0.45, u)
	o.chest_y += 8.0 * hump(0.35, 0.8, u)
	o.head_off.y += 9.0 * hump(0.35, 0.8, u)
	o.head_rot += (0.02 if id == "FN" else -0.02) * hump(0.2, 0.9, u)
	o.hip_y -= 3.0 * hump(0.4, 0.8, u)

func _down(o: Dictionary, k: float) -> void:              # 低头看着砂
	o.head_off += Vector2(9, 42) * k
	o.head_rot += 0.09 * k
	o.chest_y += 14.0 * k
	o.look += Vector2(8, 15) * k
	o.face.open = lerpf(o.face.open, 0.92, k)

func apply(o: Dictionary, _time: float, d: float) -> void:
	_t += d
	_all += d
	_drop += d
	dropped = false
	o.sleepy = ss(0.0, 0.2, _all)
	var n := 4 if state == "dig" else 3
	match state:
		"go":
			var here := _trot(o, d, near)
			o.smile = 0.0
			var k := ss(0.0, 0.3, _t)
			o.look = Vector2(12, 8) * k                       # 看着盆走过去
			o.face.worry = 0.35 * k                            # 有点急
			if here:
				_go("sniff")
		"sniff":
			var k := ss(0.0, 0.3, _t)
			_down(o, k * (1.0 if tidy else 1.0 - ss(0.8, 1.1, _t)))
			o.face.sniff = 2.0 * maxf(0.0, sin(_t * 14.0)) * k
			o.head_off += Vector2(7.0 * sin(_t * 4.0), -5.0 * maxf(0.0, sin(_t * 14.0))) * k
			if _t >= 1.1:
				_go("dig" if tidy else "down")
		"dig":
			_down(o, 1.0 - ss(n * DIG, n * DIG + 0.25, _t))
			_paw(o, n)
			if _t >= n * DIG + 0.25:
				_go("down")
				_sit.start()
		"down":
			_squat(o, minf(_t * 1.15, SQUAT), d)
			o.look = Vector2(4, 2) * ss(0.4, 0.8, _t)
			if _t * 1.15 >= SQUAT:
				_go("hold")
		"hold":
			_hold(o, d)
			if _t >= 3.6:
				_go("up")
		"up":
			_squat(o, maxf(SQUAT - _t * 1.35, 0.0), d)
			var glad := 1.0 - ss(0.55, 0.65, _t)
			o.face.joy = glad
			o.face.blush = 0.55 + 0.3 * glad
			if _t * 1.35 >= SQUAT:
				_go("check" if tidy else "out")
				if not tidy:
					super.start()
		"check":
			_down(o, ss(0.0, 0.3, _t))
			o.look = o.look.lerp(Vector2(-16, 14), ss(0.1, 0.25, _t))          # 往后看
			o.head_off.x -= 14.0 * ss(0.0, 0.3, _t)
			o.face.sniff = 2.0 * maxf(0.0, sin(_t * 14.0)) * ss(0.3, 0.5, _t)
			if _t >= 0.95:
				_go("cover")
		"cover":
			var k := 1.0 - ss(n * DIG, n * DIG + 0.25, _t)
			_down(o, k)
			o.look = o.look.lerp(Vector2(-16, 14), k)          # 一直往后看着，盖到看不见为止
			o.head_off.x -= 14.0 * k
			o.head_rot -= 0.05 * k * ss(0.0, 0.2, _t)
			_paw(o, n)
			_heap = maxf(_heap, ss(0.3, n * DIG, _t))
			if _t >= n * DIG + 0.25:
				_go("out")
				super.start()
		"out":
			var here := _trot(o, d, near + away)
			o.look = Vector2(4, 0) * o.amp
			if here:
				_go("shake")
		"shake":                         # 站好，后脚往后抬，抖掉砂
			var k := ss(0.08, 0.25, _t) * (1.0 - ss(0.75, 0.95, _t))
			var w := sin(_t * 48.0) * ss(0.25, 0.32, _t) * (1.0 - ss(0.68, 0.76, _t))
			o.paws.HN.off += Vector2(-44.0 + 22.0 * w, -52.0 + 9.0 * w) * k
			o.paws.HN.turn += 0.30 * k + 0.12 * w * k
			o.hip_y = -3.0 * k
			o.lean = 0.0
			o.wag = 0.10 * w
			o.look = Vector2(-10, 8) * k
			o.head_rot = -0.03 * k
			var glad := ss(0.98, 1.08, _t) * (1.0 - ss(1.75, 1.85, _t))
			o.face.joy = glad
			o.face.blush = 0.55 + 0.35 * glad
			if _t >= 2.0:
				_go("done")
	o.sleepy *= 1.0 - (ss(1.6, 2.0, _t) if state == "shake" else 1.0 if state == "done" else 0.0)
	_show_box(o, n)

func _hold(o: Dictionary, d: float) -> void:
	_squat(o, SQUAT, d)
	var end := 1.0 - ss(3.2, 3.6, _t)
	var strain := ss(0.75, 0.95, _t) * (1.0 - ss(1.80, 1.89, _t))        # 用力：眯眼、鼓脸、身体微微抖
	var fell := 2.05
	if _t >= fell and _t - d < fell:
		dropped = poop
		_drop = 0.0
	var after := ss(2.2, 2.4, _t)
	o.hip_y += 12.0 * ss(0.0, 0.35, _t) * end
	o.look = Vector2(13, -9) * (1.0 - after) * ss(0.1, 0.3, _t)             # 放空，看远处
	o.bob += 7.0 * strain + 1.6 * sin(_t * 60.0) * strain - 4.0 * after * end
	o.head_off += Vector2(1.5 * sin(_t * 55.0) * strain, 7.0 * strain - 5.0 * after * end)
	o.face.open = 1.0 - 0.06 * ss(0.1, 0.3, _t) - 0.94 * strain
	o.face.puff = 0.9 * strain
	o.face.worry = 0.7 * strain
	o.face.blush = 0.55 + 0.45 * strain + 0.3 * after
	o.ears = 0.05 * strain
	o.wag = -0.14 * ss(0.0, 0.4, _t) * end + 0.10 * sin(_t * 46.0) * hump(1.85, 2.45, _t)       # 尾巴翘着，掉下来时抖一下
	o.face.joy = ss(2.45, 2.57, _t)
	o.head_rot -= 0.04 * after * end

func _show_box(o: Dictionary, n: int) -> void:
	if not own_box or state == "done":
		return
	var x := BOX_X + near - gone
	var a := ss(0.0, 0.35, _all) * (1.0 - ss(near + away - 270.0, near + away - 60.0, gone))
	var sand := []
	if state in ["dig", "cover"]:       # 每挖一下，几颗砂往后飞
		for i in n:
			var u := (_t - (i + 0.45) * DIG) / 0.45
			if u > 0.0 and u < 1.0:
				sand.append([i, u])
	if a > 0.0:
		o.shade = lerpf(1.0, ss(180.0, 420.0, absf(x - BOX_X)), a)      # 站在盆里，地上就没有它的影子
	o.props = {"box": [x, a, _heap if poop else 0.0, _drop if poop else 99.0, sand]}
