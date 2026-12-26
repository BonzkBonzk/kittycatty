class_name RoutineTable
extends RefCounted
## 猫的作息：全部数值和动作只在这一张表。改完跑 tools/routine_sim.gd 看结果，再跑 tools/check_routine.gd
## 【定】= 已经定案  【建议】= 还没确认

# ---- 一天。钟点 = 手机当地时间【定】；分段和比例【建议】 ----
## awake = 这一段里每小时有多少时间醒着。全部加起来，猫一天约睡 14 小时
## kind = 生物钟上怎么写：sleep 睡觉 / calm 有时睡有时醒 / lively 有精神
const PARTS: Array[Dictionary] = [
	{"id": "night", "from": 0, "to": 5, "awake": 0.10, "kind": "sleep", "say": "睡得很沉"},
	{"id": "dawn", "from": 5, "to": 8, "awake": 0.80, "kind": "lively", "say": "睡醒了，到处走走"},
	{"id": "morning", "from": 8, "to": 12, "awake": 0.45, "kind": "calm", "say": "晒晒太阳，慢慢睡着"},
	{"id": "noon", "from": 12, "to": 17, "awake": 0.15, "kind": "sleep", "say": "睡午觉"},
	{"id": "dusk", "from": 17, "to": 20, "awake": 0.90, "kind": "lively", "say": "最有精神"},
	{"id": "evening", "from": 20, "to": 24, "awake": 0.50, "kind": "calm", "say": "看看庭院，打打瞌睡"},
]
const KIND_NAME := {"sleep": "睡觉", "calm": "有时睡有时醒", "lively": "有精神"}
const MEALS: Array[float] = [6.0, 18.5]     # 【建议】通常几点吃，只给生物钟看；要落在 dawn、dusk 里
const MEAL_GAP := 5 * 3600                  # 【建议】吃过之后至少隔多久，才会自己再去吃
const DROWSY := 0.2                         # 【建议】每次醒着的最后这一截，只做安静的事

# ---- 你在看的时候【建议】，单位是秒 ----
const VISIT_GAP := 600                      # 离开超过这么久再回来，算新的一次
## 打开时在睡，过多久自己醒一次，照熟的程度 0 到 4 档。半夜不会自己醒
const GREET := [[60, 150], [45, 120], [20, 45], [10, 30], [5, 20]]
const STAY_FIRST := 300                     # 第一次见面一定醒着这么久
const STAY_SELF := 90                       # 自己醒来待多久
const STAY := 300                           # 你碰过它之后，半夜和午觉时还会陪你多久【定】约 5 分钟，不要睡睡醒醒
const STAY_LONG := 300                      # 其他时段的小睡被你弄醒（或自己醒来），也陪这么久
const STAY_TIRED := 180                     # 被留着太久、真的撑不住时只陪这么久
const WORN := 3600                          # 欠超过这么多才算撑不住（吵醒一次就记 20 分钟，所以不能用 TIRED，不然每次都只陪一下）
const COMPANY := 1.7                        # 本来该睡却在陪你：每件事做久一点，不要一直换
const GROGGY := 45                          # 半夜刚被弄醒，多久才慢慢精神起来
const WIND := 40                            # 睡觉前最后这一段坐着打哈欠、点头，看得出累了（实际 20 到 60 秒）
const GO_MAX := 40                          # 走去一个地方最多等多久，画面忘了说到了也不会卡住
const SHY_EAT := 30                         # 刚来的猫，要你多久没碰它才敢出来吃

# ---- 叫醒和补觉。可以叫醒、之后要补【定】；数值【建议】 ----
const WAKE_COST := 20 * 60                  # 半夜或午觉吵醒一次，先记这么多，再加上吵了多久；其他时段的小睡只记吵了多久。不然只玩几分钟，看不出它在补觉
const WAKE_AGAIN := 3600                    # 这么久之内再吵醒，不重复记
const DEBT_MAX := 3 * 3600                  # 最多欠多少
const PAY := 0.6                            # 补觉时，每次醒着的时间拿多少来睡。全部拿来睡就没时间吃饭了
const TIRED := 5 * 60                       # 欠超过这么多才看得出困

# ---- 慢慢适应主人【建议】。false = 关掉，猫的作息就一直不动 ----
static var adapt := true
const HABIT_DAYS := 7
const HABIT_START := 6                      # 七天里有几天在差不多的时间玩，才开始移
const HABIT_KEEP := 3                       # 已经移了的，剩几天就继续留着
const HABIT_NEAR := 90                      # 差多少分钟以内算同一段时间
const SHIFT_DAY := 1.5                      # 一天最多移几小时
const LIVELY: Array[float] = [6.5, 18.5]    # 最有精神的两段的中间，移的时候拿近的那一段去对

