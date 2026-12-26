class_name YardPet
extends Node2D
## 摸猫：镜头推近以后，手指在猫身上滑就是摸。摸哪里给不给，问 CatCare；猫怎么反应，是 PetAction（舒服、怕生）和 RefuseAction（躲、哈气、拍手）。
## 画面上不写好感，也没有任何数字，玩家自己看猫的反应。
## 这个节点挂在猫的身体上，用猫图的坐标画爱心。

const HEAD := PetAction.HEAD
const SLIP := 0.4                # 摸着摸着滑到不给摸的地方：这么久才算数，不会一滑就翻脸
const HEART_LIFE := 1.9
const FUR_LIFE := 0.7
const NEWS := {"chin": "今天，%s 让你摸下巴了", "back": "今天，%s 让你摸背了", "tail": "今天，%s 让你摸尾巴了"}
var cat: YardCat
var id := ""
var down := false
var finger := Vector2.ZERO       # 萤幕上，真的手指
var hand := YardHand.new()       # 半透明的小手；摸到哪里照它的指尖算
var part := ""                   # 正摸着哪里
var _hold := 0.0                 # 手在不给摸的地方多久
var _move := 0.0                 # 刚刚有在滑
var _hits := 0
var _next := 0.6
var _hearts := []                # [几时, 第几颗, 往旁边多少, 从哪里]
var _fur := []                   # 手经过、翘起来的几撮毛 [哪里, 往哪边, 过了多久]
var _last := Vector2.ZERO        # 上一撮毛那时手在哪里
var _n := 0
var _t := 0.0

func setup(c: YardCat, who: String) -> void:
	cat = c
	id = who
	cat.body.add_child(self)
	hand.visible = false
	cat.yard.hud.add_child(hand)
	cat.yard.hud.move_child(hand, 0)                # 按钮和字在它上面
	z_index = 1

func press(p: Vector2) -> void:
	down = true
	finger = p
	part = part_at(_at())
	_last = _at()
	_hold = SLIP
	_move = 0.0

func move(p: Vector2) -> void:
	if down and p.distance_to(finger) > 0.5:
		_move = 0.5
	finger = p

func release() -> void:
	if down:
		CatCare.let_go()
	down = false
	part = ""

## 小手的指尖在猫图的哪里
func _at() -> Vector2:
	return cat.body.get_global_transform().affine_inverse() * YardHand.tip(finger, cat.yard.talk.unit)

## 坐着的猫，这一点是哪个部位；没碰到 = ""
func part_at(f: Vector2) -> String:
	if Rect2(-430, 480, 200, 400).has_point(f):
		return "tail"
	if not cat.body.hit(f, 60.0):
		return ""
	var gap := f - HEAD
	if gap.length() < PetAction.TOUCH:
		return "chin" if gap.y > 175.0 and absf(gap.x) < 110.0 else "head" if gap.y < 0.0 else "cheek"
	return "paw" if f.y > 770.0 and f.x > 150.0 else "belly" if f.x > 180.0 else "back"

func live(d: float) -> void:
	_t += d
	_move -= d
	_wave(d)
	if not _hearts.is_empty() or visible:
		queue_redraw()
	if cat.yard.focus == "cat" and cat.yard.goal == 1.0 and fmod(_t, 1.0) < d:
		CatRoutine.touch(id)                 # 陪着它的时候不会去睡
	if not cat.petting():
		return
	var p := cat.player
	var f := _at()
	part = part_at(f) if down else ""
	var fine := part != "" and CatCare.can_pet(id, part) and not CatCare.sulking(id)
	_hold = 0.0 if part == "" and not down or fine else _hold + d
	if p.queue.is_empty():
		if part != "" and fine and p.now == "refuse":
			play_pet()
		elif part != "" and not fine and _hold > SLIP and p.now == "pet":
			p.play("refuse")
			_hits = 0
	if not p.queue.is_empty():
		return
	var a := p.act
	a.finger = HEAD + (f - HEAD).limit_length(270.0) if part != "" else f          # 摸背、摸肚子也由头和脸来反应
	a.seen = down
	a.down = part != ""
	if a is RefuseAction:
		if a.hits != _hits:                                   # 拍到了：手弹开，要再按一次
			_hits = a.hits
			CatCare.swatted(id)
			down = false
		return
	if fine and _move > 0.0 and a.joy > 0.6 and CatCare.pet(id, part, d) == "first":          # 它觉得舒服才算摸到
		cat.yard.talk.play("star" if NEWS.has(part) else "heart")
		if NEWS.has(part):
			cat.yard.talk.say(NEWS[part] % GameSave.cat_name(id))
		for i in 4:
			_heart(0.16 * i, [-60.0, 40.0, -10.0, 80.0][i])
	_next -= d * a.joy
	if _next <= 0.0 and a.joy > 0.8:
		_heart(0.0, 0.0)
		cat.yard.talk.play("heart")
		_next = 1.15

