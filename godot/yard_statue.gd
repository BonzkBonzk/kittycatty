class_name YardStatue
extends CanvasLayer
## 庭院里的木头猫：猫自己走过来坐在你面前、喵一声，头上冒一颗「一起玩」。点了盖上 StatueGame；不理它，过一会儿自己走开，没有惩罚。
## 一天最多来几次、等多久、难度、歌：全部在 statue/statue_rule.gd。经验照 YardGrow.played("statue")，没有金币。
## 只有小猫会来：姿势都照小猫画的，中猫的还没有。睡着、累了、在吃、在躲、你正在忙，都不来。
## 存档 GameSave.d.statue = {date 哪一天, n 那天来了几次, at 上次几时来, won 总共玩完几局}

const FADE := 0.2                # 换画面时淡淡盖一下，几秒
const CHIP := Vector2(96, 42)
const LOVE := -106.0             # 按钮在猫脚底上面多高（庭院的点）
var yard: Node2D
var game: StatueGame
var on := false                  # 从点了「一起玩」到完全退回庭院
var state := ""                  # "" 没有要来  come 走过来  ask 坐着等你
var _t := 0.0
var _next := 0.0                 # 再过几秒可以来
var _want := false               # 正要打开（true）还是正要关掉
var _won := {}                   # 这次玩到的经验，回庭院再冒出来
var _had := 0
var _a := 0.0
var _down := false
var _song := []
var _chip := Node2D.new()
var _cover := ColorRect.new()

func setup(y: Node2D) -> void:
	yard = y
	layer = 5
	_next = randf_range(StatueRule.FIRST.x, StatueRule.FIRST.y)
	_chip.draw.connect(_draw_chip)
	add_child(_chip)
	_cover.color = Color("fff3dc")
	_cover.modulate.a = 0.0
	_cover.set_anchors_preset(Control.PRESET_FULL_RECT)
	_cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cover.z_index = 20
	add_child(_cover)
	get_viewport().size_changed.connect(_edges)

static func log_() -> Dictionary:
	if not GameSave.d.get("statue") is Dictionary:
		GameSave.d.statue = {}
	var l: Dictionary = GameSave.d.statue
	var today := GameSave.day_of(GameSave.now())
	if str(l.get("date", "")) != today:
		l.date = today
		l.n = 0
	return l

# ---------------------------------------------------------------- 来邀请
## 今天还可以来吗
func _today() -> bool:
	var l := log_()
	return int(l.get("n", 0)) < StatueRule.DAY and absi(GameSave.now() - int(l.get("at", 0))) >= StatueRule.GAP

## 它有空、你也没在忙
func _free() -> bool:
	var c: YardCat = yard.cat
	return c.kitten and c.by_clock and not c.hold and not c.playing() and not c.called and yard.errand.calm() and not yard.errand._learning() and yard.errand.visit.idle() \
		and not _petting() and yard.focus == "" and yard.talk.card == "" and yard.talk.toast_t > 5.0 and not _others() and (yard.mail == null or yard.mail.state != "fall")

## 信正开着，或庭院自己的小事件正在演（YardMoment）。信正飘着：猫先不来；已经来了，信就停在半空等
func _others() -> bool:
	return yard.mail != null and yard.mail.on or yard.moment != null and yard.moment.now != ""

func _petting() -> bool:
	return yard.cat.petting() or yard.cat.plan.has("pet") or yard.stroke.far() or yard.focus == "cat"

func live(d: float) -> void:
	_t += d
	match state:
		"":
			if _next > 0.0:
				_next -= d
			elif _free():
				_next = 20.0                                 # 这次来不了，等一下再看
				if _today():
					come()
		"come":
			if _petting():
				return
			if _gone():
				_stop(false)
			elif yard.errand.visit._idle():
				state = "ask"
				_t = 0.0
				yard.cat.trot = 0.0
				yard.cat.plan.assign(["meow"])
				yard.talk.say("%s想跟你玩" % GameSave.cat_name(yard.cat.id))
				yard.music.warm(StatueRule.SONG)
			elif _t > 40.0:                                  # 要绕路的时候走得久
				_stop(true)
		"ask":
			if _petting():                                   # 你先摸它：按钮让开，摸完再等
				_t -= d
			elif _gone():
				_stop(false)
			elif _t > StatueRule.STAY:
				_stop(true)
	_a = move_toward(_a, float(state == "ask" and not _petting() and _t > 0.5), d / 0.2)
	_chip.queue_redraw()

## 你去做别的事了，或它要去吃饭
func _gone() -> bool:
	return _others() or not yard.errand.calm() or yard.cat.busy_eating() or yard.errand.visit.state != ""

## 走过来。false = 画面里没有位子
func come() -> bool:
	var c: YardCat = yard.cat
	var seat := _seat()
	if on or state != "" or not c.kitten or seat == Vector2.INF:
		return false
	var l := log_()
	l.n = int(l.get("n", 0)) + 1
	l.at = GameSave.now()
	GameSave.save()
	state = "come"
	_t = 0.0
	c.hold = true
	c.trot = YardVisit.HURRY
	_walk_in(seat)
	c.send(seat, 1.0 if seat.x < yard.look_x else -1.0)
	return true

