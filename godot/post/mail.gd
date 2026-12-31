class_name YardMail
extends Node
## 每天的信：慢慢飘下来、飘进信箱、信箱冒叹号，点信箱就打开（post_letter.gd）。
## 庭院（yard.gd）接的四样：add_child + setup、input、tap、测试面板换存档时 refresh。每一格自己动。
## 看完开头故事的新玩家，第二天才有第一封：第一天要学的已经很多。
## 金币在打开的那一刻就算好、存好，画面上的邮戳和数字慢一点才到；中途关掉也不会少拿。

const BOX := Vector2(1660, 306)    # 信箱的脚：大树右后，靠围栏，在大树和小店中间。左边有栅栏门和名牌，会盖住
const SLOT := Vector2(0, -84)      # 信箱口
const FALL := 5.2                  # 飞几秒。以前 8.5，我说「信转太久了 应该再快一点」（12-31）；三个圈照我画的线，没有少
const DIVE := 0.88                  # 最后这么早就飞到信箱口上面，剩下的时间慢慢滑进去
const WAIT := 0.8                  # 风先吹这么久，信才进来
const HIT := Rect2(-46, -126, 92, 140)

var yard: Node2D
var letter := PostLetter.new()
var state := ""                    # "" 今天的看过了 / fall 正在飘 / in 在信箱里
var on := false                    # 信开着
var skin := "plain"                # 用哪个信箱
var _tell := false                 # 第一次：等画面上没有别的字，说一句怎么拿信
var _air := Node2D.new()           # 叹号
var _fly := Node2D.new()           # 飘着的信：在庭院上面、夜色下面，雾和月光才照得到它
var _wind := YardWind.new()        # 把信吹进来的风：信后面的叶子、风线，庭院的草和树（yard_wind.gd）
var _pic: Sprite2D
var _t := 0.0
var _wait := 0.0
var _clock := 0.0
var _coins := -1.0                 # 邮戳盖下去之前，左上角先停在这个数字
var _press := Vector2.INF
var _next := {}                    # 集满后面还有今天那一格
var _gift := ""                    # 关上信以后摆出来的礼物
var _box: Node2D

func setup(y: Node2D) -> void:
	yard = y
	var k: Dictionary = yard._json("res://art/items/kinds.json")
	yard._sprite("mailbox_s", k.mailbox.at_s, BOX, false, 0.0, yard.shadows, "res://art/items/")
	var at := PostArt.at("mail_" + skin)
	_box = yard._sprite("mail_" + skin, [at.x, at.y], BOX, false, 0.0, yard.stand, PostArt.DIR)
	_pic = _box.get_child(0)
	yard.talk.add_child(_air)
	_air.show_behind_parent = true
	_air.draw.connect(_draw_air)
	yard.add_child(_fly)
	yard.move_child(_fly, yard.sky.get_index())
	yard.add_child(_wind)
	yard.move_child(_wind, _fly.get_index())
	_wind.setup(yard)
	_wind.before = WAIT
	_wind.last = FALL
	_wind.ground = BOX + Vector2(20, 36)            # 信箱脚边的草地，不要落在木箱上
	_wind.way = _ride
	_fly.draw.connect(_draw_fly)
	yard.hud.add_child(letter)
	letter.visible = false
	_new_day()

## 今天还没拿信：再飘一封。漏了几天也只有一封
func _new_day() -> void:
	var c := YardGrow.card()
	if c.today or _too_early():
		state = ""
	elif state == "":
		state = "fall"
		_t = 0.0
		_wait = WAIT
	_dress()

## 第一天（还在字幕教、或今天才学完）先没有信。没看过开头故事的旧存档不用等
func _too_early() -> bool:
	if not GameSave.d.has("story"):
		return false
	if not YardTeach.done().has("cat"):
		GameSave.d.mail_from = YardGrow._today()
	return str(GameSave.d.get("mail_from", "")) == YardGrow._today()

