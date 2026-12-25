class_name GrowTable
extends RefCounted
## 庭院等级、解锁、价格的唯一一张表：觉得哪里太快太慢、太贵太便宜，只改这里。改完跑 tools/grow_sim.gd 看节奏

# ---- 经验 ----
## 摸、喂、玩都不给经验也不给金币：玩家想互动才互动，不是为了赚钱
const CLEAN_XP := 10                                            # 今天第一次清理完。每天只有这一份，做再多也不会升得更快
const EXTRA: Array[int] = [20, 5, 5]                            # 头三天（真的有玩的日子）多送
## 1 升 2、2 升 3……要多少；表用完之后每级都是 NEED_LAST，等级没有上限
const NEED: Array[int] = [10, 20, 15, 15, 20, 20, 20, 25, 25, 25, 30, 30, 30, 30, 35, 35, 35, 35, 40]
const NEED_LAST := 40
const UPS_A_DAY := 1                                            # 第一天不限；之后一天最多升几级，多的经验留着

# ---- 金币 ----
## 签到卡：7 格，每格的金币，要一天比一天多。最后一格不看这里，看下面的礼物
const LOGIN: Array[int] = [5, 10, 15, 20, 25, 30, 0]
const POOP: Array[float] = [1.5, 1.75, 2.0, 2.25, 2.5]       # 每坨（中等体型），照猫砂盆 0 到 4 级。合并时放进 ShopItems.BOX 的 coins
## 连续签满 7 格就送一样小店里的装饰，隔天换新卡、换一样。从这几档里随机抽（解锁了、还没有的），要连猫会用的也送就加 "act"
static var LOGIN_GIFT: Array[String] = ["first", "plain"]
const LOGIN_NONE := 50                                          # 没有可以送的，签满就给这么多金币
## 补签：断了可以花金币接回同一张卡，第 1、2 格要多少，写几个就是最多补几格。补的格子不给那格的金币
## 不补（或补不了）就当天开一张新卡
## 全部补满要低过一样普通装饰，后一次要比前一次贵（check_grow 会查）
const MEND: Array[int] = [80, 120]
const GIFT := 10                                                # 升到没有解锁东西的等级时送
## 猫照顾得好，铲屎和任务就多赚一点：看前 CARE_DAYS 天有没有吃饱、地方干不干净、体型适不适中，最多多 CARE_MORE
## 没来的日子算 0，最低就是原价，不倒扣。不看好感，也不看摸了、玩了几次
const CARE_DAYS := 3
const CARE_MORE := 0.3

# ---- 猫粮：饭盆空了点一下补满（game/bowl.gd） ----
const FOOD := {"thin": 6, "mid": 6, "fat": 8}                  # 补一盆多少，照体型；几只猫取平均
const BOWL_HOURS := 20                                          # 一盆吃多久。比一天短一点，每天差不多时间来才会刚好空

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
## needs = 要先有这样东西（装饰要买了，玩法要解锁了）；cat = 猫会不会自己有反应：无 / 现有动作
## 只放打理庭院的，不放任何要对猫做动作才算完成的（摸、喂、玩、找猫、看猫睡）；文字不能提到好感
const JOBS: Array[Dictionary] = [
	{"id": "hidden_poop", "name": "找到藏起来的便便", "job": true, "late": true, "cat": "无", "ready": false},
	{"id": "leaves", "name": "扫一扫落叶", "job": true, "late": true, "cat": "无", "ready": false},
	{"id": "towel", "name": "把吹掉的毛巾挂回去", "job": true, "late": true, "cat": "无", "ready": false},
	{"id": "lost_yarn", "name": "找回猫弄丢的毛线球", "job": true, "late": false, "cat": "无", "ready": false},
	{"id": "twigs", "name": "捡一捡小树枝", "job": true, "late": false, "cat": "无", "ready": false},
	{"id": "pond", "name": "把池塘边擦干净", "job": true, "late": false, "cat": "无", "ready": false},
	{"id": "wash_bowl", "name": "把饭碗洗一洗", "job": true, "late": false, "cat": "无", "ready": false},
	{"id": "pat_cushion", "name": "把软坐垫拍干净", "job": true, "late": false, "needs": "cushion", "cat": "无", "ready": false},
	{"id": "spin", "name": "让小风车转起来", "job": true, "late": false, "needs": "pinwheel", "cat": "现有", "ready": false},
	{"id": "move_one", "name": "帮一样东西换个位置", "job": true, "late": false, "needs": "arrange", "cat": "现有", "ready": false},
	{"id": "fish", "name": "去池塘喂鱼", "job": true, "late": false, "needs": "fish_feed", "cat": "现有", "ready": false},
	{"id": "water", "name": "帮花浇水", "job": true, "late": false, "needs": "watering", "cat": "无", "ready": false},
]

