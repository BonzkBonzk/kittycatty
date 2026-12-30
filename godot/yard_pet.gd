class_name YardPet
extends Node2D
## 摸猫：镜头推近以后，手指在猫身上滑就是摸。摸哪里给不给，问 CatCare；猫怎么反应，是 PetAction（舒服、怕生）和 RefuseAction（躲、哈气、拍手）。
## 画面上不写好感，也没有任何数字，玩家自己看猫的反应。
## 这个节点挂在猫的身体上，用猫图的坐标。铲屎的近景里也有一只（setup_scoop），规则完全一样。

## 坐着时各部位从哪里开始（猫图的坐标）：尾巴在这个 x 左边、前脚在这个 y 下面、前脚和肚子在这个 x 右边
const BIG := {"tail": Vector2(-230, 480), "paw": Vector2(150, 770), "belly": 180.0}
const SMALL := {"tail": Vector2(100, 400), "paw": Vector2(330, 600), "belly": 356.0}
const SLIP := 0.4                # 摸着摸着滑到不给摸的地方：这么久才算数，不会一滑就翻脸
const HEART_LIFE := 1.9
const NEWS := {"chin": "今天，%s 让你摸下巴了", "back": "今天，%s 让你摸背了", "tail": "今天，%s 让你摸尾巴了"}
var cat: YardCat                 # 庭院的猫；铲屎近景里是空的
var scoop: Node2D                # 铲屎的那一层；庭院里是空的
var yard: Node2D
var body: CurveCat
var id := ""
var down := false
var _easy := false
var finger := Vector2.ZERO       # 萤幕上，真的手指
var hand := YardHand.new()       # 半透明的小手；摸到哪里照它的指尖算
var head := PetAction.HEAD       # 坐着时头的中间，照它的身形
var part := ""                   # 正摸着哪里
var _hold := 0.0                 # 手在不给摸的地方多久
var _move := 0.0                 # 刚刚有在滑
var _hits := 0
var _hearts := []                # [几时, 第几颗, 从哪里冒（猫图的坐标）, 多大（猫图的像素）]
var _rub := 0.0                  # 上一颗爱心之后，手指滑了多远（点）
var _nice := 0.0                 # 摸得舒服多久了，满了算玩一次（经验）
var _gap := 9.0                  # 上一颗爱心过了多久
var _n := 0
var _t := 0.0

func setup(c: YardCat, who: String) -> void:
	cat = c
	yard = c.yard
	body = c.body
	_start(who)
	yard.hud.add_child(hand)
	yard.hud.move_child(hand, 0)                    # 按钮和字在它上面

func setup_scoop(y: Node2D, layer: Node2D, who: String) -> void:
	yard = y
	scoop = layer
	body = layer._cat
	_start(who)
	layer.add_child(hand)
	hand.top_level = true
	hand.z_index = 9
	layer.pet = self

func _start(who: String) -> void:
	id = who
	wear(body)
	hand.visible = false
	z_index = 1

## 猫换了身形：离开旧的、挂到新的身上
func leave() -> void:
	release()
	body.remove_child(self)

func wear(b: CurveCat) -> void:
	body = b
	body.add_child(self)
	head = body.art.get_script_constant_map().get("BODY", {}).get("head", PetAction.HEAD)

func _player() -> CatPlayer:
	return cat.player if cat != null else scoop._player

func petting() -> bool:
	return _player().now in ["pet", "refuse"]

## 铲屎的时候给不给摸：正在躲猫猫、正在吃，就不算在旁边
func welcome() -> bool:
	return not yard.cat.playing() and not yard.cat.busy_eating()

## 手指在画面的 p，小手有没有碰到猫。room = 再远多少也算（猫图的像素）
func over(p: Vector2, room := 0.0) -> bool:
	var f: Vector2 = body.get_global_transform().affine_inverse() * YardHand.tip(p, yard.talk.unit)
	return part_at(f) != "" or room > 0.0 and body.hit(f, room)

## 第一次学摸头（YardTeach）：手指偏一点也当作摸到头，不会一碰就躲开
func learning() -> bool:
	return scoop == null and yard.teach.now == "pet"

func press(p: Vector2) -> void:
	down = true
	finger = p
	part = part_at(_at())
	_hold = SLIP
	_move = 0.0
	_rub = 0.0