## 存档换了（测试面板）：信照新的存档重新来
func refresh() -> void:
	on = false
	letter.a = 0.0
	letter.visible = false
	state = ""
	_gift = ""
	_next = {}
	_coins = -1.0
	_new_day()

## 庭院停住（拍照、检查）信也停
func _process(d: float) -> void:
	if yard and yard.is_processing():
		live(d)

func _dress() -> void:
	var n := "mail_" + skin + ("_in" if state == "in" else "")
	var at := PostArt.at(n)
	_pic.texture = PostArt.tex(n)
	_pic.position = at

## 别的面板、小游戏开着的时候先不飘
func _busy() -> bool:
	return yard.near > 0.0 or yard.goal > 0.0 or yard.scoop.state != "" or yard.mover.on or yard.shop.visible or yard.weeds.on != "" or yard.weeds.ask != "" or yard.away() or yard.statue.state != "" or yard.errand.busy()

func live(d: float) -> void:
	_clock += d
	if state == "fall" and not _busy():
		if _wait > 0.0:
			_wait -= d
		else:
			_t += d / FALL
			if _t >= 1.0:
				state = "in"
				yard.talk.play("crate")
				_dress()
				_tell = not YardTeach.done().has("mail")
	if _tell and state != "in":
		_tell = false
	elif _tell and not _busy() and yard.talk.toast_t >= 4.0:
		_tell = false
		yard.talk.say("有一封信飘进来了，点一下信箱看看")
	if not on and state == "" and int(_clock) != int(_clock - d):
		_new_day()                       # 开着过了半夜：新的一天有新的信
	_live_letter(d)
	_air.queue_redraw()
	_blow(d)
	_fly.scale = Vector2.ONE * yard.talk.unit
	_fly.queue_redraw()

## 风跟着信走：信停住（别的面板开着）风也停住；信进了信箱，风自己收尾；信在半路被点开，风就停
func _blow(d: float) -> void:
	var s := _wind.t + d
	if state == "fall":
		s = WAIT - _wait if _wait > 0.0 else WAIT + _t * FALL
		if _wind.t < 0.0 and s > 0.0 and _wait > 0.0 and not _hidden():
			_wind.begin()
	elif state == "" and _wind.t >= 0.0 and _wind.t < WAIT + FALL:
		_wind.stop()
	_wind.live(d, s, 0.0 if _hidden() else 1.0 - clampf(yard.near / 0.3, 0.0, 1.0))

func _live_letter(d: float) -> void:
	letter.a = move_toward(letter.a, float(on), d / (0.55 if on else 0.22))
	letter.visible = letter.a > 0.0
	if not letter.visible:
		_coins = -1.0
		return
	letter.scale = Vector2.ONE * yard.talk.unit
	letter.fit(yard.talk.wide, yard.talk.tall, yard.talk.low)
	letter.position.x = letter.shift * yard.talk.unit
	var was := letter.stamping() or letter.page == "full" and letter.t < PostLetter.STAMP
	if letter.a >= 1.0 or not on:
		letter.live(d)
	else:
		letter.live(0.0)
	if was and letter.t >= PostLetter.STAMP and on:
		yard.talk.play("put_wood")
		yard.talk.play("jingle_buy" if letter.page == "full" else "star")
		_coins = -1.0
	if _coins >= 0.0:
		yard.talk.shown = _coins

# ---------------------------------------------------------------- 开、关
func open() -> void:
	if on or yard.near > 0.0 or letter.visible:
		return
	if state == "" and _too_early():
		yard.talk.play("crate")
		yard.talk.say("信箱还是空的，明天再来看看")
		return
	on = true
	if not YardTeach.done().has("mail"):
		YardTeach.done().append("mail")
	yard.talk.pick({})
	yard.talk.toast_t = 99.0
	yard.talk.play("open")
	yard.go_close("shop", BOX + Vector2(0, 78), 2.0)         # "shop" = 有自己的面板，不画「返回」
	letter.who = GameSave.cat_name(yard.cat.id)
	letter.down = ""
	if state == "":                                           # 今天看过了：再看一次
		_day(YardGrow.card(), 0)
		return
	var before := YardGrow.card()
	_coins = float(GameSave.d.coins)
	var got := YardGrow.login()
	if not got.ask.is_empty():                                 # 断了：先问，还没签
		_ask(got.ask)
		return
	_signed(got, before)

