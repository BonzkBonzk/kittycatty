class_name YardSky
extends Node2D
## 一天五个时间段的光：半夜、早上、白天、傍晚、晚上，照手机时间慢慢变。庭院的图不用重画，全部是盖上去的颜色和光。
## 几点到几点只写在 PARTS，音乐（yard_music.gd）也看这里，画面和歌才会一起换。
## 三层：世界整个染色（world.modulate）→ 雾（这一层）→ 会发亮的（_shine，相加混合：只会变亮，不会变暗）。

const PARTS := [["late", 0.0], ["morning", 6.0], ["day", 10.0], ["evening", 17.0], ["night", 19.5]]          # 名字、几点开始
const TURN := 0.75               # 换段前后各几小时慢慢变
const QUICK := 1.5               # 时间突然跳了（测试版的按钮）：几秒变过去
## 每一段：tint 整个庭院乘的颜色；cat 猫少染几成，晚上才看得清（只有猫；饭盆、猫砂盆、篮子跟庭院一样暗，我说的，12-30）；mist 雾；cast 长影子往右几成（负的往左）；warm 天边的光；wash 整片加一点点颜色（草是黄绿色，只乘蓝色会变灰）；dark 灯和萤火虫多亮；shop 小店的灯；rays 斜斜的晨光；moon 月亮和星星
const LOOK := {
	"morning": {"tint": Color(0.87, 0.93, 0.965), "cat": 0.5, "mist": 0.85, "cast": -1.0, "warm": Color(1.0, 0.36, 0.3, 0.2), "wash": Color(0.0, 0.0, 0.02), "dark": 0.0, "shop": 0.0, "rays": 1.0, "moon": 0.0},
	"day": {"tint": Color(1, 1, 1), "cat": 0.0, "mist": 0.0, "cast": 0.0, "warm": Color(1.0, 0.8, 0.6, 0.0), "wash": Color(0, 0, 0), "dark": 0.0, "shop": 0.0, "rays": 0.0, "moon": 0.0},
	"evening": {"tint": Color(0.985, 0.9, 0.87), "cat": 0.5, "mist": 0.0, "cast": 1.0, "warm": Color(1.0, 0.36, 0.42, 0.16), "wash": Color(0.0, 0.0, 0.03), "dark": 0.15, "shop": 0.15, "rays": 0.0, "moon": 0.0},
	"night": {"tint": Color(0.56, 0.57, 0.77), "cat": 0.62, "mist": 0.0, "cast": 0.0, "warm": Color(0.42, 0.36, 1.0, 0.12), "wash": Color(0.035, 0.03, 0.12), "dark": 1.0, "shop": 1.0, "rays": 0.0, "moon": 1.0},
	"late": {"tint": Color(0.45, 0.49, 0.68), "cat": 0.7, "mist": 0.0, "cast": 0.0, "warm": Color(0.1, 0.25, 0.8, 0.10), "wash": Color(0.0, 0.015, 0.09), "dark": 1.0, "shop": 0.9, "rays": 0.0, "moon": 1.0}}
const LAMP := Color(1.0, 0.6, 0.16)          # 要比看起来的更橘：加在蓝色上面会变白
const RING := [Vector2(-78, -158), Vector2(-86, -146), Vector2(-94, -133), Vector2(-100, -120), Vector2(-88, -99), Vector2(-76, -110), Vector2(-63, -99), Vector2(-50, -110), Vector2(-38, -99), Vector2(-25, -110), Vector2(-13, -99), Vector2(0, -110), Vector2(13, -99), Vector2(25, -110), Vector2(38, -99), Vector2(50, -110), Vector2(63, -99), Vector2(76, -110), Vector2(88, -99), Vector2(78, -158), Vector2(86, -146), Vector2(94, -133), Vector2(100, -120)]          # 小店那圈灯泡在哪（shop_art.py 的 RING 乘 K）
const FLY := Color(0.85, 1.0, 0.25)
const FLIES := 14                # 整个庭院几只萤火虫，一个画面大约看到两三只

