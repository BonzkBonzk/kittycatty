class_name CatBedtime
extends RefCounted
## 太晚还在玩，会劝你早点睡：猫只做动作，字由系统说（画面下方一行小字）。只算该不该说、说哪一句。不挡玩，不扣也不给任何东西。
## 数值和句子在 routine_table.gd 的 BED_*。资料放在 GameSave.d.bedtime：
##   {off 我上夜班, from 这次从几点开始玩, seen 上次还在玩, said:[说过的时间], last 上一句, hi 早安说到哪一晚}
## 只看手机时间在不在半夜，次数用真的经过多久来数，所以换日期、换时区都不会多说。

const T := preload("res://game/routine_table.gd")

## 设置里的「我上夜班」：开了就完全不劝，别的都不变
static func night_shift() -> bool:
	return _open().off

static func set_night_shift(on: bool) -> void:
	_open().off = on
	GameSave.save()

## 游戏开着时每一帧（或每秒）叫。平常回传 {}；该说时回传一次 {say, cat, morning}
## say = 系统的小字，放画面下方，不要放在猫旁边或泡泡里，点一下就收起。cat 不是空的 = 那只猫会过来打瞌睡，动作由 CatRoutine.now() 给
static func ask() -> Dictionary:
	var b := _open()
	var t := GameSave.now()
	if t - b.seen > 300:                                                    # 离开超过五分钟，重新算
		b.from = t
	b.seen = t
	if _morning(b, t):
		b.hi = b.said[-1]
		GameSave.save()
		return {"say": T.MORNING_SAY[CatRoutine.rng.randi() % T.MORNING_SAY.size()], "cat": "", "morning": true}
	if b.off or t - b.from < T.BED_AFTER or not _may(b, t):
		return {}
	var who := ""
	for id: Variant in GameSave.d.cats:
		if CatRoutine.goodnight(str(id)):
			who = str(id)
			break
	var kind := "awake" if who != "" else "asleep"
	var lines := T.BED_SAY.filter(func(x: Dictionary) -> bool: return x.when in [kind, "any"] and x.say != b.last)
	b.last = lines[CatRoutine.rng.randi() % lines.size()].say
	b.said.append(t)
	b.said = b.said.slice(-4)
	GameSave.save()
	return {"say": b.last, "cat": who, "morning": false}

## 昨晚劝过，早上重新打开。一晚只说一次
static func _morning(b: Dictionary, t: int) -> bool:
	var h := CatRoutine._minute(t) / 60
	if b.off or b.said.is_empty() or T.MORNING_SAY.is_empty() or h < T.BED_TO or h >= T.MORNING_TO:
		return false
	var last: int = b.said[-1]
	return b.from > last and t - last < 12 * 3600 and b.hi != last

static func _may(b: Dictionary, t: int) -> bool:
	var h := CatRoutine._minute(t) / 60
	if h < T.BED_FROM or h >= T.BED_TO:
		return false
	var tonight: Array = b.said.filter(func(x: int) -> bool: return absi(t - x) < 12 * 3600)
	if tonight.size() >= 2 or tonight.size() == 1 and (h < T.BED_SECOND or absi(t - tonight[0]) < T.BED_GAP):
		return false
	return not _moved(t) or b.said.all(func(x: int) -> bool: return absi(t - x) >= T.BED_MOVED_GAP)

## 猫的作息已经移到半夜也醒着
static func _moved(_t: int) -> bool:
	for id: Variant in GameSave.d.cats:
		if not CatRoutine.part(str(id)).is_empty() and GameSave.d.cats[id] is Dictionary and absf(GameSave.d.cats[id].nap.shift) >= 1.0 and CatRoutine.part(str(id)).kind != "sleep":
			return true
	return false

static func _open() -> Dictionary:
	if not GameSave.d.get("bedtime") is Dictionary:
		GameSave.d.bedtime = {}
	var b: Dictionary = GameSave.d.bedtime
	var t := GameSave.now()
	b.off = CatRoutine._yes(b.get("off"))
	for x: String in ["from", "seen"]:
		b[x] = int(b[x]) if CatRoutine._num(b.get(x)) and b[x] >= 0 and b[x] <= t else 0
	if b.seen == 0:
		b.from = t
	b.last = b.last if b.get("last") is String else ""
	b.hi = int(b.hi) if CatRoutine._num(b.get("hi")) else 0
	b.said = (b.said if b.get("said") is Array else []).filter(CatRoutine._num).map(func(x: Variant) -> int: return int(x))
	return b
