class_name PetAction
extends CatAction
## 被摸（坐着）：头、脸颊、下巴、背、尾巴。不是固定播放的一段：每一帧告诉它手指在哪，猫自己反应。
##   输入：finger = 手指位置（猫的坐标，站姿 cat.png 的像素），seen = 有没有手，down = 手指有没有按着
##         trust  = 有多信任你：0 第一次见、怕生，1 很熟
##         spot  = 摸着哪个部位（part_at 会算；空的 = 照旧，只有头的反应），where = 手指真的在哪里（finger 可以被夹在头旁边，where 不夹）
## 每个部位不一样：脸颊 = 头压过来跟着转；下巴 = 头越抬越高，手停了自己凑过来、睁一只眼看你；背 = 那一段迎上来，到屁股翘起来、尾巴竖直发抖；
## 尾巴 = 先吓一跳、回头看是谁，信任就让尾巴绕着手，不信任就抽走、拍一下地、斜眼看你。
## 头不拖身体（o.hold）：背和胸不跟着头拉长（用户 12-24：「整个猫的身形都变完了」）。
## 身体自己有小动作，不死板：重心慢半拍靠过来、肩膀随着蹭轻轻起伏、呼吸变深。幅度小，体型看起来一样。
## 怕生的猫：手慢慢来、停着不动，胆子（calm）就慢慢变大；手突然冲过来又会缩回去。

const HEAD := Vector2(430, 215)        # 坐着时头的中间（中猫；别的身形看 BODY 的 head）
const TOUCH := 285.0                   # 手指离头中间多近算摸到

var finger := Vector2(900, -200)
var seen := false
var down := false
var trust := 1.0
var spot := ""
var where := Vector2.ZERO

var head := HEAD
var quick := 1.0                       # 小猫蹭得快一点，头也晃得多一点
var calm := 1.0                        # 现在有多放心
var joy := 0.0                         # 有多舒服
var _near := 0.0
var _fear := 0.0
var _watch := 0.0
var _want := 0.0                       # 手停了，想要更多
var _want_t := 99.0
var _pace := 0.0
var _last := Vector2.INF
var _to := Vector2.ZERO                # 手指在头的哪边（慢半拍跟着）
var _off := Vector2.ZERO
var _vel := Vector2.ZERO
var _rot := 0.0
var _rvel := 0.0
var _touch_t := 0.0
var _lean := 0.0                       # 重心
var _shy := false
var _blink := 0.0
var _ears := 0.0
var _w := {"cheek": 0.0, "chin": 0.0, "back": 0.0, "tail": 0.0}      # 现在的反应有多少是哪个部位的
var _at_x := 300.0                     # 背上的手（慢一点点跟着，才像波浪）
var _rise := 0.0                       # 下巴抬多高
var _idle := 0.0                       # 手放着不动多久
var _tail_t := 99.0                    # 摸到尾巴多久了
var _parts := false                    # 有没有用到部位（没用到就完全照旧）
var _open := 1.0
var _was_spot := ""
var _eye := 0.0                        # 睁一只眼
var _shutp := 0.0                      # 舒服到闭上眼（往下弯，不是笑眼）
var _soft := 99.0                       # 软软喵了多久
var _soft_len := 0.8
var _squint := 0.0                     # 眯眼要一下子眯好，停在半闭会像瞪人

func _init() -> void:
	from = "sit"
	to = "sit"
	loop = true
	length = 2.0

func start() -> void:
	head = body.get("head", HEAD)
	quick = lerpf(1.0, body.get("pace", 1.0), 0.8)
	calm = trust

func stop() -> void:
	seen = false
	_want_t = 99.0

## 舒服时软软喵一声：嘴跟着小小张一下。secs = 声音多长
func soft(secs: float) -> void:
	_soft = 0.0
	_soft_len = secs

func at_rest() -> bool:
	return maxf(maxf(_near, _fear), maxf(joy, _want)) < 0.01 and _off.length() < 0.5