func play_pet() -> void:
	var a := PetAction.new()
	a.trust = CatCare.tier(id) / 4.0
	cat.player.play_made("pet", a)
	_hits = 0

func _heart(wait: float, x: float) -> void:
	_hearts.append([_t + wait, _n, x, _at() + Vector2(120, 60) if hand.a > 0.3 else Vector2(60, 70)])          # 小手旁边
	_n += 1

## 小手和毛。猫不喜欢、正在躲：手停在那里，不跟着手指
func _wave(d: float) -> void:
	var on: bool = down and part != "" and cat.petting() and cat.yard.near > 0.9
	hand.live(d, YardHand.tip(finger, cat.yard.talk.unit), on, cat.player.now == "refuse", cat.yard.talk.unit)
	for q: Array in _fur:
		q[2] += d
	_fur = _fur.filter(func(q: Array) -> bool: return q[2] < FUR_LIFE)
	var at := _at()
	if on and cat.player.now == "pet" and at.distance_to(_last) > 34.0:
		var way := (at - _last).normalized()
		if cat.body.hit(at, -14.0):
			_fur.append([at, way, 0.0])
		_last = at

func _draw() -> void:
	for q: Array in _fur:                                  # 三根短短的毛，顺着手走的方向倒，再慢慢平回去
		var k: float = q[2] / FUR_LIFE
		var along: Vector2 = q[1]
		var side := along.orthogonal()
		for i in 3:
			var from: Vector2 = q[0] + side * (i - 1) * 26.0 - along * absf(i - 1) * 12.0
			var line := PackedVector2Array()
			for j in 7:
				var u := j / 6.0
				line.append(from + along * 34.0 * u - side * 13.0 * (1.0 - k) * u * u * (1.0 if i > 0 else -1.0))
			draw_polyline(line, Color(Color("cf9d86"), 0.6 * sin(PI * pow(k, 0.6))), 5.0, true)
	_hearts = _hearts.filter(func(h: Array) -> bool: return _t - h[0] < HEART_LIFE)
	for h: Array in _hearts:
		var k: float = (_t - h[0]) / HEART_LIFE
		if k <= 0.0:
			continue
		var size: float = [27.0, 20.0][h[1] % 2] * smoothstep(0.0, 0.2, k)
		var a: float = 0.9 * smoothstep(0.0, 0.15, k) * (1.0 - smoothstep(0.55, 1.0, k))
		if size < 2.0 or a < 0.02:
			continue
		var pts := PackedVector2Array()
		for i in 40:
			var u := TAU * i / 40.0
			pts.append((h[3] as Vector2) + Vector2(h[2] - 45.0 * k + 12.0 * sin(k * 5.0 + h[1]), -200.0 * k)
				+ (Vector2(16.0 * pow(sin(u), 3.0), -(13.0 * cos(u) - 5.0 * cos(2.0 * u) - 2.0 * cos(3.0 * u) - cos(4.0 * u))) / 16.0 * size).rotated(0.16 * sin(k * 4.0 + h[1])))
		draw_colored_polygon(pts, Color(Color("f6b3a2"), a))
		pts.append(pts[0])
		draw_polyline(pts, Color(Color("d98f7c"), a), 4.5, true)
