class_name YardWind
extends Node2D
## 庭院里的一阵风，从左边吹到右边：草、树、名牌往右歪，几片叶子跟着飞，几条淡淡的风线，很轻的风声。风停了，植物自己弹回来，最后一片叶子落在草地上。
## 现在只有每天的信在用（post/mail.gd）。以后别的事也能用同一阵风：给它一条路（way：第几秒 → 画面上的点），每格叫 live()。
## 叶子、风线都走 way 那条路，所以跟被吹着的东西一定同一个方向、同一个快慢。画在被吹的东西后面，不会挡住它。

const SND := "res://art/sfx/wind_gust.ogg"
const LOUD := 0.55                # 最响那一下：白天比歌低 11 dB，半夜那首很小声，照 YardMusic.DUCK 一起让，低 6 dB
const LEAN := 0.5                 # 往右歪多少：照 YardTouch.HOW 的几成
const FRONT := 700.0              # 风头一秒走多远（庭院的点）：左边的先动
const SPRING := 55.0
const DAMP := 5.5
## 会被吹动的：名字开头
const SOFT := ["tree", "back_", "bush", "reeds", "grass", "tuft", "daisy", "flowerbed", "pot_", "clothesline", "laundry", "plate", "cat_grass", "succulent", "sunflower",
	"fern", "crab_cactus", "spider_plant", "bamboo", "violet", "gerbera", "air_plant", "fittonia", "calathea", "peperomia", "cornflower", "strawberry", "snapdragon", "zinnia", "moth_orchid", "camellia", "hibiscus", "areca", "banana", "coconut"]
## 叶子：[哪张图, 早信几秒（负 = 跟在后面）, 离路线多远, 多大, 走到这条路的几成时离开, 落地吗]
const LEAVES := [["leaf_c", 0.42, 20.0, 0.92, 0.81, false], ["leaf_a", -0.25, 25.0, 0.84, 0.82, false], ["leaf_b", -0.48, 18.0, 0.78, 0.76, true]]
## 风线：[几时出现, 从路上第几秒开始, 比信快几倍, 多长（秒）, 离路线多远（正 = 圈的外面）]
const LINES := [[0.05, -0.2, 1.7, 0.45, 6.0], [0.8, -0.2, 1.5, 0.45, 24.0], [1.7, 0.6, 1.5, 0.48, -9.0], [2.6, 1.5, 1.5, 0.48, 22.0], [3.5, 2.4, 1.5, 0.48, -9.0], [4.2, 3.0, 1.45, 0.48, 21.0]]
const LIFE := 1.0                # 一条风线活几秒
const WHITE := Color("fffdf3")
const REST := 2.2                 # 落地的叶子躺几秒才不见

var yard: Node2D
var way := Callable()             # 被吹的东西第几秒在哪里（画面上的点）；0 秒 = 它刚出现
var before := 0.8                 # 风比它早来几秒
var ground := Vector2.ZERO        # 叶子落在哪里（庭院的点）
var leaves: Array = LEAVES        # 跟着飞的叶子，可以换少一点
var t := -1.0                     # 风吹了几秒；-1 = 没有风
var last := 5.2                   # 它几秒飞完
var a := 1.0
var _bent := {}                   # 节点 → [现在歪多少, 多快]
var _snd: AudioStreamPlayer

func setup(y: Node2D) -> void:
	yard = y
	_snd = AudioStreamPlayer.new()
	_snd.stream = load(SND)
	add_child(_snd)

func _exit_tree() -> void:
	_snd.stop()

func begin() -> void:
	t = 0.0
	a = 1.0
	_snd.volume_linear = LOUD * YardSound.loud() * float(YardMusic.DUCK.get(YardMusic.song(), 1.0))
	if _snd.volume_linear > 0.0 and DisplayServer.get_name() != "headless":          # 自动检查跑得比声音快，关掉时还在放会报没收好
		_snd.play()

func stop() -> void:
	t = -1.0
	_hush()

## 声音慢慢收掉
func _hush() -> void:
	if _snd.playing:
		var w := create_tween()
		w.tween_property(_snd, "volume_linear", 0.0, 0.5)
		w.tween_callback(_snd.stop)

## at = 风吹到第几秒（被吹的东西停住，风也停在那里）；seen = 看得到几成
func live(d: float, at: float, seen: float) -> void:
	if t >= 0.0:
		t = at
		a = seen
		if t > before + last + 1.0 + REST + 1.0:
			t = -1.0
	_bend(d)
	visible = t >= 0.0 and a > 0.0
	if visible:
		scale = Vector2.ONE * yard.talk.unit
		queue_redraw()

func _on_way(s: float) -> Vector2:
	if s < 0.0:                                                # 还没进画面：照一开始的方向往回推
		return way.call(0.0) + (way.call(0.0) - way.call(0.12)) / 0.12 * -s
	return way.call(minf(s, last))

func _speed(s: float) -> Vector2:
	return (_on_way(s + 0.08) - _on_way(s - 0.08)) / 0.16

## 现在风多大：信往右冲的时候大一点，转回来的时候小一点；快到了就停
func push() -> float:
	if t < 0.0 or a <= 0.0:
		return 0.0
	var on := smoothstep(0.0, 0.5, t) * (1.0 - smoothstep(before + last * 0.78, before + last * 0.92, t))
	return on * (0.45 + 0.55 * clampf(_speed(t - before).x / 180.0, 0.0, 1.0))

