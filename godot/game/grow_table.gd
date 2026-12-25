class_name GrowTable
extends RefCounted
## 庭院等级、解锁、价格的唯一一张表：觉得哪里太快太慢、太贵太便宜，只改这里。改完跑 tools/grow_sim.gd 看节奏

# ---- 经验 ----
const XP := {"clean": 4, "pet": 2, "feed": 2, "play": 2}       # 每天各算一次
const EXTRA: Array[int] = [20, 5, 5]                            # 头三天（真的有玩的日子）多送
## 1 升 2、2 升 3……要多少；表用完之后每级都是 NEED_LAST，等级没有上限
const NEED: Array[int] = [10, 20, 15, 15, 20, 20, 20, 25, 25, 25, 30, 30, 30, 30, 35, 35, 35, 35, 40]
const NEED_LAST := 40
const UPS_A_DAY := 1                                            # 第一天不限；之后一天最多升几级，多的经验留着

# ---- 金币 ----
const COINS := {"pet": 3, "feed": 2, "play": 2}                 # 每天第一次
## 签到卡：7 格，每格的金币，要一天比一天多。最后一格不看这里，看下面的礼物
const LOGIN: Array[int] = [5, 10, 15, 20, 25, 30, 0]
const POOP: Array[float] = [1.25, 1.5, 1.75, 2.0, 2.25]      # 每坨（中等体型），照猫砂盆 0 到 4 级。合并时放进 ShopItems.BOX 的 coins
## 连续签满 7 格就送一样小店里的装饰，隔天换新卡、换一样。从这几档里随机抽（解锁了、还没有的），要连猫会用的也送就加 "act"
static var LOGIN_GIFT: Array[String] = ["first", "plain"]
const LOGIN_NONE := 50                                          # 没有可以送的，签满就给这么多金币
## 补签：断了可以花金币接回同一张卡，第 1、2 格要多少，写几个就是最多补几格。补的格子不给那格的金币
## 不补（或补不了）就当天开一张新卡
## 全部补满要低过一样普通装饰，后一次要比前一次贵（check_grow 会查）
const MEND: Array[int] = [80, 120]
const GIFT := 10                                                # 升到没有解锁东西的等级时送
## 逗猫棒接好之后改成 true。关着的时候，玩的那份经验和金币并进摸猫
static var play_ready := false

# ---- 任务：想多玩一下的人，多赚一点金币。不给经验 ----
const JOB_SHOW := 3                                             # 一次看到几个
const JOB_MAX := 6                                              # 一天最多做几个
const JOB_COINS := 3

# ---- 补做：没来的日子不白送，而是积多一点事情，回来做完就追得上 ----
const LATE_A_DAY := 2                                           # 漏一天积几件
const LATE_MAX := 6                                             # 最多积几件（3 天）
const LATE_XP := 5                                              # 两件 = 一天的经验
const LATE_COINS := 2                                           # 要比每天来赚的少，不然会有人故意不来

## 任务和补做的种类。job = 会出现在任务里；late = 会当补做的事；ready 跟下面 LIST 的一样，画面接好才改成 true
## needs = 要先有这样东西（装饰要买了，玩法要解锁了，"play" 是逗猫棒接好了）；cat = 猫的动作：无 / 现有 / 新
## 不放「多喂几次」（会变胖）和「一定要摸到」的（猫不想就不要勉强），文字不能提到好感
const JOBS: Array[Dictionary] = [
	{"id": "hidden_poop", "name": "找到藏起来的便便", "job": true, "late": true, "cat": "无", "ready": false},
	{"id": "leaves", "name": "扫一扫落叶", "job": true, "late": true, "cat": "无", "ready": false},
	{"id": "towel", "name": "把吹掉的毛巾挂回去", "job": true, "late": true, "cat": "无", "ready": false},
	{"id": "lost_yarn", "name": "找回猫弄丢的毛线球", "job": true, "late": false, "cat": "无", "ready": false},
	{"id": "hush", "name": "看猫睡一会儿，不要吵醒它", "job": true, "late": false, "cat": "现有", "ready": false},
	{"id": "spin", "name": "让小风车转起来", "job": true, "late": false, "needs": "pinwheel", "cat": "现有", "ready": false},
	{"id": "move_one", "name": "帮一样东西换个位置", "job": true, "late": false, "needs": "arrange", "cat": "现有", "ready": false},
	{"id": "fish", "name": "去池塘喂鱼", "job": true, "late": false, "needs": "fish_feed", "cat": "现有", "ready": false},
	{"id": "water", "name": "帮花浇水", "job": true, "late": false, "needs": "watering", "cat": "无", "ready": false},
	{"id": "seek", "name": "找到躲起来的猫", "job": true, "late": false, "needs": "hide_seek", "cat": "现有", "ready": false},
	{"id": "wand_play", "name": "用逗猫棒陪猫玩一下", "job": true, "late": false, "needs": "play", "cat": "新", "ready": false},
	{"id": "throw", "name": "丢纸球给猫追", "job": true, "late": false, "needs": "paper_ball", "cat": "新", "ready": false},
]