func _ask(q: Dictionary) -> void:
	letter.ask = q
	letter.day = q
	letter.cell = YardGrow.card().cell
	letter.can_swap = false
	_coins = -1.0
	letter.turn("ask", letter.a > 0.0)

## 今天的签好了。before = 签之前的卡，missed = 刚才补了几格
func _signed(got: Dictionary, before: Dictionary, missed := 0) -> void:
	state = ""
	_dress()
	if got.week.is_empty():
		_day(YardGrow.card(), got.coins)
		return
	letter.week = got.week
	letter.week.days = GrowTable.LOGIN.size() - (GrowTable.MEND.size() - int(before.mends)) - missed
	letter.day = before
	letter.cell = GrowTable.LOGIN.size()
	_gift = str(got.item.get("id", ""))
	_next = got if missed > 0 else {}                          # 补到集满：旧卡送礼物，今天是新卡第 1 格
	letter.turn("full", letter.a > 0.0)

func _day(card: Dictionary, coins: int) -> void:
	letter.day = card
	letter.cell = card.cell
	letter.got = coins
	letter.can_swap = YardGrow.can_swap().can
	letter.turn("day", letter.a > 0.0)

func close() -> void:
	if not on:
		return
	on = false
	_coins = -1.0
	yard.talk.play("close")
	yard.go_close("")
	yard.talk.refresh()
	if _gift != "":
		yard._bought(_gift)                                    # 跟小店买的一样：镜头停在新东西那里，看它蹦出来
		_gift = ""
	_next = {}

func _do(id: String) -> void:
	match id:
		"x":
			close()
		"swap":
			yard.talk.play("no")
			letter.ask_swap()
		"keep":
			yard.talk.play("tab")
			letter.warn = false
		"change":
			yard.talk.play("shop_open" if YardGrow.swap() else "no")
			_day(YardGrow.card(), 0)
		"mend":
			var before := YardGrow.card()
			var was := int(GameSave.d.coins)
			var missed := int(letter.ask.missed)
			var got := YardGrow.mend(letter.ask.price)
			if not got.ask.is_empty():                         # 价钱变了、钱不够了：再问一次
				yard.talk.play("no")
				_ask(got.ask)
			elif got.cell > 0:
				_coins = float(was - int(letter.ask.price))
				_signed(got, before, missed)
			else:
				close()
		"again":
			var before := YardGrow.card()
			_coins = float(GameSave.d.coins)
			var got := YardGrow.restart()
			if got.cell > 0:
				_signed(got, before)
			else:
				close()
		"take":
			if _next.is_empty():
				close()
			else:
				yard.talk.play("tab")
				_day(YardGrow.card(), _next.coins)
				_next = {}

# ---------------------------------------------------------------- 手指
## 信开着的时候，手指都归它。true = 用掉了
func input(e: InputEvent) -> bool:
	if not on:
		return letter.visible and e is InputEventMouse         # 正在关上
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		var p: Vector2 = e.position / yard.talk.unit
		if e.pressed:
			_press = p
			letter.down = letter.hit(p)
		else:
			var id := letter.down
			letter.down = ""
			if _press == Vector2.INF or p.distance_to(_press) > 14.0:
				id = "none"
			_press = Vector2.INF
			if id == "none":
				pass
			elif id != "":
				_do(id)
			elif letter.a >= 1.0 and not letter.warn and not letter.on_paper(p):
				close()                                        # 点旁边：退出
	return e is InputEventMouse