func move(p: Vector2) -> void:
	if down and p.distance_to(finger) > 0.5:
		_move = 0.5
		_rub += p.distance_to(finger) / yard.talk.unit
	finger = p

func release() -> void:
	if down:
		CatCare.let_go()
	down = false
	part = ""

## 没推近就摸（YardStroke）
func _far() -> bool:
	return scoop == null and yard.stroke.far()

## 小手的指尖在猫图的哪里
func _at() -> Vector2:
	if _far():
		return body.get_global_transform().affine_inverse() * finger
	return body.get_global_transform().affine_inverse() * YardHand.tip(finger, yard.talk.unit)

## 坐着的猫，这一点是哪个部位；没碰到 = ""
func part_at(f: Vector2) -> String:
	var at: Dictionary = SMALL if body.mine.bed == "curl_kitten" else BIG
	if Rect2(at.tail.x - 200, at.tail.y, 200, 400).has_point(f):
		return "tail"
	if not body.hit(f, 60.0):
		return ""
	var gap := f - head
	if gap.length() < PetAction.TOUCH:
		return "chin" if gap.y > 175.0 and absf(gap.x) < 110.0 else "head" if gap.y < 0.0 else "cheek"
	return "paw" if f.y > at.paw.y and f.x > at.paw.x else "belly" if f.x > at.belly else "back"

func live(d: float) -> void:
	_t += d
	_move -= d
	_gap += d
	_wave(d)
	if not _hearts.is_empty() or visible:
		queue_redraw()
	if (scoop.petting if scoop != null else yard.focus == "cat" and yard.goal == 1.0 or yard.stroke.on and petting()) and fmod(_t, 1.0) < d:
		CatRoutine.touch(id)                 # 陪着它的时候不会去睡
	var p := _player()
	_soft(d, down and part != "" and petting() and p.act is PetAction and p.act.joy > 0.6)
	if not petting():
		return
	var f := _at()
	part = "" if not down else ("head" if body.hit(f, YardStroke.ROOM) else "") if _far() else part_at(f)
	_easy = down and (_easy or learning())          # 学会的那一刻手指还按着：放开才照平常算
	if part != "" and _easy:
		part = "head"
	var fine := part != "" and CatCare.can_pet(id, part) and not CatCare.sulking(id)
	_hold = 0.0 if part == "" and not down or fine else _hold + d
	if p.queue.is_empty():
		if part != "" and fine and p.now == "refuse":
			play_pet()
		elif part != "" and not fine and _hold > SLIP and p.now == "pet":
			refuse()
	if not p.queue.is_empty():
		return
	var a := p.act
	a.finger = head + (f - head).limit_length(270.0) if part != "" else f          # 摸背、摸肚子也由头和脸来反应
	a.seen = down
	a.down = part != ""
	if a is RefuseAction:
		if a.hits != _hits:                                   # 拍到了：手弹开，要再按一次
			_hits = a.hits
			CatCare.swatted(id)
			down = false
		return
	if fine and _move > 0.0 and a.joy > 0.6:
		_love()
		_nice += d
		if scoop == null and _nice >= GrowTable.PET_SECS:
			_nice = 0.0
			if YardGrow.plays("pet") == 0:
				yard.played("pet", cat.middle() + Vector2(0, -70))
	if fine and _move > 0.0 and a.joy > 0.6 and CatCare.pet(id, part, d) == "first":          # 它觉得舒服才算摸到
		if NEWS.has(part):
			yard.talk.play("star")
			yard.talk.say(NEWS[part] % GameSave.cat_name(id))

## 摸得舒服满 1 秒软软喵一声，之后 6 到 10 秒一声，停手就不叫。每只猫都一样，听不出好感
var _soft_t := 1.0
func _soft(d: float, nice: bool) -> void:
	_soft_t = _soft_t - d if nice else maxf(_soft_t, 1.0)
	if _soft_t > 0.0:
		return
	_soft_t = randf_range(6.0, 10.0)
	var small: bool = yard.cat.kitten
	yard.talk.play(YardSound.voice("meow_soft", small))
	_player().act.soft(0.8 if small else 0.6)

## 不给碰：奶凶躲开；还没有那个动作的就走开几步
func refuse() -> void:
	_hits = 0
	if _player().can("refuse"):
		_player().play("refuse")
	else:
		_back_off()