# ---- 价格分档 ----
const PRICE := {
	"first": 80,          # 头两样，很快买得到
	"plain": 300,         # 摆着看、戴着
	"act": 500,           # 猫会去用、要特别动作
	"clothes": 500,       # 整件衣服，每个姿势和体型都要画
	"place": 2500,        # 整个庭院
}

## 每样东西。at = 几级；kind：box / litter 升到就自动换上，way = 新玩法，deco = 装饰、place = 庭院（这两种用金币买）
## 要加新的，照样子写一行，放在同等级附近就好；写错了 check_grow 会说哪一行。on = 戴在猫的哪里（neck / head / face / body），没有就是摆在庭院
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
	{"id": "album", "name": "收集册", "at": 12, "kind": "way", "ready": false},
	{"id": "blanket", "name": "野餐垫", "at": 12, "kind": "deco", "tier": "act", "ready": false, "say": "猫会躺在上面睡"},
	{"id": "succulent", "name": "多肉小盆栽", "at": 14, "kind": "deco", "tier": "plain", "ready": false, "say": "圆圆胖胖的，猫会闻一闻"},
	{"id": "path", "name": "石板路", "at": 14, "kind": "deco", "tier": "plain", "ready": false, "say": "猫会踩着走"},
	{"id": "litter2", "name": "豆腐砂", "at": 16, "kind": "litter", "ready": true},
	{"id": "sign", "name": "木牌", "at": 16, "kind": "deco", "tier": "plain", "ready": false, "say": "上面写着猫的名字"},
	{"id": "fern", "name": "蕨类盆栽", "at": 18, "kind": "deco", "tier": "plain", "ready": false, "say": "叶子垂下来，猫会坐在旁边"},
	{"id": "daisy_pot", "name": "小雏菊", "at": 18, "kind": "deco", "tier": "plain", "ready": false, "say": "风一吹就轻轻晃"},
	{"id": "watering", "name": "浇花", "at": 20, "kind": "way", "ready": false},
	{"id": "collar", "name": "铃铛项圈", "at": 20, "kind": "deco", "tier": "plain", "on": "neck", "ready": false, "say": "走路会叮铃响"},
	{"id": "box3", "name": "木边大盆", "at": 22, "kind": "box", "ready": true},
	{"id": "tent", "name": "小帐篷", "at": 22, "kind": "deco", "tier": "act", "ready": false, "say": "猫会钻进去，只露出头"},
	{"id": "chime", "name": "风铃", "at": 24, "kind": "deco", "tier": "plain", "ready": false, "say": "点一下会响，猫会抬头看"},
	{"id": "bandana", "name": "小领巾", "at": 24, "kind": "deco", "tier": "plain", "on": "neck", "ready": false, "say": "绑在脖子上"},
	{"id": "hide_seek", "name": "躲猫猫", "at": 26, "kind": "way", "ready": false},
	{"id": "orange_tree", "name": "橘子树", "at": 26, "kind": "deco", "tier": "plain", "ready": false, "say": "结了小橘子，猫在树下休息"},
	{"id": "litter3", "name": "香香砂", "at": 28, "kind": "litter", "ready": true},
	{"id": "sunflower", "name": "向日葵", "at": 28, "kind": "deco", "tier": "plain", "ready": false, "say": "比猫还高，猫会坐在下面"},
	{"id": "autumn", "name": "秋天的庭院", "at": 30, "kind": "place", "tier": "place", "ready": false, "say": "整个庭院换成秋天"},
	{"id": "cat_tree", "name": "猫爬架", "at": 30, "kind": "deco", "tier": "act", "ready": false, "say": "猫会爬上去坐着看庭院"},
	{"id": "bench", "name": "长椅", "at": 32, "kind": "deco", "tier": "plain", "ready": false, "say": "猫会趴在椅子下面"},
	{"id": "sakura", "name": "樱花树", "at": 32, "kind": "deco", "tier": "plain", "ready": false, "say": "花瓣慢慢飘下来"},
	{"id": "box4", "name": "猫厕所", "at": 35, "kind": "box", "ready": true},
	{"id": "bow", "name": "蝴蝶结", "at": 35, "kind": "deco", "tier": "plain", "on": "neck", "ready": false, "say": "戴在脖子上"},
	{"id": "wood_fence", "name": "木栅栏", "at": 37, "kind": "deco", "tier": "plain", "ready": false, "say": "猫会躲在后面露出半只"},
	{"id": "mailbox", "name": "信箱", "at": 37, "kind": "deco", "tier": "plain", "ready": false, "say": "点一下小旗会翘起来"},
	{"id": "brush", "name": "梳毛", "at": 40, "kind": "way", "ready": false},
	{"id": "lamp", "name": "庭院小灯", "at": 40, "kind": "deco", "tier": "plain", "ready": false, "say": "晚上会亮"},
	{"id": "litter4", "name": "云朵砂", "at": 42, "kind": "litter", "ready": true},
	{"id": "umbrella", "name": "小雨伞", "at": 42, "kind": "deco", "tier": "act", "ready": false, "say": "下雨时猫会躲在下面"},
	{"id": "paper_ball", "name": "丢纸球", "at": 44, "kind": "deco", "tier": "act", "ready": false, "say": "丢出去，猫会追"},
	{"id": "scarf", "name": "围巾", "at": 44, "kind": "deco", "tier": "plain", "on": "neck", "ready": false, "say": "软软的，戴在脖子上"},
	{"id": "wreath", "name": "花环", "at": 46, "kind": "deco", "tier": "plain", "on": "head", "ready": false, "say": "戴在头上"},
	{"id": "cat_grass", "name": "猫草盆", "at": 46, "kind": "deco", "tier": "act", "ready": false, "say": "猫会低头咬一咬"},
	{"id": "roses", "name": "玫瑰花丛", "at": 48, "kind": "deco", "tier": "plain", "ready": false, "say": "猫会躲在后面"},
	{"id": "straw_hat", "name": "小草帽", "at": 48, "kind": "deco", "tier": "plain", "on": "head", "ready": false, "say": "戴在头上"},
	{"id": "seaside", "name": "海边的庭院", "at": 50, "kind": "place", "tier": "place", "ready": false, "say": "整个庭院搬到海边"},
	{"id": "bamboo", "name": "小竹子", "at": 50, "kind": "deco", "tier": "plain", "ready": false, "say": "风一吹就沙沙响"},
	{"id": "maple", "name": "枫树", "at": 52, "kind": "deco", "tier": "plain", "ready": false, "say": "叶子红红的，会飘下来"},
	{"id": "hammock", "name": "吊床", "at": 52, "kind": "deco", "tier": "act", "ready": false, "say": "猫会躺上去慢慢晃"},
	{"id": "beanie", "name": "毛线帽", "at": 54, "kind": "deco", "tier": "plain", "on": "head", "ready": false, "say": "毛茸茸的，戴在头上"},
	{"id": "bowl", "name": "新花色饭碗", "at": 54, "kind": "deco", "tier": "plain", "ready": false, "say": "换个样子吃饭"},
	{"id": "wand", "name": "换样子的逗猫棒", "at": 56, "kind": "deco", "tier": "act", "ready": false, "say": "尾端是一条小鱼"},
	{"id": "bridge", "name": "小拱桥", "at": 56, "kind": "deco", "tier": "plain", "ready": false, "say": "猫会走过去"},
	{"id": "cabin", "name": "小木屋", "at": 58, "kind": "deco", "tier": "act", "ready": false, "say": "猫会进去睡觉"},
	{"id": "glasses", "name": "圆眼镜", "at": 58, "kind": "deco", "tier": "plain", "on": "face", "ready": false, "say": "看起来很有学问"},
	{"id": "vest", "name": "小背心", "at": 60, "kind": "deco", "tier": "clothes", "on": "body", "ready": false, "say": "穿在身上"},
	{"id": "sweater", "name": "毛衣", "at": 60, "kind": "deco", "tier": "clothes", "on": "body", "ready": false, "say": "暖暖的"},
	{"id": "raincoat", "name": "雨衣", "at": 62, "kind": "deco", "tier": "clothes", "on": "body", "ready": false, "say": "下雨也不怕"},
	{"id": "sailor", "name": "水手服", "at": 62, "kind": "deco", "tier": "clothes", "on": "body", "ready": false, "say": "有一个大领子"},
	{"id": "new_year", "name": "新年装", "at": 64, "kind": "deco", "tier": "clothes", "on": "body", "ready": false, "say": "红红的，很热闹"},
]

static func need(level: int) -> int:
	return NEED[level - 1] if level <= NEED.size() else NEED_LAST

static func price(it: Dictionary) -> int:
	return int(it.get("price", PRICE.get(it.get("tier", ""), 0)))
