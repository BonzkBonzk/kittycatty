extends "res://tools/grow_sim.gd"
## 零食价钱：用 grow_sim.gd 同一个庭院、同一套赚钱和买东西，只多了每次来先买零食喂猫，看会慢多少。
##   godot4 --headless --path godot --script res://tools/treat_sim.gd              表里现在的价钱
##   godot4 --headless --path godot --script res://tools/treat_sim.gd -- 5         当作一份 5 金币
## 后面加 one 只算一直 1 只猫的、many 只算照常加猫的；一个约一分钟，要比较就开几个一起跑
## 金币不够就不买。零食不会让人少赚，只是多花，所以看扣掉零食和猫粮以后，一天剩多少可以买装饰

var each := 0            # 一只猫一次几份
var price := 0
var ate := 0             # 共几份
var paid := 0

func _feed(out: Dictionary) -> int:
	var food_cost := super(out)
	var cost := 0
	for id: String in GameSave.d.cats:
		for i in each:
			var what: String = BondTable.TREATS[0].id
			if CatTreat.left(id) > 0 and CatTreat.buy(what, price) == "" and CatTreat.give(id, what).ok:
				ate += 1
				cost += price
	paid += cost
	return food_cost + cost

func line(who: String, every: Variant, jobs: int, n: int, p: int) -> void:
	each = n
	price = p
	for t in BondTable.TREATS:
		t.price = p
	ate = 0
	paid = 0
	var span := days - 1
	var runs := 1
	var left := 0.0
	var food_paid := 0.0
	var box := []
	var second := []
	for i in runs:
		var was := paid
		var o := run(every, jobs, i)
		left += (o.earn - o.food - (paid - was)) / float(runs)
		food_paid += o.food / float(runs)
		box.append(o.box.get("塑料盆", 0))
		second.append(o.cats[0] if not o.cats.is_empty() else 0)
	var a := left / span
	var spent := float(paid) / runs
	print("  %s，每只每次 %d 份%s：一天剩 %.1f 金币，存 300 要 %.1f 天，存 500 要 %.1f 天；零食占可以花的 %.0f%%（猫粮一天 %.1f）；第 2 只第 %d 天，塑料盆第 %d 天" % [
		who, n, "，%d 金币" % p if n > 0 else "", a, 300 / a, 500 / a, 100.0 * spent / (left + spent), food_paid / span, mid(second), mid(box)])

func show(_title: String, _every: Variant, _jobs: int) -> void:
	pass                                                                    # grow_sim.gd 自己的报告不印

func _init() -> void:
	YardGrow.all_ready = true
	var args := OS.get_cmdline_user_args()
	var p: int = args[0].to_int() if not args.is_empty() and args[0].is_valid_int() else int(BondTable.TREATS[0].price)
	for only: bool in [true, false]:
		if ("many" if only else "one") in args:
			continue
		many = not only
		print("\n== %s，%d 天，一份 %d 金币" % ["一直只有 1 只猫" if only else "照常加猫", days - 1, p])
		for w: Array in [["每天来，不做任务", 1, 0], ["每天来，3 个任务", 1, 3], ["只有周末来，6 个任务", [1, 2, 3, 4, 5], 6]]:
			for n: int in [0, 1, 3]:
				line(w[0], w[1], w[2], n, p)
	quit()
