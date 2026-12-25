class_name StretchAction
extends CatAction
## 伸懒腰：前脚一步步伸出去 → 胸口趴低、屁股和尾巴翘高 → 打哈欠、发抖 → 前脚不动，身体往前收、后脚跟上 → 站好。
## 身体只由脊椎弯（curve_cat.gd 的 _bend），长度和粗细不变；不要再用"把线拉到另一张图"的做法。
const OUT_X := 256.0        # how far the front paws walk out; later the body follows by exactly this much
const OUT := {"FN": [[0.30, 0.62], [0.95, 1.27]], "FF": [[0.62, 0.95], [1.27, 1.60]]}
const NEAR := 18.0          # the near paw reaches a little further (as in the drawing); one small step puts it back at the end
const FOLLOW := {
	"HN": [[3.70, 4.00], [4.20, 4.45], [4.70, 4.95]],
	"HF": [[3.95, 4.20], [4.45, 4.70], [4.95, 5.20]],
}
var _root := 0.0

func _init() -> void:
	length = 5.6

func start() -> void:
	_root = 0.0

## 0 -> 1 in equal steps; also gives how high the paw is right now
func _steps(list: Array, t: float) -> Vector2:
	var r := Vector2.ZERO
	for s in list:
		var v := clampf((t - s[0]) / (s[1] - s[0]), 0.0, 1.0)
		r += Vector2(smoothstep(0.0, 1.0, v) / list.size(), sin(PI * v))
	return r

func apply(o: Dictionary, t: float, d: float) -> void:
	var far_out: float = body.get("reach", 1.0)       # in its own drawing this body reaches this much further
	var reach := OUT_X * far_out
	var low := ss(0.25, 1.65, t) * (1.0 - ss(3.45, 4.90, t))
	var full := ss(1.80, 2.15, t) * (1.0 - ss(3.05, 3.40, t))     # the long moment at the bottom
	var shake := full * sin(TAU * 7.5 * t)
	o.bow = low 
	o.tail_bow = ss(0.70, 2.10, t) * (1.0 - ss(3.70, 5.20, t)) + 0.012 * shake
	# the body follows the front paws: the floor runs back under the cat
	var root := reach * ss(3.50, 5.15, t)
	o.speed = (root - _root) / d if d > 0.0 else 0.0
	_root = root
	for id in OUT:
		var s := _steps(OUT[id], t)
		o.paws[id].off = Vector2(reach * s.x - root, -26.0 * s.y)
		o.paws[id].turn = 0.3 * s.y
		if id == "FN":
			var v := clampf((t - 4.45) / 0.3, 0.0, 1.0)
			o.paws.FN.off += Vector2(NEAR * far_out * (s.x - smoothstep(0.0, 1.0, v)), -16.0 * sin(PI * v))
	for id in FOLLOW:
		var s := _steps(FOLLOW[id], t)
		o.paws[id].off = Vector2(reach * s.x - root, -20.0 * s.y)
		o.paws[id].turn = 0.12 * s.y
	# the far hind paw starts with a small step back, to where it is in the drawing
	var far := clampf((t - 0.25) / 0.35, 0.0, 1.0)
	var back := _steps(FOLLOW.HF, t).x
	o.paws.HF.off += Vector2(body.get("hind", -59.0) * smoothstep(0.0, 1.0, far) * (1.0 - back), -14.0 * sin(PI * far))
	o.bob = 6.0 * hump(0.0, 0.5, t) + 1.6 * shake - 4.0 * hump(4.9, 5.5, t)
	o.belly = 6.0 * hump(4.95, 5.55, t)
	# the eyes close first, then the yawn squeezes them; afterwards they open slowly
	o.lid = 0.95 * ss(1.45, 1.65, t) * (1.0 - ss(3.35, 3.58, t))
	o.yawn = ss(1.75, 2.20, t) * (1.0 - ss(3.00, 3.35, t))
	o.tear = ss(2.3, 2.9, t) * (1.0 - ss(3.5, 4.0, t))
	o.head_rot = 0.05 * hump(0.4, 1.7, t) + 0.006 * shake
	# that felt good: happy eyes and a smile while it gets up again
	var end := 1.0 - ss(4.95, 5.2, t)
	o.happy = ss(3.0, 3.1, t) * end          # straight from > < to happy, the eyes do not open in between
	o.smile = ss(3.3, 3.55, t) * end
	o.look = Vector2(5, 4) * hump(0.2, 1.4, t)
	o.face.open = 1.0 - minf(maxf(o.lid / 0.95, o.happy), 1.0)          # 打哈欠到站好都舒服地闭着眼
	o.face.gape = o.yawn
	for i in 2:                 # 伸完很舒服：头顶两颗小星星
		var at := t - 4.2 - 0.16 * i
		if at > 0.0 and at < CatFx.STAR_LIFE:
			o.fx.append(["star", at, i])