## 信飞的路线：我在图上画的那条，转三个圈再进信箱（2026-12-29）。点是手机画面上的点
const LOOPS: Array[Vector2] = [Vector2(-34, 82), Vector2(20, 88), Vector2(64, 91), Vector2(86, 114), Vector2(84, 152), Vector2(57, 179), Vector2(27, 162), Vector2(40, 131), Vector2(90, 113), Vector2(141, 111),
	Vector2(178, 142), Vector2(178, 188), Vector2(148, 227), Vector2(119, 218), Vector2(127, 183), Vector2(171, 153), Vector2(220, 146), Vector2(270, 145), Vector2(295, 190), Vector2(291, 240),
	Vector2(264, 276), Vector2(230, 274), Vector2(216, 251), Vector2(228, 224), Vector2(266, 211), Vector2(318, 219), Vector2(352, 224), Vector2(374, 222)]
static var _way: Array = []        # [走到这里用了几成时间, 哪里, 路线转了多少]

## 把路线切细，算好每一点几时到：往下快一点、往上慢一点，像被风托着
static func _make_way() -> void:
	var curve := Curve2D.new()
	for i in LOOPS.size():
		var t := (LOOPS[mini(i + 1, LOOPS.size() - 1)] - LOOPS[maxi(i - 1, 0)]) / 6.0
		curve.add_point(LOOPS[i], -t, t)
	var p := curve.get_baked_points()
	var time := 0.0
	var turn := 0.0
	var old := (p[1] - p[0]).angle()
	for i in p.size():
		if i > 0:
			var v := p[i] - p[i - 1]
			time += v.length() * (1.0 - 0.28 * v.normalized().y)
			turn += angle_difference(old, v.angle())
			old = v.angle()
		_way.append([time, p[i], turn])
	for q: Array in _way:
		q[0] /= time

## 现在飞到哪里：[画面上的点, 路线转了多少]。信箱不在画面里，圈还是一样圆，只是一路往那边飞
func _flight(t := _t) -> Array:
	if _way.is_empty():
		_make_way()
	var u := clampf(t / DIVE, 0.0, 1.0)
	u += 0.012 * sin(u * TAU * 6.0)                              # 飘一下、停一下，不是一样快
	u = lerpf(u, 1.0 - (1.0 - u) * (1.0 - u), smoothstep(0.6, 1.0, u))      # 到信箱前慢下来
	var i := clampi(_way.bsearch_custom(u, func(q: Array, x: float) -> bool: return q[0] < x), 1, _way.size() - 1)
	var a: Array = _way[i - 1]
	var b: Array = _way[i]
	var k := clampf((u - a[0]) / maxf(b[0] - a[0], 0.00001), 0.0, 1.0)
	return [(a[1] as Vector2).lerp(b[1], k) + (_above() - LOOPS[-1]) * smoothstep(0.0, 1.0, u), lerpf(a[2], b[2], k), smoothstep(0.0, 1.0, u)]

## 给风用的同一条路，第 s 秒在哪里。风一格要问一百多次，所以先每 1/30 秒记一点（不算镜头），再加上信箱现在在哪里
static var _marks: Array[Vector3] = []
func _ride(s: float) -> Vector2:
	var to := _above() - LOOPS[-1]
	if _marks.is_empty():
		for i in int(FALL * 30.0) + 2:
			var f := _flight(minf(i / 30.0 / FALL, 1.0))
			var p: Vector2 = f[0] - to * (f[2] as float)
			_marks.append(Vector3(p.x, p.y, f[2]))
	var at := clampf(s * 30.0, 0.0, _marks.size() - 1.001)
	var q := _marks[int(at)].lerp(_marks[int(at) + 1], at - int(at))
	return Vector2(q.x, q.y) + to * q.z

## 信箱口上面一点点，信在这里摆正、变小，再滑进去
func _above() -> Vector2:
	return yard.screen(BOX + SLOT + Vector2(0, -26)) / yard.talk.unit