# ---- 动作 ----
## 地方 → 庭院里的物品（yard_layout.json 的 kind）。空的 = 不是物品：near 画面前面的草地，far 后面远一点
const SPOTS := {
	"food": ["food"], "box": ["litter"], "pond": ["pond"], "tree": ["tree"], "flowers": ["daisy_pink", "daisy_cream"], "fence": ["fence"],
	"hide": ["tree", "bush1", "bush3", "bush4", "bush5"], "near": [], "far": []}

## id 名字；do = 照顺序播 cat_player.gd 的哪些动作（站起、坐下由画面自己补）；at = 可以在哪里做，空的 = 不用走开
## secs = 做多久；tier = 熟到几档到几档才会做；calm = 困的时候、快睡之前也会做；w = 每一段有多常做（没写的不会做）
## sun = 要真的白天；ready = 动作有了、可以排。没有的写 needs，永远不会排出来，做好了改成 true 就会自己出现
## 没有 w 的，是某件事发生才做：碰了它、盆空了、叫醒、劝你睡
static var ACTS: Array[Dictionary] = [
	{"id": "stretch", "name": "伸懒腰", "do": ["stretch"], "at": [], "secs": [20, 25], "calm": true, "ready": true,
		"w": {"night": 1, "dawn": 3, "morning": 2, "noon": 2, "dusk": 1, "evening": 1}},
	{"id": "stroll", "name": "在庭院走一走", "do": ["walk"], "at": [], "secs": [20, 45], "ready": true,
		"w": {"night": 3, "dawn": 4, "morning": 2, "noon": 1, "dusk": 5, "evening": 2}},
	{"id": "listen", "name": "站着听一听", "do": ["idle"], "at": [], "secs": [20, 30], "ready": true,
		"w": {"night": 2, "dawn": 2, "morning": 1, "noon": 1, "dusk": 3, "evening": 1}},
	{"id": "watch", "name": "坐着看庭院", "do": ["sit"], "at": ["tree", "flowers", "fence"], "secs": [30, 60], "calm": true, "ready": true,
		"w": {"night": 3, "dawn": 2, "morning": 3, "noon": 2, "dusk": 2, "evening": 5}},
	{"id": "pond", "name": "看池塘的鱼", "do": ["sit"], "at": ["pond"], "secs": [30, 60], "ready": true,
		"w": {"dawn": 1, "morning": 4, "noon": 1, "dusk": 2, "evening": 2}},
	{"id": "sun", "name": "晒太阳，眼睛慢慢眯起来", "do": ["doze"], "at": ["flowers", "near"], "secs": [40, 60], "calm": true, "sun": true, "ready": true,
		"w": {"dawn": 1, "morning": 5, "noon": 4}},
	{"id": "nod", "name": "坐着打瞌睡", "do": ["doze"], "at": [], "secs": [30, 60], "calm": true, "ready": true,
		"w": {"night": 4, "morning": 2, "noon": 4, "evening": 4}},
	{"id": "eat", "name": "吃饭", "do": ["eat"], "at": ["food"], "secs": [45, 55], "ready": true,
		"w": {"night": 0, "dawn": 8, "morning": 0, "noon": 0, "dusk": 8, "evening": 0}},
	{"id": "come", "name": "走来你面前叫一声", "do": ["meow", "sit"], "at": ["near"], "secs": [25, 45], "tier": [3, 4], "ready": true,
		"w": {"night": 1, "dawn": 2, "morning": 2, "noon": 1, "dusk": 4, "evening": 5}},
	{"id": "look", "name": "远远坐着看你", "do": ["sit"], "at": ["far"], "secs": [25, 45], "tier": [1, 2], "calm": true, "ready": true,
		"w": {"night": 1, "dawn": 2, "morning": 2, "noon": 1, "dusk": 3, "evening": 4}},
	{"id": "peek", "name": "躲起来，露出一点点", "do": ["sit"], "at": ["hide"], "secs": [30, 60], "tier": [0, 1], "calm": true, "ready": true,
		"w": {"night": 4, "dawn": 4, "morning": 5, "noon": 4, "dusk": 4, "evening": 5}},
	{"id": "seek", "name": "躲猫猫，躲好等你来找", "do": ["sit"], "at": ["hide"], "secs": [40, 60], "tier": [2, 4], "ready": true,          # 多常躲是【建议】
		"w": {"dawn": 1, "morning": 1, "noon": 1, "dusk": 2, "evening": 1}},
	# 某件事发生才做
	{"id": "beg", "name": "坐在空饭盆旁边看着你", "do": ["sit"], "at": ["food"], "secs": [30, 50], "calm": true, "ready": true},
	{"id": "back_off", "name": "退到远一点的地方", "do": ["sit"], "at": ["far", "hide"], "secs": [20, 35], "calm": true, "ready": true},
	{"id": "wake", "name": "打哈欠、伸懒腰醒来", "do": ["stretch"], "at": [], "secs": [20, 20], "calm": true, "ready": true},
	{"id": "wind", "name": "累了，坐着打哈欠、点头", "do": ["sit", "doze"], "at": [], "secs": [20, 60], "calm": true, "ready": true},
	{"id": "goodnight", "name": "坐在你面前打瞌睡", "do": ["doze"], "at": ["near"], "secs": [40, 60], "calm": true, "ready": true},
	# 还没有动作的，照重要排
	{"id": "groom", "name": "舔毛", "do": ["groom"], "at": [], "secs": [30, 60], "calm": true, "ready": false, "needs": "坐着舔毛",
		"w": {"night": 2, "dawn": 4, "morning": 6, "noon": 3, "dusk": 3, "evening": 5}},
	{"id": "box", "name": "上猫砂盆", "do": ["use_box"], "at": ["box"], "secs": [25, 35], "ready": false, "needs": "挖沙、蹲下、盖沙",
		"w": {"night": 1, "dawn": 3, "morning": 1, "noon": 1, "dusk": 2, "evening": 1}},
	{"id": "chase", "name": "追叶子", "do": ["chase"], "at": [], "secs": [20, 40], "ready": false, "needs": "趴低盯、扑、拍",
		"w": {"dawn": 3, "dusk": 6, "evening": 2}},
	{"id": "zoom", "name": "突然乱跑", "do": ["run"], "at": [], "secs": [20, 25], "ready": false, "needs": "跑步接进庭院（图已有，等合并）",
		"w": {"night": 1, "dawn": 3, "dusk": 5, "evening": 2}},
	{"id": "drink", "name": "喝水", "do": ["drink"], "at": ["food"], "secs": [20, 30], "ready": false, "needs": "低头喝水",
		"w": {"dawn": 2, "morning": 1, "noon": 2, "dusk": 2, "evening": 1}},
	{"id": "loaf", "name": "趴着，头抬着", "do": ["loaf"], "at": ["near", "flowers", "tree"], "secs": [30, 60], "tier": [1, 4], "calm": true, "ready": false, "needs": "醒着趴下",
		"w": {"night": 2, "morning": 4, "noon": 3, "evening": 4}},
	{"id": "scratch", "name": "抓猫抓板", "do": ["scratch"], "at": ["tree"], "secs": [20, 30], "ready": false, "needs": "站起来抓",
		"w": {"dawn": 2, "dusk": 3, "evening": 1}},
	{"id": "roll", "name": "在你面前翻肚子", "do": ["roll"], "at": ["near"], "secs": [25, 40], "tier": [4, 4], "ready": false, "needs": "醒着翻肚子",
		"w": {"dawn": 1, "dusk": 3, "evening": 3}},
]

