class_name YardTalk
extends Node2D
## 庭院上面的字：左上角金币、右上角每只猫一行（名字、正在做什么，YardStatus）、东西旁边的小聊天框、推近以后的牌子和按钮、画面下面一行小字。
## 这里用「点」画：画面宽 = 430 点左右；东西在哪里用 yard.screen() 换过来。字照 GAME_STORY_AND_RULES.md 第二部分。

const CARD := Vector2(236, 112)
var yard: Node2D
var unit := 1.0                  # 1 点 = 几个萤幕像素
var wide := 430.0                # 画面几点宽、几点高
var tall := 932.0
var top := 20.0
var low := 14.0
var card := ""                   # 开着的牌子：推近以后 "bowl" 加食物、"more" 今天吃过了；不推近 "poop" 这一坨是谁的
var picked := {}                 # "poop" 牌子说的是哪一坨
var card_a := 0.0
var shown := 0.0                 # 金币数字，慢慢变
var toast := ""
var toast_t := 99.0
var lesson := ""                 # 字幕教的那一句（YardTeach）：一直留着，做到了才不见；有别的小字时先让开
var _lesson := ""
var _lesson_a := 0.0
var credits := false             # 制作名单开着
var credits_a := 0.0
var sound := false               # 点了小音符：音乐开关、音效大小
var sound_a := 0.0
var clock := 0.0
var status := YardStatus.new()
var _down := ""                  # 手指按着哪个按钮
var _snd: YardSound
var _empty := false              # 饭盆空了
var _has := {"box": false, "lawn": false}      # 盆里、草坪上有没有便便

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	shown = GameSave.d.coins
	refresh()
	if not yard._saved:
		say("这个浏览器存不了进度，关掉会从头来")

func refresh() -> void:
	_empty = CatBowl.empty()
	for w: String in _has:
		_has[w] = GameSave.count(w) > 0 or not GameSave.left(w).is_empty()

## 点了一坨便便：是谁几时拉的。{} = 收起来
func pick(q: Dictionary) -> void:
	if q.is_empty():
		if card == "poop":
			card = ""
		return
	picked = q
	card = "poop"
	card_a = 0.0
	play("open")

func fit(vs: Vector2) -> void:
	unit = minf(vs.x / 430.0, vs.y / 720.0)
	scale = Vector2(unit, unit)
	ScoopKit.fine = maxf(unit, 1.0)
	wide = vs.x / unit
	tall = vs.y / unit
	top = maxf((yard.notch("--sat") + yard.notch("--blur")) * tall, 10.0) + 6.0
	low = maxf(yard.notch("--sab") * tall, 10.0)

func play(n: String, pitch := 1.0, far := 1.0) -> void:
	if _snd == null:
		_snd = YardSound.new()
		add_child(_snd)
	_snd.play(n, pitch, far)

## 冒一个字，往上飘一下就不见。at = 庭院的点
var _pops := []
func pop(s: String, at: Vector2) -> void:
	_pops.append([s, at, 0.0])