const MONTH := 29.530588         # 月亮圆缺一次几天
const POND := Vector2(655, 565)  # 倒影在池塘哪里

const PALE := "shader_type canvas_item; uniform vec4 haze; void fragment() { COLOR.rgb = mix(COLOR.rgb, haze.rgb, haze.a); }"

var yard: Node2D
var _far := Node2D.new()         # 月亮和星星：在远处的树、围栏、小店和大树后面
var _glint := Node2D.new()
var _pale := ShaderMaterial.new()          # 远处的树用的
var _haze := Color(0, 0, 0, 0)
var _pool := Node2D.new()        # 池塘里的倒影
var now := {}                    # 现在的样子，LOOK 那几格混出来的
var _shine := Node2D.new()
var _cast := Node2D.new()        # 长影子，在地上的影子那层
var _sig := 0
var _clock := 0.0
var _ask := 0.0
static var _dot: GradientTexture2D       # 一团软软的光
static var _fall: GradientTexture2D      # 上面亮、往下淡

func setup(y: Node2D) -> void:
	yard = y
	if _dot == null:
		_dot = _soft(GradientTexture2D.FILL_RADIAL, Vector2(0.5, 0.5), Vector2(1.0, 0.5))
		_fall = _soft(GradientTexture2D.FILL_LINEAR, Vector2(0, 0), Vector2(0, 1))
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_shine.material = add
	add_child(_shine)
	yard.shadows.add_child(_cast)
	_put_far()
	_glint.material = add
	_glint.show_behind_parent = true              # 光晕在月亮后面，月亮才不会糊成一片白
	_far.add_child(_glint)
	_pool.material = add
	yard.ground.add_child(_pool)
	_pool.draw.connect(_draw_pool)
	_far.draw.connect(_draw_moon)
	_glint.draw.connect(_draw_stars)
	_cast.draw.connect(_draw_cast)
	_shine.draw.connect(_draw_shine)
	now = at(hour())
	_put()

## 月亮和星星放在草地图前面、远处的树后面，树才挡得住月亮和光晕。
## 盖淡的那层原本在树前面；放到树前面月亮会被盖灰，所以它移到月亮后面，树自己用 PALE 变淡，看起来一样
func _put_far() -> void:
	var all: Array[Node] = yard.ground.get_children()
	for n in all:
		if not n is ColorRect:
			continue
		_haze = n.color
		_pale.shader = Shader.new()
		_pale.shader.code = PALE
		var first := -1
		for i in n.get_index():
			if all[i] is Sprite2D:                    # 草地的图
				continue
			if first < 0:
				first = i
			for q in all[i].get_children():
				q.material = _pale
		if first >= 0:
			yard.ground.move_child(n, first)
		n.add_sibling(_far)
		return

static func _soft(how: GradientTexture2D.Fill, from: Vector2, to: Vector2) -> GradientTexture2D:
	var g := Gradient.new()
	g.offsets = [0.0, 0.25, 0.5, 0.75, 1.0]
	g.colors = [Color(1, 1, 1, 1), Color(1, 1, 1, 0.84), Color(1, 1, 1, 0.5), Color(1, 1, 1, 0.16), Color(1, 1, 1, 0)]          # 中间平、边很软，不会尖尖一点
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = how
	t.fill_from = from
	t.fill_to = to
	t.width = 128
	t.height = 128
	return t

static func hour() -> float:
	var l: Dictionary = GameSave._local(GameSave.now())
	return l.hour + l.minute / 60.0 + l.second / 3600.0

## 现在是哪一段，音乐也用这个
static func part(h := hour()) -> String:
	var out: String = PARTS[-1][0]
	for p: Array in PARTS:
		if h >= p[1]:
			out = p[0]
	return out