# ---------------------------------------------------------------- 植物
func _bend(d: float) -> void:
	var p := push()
	if p <= 0.0 and _bent.is_empty():
		return
	d = minf(d, 0.05)
	var left: float = yard.look_x - yard.get_viewport_rect().size.x / yard.zoom / 2.0
	var tapped := []
	for o: Array in yard.touch._on:
		tapped.append_array(o[0])
	var still := true
	var here := {}
	for it: Dictionary in yard.items:
		if not it.has("nodes") or not SOFT.any(func(k: String) -> bool: return str(it.kind).begins_with(k)):
			continue
		var n: Node2D = it.nodes[-1]
		if not _bent.has(n) and not yard.on_screen(it.foot, 240.0):
			continue
		var amp: float = 0.032 if it.kind == "tree" else YardTouch.how(it.kind)[1] * LEAN          # 大树高，歪一点点就看得到
		var hang: float = -1.0 if it.kind == "plate" else 1.0          # 名牌是挂着的，下面往右
		var here_yet := smoothstep(0.0, 0.25, t - maxf(0.0, it.foot.x - left) / FRONT)
		var to: float = amp * hang * p * here_yet * (1.0 + 0.3 * sin(t * 8.0 + it.foot.x))
		var b: Array = _bent.get(n, [0.0, 0.0])
		b[1] += ((to - b[0]) * SPRING - b[1] * DAMP) * d
		b[0] += b[1] * d
		here[n] = b
		still = still and absf(b[0]) < 0.0004 and absf(b[1]) < 0.004
		for m: Node2D in it.nodes:
			m.skew = (m.skew if m in tapped else 0.0) + b[0]         # 刚好被点了在摇：加在一起
	_bent = here
	if still and p <= 0.0:
		for n: Node2D in _bent:
			if not n in tapped:
				n.skew = 0.0
		_bent = {}

# ---------------------------------------------------------------- 风线、叶子
func _draw() -> void:
	if t < 0.0 or a <= 0.0:
		return
	var world: Color = yard.world.modulate                      # 晚上跟信一样亮一点点，不然看不到
	world = (world * (yard.cat.modulate as Color)).lerp(world, 0.25)
	world.a = 1.0
	var s := t - before
	for l: Array in LINES:
		_line(l, world)
	for i in leaves.size():
		_leaf(leaves[i], i, s, world)

func _line(l: Array, world: Color) -> void:
	var age: float = t - l[0]
	if age <= 0.0 or age >= LIFE:
		return
	var show := smoothstep(0.0, 0.3, age) * (1.0 - smoothstep(LIFE * 0.6, LIFE, age)) * 0.92 * a
	var head: float = l[1] + age * l[2]
	const N := 26
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	var tri := PackedInt32Array()
	var clear := Color(WHITE * world, 0.0)
	for i in N + 1:
		var u := float(i) / N                                    # 0 = 尾巴
		var s: float = head - l[3] * (1.0 - u)
		var v := _speed(s).normalized()
		var side := Vector2(v.y, -v.x)
		var p: Vector2 = _on_way(s) + side * (l[4] as float)
		var w := 1.8 * pow(sin(PI * u), 0.7)
		var c := Color(WHITE * world, show * smoothstep(0.0, 0.35, u) * (1.0 - smoothstep(0.85, 1.0, u)))
		pts.append_array([p - side * (w + 0.9), p - side * w, p + side * w, p + side * (w + 0.9)])
		cols.append_array([clear, c, c, clear])
		if i > 0:
			var o := (i - 1) * 4
			for k in 3:
				tri.append_array([o + k, o + k + 1, o + k + 5, o + k, o + k + 5, o + k + 4])
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), tri, pts, cols)

func _leaf(l: Array, i: int, s: float, world: Color) -> void:
	var on: float = s + l[1]                                    # 在路上第几秒
	var leave: float = l[4] * last
	var out := maxf(0.0, on - leave)                      # 离开路多久了
	var ph := i * 2.1
	var p := _on_way(minf(on, leave))
	var show := a
	var turn := 0.7 * sin(on * 2.6 + ph) + 0.25 * sin(on * 5.3 + ph)
	var flat := absf(cos(on * 2.3 + ph))                        # 翻着飞
	var r: float = l[2]
	var off := Vector2(cos(on * 1.9 + ph), sin(on * 2.4 + ph)) * r
	if out > 0.0:
		var v := _speed(leave)
		if l[5]:                                                 # 风小了：左右荡着落下来
			const FALL := 2.0
			var k := clampf(out / FALL, 0.0, 1.0)
			var to: Vector2 = yard.screen(ground) / yard.talk.unit
			p = (p + off + v * 0.35 * (1.0 - exp(-out * 2.0))).lerp(to, smoothstep(0.0, 1.0, k)) + Vector2(16.0 * sin(out * 4.2) * (1.0 - k), 0.0)
			off = Vector2.ZERO
			turn = lerpf(turn, 0.25, smoothstep(0.7, 1.0, k))
			flat = lerpf(flat, 0.8, smoothstep(0.7, 1.0, k))
			show *= 1.0 - smoothstep(FALL + REST * 0.6, FALL + REST, out)
		else:                                                    # 吹走了
			p += Vector2(maxf(v.x, 70.0) * out + 45.0 * out * out, v.y * out * 0.3 - 62.0 * out * out)
	if show <= 0.0:
		return
	var tex := PostArt.tex(l[0])
	var box := tex.get_size() / PostArt.PX
	draw_set_transform_matrix(Transform2D(turn, Vector2(l[3], l[3] * maxf(flat, 0.4)), 0.0, p + off))
	draw_texture_rect(tex, Rect2(-box / 2.0, box), false, Color(world, show))
	draw_set_transform_matrix(Transform2D.IDENTITY)
