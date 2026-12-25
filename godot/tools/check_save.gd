extends SceneTree
## 存档和金币的检查：godot4 --headless --path godot --script res://tools/check_save.gd
var bad := 0
func ok(name: String, yes: bool) -> void:
	if not yes:
		bad += 1
	print("合格  " if yes else "不合格  ", name)

func _init() -> void:
	var S := GameSave
	S.key = "kittycatty_test"
	for k in ["", "_bak", "_bad"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://kittycatty_test%s.json" % k))
	var T := 1798000000
	S.fake_now = T
	S.load_all()
	ok("新存档：0 金币、1 坨、藏 10 金币、主人是？？？", S.d.coins == 0 and S.d.poop.list.size() == 1 and S.d.poop.list[0].hide == "coin10" and S.cat_name(S.d.poop.list[0].cat) == "？？？")
	S.fake_now = T + 90000
	S.settle()
	ok("还没领养：不会多", S.d.poop.list.size() == 1)
	S.d.cats = {"c1": {"name": "奶油", "body": "mid", "love": 10.0}}
	S.d.poop.list = []
	S.d.extra = {"future": 7}
	S.d.yard = {"v": 1, "things": [{"id": 3, "kind": "rock", "x": 5.5}]}
	S.save()
	for days in [1, 3, 30]:
		S.load_all()
		S.d.poop.list = []
		var t0: int = S.fake_now
		S.d.poop.last = t0
		S.fake_now += days * 86400
		S.settle()
		var l: Array = S.d.poop.list
		ok("离开 %d 天：%d 坨" % [days, l.size()], l.size() == mini(9, 6 * days))
		var ats := l.map(func(q: Dictionary) -> int: return q.at)
		var uniq := {}
		for a: int in ats:
			uniq[a / 60] = 1
		ok("  时间不在未来、不早于离开、不同一分钟", ats.max() <= S.fake_now and ats.min() > t0 and uniq.size() == l.size())
		var near := 999.0
		for i in l.size():
			for j in i:
				near = minf(near, (ScoopLayer.where(l[i]) - ScoopLayer.where(l[j])).length())
		ok("  不叠在一起（最近 %.0f 点）" % near, near > 34.0)
		S.save()
		var before := str(l.map(func(q: Dictionary) -> Array: return [q.cat, int(q.at)]))
		S.load_all()
		ok("  再打开时间不变", str(S.d.poop.list.map(func(q: Dictionary) -> Array: return [q.cat, int(q.at)])) == before)
	var once := 0
	S.d.poop.list = []
	S.d.poop.last = S.fake_now
	for i in 96:                      # 一天开 96 次跟开一次一样多
		S.fake_now += 900
		S.settle()
	ok("一天开很多次也是 6 坨（%d）" % S.d.poop.list.size(), S.d.poop.list.size() == 6)
	ok("别人的格子原样留着", S.d.extra.future == 7 and S.d.yard.things[0].x == 5.5)
	var was: int = S.fake_now
	S.fake_now = was - 500000
	S.settle()
	ok("手机时间调回去：不爆、写刚刚", S.d.poop.list.size() == 6 and S.when(was) == "刚刚")
	S.fake_now = was
	for body in ["thin", "mid", "fat"]:
		S.d.cats.c1.body = body
		for b in 5:
			S.d.own.box = b
			S.d.frac = 0.0
			var sum := 0
			for i in S.PER_DAY[body] * 10:
				sum += S.earn_poop()
			ok("%s 盆%d 十天金币 %d" % [body, b, sum], absi(sum - ShopItems.BOX[b].coins * 60) <= 1)
	S.d.own = {"box": 0, "litter": 0}
	S.d.coins = 59
	ok("钱不够不能买", not S.buy("box"))
	S.d.coins = 1000
	ok("没有盆不能买砂", not S.buy("litter"))
	ok("买纸箱、再买砂", S.buy("box") and S.buy("litter") and S.d.coins == 780)
	ok("砂不能超过盆", not S.buy("litter"))
	S.d.day.date = ""
	var love: float = S.d.cats.c1.love
	S.cleaned()
	S.cleaned()
	ok("好感一天只加一次", is_equal_approx(S.d.cats.c1.love, love + 0.1))
	S.save()
	S.load_all()
	S._write(S.key, "{坏掉")
	S.load_all()
	ok("存档坏了：用上一次的，坏的那份留着", S.broken and S.d.coins == 780 and S._read(S.key + "_bad") == "{坏掉")
	S._write(S.key, JSON.stringify({"v": 1, "coins": "很多", "own": 3, "poop": {"last": 5, "list": [1, {"at": 5}, {"at": 7, "u": 0.5, "v": 9, "kind": "x"}]}}))
	S.load_all()
	ok("乱写的格子换回预设", S.d.coins == 0 and S.d.own.box == 0 and S.d.poop.list.size() == 1 and S.d.poop.list[0].v == 1.0)
	print("全部合格" if bad == 0 else "%d 项不合格" % bad)
	quit(bad)
