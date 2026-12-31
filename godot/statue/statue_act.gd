class_name StatueAct
extends CatAction
## 木头猫小游戏里小猫的姿势（只给 statue.gd 用）：每个「定住」的样子、跑过来、贴近看你、坐在手掌上。
## t = 0 是刚被看到，0.26 秒内收住；1 到 6 秒可以一直循环（statue.gd 的 loop）。
## 不要加趴低准备扑、举手、舔脚、招手：我看过说不要（12-29）。
const SITTING: Array[String] = ["innocent", "near", "leaf", "face", "asleep", "hug", "hat", "bfly", "plop"]

var kind := "peek"
var glad := 0.0                   # 0 到 1，被摸着：姿势不变，眯眼、头轻轻蹭
var say := 0.0                    # 0 到 1，软软叫一声，嘴小小张开
var clock := 0.0                  # 蹭的拍子，不跟着姿势重来

func _init(k := "peek") -> void:
	kind = k
	from = "sit" if k in SITTING else "stand"
	to = from
	length = INF

static func blinkat(t: float, at: Array) -> float:
	var b := 0.0
	for a: float in at:
		b = maxf(b, ss(a, a + 0.07, t) * (1.0 - ss(a + 0.11, a + 0.24, t)))
	return b

func apply(o: Dictionary, t: float, d: float) -> void:
	clock += d
	o.busy = 1.0                                    # 憋住：不呼吸、不东张西望
	o.sleepy = 1.0
	if kind == "run":
		o.run = {"cyc": t / CatRun.PERIOD, "amp": 1.0, "feet": {}}
		return
	var c := ss(0.0, 0.26, t)                       # 被看到：最后一点动作收住
	o.face.open = 1.22
	o.look = Vector2(lerpf(9.0, 0.0, c), 2.0)
	var twitch := hump(1.9, 2.15, t) - 0.7 * hump(2.15, 2.4, t) + 0.9 * hump(4.3, 4.5, t) - 0.5 * hump(4.5, 4.75, t)      # 尾巴尖忍不住
	var bl := 0.0
	match kind:
		"peek":                                     # 躲在东西后面探头
			o.look = Vector2(lerpf(-14.0, 0.0, c), 2)
			o.face.open = 1.25
			o.head_rot = 0.03
			o.ears = 0.09 * sin(t * 22.0) * (hump(1.4, 1.8, t) + hump(4.0, 4.3, t))
			bl = blinkat(t, [2.6, 2.95, 5.2])
		"bow":                                      # 伸懒腰，屁股和尾巴忍不住动
			var far: float = body.get("reach", 1.0)
			o.bow = 1.0
			o.tail_bow = 1.0
			o.paws.FN.off = Vector2(274.0 * far, 0)
			o.paws.FF.off = Vector2(256.0 * far, 0)
			o.paws.HF.off = Vector2(body.get("hind", -59.0), 0)
			var butt := hump(2.4, 2.65, t) - hump(2.65, 2.9, t) + 0.8 * hump(2.9, 3.12, t)
			o.hip_y = 5.0 * butt
			o.wag = 0.30 * butt + 0.26 * hump(4.2, 4.5, t) - 0.16 * hump(4.5, 4.8, t) + 0.35 * (1.0 - c)
			o.look = Vector2(lerpf(9.0, 0.0, c), -3.0)
			o.face.open = 1.25
			bl = blinkat(t, [1.4, 3.8, 5.4])
		"skid":                                     # 跑到一半被看到：迈着大步定住
			_pose(o, {"x": lerpf(14.0, 0.0, c), "y": -4.0, "pitch": -2.0, "long": 1.03, "hx": lerpf(16.0, 0.0, c), "hy": -4.0, "hr": lerpf(0.06, -0.06, c), "t0": -0.30 * c, "t1": 0.04 + 0.22 * twitch,
				"FF": [52.0, 6.0, -14.0], "FN": [10.0, 10.0, 8.0], "HF": [6.0, 0.0, 0.0], "HN": [-34.0, 0.0, 22.0]})
			o.face.open = 1.32
			o.face.oh = 0.5 * (1.0 - ss(0.9, 1.3, t))
			bl = blinkat(t, [1.4, 1.75, 4.8])
		"innocent":                                 # 坐着看别的地方，再偷偷瞄一眼
			var peek := ss(1.7, 1.82, t) * (1.0 - ss(2.7, 2.82, t)) + ss(4.2, 4.3, t) * (1.0 - ss(4.8, 4.9, t))
			o.head_rot = -0.06
			o.head_off = Vector2(8, -6)
			o.face.at = Vector2(9, -7)
			o.look = Vector2(18, -7).lerp(Vector2(-14, 3), peek)
			o.face.open = 1.08
			o.wag = 0.34 * (hump(3.2, 3.5, t) - 0.6 * hump(3.5, 3.8, t))
			bl = blinkat(t, [1.2, 3.4, 5.5])
		"leaf":                                     # 头上顶一片叶子，假装是盆栽
			o.head_off = Vector2(0, lerpf(-10.0, 3.0, c))
			o.look = Vector2(0, lerpf(-14.0, 1.0, ss(0.9, 1.1, t)) if t < 3.0 else lerpf(1.0, -14.0, ss(3.6, 3.75, t) * (1.0 - ss(4.6, 4.75, t))))
			o.wag = 0.28 * (hump(2.1, 2.35, t) - 0.6 * hump(2.35, 2.6, t))
			bl = blinkat(t, [2.6, 5.2])
		"face":                                     # 贴到画面：眨两下 → 闻一闻 → 碰鼻子（1.75 秒）→ 眯眼 → 睁大准备扑
			o.face.open = lerpf(1.18, 1.30, ss(3.2, 3.4, t))
			o.head_rot = -0.05 + 0.03 * sin(t * 2.2) * (1.0 - ss(1.3, 1.6, t))
			o.look = Vector2(0, 1)
			o.face.sniff = maxf(0.0, sin(t * 19.0)) * ss(0.8, 0.9, t) * (1.0 - ss(1.4, 1.5, t))
			var happy := ss(1.68, 1.78, t) * (1.0 - ss(2.95, 3.05, t))
			o.face.joy = happy
			o.face.blush = 0.65 + 0.35 * happy
			o.ears = -0.05 * ss(3.1, 3.3, t) + 0.05 * hump(0.5, 0.7, t)
			bl = blinkat(t, [0.35, 1.2])
		"asleep":                                   # 等到睡着了，头一点一点；6 秒一轮
			var nod := 0.5 - 0.5 * cos(TAU * t / 6.0)
			o.head_rot = 0.13 + 0.02 * nod
			o.head_off = Vector2(2.0, 52.0 + 7.0 * nod + 2.5 * sin(TAU * t / 3.0))
			o.droop = 0.26
			o.look = Vector2.ZERO
			o.face.open = 0.0
			o.face.blush = 0.8
			for i in 5:
				var a := fposmod(t - 1.2 * i, 6.0)
				if a < CatFx.Z_LIFE:
					o.fx.append(["z", a, 1.0, [0, 1, 2, 3, 1][i]])
			o.wag = 0.12 * sin(TAU * t / 6.0)
		"hat":                                      # 头上顶着东西，动都不敢动，只有眼睛往上瞄
			o.head_off = Vector2(0, lerpf(-10.0, 3.0, c))
			var up := ss(1.0, 1.15, t) * (1.0 - ss(1.9, 2.0, t)) + ss(3.6, 3.75, t) * (1.0 - ss(4.6, 4.75, t))
			o.look = Vector2(lerpf(0.0, 3.0, up), lerpf(1.0, -14.0, up))
			o.wag = 0.28 * (hump(2.1, 2.35, t) - 0.6 * hump(2.35, 2.6, t))
			bl = blinkat(t, [2.6, 5.2])
		"bfly":                                     # 蝴蝶停在鼻子上：憋着气盯住它
			o.head_off = Vector2(0, lerpf(-6.0, 2.0, c))
			o.head_rot = 0.02
			o.look = Vector2(0, 8)
			o.face.open = 1.30
			o.face.blush = 0.9
			o.ears = 0.07 * sin(t * 24.0) * hump(1.7, 2.1, t)
			o.wag = 0.34 * twitch
			bl = blinkat(t, [2.9, 3.1, 5.3])
		"plop":                                     # 在跑的时候被抓到：吓一跳，跌坐下来，然后不好意思地笑
			var sh := 1.0 - ss(0.55, 0.85, t)
			o.face.open = lerpf(1.12, 1.48, sh)
			o.face.oh = sh
			o.head_off = Vector2(-14.0 * sh, 12.0 * hump(0.16, 0.6, t) - 6.0 * sh)
			o.head_rot = -0.05 * sh + 0.05 * sin((t - 0.2) * 17.0) * hump(0.2, 0.95, t)
			o.ears = -0.16 * sh
			o.look = Vector2(0, -3)
			var grin := ss(0.95, 1.0, t) * (1.0 - ss(2.5, 2.55, t))
			o.face.joy = float(grin > 0.5)
			if grin > 0.5:
				o.face.open = 1.0
			o.face.blush = lerpf(0.95, 0.5, sh)
			o.wag = 0.30 * twitch + 0.4 * sh
			bl = blinkat(t, [0.72, 3.4, 5.0])
		"hug":                                      # 坐在两只手掌上，眯眼、抬头喵一声；6 秒一轮，只叫第一次
			var u := fmod(t, 6.0)
			var joy := 1.0 - ss(3.02, 3.12, u) * (1.0 - ss(4.4, 4.5, u))
			o.head_off = Vector2(0, 6) + Vector2(3.0 * sin(TAU * u / 3.0), 3.0 * cos(TAU * u / 3.0))
			o.head_rot = 0.02 - 0.035 * sin(TAU * u / 3.0)
			o.wag = 0.12 * sin(TAU * u / 1.5)
			o.face.joy = joy
			o.face.open = lerpf(1.12, 1.0, joy)
			o.face.blush = 0.95
			o.look = Vector2(0, -3)
			o.face.meow = 0.8 * ss(3.3, 3.42, t) * (1.0 - ss(3.7, 3.9, t))
		"near":                                     # 脚边，抬头看你
			o.head_off = Vector2(0, lerpf(6.0, -10.0, c))
			o.head_rot = lerpf(0.02, -0.10, c)
			o.look = Vector2(-1, -5)
			o.face.at = Vector2(0, -7)
			o.face.open = 1.28
			o.face.blush = 0.8
			o.ears = 0.05 * hump(2.4, 2.65, t) - 0.05 * hump(4.4, 4.6, t)
			o.wag = 0.34 * twitch
			bl = blinkat(t, [1.5, 3.4, 3.75, 5.4])
	if not kind in ["asleep", "face", "hug", "plop"]:              # 被抓到那一下：眼睛睁大、耳朵一竖
		var pop := hump(-0.12, 0.62, t) if t < 0.62 else 0.0
		o.face.open += 0.26 * pop
		if o.has("run"):
			o.run.pose.ears = [o.run.pose.ears[0] + 0.55 * pop, o.run.pose.ears[1] - 0.55 * pop]
		else:
			o.ears -= 0.08 * pop
	if bl > 0.45 and glad < 0.5:                    # 半闭的眼停住会像不爽：直接闭上再睁开
		o.face.open = 0.0
	if glad > 0.0:
		o.face.open = lerpf(o.face.open, 1.0, glad) if kind != "asleep" else 0.0
		o.face.joy = maxf(o.face.joy, glad) if kind != "asleep" else 0.0
		o.face.blush = maxf(o.face.blush, 0.95 * glad)
		o.face.oh *= 1.0 - glad
		o.look = o.look.lerp(Vector2(0, -3), glad)
		var rub := sin(TAU * clock) * glad
		if o.has("run"):
			o.run.pose.head = [o.run.pose.head[0] + Vector2(4.0 * rub, 2.0 * absf(rub)), o.run.pose.head[1] + 0.03 * rub]
		else:
			o.head_rot += 0.03 * rub
			o.head_off += Vector2(4.0 * rub, 2.0 * absf(rub))
	o.face.joy = float(o.face.joy > 0.5)            # 眯眼也一样：半眯的那几格眼睛像黑色半月，直接换
	if kind != "asleep":
		o.face.meow = maxf(o.face.get("meow", 0.0), 0.55 * say)

func _pose(o: Dictionary, q: Dictionary) -> void:
	var p := {"amp": 1.0, "x": q.x, "y": q.y, "pitch": q.pitch, "arch": 0.0, "long": q.long, "head": [Vector2(q.hx, q.hy), q.hr], "tail": [q.t0, q.t1], "ears": [0.0, 0.0], "smile": 0.0, "up": 0.0, "spin": 0.0, "feet": {}}
	for id: String in ["HN", "HF", "FN", "FF"]:
		p.feet[id] = q.get(id, [0.0, 0.0, 0.0])
	o.run = {"pose": p}
