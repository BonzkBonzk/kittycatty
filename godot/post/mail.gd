class_name YardMail
extends Node
## 每天的信：慢慢飘下来、飘进信箱、信箱冒叹号，点信箱就打开（post_letter.gd）。
## 接进庭院要的五样看 post/mail_demo.gd：add_child + setup、input、tap、live。
## 金币在打开的那一刻就算好、存好，画面上的邮戳和数字慢一点才到；中途关掉也不会少拿。

const BOX := Vector2(1660, 306)    # 信箱的脚：大树右后，靠围栏，在大树和小店中间。左边有栅栏门和名牌，会盖住
const SLOT := Vector2(0, -70)      # 信飘到这里就进去了
const FALL := 6.5                  # 飞几秒：转三个圈，5 秒太赶
const HIT := Rect2(-46, -126, 92, 140)

var yard: Node2D
var letter := PostLetter.new()
var state := ""                    # "" 今天的看过了 / fall 正在飘 / in 在信箱里
var on := false                    # 信开着
var skin := "plain"                # 用哪个信箱
var _air := Node2D.new()           # 飘着的信、叹号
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
	yard.hud.add_child(letter)
	letter.visible = false
	_new_day()

## 今天还没拿信：再飘一封。漏了几天也只有一封
func _new_day() -> void:
	var c := YardGrow.card()
	if c.today:
		state = ""
	elif state == "":
		state = "fall"
		_t = 0.0
		_wait = 1.2
	_dress()

func _dress() -> void:
	var n := "mail_" + skin + ("_in" if state == "in" else "")
	var at := PostArt.at(n)
	_pic.texture = PostArt.tex(n)
	_pic.position = at

## 别的面板、小游戏开着的时候先不飘
func _busy() -> bool:
	return yard.near > 0.0 or yard.goal > 0.0 or yard.scoop.state != "" or yard.mover.on or yard.shop.visible or yard.weeds.on != "" or yard.weeds.ask != ""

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
				if not YardTeach.done().has("mail"):
					yard.talk.say("有一封信飘进来了，点一下信箱看看")
	if not on and state == "" and int(_clock) != int(_clock - d):
		_new_day()                       # 开着过了半夜：新的一天有新的信
	_live_letter(d)
	_air.queue_redraw()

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
const LOOPS: Array[Vector2] = [Vector2(-34, 62), Vector2(20, 71), Vector2(64, 74), Vector2(87, 105), Vector2(84, 152), Vector2(57, 179), Vector2(27, 162), Vector2(40, 131), Vector2(90, 113), Vector2(141, 111),
	Vector2(178, 142), Vector2(178, 188), Vector2(148, 227), Vector2(119, 218), Vector2(127, 183), Vector2(171, 153), Vector2(220, 146), Vector2(270, 145), Vector2(295, 190), Vector2(291, 240),
	Vector2(264, 276), Vector2(230, 274), Vector2(216, 251), Vector2(228, 224), Vector2(266, 211), Vector2(318, 219), Vector2(358, 238), Vector2(374, 252)]
static var _way: Array = []        # [走到这里用了几成时间, 哪里, 信转到哪个角度]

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
	var off := turn - roundf(turn / TAU) * TAU                  # 到信箱的时候刚好是正的
	for q: Array in _way:
		q[0] /= time
		q[2] -= off * q[0]

## 现在飞到哪里：[画面上的点, 转了多少]。信箱不在画面里，圈还是一样圆，只是一路往那边飞
func _flight() -> Array:
	if _way.is_empty():
		_make_way()
	var u := _t + 0.05 * sin(_t * PI) * _t                       # 最后慢一点点进去
	var i := clampi(_way.bsearch_custom(u, func(q: Array, x: float) -> bool: return q[0] < x), 1, _way.size() - 1)
	var a: Array = _way[i - 1]
	var b: Array = _way[i]
	var k := clampf((u - a[0]) / maxf(b[0] - a[0], 0.00001), 0.0, 1.0)
	var to: Vector2 = yard.screen(BOX + SLOT) / yard.talk.unit
	return [(a[1] as Vector2).lerp(b[1], k) + (to - LOOPS[-1]) * smoothstep(0.0, 1.0, u), lerpf(a[2], b[2], k)]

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

func _draw_air() -> void:
	if _busy() and yard.near > 0.3 or yard.scoop.state != "" or yard.mover.on:
		return
	var a: float = 1.0 - clampf(yard.near / 0.3, 0.0, 1.0)
	if state == "fall" and _wait <= 0.0:
		var k := 1.0 - 0.62 * smoothstep(0.93, 1.0, _t)            # 进信箱的时候变小
		var f := _flight()
		var tint: Color = yard.world.modulate * yard.cat.modulate      # 跟庭院一起变暗、跟猫一样亮，晚上才不会像自己在发光
		PostArt.put(_air, "letter", f[0], k, f[1], Transform2D.IDENTITY, Color(minf(tint.r, 1.0), minf(tint.g, 1.0), minf(tint.b, 1.0), a))
	elif state == "in":
		var p := _say_at()
		var t := ScoopKit.tex("say")
		_air.draw_set_transform(p, 0.0, Vector2(-0.6, 0.6))
		_air.draw_texture_rect(t, Rect2(ScoopKit.at("say"), t.get_size() / ScoopKit.PX), false, Color(1, 1, 1, a))
		_air.draw_set_transform(Vector2.ZERO)
		ScoopKit.text(_air, "！", p + YardTalk.BUBBLE_MID * Vector2(-0.6, 0.6), 25, Color(Color("e0826f"), a), true)