## 画面里看不到它，就从画面边走进来，不用等它走完整个庭院
func _walk_in(seat: Vector2) -> void:
	var c: YardCat = yard.cat
	if yard.on_screen(c.position, 60.0):
		return
	var side := 1.0 if c.position.x > seat.x else -1.0
	for s: float in [side, -side]:
		for i in 60:
			var p := seat + Vector2(s * (150.0 + 6.0 * i), [0.0, 15.0, -15.0, 40.0, -40.0][i % 5])
			if yard.errand.visit._ok(p) and not yard.on_screen(p, 60.0):
				c.position = p
				c.face = -s
				c.scale = Vector2(-s, 1)
				c.player.play("idle", true)
				return

## 画面中间、靠前面，坐得下的地方。它本来就在附近，就不走太远
func _seat() -> Vector2:
	var c: YardCat = yard.cat
	var best := Vector2.INF
	var least := INF
	for x in range(-100, 101, 20):
		for y in range(600, 781, 15):
			var p := Vector2(yard.look_x + x, y)
			if not yard.errand.visit._ok(p) or yard.errand.on_it(p) or not yard.sees(p.x, -60.0) or p.distance_to(yard.food.spot) < 90.0:
				continue
			var far := absf(x) + absf(y - 700.0) * 0.6 + minf(p.distance_to(c.position), 600.0) * 0.15
			if far < least:
				least = far
				best = p
	return best

## walk = 自己站起来走开；不然别的事已经接手了
func _stop(walk: bool) -> void:
	state = ""
	_down = false
	var c: YardCat = yard.cat
	if yard.errand.visit.state != "" or yard.mover.on:           # 它现在归别人管
		return
	c.hold = false
	c.trot = 0.0
	if walk:
		c._drop()
		c.plan.assign(["up", "stroll", "seat"])

# ---------------------------------------------------------------- 「一起玩」
func _spot() -> Rect2:
	var u: float = yard.talk.unit
	var p: Vector2 = yard.screen(yard.cat.position + Vector2(0, LOVE)) / u
	p.x = clampf(p.x, CHIP.x / 2.0 + 10.0, yard.talk.wide - CHIP.x / 2.0 - 10.0)
	return Rect2(p - CHIP / 2.0 + Vector2(0, 2.0 * sin(yard.clock * 2.4)), CHIP)

func _draw_chip() -> void:
	if _a <= 0.0 or on:
		return
	_chip.scale = Vector2.ONE * yard.talk.unit
	Subtitle.button(_chip, _spot(), "一起玩", _a, _down)

func _input(e: InputEvent) -> void:
	if on or state != "ask" or _a < 0.6 or not (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT):
		return
	var hit := _spot().grow(8.0 if e.pressed else 16.0).has_point(e.position / yard.talk.unit)
	if e.pressed and hit:
		_down = true
		get_viewport().set_input_as_handled()
	elif not e.pressed and _down:
		_down = false
		get_viewport().set_input_as_handled()
		if hit:
			open()

# ---------------------------------------------------------------- 小游戏
func open() -> void:
	if on:
		return
	on = true
	_want = true
	_won = {}
	yard.speed = 0.0
	yard.talk.toast_t = 99.0
	yard.talk.play("open")

## 马上关掉，不淡（测试面板换存档时）
func shut() -> void:
	if state != "":
		_stop(false)
	_a = 0.0
	if on:
		_drop()
		on = false
		_want = false
		_cover.modulate.a = 0.0

func _start() -> void:
	game = StatueGame.new()
	game.home = true
	game.round_ = int(log_().get("won", 0))
	game.light = yard.sky.now
	add_child(game)
	game.finished.connect(_finished)
	game.closed.connect(func() -> void: _want = false)
	yard.music.game = StatueRule.SONG
	_song = []
	yard.music._choose()
	_edges()

## 玩完一局：马上记进存档，回庭院才冒出来
func _finished(_mood: String) -> void:
	if _won.is_empty():
		_had = yard.litter.box()
		_won = {"xp": 0}
	var got := YardGrow.played("statue")
	game.worth = got.xp
	_won.xp += got.xp
	var l := log_()
	l.won = int(l.get("won", 0)) + 1
	GameSave.save()

func _drop() -> void:
	if game != null:
		game.queue_free()
		game = null
		yard.music.dim(1.0, 0.3)
		yard.music.game = ""
		yard.music._choose()
		yard.talk.fit(yard.get_viewport_rect().size)          # 字的精细度（ScoopKit.fine）改回庭院的

func _edges() -> void:
	if game != null:
		var k: float = yard.talk.unit / game.unit
		game.roof = yard.talk.top * k
		game.floor_ = maxf(0.0, yard.talk.low * k)

func _process(d: float) -> void:
	if not on:
		return
	_cover.color = Color("fff3dc") * yard.sky.now.tint
	if (game != null) != _want:                       # 先盖满，再换
		_cover.modulate.a = move_toward(_cover.modulate.a, 1.0, d / FADE)
		if _cover.modulate.a == 1.0:
			if _want:
				_start()
			else:
				_drop()
				_a = 0.0
				_stop(false)
				yard.cat.plan.assign(["wait 2"])
	else:
		_cover.modulate.a = move_toward(_cover.modulate.a, 0.0, d / FADE)
		if not _want and _cover.modulate.a == 0.0:
			on = false
			if not _won.is_empty():
				yard.earned(_won, yard.cat.middle() + Vector2(0, -70), _had)
	_chip.queue_redraw()
	if game != null:
		game.light = yard.sky.now
		var now := game.song_at()
		if now != _song:
			_song = now.duplicate()
			if StatueRule.SONG != "":
				yard.music.dim(now[0], now[1])
