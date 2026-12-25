extends SceneTree
## 每天晚上 9 点上线一次、照常摸和喂，各档第几天到：godot4 --headless --path godot --script res://tools/care_sim.gd
## 猫砂盆哪天买到是照旧的金币模拟（第 2、10、24、41 天）；金币重算后要改这里
const BOX_DAY := [2, 10, 24, 41]

func run(secs: float, play: bool, clean: bool, every := 1) -> Array:
	var S := GameSave
	S.key = "kittycatty_care_sim"
	S.fake_now = 1798000000
	while S.day_of(S.fake_now) == S.day_of(S.fake_now + 3 * 3600):     # 当地 21:00 前后
		S.fake_now += 60
	S.d = S.fresh()
	S.d.cats = {"c1": {"name": "测试", "body": "mid", "love": CatCare.START_LOVE}}
	var got := [0, 0, 0, 0]
	for day in range(1, 121):
		if (day - 1) % every == 0:
			CatCare.pet("c1", "head", secs)
			CatCare.feed("c1", "right")
			if play:
				CatCare.play("c1", CatCare.FILL_SECS)
			if clean:
				S.d.own.box = BOX_DAY.filter(func(b: int) -> bool: return b < day).size()     # 买了隔天才用得到
				S.cleaned()
			for i in 4:
				if got[i] == 0 and CatCare.tier("c1") > i:
					got[i] = day
		S.fake_now += 86400
	return got

func _init() -> void:
	print("第几天解锁：下巴 / 背 / 尾巴根和脚掌 / 肚子（0 = 120 天内没到）")
	print("设计写的                  3-4 / 9 / 14-15 / 20")
	for a: Array in [["摸满 + 喂 + 玩 + 清理  ", 60.0, true, true], ["没有玩（逗猫棒没做好）", 60.0, false, true], ["只摸和喂              ", 60.0, false, false], ["只摸 20 秒，喂、清理   ", 20.0, false, true], ["两天上线一次，全做     ", 60.0, true, true, 2]]:
		print(a[0], "  ", " / ".join(run.callv(a.slice(1)).map(str)))
	quit()
