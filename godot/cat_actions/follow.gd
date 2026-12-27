class_name FollowAction
extends WalkAction
## 跟在你后面走：你走它就走；你停，它走完自己那一步也停下 → 看你一眼 → 赶快看旁边，装没事（中间偷偷瞄一下）→ 你走，它再跟上。
##   go = true / false   镜头在走还是停。随时可以改，不用换动作
##   demo = true         自己走走停停（单独看这个动作、录影）
## 地面照 player.speed 走，脚才不会滑；镜头要跟着它，不要自己定速度。整段不要跟了就 player.play("idle") 或下一个动作。

const ROUND := 6.4                      # 停很久的话，几秒再看你一次

var demo := true
var go := true
var still := 0.0                        # 停好几秒了
var _g := 0.0                           # 停下来的样子有多少：起步时先收掉
var _end := false
var _s := 0.0

func _init(d := true) -> void:
	super()
	demo = d

func start() -> void:
	super()
	still = 0.0
	_g = 0.0

func stop() -> void:
	_end = true

func at_rest() -> bool:
	return _end and _g <= 0.001 and super()

func apply(o: Dictionary, t: float, d: float) -> void:
	var real: float = d / body.get("pace", 1.0)              # 走路的时间照步子快慢算，看你的时间不用
	_s += real
	if demo:
		go = fmod(_s, 8.6) < 2.4
	var walk := go and not _end
	if walk and stopping:                                     # 再出发：像刚开始走一样
		cyc = 0.0
		for id in legs:
			legs[id].swing = false
	stopping = not walk
	super(o, t, d)
	still = still + real if not walk and amp < 0.35 else 0.0 if walk else still
	_g = move_toward(_g, 1.0 if not walk and not _end and still > 0.0 else 0.0, real / 0.22)
	if _g <= 0.0:
		return
	var g := ss(0.0, 1.0, _g)
	var u := fmod(still, ROUND)
	var you := ss(0.10, 0.32, u) * (1.0 - ss(1.42, 1.50, u))          # 看你
	var eyes := ss(1.42, 1.52, u) * (1.0 - ss(4.1, 4.3, u))           # 眼睛先溜走
	var head := ss(1.50, 1.85, u) * (1.0 - ss(4.1, 4.5, u))           # 头再跟过去
	var sly := ss(2.75, 2.83, u) * (1.0 - ss(3.22, 3.30, u))          # 偷瞄：只有眼睛
	o.look = o.look.lerp(Vector2(-9, -4) * you + Vector2(21, -10) * (eyes - sly) + Vector2(-16, 1) * sly, g)
	o.head_rot += (-0.075 * you + 0.085 * head) * g
	o.head_off += (Vector2(-7, -5) * you + Vector2(13, -9) * head) * g
	o.ears += (-0.04 * you + 0.05 * hump(2.70, 3.0, u)) * g
	o.bob += 5.0 * hump(0.0, 0.34, still) * g                         # 停下来，身体沉一下
	o.wag += (0.10 * sin(u * 5.0) * head) * g
	o.sleepy = maxf(o.sleepy, g)
	var blink := ss(0.86, 0.95, u) * (1.0 - ss(0.99, 1.13, u))
	blink = maxf(blink, ss(3.62, 3.71, u) * (1.0 - ss(3.75, 3.89, u)))
	o.face.open = lerpf(o.face.open, (1.0 + 0.26 * you - 0.16 * head) * (1.0 - blink), g)
	o.face.puff = 0.6 * head * g
	o.face.at = (Vector2(15, -7) * head + Vector2(-8, 0) * you) * g
	o.smile *= 1.0 - g
