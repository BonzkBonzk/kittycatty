class_name YardSky
extends Node2D
## 一天四个时间段的光：早上、白天、傍晚、晚上，照手机时间慢慢变。庭院的图不用重画，全部是盖上去的颜色和光。
## 几点到几点只写在 PARTS，音乐（yard_music.gd）也看这里，画面和歌才会一起换。
## 三层：世界整个染色（world.modulate）→ 雾（这一层）→ 会发亮的（_shine，相加混合：只会变亮，不会变暗）。

const PARTS := [["morning", 6.0], ["day", 10.0], ["evening", 17.0], ["night", 19.5]]          # 名字、几点开始
const TURN := 0.75               # 换段前后各几小时慢慢变
const QUICK := 1.5               # 时间突然跳了（测试版的按钮）：几秒变过去
## 每一段：tint 整个庭院乘的颜色；cat 猫和饭盆少染几成，晚上才看得清；mist 雾；cast 长影子往右几成（负的往左）；warm 天边的光；wash 整片加一点点颜色（草是黄绿色，只乘蓝色会变灰）；dark 灯和萤火虫多亮
const LOOK := {
	"morning": {"tint": Color(1.0, 0.972, 0.9), "cat": 0.3, "mist": 1.0, "cast": -0.45, "warm": Color(1.0, 0.8, 0.62, 0.075), "wash": Color(0, 0, 0), "dark": 0.0},
	"day": {"tint": Color(1, 1, 1), "cat": 0.0, "mist": 0.0, "cast": 0.0, "warm": Color(1.0, 0.8, 0.6, 0.0), "wash": Color(0, 0, 0), "dark": 0.0},
	"evening": {"tint": Color(0.985, 0.9, 0.87), "cat": 0.5, "mist": 0.0, "cast": 1.0, "warm": Color(1.0, 0.36, 0.42, 0.16), "wash": Color(0.0, 0.0, 0.03), "dark": 0.15},
	"night": {"tint": Color(0.56, 0.57, 0.77), "cat": 0.62, "mist": 0.0, "cast": 0.0, "warm": Color(0.42, 0.36, 1.0, 0.12), "wash": Color(0.035, 0.03, 0.12), "dark": 1.0}}
const LAMP := Color(1.0, 0.6, 0.16)          # 要比看起来的更橘：加在蓝色上面会变白
const FLY := Color(0.85, 1.0, 0.25)
const FLIES := 14                # 整个庭院几只萤火虫，一个画面大约看到两三只

var yard: Node2D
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
	_cast.draw.connect(_draw_cast)
	_shine.draw.connect(_draw_shine)
	now = at(hour())
	_put()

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
	yard.scoop.modulate = Color.WHITE.lerp(now.tint, 0.35)          # 铲屎的近景也染一点点，不会突然变白天
	_clear(yard.cat, now.cat)
	_clear(yard.food, now.cat)
	_clear(yard.litter, now.cat * 0.75)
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

## 少染一点颜色。k = 1 完全不染。透明度是别人在管，不动
func _clear(n: Node2D, k: float) -> void:
	n.modulate = Color(lerpf(1.0, 1.0 / now.tint.r, k), lerpf(1.0, 1.0 / now.tint.g, k), lerpf(1.0, 1.0 / now.tint.b, k), n.modulate.a)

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
		_blob(self, Vector2(x, y), Vector2(wide, 120.0 + 26.0 * (i % 2)), Color(1.0, 0.985, 0.93, 0.5 * now.mist))

static func _blob(ci: CanvasItem, p: Vector2, s: Vector2, c: Color) -> void:
	ci.draw_texture_rect(_dot, Rect2(p - s / 2.0, s), false, c)

func _draw_shine() -> void:
	if now.warm.a > 0.005:
		_shine.draw_texture_rect(_fall, Rect2(0, 0, yard.size.x, 760), false, now.warm)
	if now.wash.b > 0.004:
		_shine.draw_rect(Rect2(0, 0, yard.size.x, yard.size.y), now.wash)
	if now.dark < 0.02:
		return
	var flick := 1.0 + 0.04 * sin(_clock * 2.1)
	var shop := YardShop.SPOT                     # 小店：柜台里面亮着
	_blob(_shine, shop + Vector2(0, -52), Vector2(260, 200), Color(LAMP, 0.5 * now.dark * flick))
	_blob(_shine, shop + Vector2(0, 40), Vector2(420, 170), Color(LAMP, 0.26 * now.dark))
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
		var on: float = smoothstep(0.1, 0.9, 0.5 + 0.5 * sin(t * (0.9 + 0.05 * (i % 5)))) * smoothstep(0.5, 1.0, now.dark)
		_blob(_shine, p, Vector2(40, 40), Color(FLY, 0.4 * on))
		_blob(_shine, p, Vector2(9, 9), Color(FLY, on))