## 坐着的猫，f 是哪个部位；没碰到 = ""。mine = CurveCat.mine
const PARTS_BIG := {"tail": Vector2(-230, 480), "paw": Vector2(150, 770), "belly": 180.0, "rump": 60.0}
const PARTS_SMALL := {"tail": Vector2(130, 400), "paw": Vector2(330, 600), "belly": 356.0, "rump": 250.0}
static func part_at(cat: CurveCat, f: Vector2) -> String:
	var at := PARTS_SMALL if cat.mine.size < 0.8 else PARTS_BIG
	if Rect2(at.tail.x - 200, at.tail.y, 200, 400).has_point(f):
		return "tail"
	if not cat.hit(f, 60.0):
		return ""
	var gap: Vector2 = f - cat.mine.head
	if gap.length() < TOUCH * lerpf(1.0, cat.mine.size, 0.6):
		return "chin" if gap.y > 130.0 and absf(gap.x) < 130.0 else "head" if gap.y < 20.0 else "cheek"
	return "paw" if f.y > at.paw.y and f.x > at.paw.x else "belly" if f.x > at.belly else "back"

func _go(v: float, goal: float, up: float, dn: float, d: float) -> float:
	return lerpf(v, goal, 1.0 - exp(-d * (up if goal > v else dn)))

