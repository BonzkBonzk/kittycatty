class_name YardMail
extends Node
## 每天的信：慢慢飘下来、飘进信箱、信箱冒叹号，点信箱就打开（post_letter.gd）。
## 接进庭院要的五样看 post/mail_demo.gd：add_child + setup、input、tap、live。
## 金币在打开的那一刻就算好、存好，画面上的邮戳和数字慢一点才到；中途关掉也不会少拿。

const BOX := Vector2(1660, 306)    # 信箱的脚：大树右后，靠围栏，在大树和小店中间。左边有栅栏门和名牌，会盖住
const SLOT := Vector2(0, -70)      # 信飘到这里就进去了
const FALL := 5.0                  # 飘几秒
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
	return yard.near > 0.0 or yard.goal > 0.0 or yard.scoop.state != "" or yard.mover.on or yard.shop.visible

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
			yard.talk.play("tab")
			letter.turn("swap", true)
		"keep":
			yard.talk.play("tab")
			_day(YardGrow.card(), 0)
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
			elif letter.a >= 1.0 and not letter.on_paper(p):
				close()                                        # 点旁边：退出
	return e is InputEventMouse

func _letter_at() -> Vector2:
	var to: Vector2 = yard.screen(BOX + SLOT) / yard.talk.unit
	var from := Vector2(yard.talk.wide * 0.16, -30.0)
	var k := smoothstep(0.0, 1.0, _t) * 0.35 + _t * 0.65
	var swing := sin(_t * 13.0) * 34.0 * (1.0 - smoothstep(0.7, 1.0, _t))
	return from.lerp(to, k) + Vector2(swing, absf(cos(_t * 13.0)) * -10.0 * (1.0 - smoothstep(0.7, 1.0, _t)))

## 点庭院：点到信箱、叹号、飘着的信就打开。p = 画面上的点
func tap(p: Vector2) -> bool:
	if yard.near > 0.0:
		return false
	var at: Vector2 = (p - yard.world.position) / yard.world.scale.x
	var yes: bool = HIT.has_point(at - BOX) and not yard.tree.covers(at)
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
		var k := 1.0 - 0.62 * smoothstep(0.86, 1.0, _t)            # 进信箱的时候变小
		PostArt.put(_air, "letter", _letter_at(), k, cos(_t * 13.0) * 0.26 * (1.0 - smoothstep(0.7, 1.0, _t)), Transform2D.IDENTITY, Color(1, 1, 1, a))
	elif state == "in":
		var p := _say_at()
		var t := ScoopKit.tex("say")
		_air.draw_set_transform(p, 0.0, Vector2(-0.6, 0.6))
		_air.draw_texture_rect(t, Rect2(ScoopKit.at("say"), t.get_size() / ScoopKit.PX), false, Color(1, 1, 1, a))
		_air.draw_set_transform(Vector2.ZERO)
		ScoopKit.text(_air, "！", p + YardTalk.BUBBLE_MID * Vector2(-0.6, 0.6), 25, Color(Color("e0826f"), a), true)