# ---- 价格分档 ----
const PRICE := {
	"first": 80,          # 头两样，很快买得到
	"plain": 300,         # 摆着看、戴着
	"act": 500,           # 猫会去用、要特别动作
	"place": 2500,        # 整个庭院
}

## 每样东西。at = 几级；kind：box / litter 升到就自动换上，way = 新玩法，deco = 装饰、place = 庭院（这两种用金币买）
## tier = 上面哪一档；要单独定价就多写 "price"。ready = 图、动作、画面都接好了；false 的不会显示，也不能买
static var LIST: Array[Dictionary] = [
	{"id": "box1", "name": "旧纸箱", "at": 2, "kind": "box", "ready": true},
	{"id": "crate", "name": "水果木箱", "at": 2, "kind": "deco", "tier": "first", "ready": false, "say": "猫会躲在后面，露出半只"},
	{"id": "fish_feed", "name": "喂鱼", "at": 4, "kind": "way", "ready": false},
	{"id": "goldfish", "name": "池塘金鱼", "at": 4, "kind": "deco", "tier": "first", "ready": false, "say": "猫会坐在池边看"},
	{"id": "litter1", "name": "普通砂", "at": 6, "kind": "litter", "ready": true},
	{"id": "cushion", "name": "软坐垫", "at": 6, "kind": "deco", "tier": "act", "ready": false, "say": "猫会在上面打瞌睡"},
	{"id": "arrange", "name": "布置庭院", "at": 8, "kind": "way", "ready": false},
	{"id": "pinwheel", "name": "小风车", "at": 8, "kind": "deco", "tier": "plain", "ready": false, "say": "点一下就会转"},
	{"id": "box2", "name": "塑料盆", "at": 10, "kind": "box", "ready": true},
	{"id": "scratcher", "name": "猫抓板", "at": 10, "kind": "deco", "tier": "act", "ready": false, "say": "猫会在上面伸懒腰"},
	{"id": "album", "name": "收集册", "at": 13, "kind": "way", "ready": false},
	{"id": "blanket", "name": "野餐垫", "at": 13, "kind": "deco", "tier": "act", "ready": false, "say": "猫会躺在上面睡"},
	{"id": "litter2", "name": "豆腐砂", "at": 16, "kind": "litter", "ready": true},
	{"id": "sign", "name": "木牌", "at": 16, "kind": "deco", "tier": "plain", "ready": false, "say": "上面写着猫的名字"},
	{"id": "watering", "name": "浇花", "at": 19, "kind": "way", "ready": false},
	{"id": "collar", "name": "铃铛项圈", "at": 19, "kind": "deco", "tier": "plain", "ready": false, "say": "走路会叮铃响"},
	{"id": "box3", "name": "木边大盆", "at": 22, "kind": "box", "ready": true},
	{"id": "tent", "name": "小帐篷", "at": 22, "kind": "deco", "tier": "act", "ready": false, "say": "猫会钻进去，只露出头"},
	{"id": "hide_seek", "name": "躲猫猫", "at": 25, "kind": "way", "ready": false},
	{"id": "litter3", "name": "香香砂", "at": 25, "kind": "litter", "ready": true},
	{"id": "autumn", "name": "秋天的庭院", "at": 30, "kind": "place", "tier": "place", "ready": false, "say": "整个庭院换成秋天"},
	{"id": "box4", "name": "猫厕所", "at": 35, "kind": "box", "ready": true},
	{"id": "bow", "name": "蝴蝶结", "at": 35, "kind": "deco", "tier": "plain", "ready": false, "say": "戴在脖子上"},
	{"id": "brush", "name": "梳毛", "at": 40, "kind": "way", "ready": false},
	{"id": "litter4", "name": "云朵砂", "at": 40, "kind": "litter", "ready": true},
	{"id": "paper_ball", "name": "丢纸球", "at": 45, "kind": "deco", "tier": "act", "ready": false, "say": "丢出去，猫会追"},
	{"id": "scarf", "name": "围巾", "at": 45, "kind": "deco", "tier": "plain", "ready": false, "say": "软软的，戴在脖子上"},
	{"id": "seaside", "name": "海边的庭院", "at": 50, "kind": "place", "tier": "place", "ready": false, "say": "整个庭院搬到海边"},
	{"id": "lamp", "name": "庭院小灯", "at": 55, "kind": "deco", "tier": "plain", "ready": false, "say": "晚上会亮"},
	{"id": "umbrella", "name": "小雨伞", "at": 60, "kind": "deco", "tier": "act", "ready": false, "say": "下雨时猫会躲在下面"},
	{"id": "cat_grass", "name": "猫草盆", "at": 65, "kind": "deco", "tier": "act", "ready": false, "say": "猫会低头咬一咬"},
	{"id": "bowl", "name": "新花色饭碗", "at": 70, "kind": "deco", "tier": "plain", "ready": false, "say": "换个样子吃饭"},
	{"id": "wand", "name": "换样子的逗猫棒", "at": 75, "kind": "deco", "tier": "act", "ready": false, "say": "尾端是一条小鱼"},
]

static func need(level: int) -> int:
	return NEED[level - 1] if level <= NEED.size() else NEED_LAST

static func price(it: Dictionary) -> int:
	return int(it.get("price", PRICE.get(it.get("tier", ""), 0)))