func apply(o: Dictionary, t: float, d: float) -> void:
	t *= quick
	var gap := finger - head
	var close := (1.0 - ss(300.0, 640.0, gap.length())) if seen else 0.0
	var on := spot in ["cheek", "chin", "back", "tail"]
	var touch := seen and down and (gap.length() < TOUCH or on)
	if seen and on:
		close = maxf(close, 0.9)
	if d > 0.0:
		_pace = _go(_pace, finger.distance_to(_last) / d if seen and _last != Vector2.INF else 0.0, 12.0, 5.0, d)
		_last = finger if seen else Vector2.INF
	# ---- 心情 ----
	if close > 0.3:
		if _pace > 1500.0 and not touch:
			calm = maxf(trust, calm - 1.6 * d)
		else:
			calm = minf(1.0, calm + (0.26 if touch else 0.17) * d)
	elif not seen:
		calm = move_toward(calm, trust, 0.08 * d)
	var brave := ss(0.3, 0.75, calm)
	_near = _go(_near, close, 6.0, 3.0, d)
	_fear = _go(_fear, close * (1.0 - brave), 9.0, 2.6, d)
	var was := joy
	joy = _go(joy, ss(0.45, 0.8, calm) if touch else 0.0, 4.5, 6.0, d)
	_squint = move_toward(_squint, 1.0 if joy > (0.55 if _squint < 0.5 else 0.4) else 0.0, d / 0.13)
	if touch and _touch_t == 0.0:
		_shy = calm < 0.92
	_touch_t = _touch_t + d if touch else 0.0
	if not touch and was > 0.5 and _want_t > 3.4:
		_want_t = 0.0
	if touch:
		_want_t = 99.0
	_want_t += d
	_want = _go(_want, 1.0 if _want_t > 0.12 and _want_t < 3.0 else 0.0, 5.0, 3.0, d)
	_watch = _go(_watch, maxf(close, 0.9 * _want), 7.0, 3.0, d)
	# ---- 手在哪边 ----
	var side := Vector2(clampf(gap.x / 200.0, -1.0, 1.0), clampf(gap.y / 200.0, -1.0, 1.0))
	_to = _to.lerp(side if seen else _to, 1.0 - exp(-d * 9.0))
	var low := ss(-0.35, 0.5, _to.y)                    # 摸头顶 0，摸脸颊 1
	var rub := sin(t * 2.7)                             # 手不动时，猫自己也会蹭
	var look := _watch * (1.0 - joy)
	var goal := Vector2(_to.x * 6.0, _to.y * 6.0) * look * (1.0 - _fear)            # 抬头看
	goal += Vector2(-16, 24) * _fear                                                 # 低头、往后缩一点
	goal += Vector2(_to.x * 12.0 + rub * 4.0, lerpf(-5.0, 3.0, low) + 3.0 * cos(t * 5.4)) * joy
	goal += Vector2(3, -6) * _want
	var turn := 0.07 * _to.x * look * (1.0 - _fear) - 0.10 * _fear
	turn += (_to.x * lerpf(0.17, -0.17, low) * quick + 0.04 * rub) * joy + 0.10 * _want
	var press := 180.0 * (1.0 - ss(0.0, 0.16, _touch_t)) if touch else 0.0           # 手放上来，头先被压低一下再顶回去
	var n := maxi(1, int(ceil(d / 0.017)))
	for i in n:                         # 弹簧：有一点点弹性，不会硬邦邦跟着手指
		var h := d / n
		_vel += ((goal - _off) * 95.0 - _vel * 15.0 + Vector2(0, press * 3.0)) * h
		_off += _vel * h
		_rvel += ((turn - _rot) * 95.0 - _rvel * 15.0) * h
		_rot += _rvel * h
	# ---- 哪个部位（spot 空的时候，下面全部是 0）----
	for q in _w:
		_w[q] = _go(_w[q], joy if touch and spot == q else 0.0, 9.0, 4.5, d)
	_idle = _idle + d if touch and _pace < 45.0 else 0.0
	var beg: float = _w.chin * ss(0.45, 0.8, _idle)                       # 手停了：自己往前凑
	_rise = move_toward(_rise, 1.0 if touch and spot == "chin" else 0.0, d / (1.6 if touch else 0.45))
	var up: float = ss(0.0, 1.0, _rise) * _w.chin
	var bump := absf(sin(t * 4.6)) * beg
	_at_x = lerpf(_at_x, where.x, 1.0 - exp(-d * 13.0)) if touch and spot == "back" else _at_x
	var rump: float = _w.back * (1.0 - ss(0.0, 95.0, _at_x - (PARTS_SMALL if body.get("size", 1.0) < 0.8 else PARTS_BIG).rump))
	_tail_t = _tail_t + d if touch and spot == "tail" else (0.0 if spot != "tail" else _tail_t)
	var mine_ok := ss(0.4, 0.6, trust)                                   # 让不让摸尾巴
	var turned: float = _w.tail
	var circle := Vector2(cos(t * 3.4), sin(t * 3.4))
	o.head_off = _off + Vector2(5, -24) * up + Vector2(3, 13) * bump * beg + (Vector2(_to.x * 11.0, 5.0) + circle * Vector2(7, 4)) * _w.cheek \
		+ Vector2(4, -3) * _w.back + Vector2(9, -7) * rump + Vector2(-13, -3) * turned * mine_ok + Vector2(12, -4) * turned * (1.0 - mine_ok)
	o.head_rot = _rot * (1.0 - 0.7 * _w.chin) - 0.15 * up + 0.05 * bump + (-0.09 * _to.x + 0.045 * circle.x) * _w.cheek - 0.05 * rump - 0.07 * turned * mine_ok + 0.05 * turned * (1.0 - mine_ok)
	# ---- 身体 ----
	o.hold = 1.0
	_lean = _go(_lean, (0.020 * _to.x + 0.004 * rub) * joy + 0.007 * _to.x * look * (1.0 - _fear) + 0.008 * _want - 0.018 * _fear, 3.2, 3.2, d)
	o.lean = _lean
	o.chest_y = 7.0 * _fear + (3.0 * sin(t * 2.7 + 0.9) - 2.0) * joy - 3.0 * _want
	o.hip_y = 3.0 * _fear + 1.5 * sin(t * 2.7 - 0.6) * joy
	o.hip_y -= 30.0 * rump
	if _w.back > 0.001:
		o.arch = Vector2(_at_x, (30.0 + 4.0 * sin(t * 2.7)) * _w.back)
	o.belly = 2.0 * joy * sin(t * 2.7)
	o.deep = 0.7 * joy
	o.droop = -0.05 * _want
	# 怕 = 耳朵全压（1），舒服 = 半压（0.5，重画过的中间那张）。不要用 droop 拉：耳朵外侧会变直，头变方
	var scared := _fear > (0.35 if _ears < 0.75 else 0.22)
	_ears = move_toward(_ears, 1.0 if scared else (0.5 if joy > (0.5 if _ears < 0.3 else 0.35) else 0.0), d / 0.2)
	o.flat = _ears
	o.tail = 0.0
	o.fluff = 0.35 * rump
	o.wag = 0.20 * joy * sin(t * 2.9) + 0.13 * _want * sin(t * 5.0) - 0.16 * _fear
	o.wag = o.wag * (1.0 - rump) * (1.0 - turned) + (0.42 + 0.045 * sin(t * 34.0)) * rump          # 竖直、发抖
	var tug := _tail_t - 0.35
	o.wag += turned * mine_ok * (0.34 * sin(t * 2.3) + 0.10 * sin(t * 4.6)) \
		+ turned * (1.0 - mine_ok) * (0.42 * ss(0.0, 0.16, tug) - 0.75 * hump(0.2, 0.46, fmod(maxf(tug, 0.0), 1.5)))
	# ---- 表情 ----
	var busy := maxf(maxf(_near, _want), maxf(joy, _fear))
	o.sleepy = clampf(busy * 1.4, 0.0, 1.0)             # 看着手时不东张西望
	var b := fmod(t, 3.1)
	_blink = ss(0.0, 0.07, b) * (1.0 - ss(0.11, 0.30, b)) * o.sleepy * (1.0 - _fear)
	var jump := ss(0.0, 0.07, _touch_t) * (1.0 - ss(0.7, 0.85, _touch_t)) if touch and _shy else 0.0        # 怕生：第一下碰到，先闭着眼忍一下，发现很舒服才变成眯眯笑
	o.look = Vector2(_to.x * 26.0, _to.y * 18.0) * _watch * (1.0 - joy)
	var startle := hump(0.02, 0.42, _tail_t) if spot == "tail" and touch else 0.0
	_eye = move_toward(_eye, 1.0 if beg > 0.5 or (_want_t > 0.15 and _want_t < 0.75 and _w.chin > 0.05) else 0.0, d / 0.09)
	_shutp = move_toward(_shutp, 1.0 if (_w.chin > 0.3 or (_w.back > 0.4 and rump < 0.4)) and _eye == 0.0 and touch else 0.0, d / 0.12)
	if on or _eye + _shutp + turned > 0.01:
		var back_look := Vector2(-24, 10) * turned
		o.look = o.look * (1.0 - turned) + back_look
	_soft += d
	var mew := hump(0.75, 1.35, _want_t)                # 「再摸一下嘛」
	o.face = {"open": lerpf(1.0, 1.32, maxf(_fear, 0.35 * _want)) * (1.0 - maxf(_blink * (1.0 - _squint), jump)),
		"joy": _squint, "worry": 0.65 * _fear, "slack": mew, "gape": 0.30 * mew, "oh": 0.0, "meow": 0.5 * ss(0.0, 0.1, _soft) * (1.0 - ss(_soft_len * 0.6, _soft_len, _soft)),
		"blush": 0.55 + 0.4 * joy - 0.2 * _fear,
		"at": Vector2(_to.x * 8.0, _to.y * 7.0) * look * (1.0 - _fear) + Vector2(_to.x * 5.0, lerpf(0.0, 4.0, low)) * joy + Vector2(-10, 8) * _fear + Vector2(2, -4) * _want}

	if not _parts and spot == "":
		return
	_parts = true
	if touch:
		_was_spot = spot
	if _was_spot in ["tail", "back"]:                       # 摸完的反应也不一样：摸头脸下巴才会喵着讨，背和尾巴是回头看一眼
		_want_t = 99.0
	var glance: float = turned * mine_ok * ss(1.3, 1.4, fmod(_tail_t, 2.9)) * (1.0 - ss(2.1, 2.2, fmod(_tail_t, 2.9)))      # 被摸尾巴：笑一下，又睁眼回头看看是谁
	var f: Dictionary = o.face
	var cold: float = turned * (1.0 - mine_ok)
	f.joy = minf(f.joy, minf(1.0 - _shutp, minf(1.0 - _eye, 1.0 - ss(0.1, 0.5, cold)))) if startle < 0.05 else 0.0
	f.open = lerpf(f.open * (1.0 - _shutp), 1.0, _eye)
	if _shutp > 0.0 and _shutp < 1.0 and _squint > 0.5 and _eye == 0.0:
		f.open = 0.0                                        # 两种闭眼之间换，不经过半睁（会像瞪人）
	f.wink = -_eye                                          # 左眼还眯着，右眼看你
	f.joy = 0.0 if glance > 0.5 else float(f.joy > 0.5)          # 笑眼直接变睁开，不经过半睁（会像瞪人）
	o.look = o.look.lerp(Vector2(-26, 12), glance)
	o.head_rot -= 0.05 * glance
	f.open = maxf(f.open, 1.28 * startle)
	f.puff = 0.85 * cold                                    # 不给摸尾巴：鼓着脸，斜眼看你
	f.brave = 0.4 * cold
	f.slack = maxf(f.slack, 0.35 * up)
	f.gape = maxf(f.gape, 0.20 * rump * (0.6 + 0.4 * sin(t * 2.7)))
	f.worry = maxf(f.worry, 0.45 * cold)
	f.blush = f.blush + 0.15 * (up + rump)
	f.at += Vector2(3, -9) * up + Vector2(-9, 2) * turned
	o.flat = maxf(o.flat * (1.0 - up), cold)
	o.sleepy = maxf(o.sleepy, clampf(_w.cheek + _w.chin + _w.back + turned, 0.0, 1.0))
	_open = move_toward(_open, f.open, d / 0.055)          # 眼皮再快也有两格
	f.open = _open