## 几点看起来怎样：换段的前后慢慢混过去
static func at(h: float) -> Dictionary:
	for i in PARTS.size():
		var off := wrapf(h - PARTS[i][1], -12.0, 12.0)
		if absf(off) < TURN:
			return mix(LOOK[PARTS[i - 1][0]], LOOK[PARTS[i][0]], smoothstep(-TURN, TURN, off))
	return LOOK[part(h)].duplicate()

static func mix(a: Dictionary, b: Dictionary, k: float) -> Dictionary:
	var out := {}
	for id: String in a:
		out[id] = lerp(a[id], b[id], k)
	return out

func live(d: float) -> void:
	_clock += d
	var want := at(hour())
	now = mix(now, want, 1.0 - exp(-d * 3.0 / QUICK))
	_put()

func _put() -> void:
	transform = yard.world.transform
	modulate.a = 1.0 - smoothstep(0.0, 0.4, yard.scoop.zoom) if yard.scoop.state != "" else 1.0
	yard.world.modulate = now.tint
	_pale.set_shader_parameter("haze", Color(_haze * now.tint, _haze.a))          # 淡色也要跟着染夜色
	yard.scoop.modulate = Color.WHITE.lerp(Color(now.tint.r, now.tint.g, now.tint.b * (1.0 + 0.35 * now.dark)), 0.75)          # 铲屎的近景也是晚上，留一点亮才看得清要铲哪里
	var in_scoop: Color = yard.scoop.modulate
	yard.scoop._cat.modulate = Color(1.0 / in_scoop.r, 1.0 / in_scoop.g, 1.0 / in_scoop.b).lerp(Color.WHITE, 0.5)          # 猫比较亮，跟庭院里一样
	_clear(yard.cat, now.cat)
	yard.cat.player.eat.ground_shade.modulate = Color(1.0 / yard.cat.modulate.r, 1.0 / yard.cat.modulate.g, 1.0 / yard.cat.modulate.b)
	for s: Sprite2D in yard.cat.player.eat._dish:          # 正在吃的那个盆挂在猫身上，不跟着猫提亮
		s.modulate = yard.cat.player.eat.ground_shade.modulate
	if is_instance_valid(yard.shop.lights):
		_clear(yard.shop.lights, now.dark)
		yard.shop.lights.modulate.a = smoothstep(0.05, 0.6, now.shop)
	for id: String in YardGoods.LIT:                 # 亮着的灯自己不会变暗
		var it: Dictionary = yard.goods.placed.get(id, {})
		if not it.is_empty():
			_clear(it.nodes[-1], (0.8 if id == "lamp" else 0.3) * it.lit * now.dark)
	if absf(now.cast) > 0.02:
		_cast.queue_redraw()                         # 猫会走
	var sig := hash([snappedf(now.cast, 0.01), yard.items.map(func(it: Dictionary) -> Array: return [it.foot, it.kind]), yard.tree.level])
	if sig != _sig:
		_sig = sig
		_cast.queue_redraw()
	queue_redraw()
	_shine.queue_redraw()
	_far.visible = now.moon > 0.02
	_pool.visible = _far.visible
	if _far.visible:
		_far.queue_redraw()
		_glint.queue_redraw()
		_pool.queue_redraw()

## 今天的月亮是 8 种里的哪一种，照真的日期：0 新月、2 上弦、4 满月、6 下弦
static var pretend := -1         # 测试版的按钮：假装是哪一种
static func phase(at_ := GameSave.now()) -> int:
	if pretend >= 0:
		return pretend
	return int(roundf(fposmod((at_ - 947182440) / 86400.0, MONTH) / MONTH * 8.0)) % 8          # 2000-01-06 18:14 UTC 是新月