func _draw_letter(a: float) -> void:
	var f := _flight()
	var world: Color = yard.world.modulate                      # 跟庭院一起变暗，晚上才不会像自己在发光；快进信箱时跟信箱同一个颜色
	var tint: Color = (world * (yard.cat.modulate as Color)).lerp(world, lerpf(0.25, 1.0, smoothstep(0.7, 1.0, _t)))
	var col := Color(tint, a)
	var calm := 1.0 - smoothstep(0.74, DIVE, _t)                # 快到了：纸慢慢摊平
	var small: float = 0.44 * yard.zoom / yard.talk.unit
	var k := lerpf(1.0, small, smoothstep(0.76, DIVE, _t))
	var s := _t * FALL
	var laps := absf(f[1]) / TAU                                # 转了几圈；一圈里啪地翻过去、啪地翻回来，其他时候都正对着你
	var part := laps - floorf(laps)
	var face := fposmod(PI * (smoothstep(0.24, 0.42, part) + smoothstep(0.70, 0.88, part)), TAU) * calm
	var beat := s * 3.7                                          # 左摇一下、右摇一下，摇到头停一停
	var sway := calm * 0.34 * sin(beat + 0.35 * sin(2.0 * beat))
	var bend := calm * (0.17 + 0.15 * sin(beat * 2.0 - 0.9))     # 一张纸只轻轻弯一点，比摇慢半拍
	var tall := 1.0 + calm * 0.045 * sin(beat * 2.0)
	var in_ := smoothstep(DIVE, 1.0, _t)
	var at: Vector2 = f[0]
	var cut := 1.0
	if in_ > 0.0:
		var slot: Vector2 = yard.screen(BOX + SLOT) / yard.talk.unit
		var half := 19.0 * k
		at = _above().lerp(slot + Vector2(0, -half + 0.5 * half), in_)
		cut = clampf((slot.y - at.y + half) / (2.0 * half), 0.05, 1.0)       # 信箱口以下看不到
	PaperLetter.draw(_fly, at, k, sway, face, bend, tall, col, cut)

func _letter_at() -> Vector2:
	return _flight()[0]

## 点庭院：点到信箱、叹号、飘着的信就打开。p = 画面上的点
func tap(p: Vector2) -> bool:
	if yard.near > 0.0:
		return false
	var at: Vector2 = (p - yard.world.position) / yard.world.scale.x
	var yes: bool = HIT.has_point(at - BOX) and not yard.tree.covers(at)
	if yes and yard.cat.hit(at) and not (state == "in" and at.y < BOX.y - 40.0):
		yes = false                      # 猫挡在前面：点到的是猫；有信的时候，点木箱算信箱
	if state == "in":
		yes = yes or Rect2(_say_at() - Vector2(52, 52), Vector2(58, 54)).has_point(p / yard.talk.unit)
	elif state == "fall" and _wait <= 0.0:
		yes = yes or _letter_at().distance_to(p / yard.talk.unit) < 34.0
	if yes:
		open()
	return yes

# ---------------------------------------------------------------- 飘着的信、叹号
func _say_at() -> Vector2:
	return yard.screen(BOX + Vector2(-16, -112)) / yard.talk.unit + Vector2(0, 2.0 * sin(_clock * 2.4))

func _hidden() -> bool:
	return _busy() and yard.near > 0.3 or yard.scoop.state != "" or yard.mover.on or yard.away() or yard.errand.busy()

func _draw_fly() -> void:
	if state == "fall" and _wait <= 0.0 and not _hidden():
		_draw_letter(1.0 - clampf(yard.near / 0.3, 0.0, 1.0))

func _draw_air() -> void:
	if _hidden():
		return
	var a: float = 1.0 - clampf(yard.near / 0.3, 0.0, 1.0)
	if state == "in":
		var p := _say_at()
		var t := ScoopKit.tex("say")
		_air.draw_set_transform(p, 0.0, Vector2(-0.6, 0.6))
		_air.draw_texture_rect(t, Rect2(ScoopKit.at("say"), t.get_size() / ScoopKit.PX), false, Color(1, 1, 1, a))
		_air.draw_set_transform(Vector2.ZERO)
		ScoopKit.text(_air, "！", p + YardTalk.BUBBLE_MID * Vector2(-0.6, 0.6), 25, Color(Color("e0826f"), a), true)
