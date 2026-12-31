class_name YardStatus
extends RefCounted
## 每只猫现在在做什么：右上角一只猫一行（小头像、名字、一句状态），没有框（我说的，12-30：像 Claude 项目看每个 agent 那样）。
## 只看猫真的在做的事（YardCat、CatRoutine），不另外记。字由 YardTalk 画。
## 不写数字，也看不出好感：怕生躲起来的，跟玩躲猫猫的写一样的话。

const HOLD := 1.0                # 一句至少留这么久，才不会一直跳字
const FADE := 0.25
## 作息的哪一件事 → 怎么写。没有写的 = 休息中
const DOING := {"stretch": "伸懒腰", "stroll": "散步中", "listen": "听声音", "watch": "看庭院", "pond": "看小鱼", "sun": "晒太阳", "nod": "打瞌睡",
	"eat": "吃饭中", "come": "来找你", "peek": "躲猫猫中", "seek": "躲猫猫中", "beg": "等饭吃", "wake": "刚睡醒", "wind": "累了",
	"goodnight": "累了", "sleep": "睡觉中", "with_you": "陪着你"}

var _now := {}                   # 哪只猫 → {say 现在写着的, next 要换成的, t 写了多久, a 多浓}

## 现在写什么、多浓：[字, 0 到 1]
func line(id: String) -> Array:
	var q: Dictionary = _now.get(id, {})
	return [q.get("say", ""), q.get("a", 0.0)]

func live(d: float, yard: Node2D) -> void:
	for id: Variant in _now.keys():
		if not GameSave.d.cats.has(id):
			_now.erase(id)
	for k: Variant in GameSave.d.cats:
		var id := str(k)
		var want := of(yard.cat) if id == yard.cat.id else away(id)
		if not _now.has(id):
			_now[id] = {"say": want, "t": 0.0, "a": 0.0}
		var q: Dictionary = _now[id]
		q.t += d
		if q.say != want and q.t > HOLD:
			q.a -= d / FADE
			if q.a <= 0.0:
				q.say = want
				q.t = 0.0
		else:
			q.a += d / FADE
		q.a = clampf(q.a, 0.0, 1.0)

## 在庭院里看得到的那只：先看它身体真的在做什么，再看作息
static func of(c: YardCat) -> String:
	var p := c.player.now
	if c.playing():
		return "躲猫猫中"
	if c.yard.statue.state != "":
		return "想跟你玩"
	if c.finding:
		return "被找到了"
	if p in ["eat", "eat_hungry"]:
		return "吃饭中"
	if c.busy_eating() or c.plan.has("eat_now"):
		return "去吃饭"
	if p == "refuse":
		return "想静一静"
	if p == "pet":
		return "被摸摸" if c.yard.pet.down else "陪着你"
	if c.player.act is LieAction:
		return "睡觉中"
	if c.bed != "":
		return "累了"
	if p == "doze":
		return "睡觉中" if c.by_clock and CatRoutine.asleep(c.id) else "打瞌睡"
	if p == "stretch":
		return "伸懒腰"
	if p == "meow":
		return "在叫你"
	if not c.by_clock:
		return "散步中" if c.player.walking() else "休息中"
	var n := CatRoutine.news(c.id)
	if n.get("tired", false):
		return "累了"
	if CatRoutine.drowsy(c.id) > 0.5:
		return "还没睡醒"
	var act: String = GameSave.d.cats[c.id].nap.act.id
	if c.hold:
		return "看着你"
	if act in ["with_you", "come", "beg"]:
		return DOING[act]
	if c.player.walking():
		return "散步中"
	if act in ["peek", "seek", "sleep", "eat", "wake", "stroll", "nod", "stretch"]:          # 这件事做完了，或还没开始：身体只是坐着、站着
		return "休息中"
	return DOING.get(act, "休息中")

## 不在画面里的猫（以后养第二只）：只看作息
static func away(id: String) -> String:
	return DOING.get(CatRoutine.now(id).get("act", ""), "休息中")
