extends Node
## 只给测试版 play/yard-test/ 用：那里的面板（test.js）改了测试存档，叫这里当场更新画面，不用重新打开。正式的庭院不会有这个节点。
##   catYard("save") 先把现在的进度存好，面板才去改（正在铲屎时 catBusy = true，先不要改）
##   catYard("load", 猫) 改好了，重新读存档、更新画面。猫 = "sleep" 马上躺着睡，"" 照作息自己来
##   catYard("tick") 时间跳了，马上重算，不等下一个 20 秒

var yard: Node2D
var _call: JavaScriptObject              # 要留着，不然会被清掉

static func wanted() -> bool:
	return OS.has_feature("web") and bool(JavaScriptBridge.eval("!!window.catTest", true))

func _ready() -> void:
	_call = JavaScriptBridge.create_callback(_from_page)
	JavaScriptBridge.get_interface("window").catYard = _call

func _from_page(a: Array) -> void:
	match str(a[0]):
		"save":
			var busy: bool = yard.scoop.state != ""
			JavaScriptBridge.get_interface("window").catBusy = busy
			if not busy:
				GameSave.save()
		"load": _load(str(a[1]))
		"tick": yard._tick = 100.0

func _load(cat: String) -> void:
	if yard.near > 0.0 and not yard.shop.on:          # 开着小店就留着，加了金币马上能买
		yard.go_close("")
	yard.talk.pick({})
	yard.talk.card = ""
	yard.litter.picked = {}
	GameSave.load_all()
	YardGrow.open()
	CatCare.open_all()
	GameSave.save()
	yard.tree.refresh()
	yard.keep_off()
	yard._tell()
	yard.goods.refresh()                 # 小店买过的东西
	yard.food.refresh()
	yard.talk.refresh()
	for i in 2:                          # 树、盆挡住的地方下一帧才算好
		await get_tree().process_frame
	var c: YardCat = yard.cat
	if cat == "sleep" or c.busy_eating() or not c._free(c.position) or c._covered(c.position) and c.hide_in.is_empty():
		_put(c)

## 猫马上换姿势：睡着的躺着睡，其他的坐着
func _put(c: YardCat) -> void:
	c.way = []
	c.hide_in = {}
	c.bed = ""
	c.nudge = Vector2.ZERO
	c.turning = 0.0
	c.arrived = false
	c.called = false
	c.wait = 0.0
	yard.food.eating = false
	c.player.eat.visible = false
	c.player.play("sit", true)
	c.appear()
