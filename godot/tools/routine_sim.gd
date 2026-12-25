extends SceneTree
## 四种人打开游戏头五分钟看到什么、猫一天睡多久、欠的有没有越积越多：godot4 --headless --path godot --script res://tools/routine_sim.gd
## 每人每天玩五分钟：打开先看 60 秒，摸 90 秒，再看着它到五分钟。猫每天早上和傍晚都吃得到
const DAYS := 28
const SECS := 300
var S := GameSave
var C := CatRoutine

func _init() -> void:
	S.key = "kittycatty_routine_sim"
	C.fake_zone = 480
	for who: Array in [["早上 7 点玩", [7.0]], ["晚上 9 至 11 点玩", [21.0, 22.5, 21.7, 23.0]], ["半夜 2 点玩", [2.0]], ["半夜 2 点玩（关掉适应）", [2.0]], ["时间很乱", [2.0, 13.5, 8.2, 23.3, 16.0, 6.1, 19.0, 11.0]]]:
		RoutineTable.adapt = not "关掉" in who[0]
		one(who[0], who[1])
	quit()

func one(name: String, hours: Array) -> void:
	var begin := 1798156800 - 480 * 60 + 86400
	S.fake_now = begin - 12 * 3600
	S.d = S.fresh()
	C.rng.seed = 3
	S.d.cats = {"c1": {"love": 10.0}}
	var slept := 0.0
	var secs := 0
	var most := 0.0
	var left := []
	var asleep := 0
	var woke := 0
	var first := []
	var seen := {}
	print("\n== ", name)
	for d in DAYS:
		S.d.cats.c1.love = minf(100.0, 10.0 + d * 3.5)                      # 跟照顾规则差不多快
		var t: int = begin + d * 86400 + int((hours[d % hours.size()] + (d * 7 % 5) * 0.05) * 3600)
		while S.now() < t:
			slept += 60.0 * int(C.asleep("c1"))
			secs += 60
			S.fake_now += 60
		left.append(roundi(S.d.cats.c1.nap.debt / 60.0))
		var list := []
		var n := -1
		for i in SECS:
			if i >= 60 and i < 150:
				var x := C.touch("c1")
				woke += int(x.woke)
				if x.woke:
					list.append("1:00 被你叫醒")
			var y := C.now("c1")
			if i == 0:
				asleep += int(y.asleep)
			if y.n != n:
				n = y.n
				var what: String = "睡觉" if y.asleep else "跟你玩" if y.act == "with_you" else C.act_row(y.act).name
				list.append("%d:%02d %s" % [i / 60, i % 60, what])
				seen[y.act] = seen.get(y.act, 0) + 1
			if not y.there and i % 8 == 7:
				C.arrived("c1")
			slept += int(y.asleep)
			secs += 1
			S.fake_now += 1
		C.done("c1")
		most = maxf(most, S.d.cats.c1.nap.debt)
		if d in [0, 6, 13, 27]:
			first.append("  第 %d 天（%d 档熟）：%s" % [d + 1, C.tier("c1"), "，".join(list)])
	print("\n".join(first))
	print("  一天睡 %.1f 小时；打开时在睡 %d/%d 次；要你叫醒 %d 次；作息移 %.1f 小时" % [slept / secs * 24, asleep, DAYS, woke, S.d.cats.c1.nap.shift])
	print("  最多欠 %d 分钟；每天再打开时还欠（分钟）：%s" % [most / 60, str(left)])
	print("  看到的种类：", seen.keys().size(), " ", seen)