func _draw_pops() -> void:
	for q: Array in _pops:
		var a := 1.0 - smoothstep(0.55, 0.9, q[2])
		var size := 1.0 + 0.35 * sin(PI * minf(q[2] / 0.22, 1.0))
		draw_set_transform(yard.screen(q[1]) / unit + Vector2(0, -16.0 * smoothstep(0.0, 0.5, q[2])), 0.0, Vector2(size, size))
		var at := Vector2(-ScoopKit.text_w(q[0], 24) / 2.0, 8)
		draw_string_outline(ScoopKit.font(), at, q[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 24, 8, Color(Color("fffaf0"), a), TextServer.JUSTIFICATION_KASHIDA | TextServer.JUSTIFICATION_WORD_BOUND, TextServer.DIRECTION_AUTO, TextServer.ORIENTATION_HORIZONTAL, ScoopKit.fine)
		ScoopKit.line(self, q[0], at, 24, Color(ScoopKit.INK, a))
	draw_set_transform(Vector2.ZERO)

func _line(s: String, a: float) -> void:
	Subtitle.put(self, s, Vector2(wide / 2.0, tall - low - 86.0), a, Subtitle.SIZE, wide - 24.0)

## 画面下面一行小字，过一会儿自己不见
func say(s: String) -> void:
	toast = s
	toast_t = 0.0

func _process(d: float) -> void:
	clock += d
	toast_t += d
	status.live(d, yard)
	var on := lesson != "" and _lesson == lesson and (toast_t > 4.0 or toast == "")
	if _lesson_a == 0.0:
		_lesson = lesson
	_lesson_a = move_toward(_lesson_a, float(on), d / 0.25)
	credits_a = move_toward(credits_a, float(credits), d / 0.16)
	sound_a = move_toward(sound_a, float(sound), d / 0.16)
	for q: Array in _pops:
		q[2] += d
	_pops = _pops.filter(func(q: Array) -> bool: return q[2] < 0.9)
	shown = yard.scoop.shown if yard.scoop.state != "" else move_toward(shown, float(GameSave.d.coins), maxf(20.0, absf(shown - GameSave.d.coins) * 4.0) * d)
	card_a = move_toward(card_a, 1.0 if card == "poop" or (card != "" and yard.near >= 0.85 and yard.goal == 1.0) else 0.0, d / 0.16)
	if card != "" and card != "poop" and yard.goal == 0.0 and card_a == 0.0:
		card = ""
	queue_redraw()

# ---------------------------------------------------------------- 按
## 现在看得到的按钮：名字 → 在哪里（点）
func _buttons() -> Dictionary:
	var out := {}
	if yard.scoop.state != "":
		return out
	if yard.mover.ask:                        # 提示框开着，别的都按不到
		out.ask_no = Rect2(wide / 2.0 - 126, tall * 0.42 + 62, 120, 46)
		out.ask_yes = Rect2(wide / 2.0 + 6, tall * 0.42 + 62, 120, 46)
		return out
	if yard.mover.on:
		if yard.mover.held.is_empty():
			out.move_reset = Rect2(wide / 2.0 - 150, tall - low - 52, 168, 44)
			out.move_done = Rect2(wide / 2.0 + 30, tall - low - 52, 120, 44)
		return out
	out.music = _music_rect()
	if yard.near < 0.3 and yard.goal == 0.0:
		out["hiding" if yard.cat.playing() else "cat"] = _row(0)
	if yard.near == 0.0 and YardMusic.SHOW_CREDITS:
		out.credits = _credits_rect()
	if card != "" and card_a > 0.6:
		var c := _card_at()
		if card == "poop":
			out.clean = Rect2(c + Vector2(15, 60), Vector2(206, 44))
		elif card == "bowl":
			out.fill = Rect2(c + Vector2(15, 58), Vector2(206, 44))
		else:
			out.sure = Rect2(c + Vector2(14, 62), Vector2(100, 40))
			out.no = Rect2(c + Vector2(122, 62), Vector2(100, 40))
	if yard.near >= 1.0 and yard.goal == 1.0 and yard.focus != "shop":
		out.back = Rect2(wide / 2.0 - 46, tall - low - 48, 92, 40)
	if yard.nails.shown() > 0.6:
		out["bubble nails"] = Rect2(_nails_at() + BUBBLE_MID * NAILS_SIZE - TAP / 2.0, TAP)
	for b: String in _bubbles():
		var at := _bubble_at(b)
		out["bubble " + b] = Rect2(at + Vector2(-1.0 if _flipped(b) else 1.0, 1.0) * BUBBLE_MID * BUBBLE_SIZE - TAP / 2.0, TAP)
	return out

func press(p: Vector2) -> bool:
	_down = ""
	if credits or sound:                      # 开着的时候，手指都归它
		_down = "credits"
		return true
	var b := _buttons()
	for id: String in b:
		if b[id].grow(5).has_point(p / unit):
			_down = id
	if _down.begins_with("bubble ") and not b[_down].grow(-12).has_point(p / unit) and yard.cat.hit((p - yard.world.position) / yard.world.scale.x):
		_down = ""                            # 框的边边碰到猫：算点猫
	if yard.mover.ask:                        # 点框外面不算，也拖不到后面的东西
		return true
	return _down != "" or (card != "" and card_a > 0.0 and Rect2(_card_at(), CARD).has_point(p / unit))

func release() -> void:
	_down = ""

## 按着的地方可以拿来滑庭院：平常的画面，不是音量牌子、提示框、搬东西
func loose() -> bool:
	return yard.near == 0.0 and yard.goal == 0.0 and yard.scoop.state == "" and not (credits or sound or yard.mover.ask or yard.mover.on)

func tap(p: Vector2) -> bool:
	if credits:
		credits = false
		play("close")
		return true
	if sound:
		_tap_sound(p / unit)
		return true
	var b := _buttons()
	if yard.mover.ask and not b.has(_down):
		return true
	if _down == "" or not b.has(_down) or not b[_down].grow(12).has_point(p / unit):
		return card != "" and card_a > 0.0 and Rect2(_card_at(), CARD).has_point(p / unit)      # 点到牌子空白的地方：不要关掉
	match _down:
		"bubble food": yard.open_bowl()
		"bubble box": yard.open_scoop("box")
		"bubble lawn": yard.open_scoop("lawn")
		"bubble nails": yard.nails.tap()
		"clean": yard.open_scoop(picked.where)
		"bubble job leaves", "bubble job twigs", "bubble job lost_yarn", "bubble job pond", "bubble job fence": yard.errand.start(_down.trim_prefix("bubble job "))
		"fill": _fill(false)
		"sure": _fill(true)
		"music":
			play("open")
			sound = true
		"cat":
			play("tab")
			yard.go_see()
		"hiding":
			play("leaves")
			say("左右滑滑看，会动的草丛和大树后面最可疑")
		"credits":
			play("open")
			credits = true
		"move_done": yard.mover.stop()
		"move_reset", "ask_yes": yard.mover.reset()
		"ask_no":
			yard.mover.ask = false
			play("close")
		"no", "back":
			play("close")
			yard.go_close("")
	return true

func _fill(sure: bool) -> void:
	var got: Dictionary = yard.food.fill(CatBowl.price(), sure)
	if got.ask != "":
		play("open")
		card = "more"
	elif got.ok:
		var had: int = yard.litter.box()
		play("bowl_fill")
		if got.coins == 0:
			say("金币不够也没关系，这一盆请 %s 吃" % GameSave.cat_name(yard.food.id))
		card = ""
		card_a = 0.0
		refresh()
		yard._tell()
		yard.cat.feed(yard.food.hungry())
		yard.earned(YardGrow.did("feed"), yard.food.spot + Vector2(0, -70), had)
	else:                                             # 今天加了两次，或多加的钱不够
		play("no")
		say("今天已经加过两次了，明天再来吧" if CatBowl._meals() >= GrowTable.BOWL_DAY else "还差 %d 金币" % (CatBowl.price() - int(GameSave.d.coins)))
		yard.go_close("")

# ---------------------------------------------------------------- 画
## 现在冒着哪几个小聊天框
func _bubbles() -> Array[String]:
	var out: Array[String] = []
	if yard.near >= 0.3 or yard.goal > 0.0 or yard.scoop.state != "" or card == "poop" or yard.mover.on:
		return out
	for w: String in _has:
		if _has[w]:
			out.append(w)
	if _empty:
		out.append("food")
	for id: String in yard.errand.marks():
		out.append("job " + id)
	return out

## 冒着小聊天框的东西，框的尾巴尖在它的右上方（庭院的点）
func _bubble_spot(b: String) -> Vector2:
	var p: Vector2 = yard.food.spot + Vector2(22, -30)
	if b == "box":
		p = yard.litter.position + Vector2(20, -96)
	elif b == "lawn":
		p = yard.litter.first("lawn") + Vector2(8, -20)
	elif b.begins_with("job "):
		p = yard.errand.mark(b.trim_prefix("job "))
	return p

func _bubble_at(b: String) -> Vector2:
	var p := _bubble_spot(b)
	return yard.screen(p) / unit + Vector2(0, 2.0 * sin(clock * 2.4 + p.x))

## 指甲长了：推近看猫时，它右上方冒一个小框，里面是小指甲剪（YardNails 决定要不要）
func _nails_at() -> Vector2:
	return yard.screen(yard.cat.middle() + Vector2(30, -26)) / unit + Vector2(0, 2.0 * sin(clock * 2.4))

func _draw_nails() -> void:
	var a: float = yard.nails.shown()
	if a <= 0.0:
		return
	var at := Transform2D(0.0, Vector2.ONE * NAILS_SIZE * (0.94 if _down == "bubble nails" else 1.0) * lerpf(0.8, 1.0, a), 0.0, _nails_at())
	draw_set_transform_matrix(at * Transform2D(0.0, Vector2.ONE / ScoopKit.PX, 0.0, ScoopKit.at("say")))
	draw_texture(ScoopKit.tex("say"), Vector2.ZERO, Color(1, 1, 1, a))
	for n: String in ["clip_b", "clip_f"]:
		draw_set_transform_matrix(at * Transform2D(1.2 + (0.13 if n == "clip_b" else -0.13), BUBBLE_MID) * Transform2D(0.0, Vector2(-1.0, -54.0) * 0.42))
		draw_texture_rect(_clip(n), Rect2(Vector2(-50, -26) * 0.42, Vector2(100, 160) * 0.42), false, Color(1, 1, 1, a))

static func _clip(n: String) -> Texture2D:          # 要留着，画完就放掉会变一块白
	if not _pics.has(n):
		_pics[n] = load(NailGame.DIR + n + ".png")
	return _pics[n]

## 往左边冒：只有东西搬到庭院最右边时。看庭院里的位置，不看画面，滑动时才不会左右跳来跳去
func _flipped(b: String) -> bool:
	return _bubble_spot(b).x > yard.size.x - yard.rest - 110.0

func _card_for() -> Vector2:
	return yard.screen(yard.food.spot + Vector2(0, -44) if card != "poop" else yard.litter.at(picked) + Vector2(0, -12)) / unit

func _card_at() -> Vector2:
	var p := _card_for()
	return Vector2(clampf(p.x - 118.0, 12.0, wide - 12.0 - CARD.x), maxf(p.y - 126.0, top + 60.0))

func _draw() -> void:
	ScoopKit.put(self, "coins", Vector2(16, top))
	ScoopKit.put(self, "coin", Vector2(40, top + 22))
	ScoopKit.text(self, str(int(round(shown))), Vector2(62, top + 22), 21)
	if yard.scoop.state != "":
		return
	_draw_cats()
	if yard.near < 0.3 and YardMusic.SHOW_CREDITS:
		ScoopKit.text(self, "制作名单", _credits_rect().get_center(), 14, Color(ScoopKit.SOFT.lerp(Color("f3ead8"), yard.sky.now.dark), 1.0 - yard.near / 0.3), true)
	_draw_music()
	_draw_pops()
	for b in _bubbles():
		var p := _bubble_at(b)
		var a: float = 1.0 - yard.near / 0.3
		var at := Transform2D(0.0, Vector2.ONE * BUBBLE_SIZE * (0.94 if _down == "bubble " + b else 1.0), 0.0, p)
		for q: Array in bubble_parts(b, _flipped(b)):
			draw_set_transform_matrix(at * q[1])
			draw_texture(q[0], Vector2.ZERO, Color(1, 1, 1, a))
	_draw_nails()
	draw_set_transform_matrix(Transform2D.IDENTITY)
	if yard.mover.on:
		var b := _buttons()
		if b.has("move_done"):
			_button("chip", b.move_reset, "全部放回原位", _down == "move_reset")
			_button("chip_on", b.move_done, "完成", _down == "move_done")
	if card_a > 0.0 and card != "":
		_draw_card()
	if yard.near > 0.6 and yard.goal == 1.0 and yard.focus != "shop":
		var a := smoothstep(0.6, 1.0, yard.near)
		_button("chip", Rect2(wide / 2.0 - 46, tall - low - 48, 92, 40), "返回", _down == "back", a)
	if toast_t < 4.0 and toast != "":
		_line(toast, smoothstep(0.0, 0.2, toast_t) * (1.0 - smoothstep(3.6, 4.0, toast_t)))
	elif _lesson_a > 0.0:
		_line(_lesson, _lesson_a)
	if yard.mover.ask:
		_draw_ask()
	if sound_a > 0.0:
		_draw_sound()
	if credits_a > 0.0:
		_draw_credits()

## 「制作名单」四个小字，在庭院最左边的角落，滑到那里才看得到
func _credits_rect() -> Rect2:
	return Rect2(yard.screen(Vector2(yard.rest, 0)).x / unit + 76.0, tall - low - 34.0, 76, 28)

## 「全部放回原位」先问一次。后面变暗一点，两个按钮在画面中间，离刚才按的地方很远
func _draw_ask() -> void:
	draw_rect(Rect2(0, 0, wide, tall), Color(0.35, 0.22, 0.16, 0.3))
	var box := StyleBoxFlat.new()
	box.bg_color = Color("fffaf0")
	box.border_color = Color("cf9d78")
	box.set_border_width_all(2)
	box.set_corner_radius_all(22)
	draw_style_box(box, Rect2(wide / 2.0 - 146, tall * 0.42 - 34, 292, 160))
	ScoopKit.text(self, "全部放回原位？", Vector2(wide / 2.0, tall * 0.42 - 2), 20, ScoopKit.INK, true)
	ScoopKit.text(self, "你搬过的东西都会回到原本的地方", Vector2(wide / 2.0, tall * 0.42 + 30), 15, ScoopKit.SOFT, true)
	_button("chip", _buttons().ask_no, "不用了", _down == "ask_no")
	_button("chip_on", _buttons().ask_yes, "放回", _down == "ask_yes")

## 小音符点开的牌子：音乐开、关；音效关、小、大。点牌子外面就收起来
func _sound_box() -> Rect2:
	return Rect2(wide / 2.0 - 150.0, tall * 0.34, 300, 158)

func _sound_rects() -> Array:                     # [哪里, 写什么, 音乐还是音效, 多少]
	var o := _sound_box().position
	return [[Rect2(o + Vector2(106, 22), Vector2(84, 44)), "开", "music", 1.0], [Rect2(o + Vector2(198, 22), Vector2(84, 44)), "关", "music", 0.0],
		[Rect2(o + Vector2(106, 88), Vector2(56, 44)), "关", "sfx", YardSound.SIZES[0]], [Rect2(o + Vector2(166, 88), Vector2(56, 44)), "小", "sfx", YardSound.SIZES[1]],
		[Rect2(o + Vector2(226, 88), Vector2(56, 44)), "大", "sfx", YardSound.SIZES[2]]]

func _tap_sound(p: Vector2) -> void:
	for q: Array in _sound_rects():
		if q[0].grow(4).has_point(p):
			if q[2] == "sfx":
				GameSave.d.sfx = q[3]
				GameSave.save()
			elif YardMusic.on() != (q[3] > 0.0):
				yard.music.flip()
			play("yes" if q[2] == "sfx" else "toggle")          # 顺便听听现在多大声
			return
	if not _sound_box().has_point(p):
		sound = false
		play("close")

func _draw_sound() -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = Color(Color("fffaf0"), sound_a)
	box.border_color = Color(Color("cf9d78"), sound_a)
	box.set_border_width_all(2)
	box.set_corner_radius_all(22)
	var r := _sound_box()
	draw_style_box(box, r)
	ScoopKit.text(self, "音乐", r.position + Vector2(20, 44), 17, Color(ScoopKit.INK, sound_a))
	ScoopKit.text(self, "音效大小", r.position + Vector2(20, 110), 17, Color(ScoopKit.INK, sound_a))
	for q: Array in _sound_rects():
		var on: bool = YardMusic.on() == (q[3] > 0.0) if q[2] == "music" else is_equal_approx(YardSound.loud(), q[3])
		_button("chip_on" if on else "chip", q[0], q[1], false, sound_a)

func _draw_credits() -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = Color(Color("fffaf0"), credits_a)
	box.border_color = Color(Color("cf9d78"), credits_a)
	box.set_border_width_all(2)
	box.set_corner_radius_all(22)
	var c := Vector2(wide / 2.0, tall * 0.42 + 8.0 * (1.0 - credits_a))
	draw_style_box(box, Rect2(c - Vector2(178, 104), Vector2(356, 74 + 21 * YardMusic.CREDITS.size())))
	ScoopKit.text(self, "制作名单", c + Vector2(0, -74), 20, Color(ScoopKit.INK, credits_a), true)
	for i in YardMusic.CREDITS.size():
		var y := -40.0 + i * 21.0
		ScoopKit.text(self, YardMusic.CREDITS[i][0], c + Vector2(-164, y), 13, Color(ScoopKit.SOFT, credits_a))
		ScoopKit.text(self, YardMusic.CREDITS[i][1], c + Vector2(-108, y), 12, Color(ScoopKit.INK, credits_a))

## 右上角：一只猫一行，小头像、名字、正在做什么。没有框，跟字幕一样的手写字加淡色的边。
## 点一下，镜头滑去看它；躲猫猫的时候不带你去，只给一句提示
const ROW := 48.0
const FACE := 17.0
func _cats() -> Array:                            # 庭院里这一只排第一
	var out: Array = GameSave.d.cats.keys()
	out.erase(yard.cat.id)
	out.push_front(yard.cat.id)
	return out

func _row_w() -> float:                           # 每一行一样宽，换一句时头像才不会跳
	var w := Subtitle.width("躲猫猫中", 15)
	for id: Variant in _cats():
		w = maxf(w, minf(Subtitle.width(GameSave.cat_name(str(id)), 19), 124.0))
	return FACE * 2.0 + 8.0 + w

func _row(i: int) -> Rect2:
	var w := _row_w()
	return Rect2(wide - 16.0 - w, top + 1.0 + ROW * i, w, ROW - 4.0)

func _draw_cats() -> void:
	var a: float = 1.0 - smoothstep(0.0, 0.3, yard.near)          # 推近时看得到它本人，后面的牌子又大，先收起来
	if a <= 0.0:
		return
	var all := _cats()
	for i in all.size():
		var id := str(all[i])
		var r := _row(i)
		var say := status.line(id)
		var held := i == 0 and _down in ["cat", "hiding"]
		var c := r.position + Vector2(FACE, 22.0 + (1.0 if held else 0.0))
		var rest: bool = say[0] in ["睡觉中", "打瞌睡"]
		draw_circle(c, FACE + 1.5, Color(Subtitle.EDGE, 0.9 * a), true, -1.0, true)
		ScoopKit.avatar(self, id, c + Vector2(0, 0.0 if rest else 0.6 * sin(clock * 2.0 + i)), FACE, a)
		var x := r.position.x + FACE * 2.0 + 8.0
		_soft(GameSave.cat_name(id), Vector2(x, r.position.y + 17.0), 19, a)
		_soft(say[0], Vector2(x, r.position.y + 37.0), 15, say[1] * a)
		if rest:                                      # 头上慢慢飘的小 z
			for k in 2:
				var t := fposmod(clock * 0.45 + k * 0.5, 1.0)
				_soft("z", c + Vector2(-13.0 - 7.0 * t, -9.0 - 12.0 * t), 11 + 2 * k, sin(PI * t) * say[1] * a)

## 没有框的小字：先描一圈淡色的边。p = 左边、基线
func _soft(s: String, p: Vector2, size: int, a: float) -> void:
	if a <= 0.0:
		return
	for edge: bool in [true, false]:
		if edge:
			draw_string_outline(Subtitle.font(), p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, roundi(size * 0.4), Color(Subtitle.EDGE, a), TextServer.JUSTIFICATION_NONE, TextServer.DIRECTION_AUTO, TextServer.ORIENTATION_HORIZONTAL, ScoopKit.fine)
		else:
			draw_string(Subtitle.font(), p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(Subtitle.INK, a), TextServer.JUSTIFICATION_NONE, TextServer.DIRECTION_AUTO, TextServer.ORIENTATION_HORIZONTAL, ScoopKit.fine)

## 音乐开关：金币旁边一个小音符，关掉就变淡、画一条斜线
func _music_rect() -> Rect2:
	return Rect2(142, top, 44, 44)

func _draw_music() -> void:
	var r := _music_rect()
	var rim := PackedVector2Array()
	for i in 41:                          # 手画的圆：边有一点点不平
		var t := TAU * i / 40.0
		rim.append(r.get_center() + Vector2(cos(t), sin(t)) * (20.0 + 0.5 * sin(t * 3.0 + 0.6) + 0.35 * sin(t * 7.0)))
	draw_colored_polygon(rim.slice(0, 40), Color("fffaf0"))
	draw_polyline(rim, Color("cf9d78"), 1.8, true)
	var on := YardMusic.on()
	var c := r.get_center() + Vector2(0, -1)
	var ink := Color(ScoopKit.INK, 1.0 if on else 0.45)
	var pts := PackedVector2Array()
	for i in 20:
		pts.append(c + Vector2(-3.5, 7) + Vector2(5.2 * cos(TAU * i / 20.0), 3.9 * sin(TAU * i / 20.0)).rotated(-0.35))
	draw_colored_polygon(pts, ink)
	draw_polyline(PackedVector2Array([c + Vector2(1, 6), c + Vector2(1, -9), c + Vector2(4, -5.5), c + Vector2(8, -3.5), c + Vector2(8.5, 0.5)]), ink, 2.4, true)
	if not on:
		draw_line(c + Vector2(-10, 11), c + Vector2(11, -10), ScoopKit.INK, 2.4, true)

## 牌子的底：贴着画面边的时候，下面的尖角往旁边移，还是指着那样东西（切成五段，只拉长没有花纹的两段）
func _card_back(c: Vector2, move: float, col: Color) -> void:
	var t := ScoopKit.tex("card")
	var at := c + ScoopKit.at("card")
	var high := t.get_height()
	var from := [0.0, 40.0, 104.0, 148.0, 212.0, t.get_width() / ScoopKit.PX]
	var to := [0.0, 40.0, 104.0 + move, 148.0 + move, 212.0, from[5]]
	for i in 5:
		var w: float = to[i + 1] - to[i]                          # 变窄的那段用裁的，不压扁（压扁会取到模糊的小图）
		draw_texture_rect_region(t, Rect2(at.x + to[i], at.y, w, high / ScoopKit.PX), Rect2(from[i] * ScoopKit.PX, 0, minf(from[i + 1] - from[i], w) * ScoopKit.PX, high), col)

func _draw_card() -> void:
	var a := card_a
	var c := _card_at() + Vector2(0, 8.0 * (1.0 - a))
	_card_back(c, clampf(_card_for().x - c.x - 118.0, -58.0, 58.0), Color(1, 1, 1, a))
	if card == "poop":
		ScoopKit.who(self, picked.cat, c + Vector2(38, 34), 19.0, a)
		ScoopKit.text(self, GameSave.cat_name(picked.cat) + "拉的", c + Vector2(66, 24), 18, Color(ScoopKit.INK, a))
		ScoopKit.text(self, GameSave.when(picked.at), c + Vector2(66, 44), 15, Color(ScoopKit.SOFT, a))
		_button("go", Rect2(c + Vector2(15, 60), Vector2(206, 44)), "清理", _down == "clean", a)
	elif card == "bowl":
		ScoopKit.text(self, "饭盆空了" if _empty else "饭盆里还有猫粮", c + Vector2(118, 34), 20, Color(ScoopKit.INK, a), true)
		var r := Rect2(c + Vector2(15, 58), Vector2(206, 44))
		_button("go", r, "", _down == "fill", a)
		var cost := CatBowl.price()
		var s := "加食物"
		var x := r.position.x + 103.0 - (ScoopKit.text_w(s, 20) + 58.0) / 2.0
		ScoopKit.text(self, s, Vector2(x, r.position.y + 22), 20, Color(ScoopKit.INK, a))
		x += ScoopKit.text_w(s, 20) + 24.0
		if cost > 0:
			ScoopKit.put(self, "coin", Vector2(x, r.position.y + 22), Vector2.ONE * 0.72, 0.0, Color(1, 1, 1, a))
			ScoopKit.text(self, str(cost), Vector2(x + 15.0, r.position.y + 22), 20, Color(ScoopKit.INK, a))
		else:
			ScoopKit.text(self, "免费", Vector2(x - 12.0, r.position.y + 22), 18, Color(ScoopKit.INK, a))
	else:
		ScoopKit.text(self, CatBowl.ASK, c + Vector2(118, 36), 16, Color(ScoopKit.INK, a), true)
		_button("chip_on", Rect2(c + Vector2(14, 62), Vector2(100, 40)), "再加一点", _down == "sure", a)
		_button("chip", Rect2(c + Vector2(122, 62), Vector2(100, 40)), "不加了", _down == "no", a)

func _button(pic: String, r: Rect2, s: String, held: bool, a := 1.0) -> void:
	var base := {"go": Vector2(206, 44), "chip": Vector2(92, 40), "chip_on": Vector2(92, 40)}
	var k := 0.95 if held else 1.0
	var size: Vector2 = r.size / base[pic] * k
	ScoopKit.put(self, pic, r.get_center() - r.size * k / 2.0, size, 0.0, Color(1, 1, 1, a))
	if s != "":
		ScoopKit.text(self, s, r.get_center(), 18, Color(ScoopKit.INK, a), true)

## 小聊天框由哪几张图叠成：[[图, 图的左上角和大小（尾巴尖是原点，点）]]，第一张是框，后面是图示。check_talk.gd 照这个量图示有没有碰到框线
const BUBBLE_SIZE := 0.6                          # 画出来多大；手指能点的范围（TAP）不跟着变小
const NAILS_SIZE := 0.9                           # 推近时画面都大，框也大一点
const TAP := Vector2(80, 60)                       # 比看得到的框大一点点；太大会吃掉旁边的滑动和猫
const BUBBLE_MID := Vector2(62.0, -46.8)           # 框里空白的正中
static func bubble_parts(b: String, flipped: bool) -> Array:
	var side := -1.0 if flipped else 1.0
	var say := ScoopKit.tex("say")
	var out := [[say, Transform2D(0.0, Vector2(side, 1) / ScoopKit.PX, 0.0, ScoopKit.at("say") * Vector2(side, 1))]]
	var mid := BUBBLE_MID * Vector2(side, 1)
	if b == "food":
		var all: Rect2 = CatEat.AT.back.merge(CatEat.AT.bowl)
		for n in ["back", "bowl"]:
			var r: Rect2 = CatEat.AT[n]
			out.append([_eat(n), Transform2D(0.0, r.size / _eat(n).get_size() * BOWL_SIZE, 0.0, mid + (r.position - all.get_center()) * BOWL_SIZE)])
	elif b.begins_with("job"):
		if not _pics.has("bang"):                       # 要留着，画完就放掉会变空白
			_pics.bang = load("res://art/yard/bang.png")
		var bang: Texture2D = _pics.bang
		out.append([bang, Transform2D(0.0, Vector2.ONE * BANG_SIZE / 2.5, 0.0, mid - bang.get_size() * BANG_SIZE / 5.0)])
	else:
		var t := ScoopKit.tex("scoop")
		var turn := Transform2D(0.9, Vector2.ONE * SCOOP_SIZE / ScoopKit.PX, 0.0, Vector2.ZERO)
		out.append([t, turn.translated(mid + Vector2(-1.8, 2.5) - turn * (t.get_size() / 2.0))])
	return out
const BOWL_SIZE := 0.115
const SCOOP_SIZE := 0.3
const BANG_SIZE := 0.86

static var _pics := {}
static func _eat(n: String) -> Texture2D:
	if not _pics.has(n):
		_pics[n] = load(CatEat.DIR + n + ".png")
	return _pics[n]