## 亮的那一块的形状。右边亮 = 越来越圆
static func moon_shape(ph: int, r: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var side := 1.0 if ph <= 4 else -1.0
	var bulge := -cos(TAU * ph / 8.0)                 # 明暗交界往哪边鼓：-1 新月，0 半月，1 满月
	for i in 33:
		out.append(Vector2.from_angle(-PI / 2.0 + PI * i / 32.0) * Vector2(side * r, r))
	for i in range(1, 32):
		var v := Vector2.from_angle(PI / 2.0 - PI * i / 32.0)
		out.append(Vector2(-side * bulge * r * v.x, r * v.y))
	return out

## 月亮很远，庭院滑动时它几乎不动。iPhone 会把最上面一段弄糊，月亮要在那一段下面（跟金币那排一样高）
func moon_at() -> Vector2:
	var y: float = yard.top() + maxf((yard.talk.top + 22.0) * yard.talk.unit / yard.zoom, 96.0) if yard.talk.top > 90.0 else yard.top() + 96.0
	return Vector2(yard.look_x + 52.0 - (yard.look_x - yard.tree.position.x) * 0.035, y)

func _draw_moon() -> void:
	var ph := phase()
	var c := moon_at()
	var k := Color(1.0 / now.tint.r, 1.0 / now.tint.g, 1.0 / now.tint.b)          # 不被夜色染暗
	var r := 27.0
	_far.draw_set_transform(c, 0.42)                  # 马来西亚的月亮是斜斜躺着的
	_far.draw_circle(Vector2.ZERO, r, Color(k * Color("a9a6cf"), 0.3 * now.moon), true, -1.0, true)
	if ph > 0:
		var s := moon_shape(ph, r)
		var edge := s.duplicate()
		edge.append(s[0])
		_far.draw_colored_polygon(s, Color(k * Color("fbe9bd"), now.moon))
		for q: Array in [[Vector2(9, -9), 4.6], [Vector2(15, 5), 3.2], [Vector2(-8, 8), 5.2], [Vector2(-12, -9), 3.0], [Vector2(5, 14), 2.6]]:
			if Geometry2D.is_point_in_polygon(q[0] * 1.25, s) and Geometry2D.is_point_in_polygon(q[0] * 0.75, s):
				_far.draw_circle(q[0], q[1], Color(k * Color("ecd096"), now.moon), true, -1.0, true)
		_far.draw_polyline(edge, Color(k * Color("d9b98c"), 0.8 * now.moon), 1.6, true)
	_far.draw_set_transform(Vector2.ZERO)

## 池塘里的倒影，跟着水晃。在地面那层，猫走过会挡住它
func _draw_pool() -> void:
	var full := 0.5 - 0.5 * cos(TAU * phase() / 8.0)
	if phase() == 0:
		return
	for i in 7:
		var wide := [30.0, 44.0, 50.0, 46.0, 38.0, 26.0, 16.0][i] as float * (0.45 + 0.55 * full) * (1.0 + 0.14 * sin(_clock * 1.6 + i * 1.3))
		_blob(_pool, POND + Vector2(5.0 * sin(_clock * 1.1 + i * 1.9), i * 7.0 - 18.0), Vector2(wide * 1.5, 8), Color(1.0, 0.92, 0.62, 0.75 * now.moon))

## 星星：没有月亮的晚上最多
func _draw_stars() -> void:
	var ph := phase()
	var full := 0.5 - 0.5 * cos(TAU * ph / 8.0)
	_blob(_glint, moon_at(), Vector2(210, 210), Color(0.85, 0.8, 0.6, (0.12 + 0.34 * full) * now.moon))
	var many := int(lerpf(90.0, 46.0, full))
	for i in many:
		var p := Vector2(fposmod(i * 613.7, yard.size.x) + (yard.look_x - yard.size.x / 2.0) * 0.6, yard.top() + 14.0 + fposmod(i * 97.3, 172.0 - yard.top()))
		if p.distance_to(moon_at()) < 48.0:
			continue
		var on := 0.55 + 0.45 * sin(_clock * (0.7 + 0.13 * (i % 7)) + i * 2.1)
		_blob(_glint, p, Vector2.ONE * (7.0 + 3.0 * (i % 3)), Color(1.0, 0.95, 0.8, on * now.moon))

## 少染一点颜色。k = 1 完全不染。透明度是别人在管，不动
func _clear(n: Node2D, k: float) -> void:
	n.modulate = Color(lerpf(1.0, 1.0 / now.tint.r, k), lerpf(1.0, 1.0 / now.tint.g, k), lerpf(1.0, 1.0 / now.tint.b, k), n.modulate.a)
	var s: Variant = n.get("ground_shade")          # 地上的影子照旧染夜色
	if s is Node2D:
		s.modulate = Color(1.0 / n.modulate.r, 1.0 / n.modulate.g, 1.0 / n.modulate.b)

## 站着的东西拉出长长的影子：同一张图压扁、放倒、涂黑
func _draw_cast() -> void:
	if absf(now.cast) < 0.02:
		return
	var ink := Color(0.32, 0.2, 0.3, 0.13 * absf(now.cast))
	for it: Dictionary in yard.items:
		if it.data.get("layer", "") != "stand" or not it.has("nodes") or it.kind == "food":
			continue
		var fall := Transform2D(Vector2(1, 0), Vector2(-0.75 * now.cast, -0.3 * absf(now.cast)), it.foot)
		var dark := Color(ink, ink.a * (0.6 if it.kind == "tree" else 1.0))
		var n: Node2D = it.nodes[-1]
		for s: Node in n.get_children():
			if s is Sprite2D:
				var r: Rect2 = s.region_rect if s.region_enabled else Rect2(Vector2.ZERO, s.texture.get_size())
				_cast.draw_set_transform_matrix(fall * Transform2D(0.0, n.position - it.foot) * s.transform)
				_cast.draw_texture_rect_region(s.texture, Rect2(Vector2.ZERO, r.size), r, dark)
	_cast.draw_set_transform_matrix(Transform2D.IDENTITY)
	var low := [[yard.food.spot, 90.0], [yard.cat.position, 150.0]]          # 猫、饭盆、猫砂盆：矮矮的一片
	if yard.litter.box() > 0:
		low.append([yard.litter.position, 170.0])
	for q: Array in low:
		_blob(_cast, q[0] + Vector2(q[1] * 0.28 * now.cast, 2), Vector2(q[1] * 1.35, 34), Color(ink, ink.a * 1.5))

## 雾：几条很宽很淡的白，慢慢飘
func _draw() -> void:
	if now.mist < 0.02:
		return
	for i in 9:
		var wide := 620.0 + 90.0 * (i % 3)
		var x := fposmod(i * 370.0 + _clock * (5.0 + i % 4 * 2.0), yard.size.x + wide) - wide / 2.0
		var y: float = [300.0, 235.0, 372.0][i % 3] + 6.0 * sin(_clock * 0.2 + i)
		_blob(self, Vector2(x, y), Vector2(wide, 120.0 + 26.0 * (i % 2)), Color(1.0, 0.985, 0.95, minf(0.5 * now.mist, 0.7)))

static func _blob(ci: CanvasItem, p: Vector2, s: Vector2, c: Color) -> void:
	ci.draw_texture_rect(_dot, Rect2(p - s / 2.0, s), false, c)

func _draw_shine() -> void:
	if now.warm.a > 0.005:
		_shine.draw_texture_rect(_fall, Rect2(0, 0, yard.size.x, 760), false, now.warm)
		_shine.draw_rect(Rect2(0, yard.top(), yard.size.x, -yard.top()), now.warm)          # 拉远后上面多出来的
	if now.rays > 0.02:                           # 从左上角斜斜照进来的晨光
		for i in 7:
			var x := 140.0 + i * 470.0 + 26.0 * sin(_clock * 0.13 + i)
			var w := 120.0 + 50.0 * (i % 3)
			var a: float = (0.1 + 0.025 * sin(_clock * 0.4 + i * 1.7)) * now.rays
			var up: float = yard.top()                    # 从画面最上面开始
			var l := x + 0.525 * up
			_shine.draw_polygon([Vector2(l, up), Vector2(l + w / 2.0, up), Vector2(x + w * 0.9 + 420, 800), Vector2(x + 420 - w * 0.3, 800)], [Color(1, 0.72, 0.5, 0), Color(1, 0.72, 0.5, a), Color(1, 0.72, 0.5, 0), Color(1, 0.72, 0.5, 0)])
			_shine.draw_polygon([Vector2(l + w / 2.0, up), Vector2(l + w, up), Vector2(x + w * 1.8 + 420, 800), Vector2(x + w * 0.9 + 420, 800)], [Color(1, 0.72, 0.5, a), Color(1, 0.72, 0.5, 0), Color(1, 0.72, 0.5, 0), Color(1, 0.72, 0.5, 0)])
	if now.wash.b > 0.004:
		_shine.draw_rect(Rect2(0, -yard.MORE, yard.size.x, yard.size.y + yard.MORE * 2.0), now.wash)
	if now.dark < 0.02:
		return
	var flick := 1.0 + 0.04 * sin(_clock * 2.1)
	var shop := YardShop.SPOT                     # 小店：一圈小灯泡，每颗只有一点点光，轮流轻轻亮暗
	for i in RING.size():
		_blob(_shine, shop + RING[i], Vector2(30, 30), Color(LAMP, (0.13 + 0.04 * sin(_clock * 1.3 + i * 2.1)) * now.shop))
	_blob(_shine, shop + Vector2(0, -70), Vector2(260, 170), Color(LAMP, 0.2 * now.shop * flick))
	_blob(_shine, shop + Vector2(0, 40), Vector2(420, 170), Color(LAMP, 0.15 * now.shop))
	for id: String in YardGoods.LIT:              # 买了的灯：跟着它自己的开关
		var it: Dictionary = yard.goods.placed.get(id, {})
		if it.is_empty():
			continue
		var one := id == "lamp"
		var far := 330.0 if one else 470.0
		if not one:                               # 星星一颗一颗亮
			for k in 5:
				_blob(_shine, it.foot + Vector2([-103, -54, -2, 52, 101][k], [-111, -95, -89, -95, -111][k]), Vector2(84, 84), Color(LAMP, 0.1 * now.dark * it.lit * (0.8 + 0.2 * sin(_clock * 1.7 + k * 1.9))))
		_blob(_shine, it.foot + Vector2(0, -120 if one else -80), Vector2(far, 270), Color(LAMP, (0.42 if one else 0.14) * now.dark * it.lit * flick))
		_blob(_shine, it.foot + Vector2(0, 6), Vector2(far * 1.2, 150), Color(LAMP, (0.3 if one else 0.16) * now.dark * it.lit))
	for i in FLIES:                               # 萤火虫：慢慢绕，一亮一暗，各有各的拍子
		var home := Vector2(fposmod(i * 787.0, yard.size.x - 160.0) + 80.0, 350.0 + fposmod(i * 211.0, 430.0))
		var t := _clock + i * 7.3
		var p := home + Vector2(46.0 * sin(t * 0.31) + 14.0 * sin(t * 0.83), 26.0 * sin(t * 0.43) + 8.0 * sin(t * 1.1))
		var on: float = smoothstep(0.1, 0.9, 0.5 + 0.5 * sin(t * (0.9 + 0.05 * (i % 5)))) * smoothstep(0.5, 1.0, now.dark) * smoothstep(60.0, 110.0, p.distance_to(yard.cat.position + Vector2(0, -60)))          # 不在猫脸上亮
		_blob(_shine, p, Vector2(40, 40), Color(FLY, 0.4 * on))
		_blob(_shine, p, Vector2(9, 9), Color(FLY, on))