## 睡姿。tier = 熟到几档才会这样睡；一条都不能用时才用坐着打瞌睡
static var SLEEPS: Array[Dictionary] = [
	{"do": "doze", "tier": 0, "ready": true},
	{"do": "sleep_curl", "tier": 0, "ready": true},
	{"do": "sleep_flat", "tier": 1, "ready": true},
	{"do": "sleep_side", "tier": 2, "ready": true},
	{"do": "sleep_paws", "tier": 3, "ready": true},
	{"do": "sleep_belly", "tier": 4, "ready": true},
]
const SLEEP_AT := [["hide"], ["hide", "far"], ["far", "tree", "flowers"], ["tree", "flowers", "near"], ["near"]]      # 每一档睡在哪里

# ---- 太晚了，劝你早点睡。会劝【定】；数值和句子【建议】，用在 bedtime.gd ----
const BED_FROM := 0                         # 手机时间几点到几点才劝
const BED_TO := 5
const BED_AFTER := 600                      # 连续玩了多久才说
const BED_SECOND := 2                       # 几点之后可以再说一次
const BED_GAP := 3600                       # 两次至少隔多久
const BED_MOVED_GAP := 6.5 * 86400          # 猫的作息已经跟着你移到半夜的，约一星期才说一次
## 猫不说人话、不写字，只用动作和 Z、「？」、「喵」这类小符号【定】。字都是系统说的，画面下方一行小字，旁白语气，不用「我」
## 只能关心，不责备、不吓人，也不能说好感会掉。awake = 猫醒着、正在你面前打瞌睡时说的；asleep = 猫在睡时说的；any 都可以
const BED_SAY: Array[Dictionary] = [
	{"when": "awake", "say": "它也困了，早点休息吧"},
	{"when": "awake", "say": "它一直打哈欠，该睡觉啦"},
	{"when": "awake", "say": "它眼睛快睁不开了，一起休息吧"},
	{"when": "asleep", "say": "它睡得很香，你也去睡吧"},
	{"when": "asleep", "say": "庭院都安静了，早点睡吧"},
	{"when": "any", "say": "很晚了，早点休息哦"},
	{"when": "any", "say": "常熬夜对身体不好，早点睡哦"},
	{"when": "any", "say": "夜深了，明天再来看它吧"},
	{"when": "any", "say": "今天辛苦了，晚安"},
]
## 劝过的隔天早上再打开，说一次。空的 = 不说
const MORNING_TO := 12                      # 早上几点以前
const MORNING_SAY: Array[String] = ["早安，昨晚有睡饱吗？", "早安，今天也慢慢来"]