## 小猫没有奶凶：站起来往后退几步，再坐下来看你【暂时用的】。铲屎的时候位子小，只坐好不理你
func _back_off() -> void:
	down = false                                          # 要再按一次
	if cat == null:
		_player().play("sit")
		return
	for n: String in ["stand_up", "back_off", "sit_down"]:
		cat.player.play(n)
	play_pet()

func play_pet() -> void:
	var a := PetAction.new()
	a.trust = CatCare.tier(id) / 4.0
	_player().play_made("pet", a)
	_hits = 0

## 找到躲猫猫的猫时，头上冒的
func _heart(wait: float, x: float) -> void:
	_hearts.append([_t + wait, _n, Vector2(60.0 + x, 70.0), maxf(27.0, _px(11.0))])
	_n += 1

## 每一次摸得舒服都有爱心（我说的，12-30，取代 12-27 的「特效不要」），跟木头猫小游戏一样：滑一段才冒一颗，从手指上面飘走，同时最多三颗
const RUB := 50.0
const GAP := 0.9
func _love() -> void:
	if _rub < RUB or _gap < GAP or _hearts.size() >= 3:
		return
	_rub = 0.0
	_gap = 0.0
	var up := 30.0 if _far() else 62.0                 # 推近时小手比较大，从手的上面冒出来
	var p: Vector2 = finger + Vector2(randf_range(-20.0, 20.0), -up) * yard.talk.unit
	_hearts.append([_t, _n, body.get_global_transform().affine_inverse() * p, _px(15.0)])
	_n += 1
	yard.talk.play("heart", 1.0, 0.3)

## 画面上几点大 → 猫图的几个像素。猫近看远看，爱心都看得清楚
func _px(points: float) -> float:
	return points * yard.talk.unit / maxf(0.001, absf(body.get_global_transform().get_scale().y))

## 小手。摸得舒服会冒爱心（_love）。猫不喜欢、正在躲：手停在那里，不跟着手指
func _wave(d: float) -> void:
	if _far():
		var over_cat: bool = down and body.hit(_at(), YardStroke.ROOM)
		hand.live(d, finger - Vector2(0, 12.0) * yard.talk.unit, over_cat, _player().now == "refuse", yard.talk.unit * clampf(yard.world.scale.x / yard.talk.unit / 2.5, YardStroke.SMALL, 1.0))
		return
	var on: bool = down and part != "" and petting() and (scoop != null or yard.near > 0.9)
	hand.live(d, YardHand.tip(finger, yard.talk.unit), on, _player().now == "refuse", yard.talk.unit)

func _draw() -> void:
	var dim: Color = scoop.modulate * body.modulate if scoop != null else (yard.world.modulate as Color) * cat.modulate          # 晚上爱心不跟着变暗
	self_modulate = Color(1.0 / dim.r, 1.0 / dim.g, 1.0 / dim.b).lerp(Color.WHITE, 0.2)
	_hearts = _hearts.filter(func(h: Array) -> bool: return _t - h[0] < HEART_LIFE)
	for h: Array in _hearts:
		var k: float = (_t - h[0]) / HEART_LIFE
		if k <= 0.0:
			continue
		var k2: float = h[3] / 27.0
		var size: float = h[3] * (0.74 if h[1] % 2 else 1.0) * smoothstep(0.0, 0.2, k)
		var a: float = 0.9 * smoothstep(0.0, 0.15, k) * (1.0 - smoothstep(0.55, 1.0, k))
		if size < 2.0 or a < 0.02:
			continue
		var pts := PackedVector2Array()
		for i in 40:
			var u := TAU * i / 40.0
			pts.append(h[2] + Vector2(-45.0 * k + 12.0 * sin(k * 5.0 + h[1]), -200.0 * k) * k2
				+ (Vector2(16.0 * pow(sin(u), 3.0), -(13.0 * cos(u) - 5.0 * cos(2.0 * u) - 2.0 * cos(3.0 * u) - cos(4.0 * u))) / 16.0 * size).rotated(0.16 * sin(k * 4.0 + h[1])))
		draw_colored_polygon(pts, Color(Color("f6b3a2"), a))
		pts.append(pts[0])
		draw_polyline(pts, Color(Color("d98f7c"), a), 4.5 * k2, true)
