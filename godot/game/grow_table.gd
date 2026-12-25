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
const POOP: Array[float] = [1.5, 1.75, 2.0, 2.25, 2.5]       # 平均一坨（大便和尿团一起算），照猫砂盆 0 到 4 级。看 YardGrow.poop_worth()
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

# ---- 猫粮：一天一餐，饭盆空了点一下补满（game/bowl.gd） ----
const FOOD := {"thin": 6, "mid": 6, "fat": 8}                  # 补一盆多少，照体型；第二只起只收 FOOD_NEXT
const FOOD_NEXT := 0.5                                          # 大包比较便宜，所以养多几只也付得起
const BOWL_HOURS := 20                                          # 一盆吃多久才空。比一天短一点，每天差不多时间来刚好空
const BOWL_DAY := 2                                             # 一天最多加几次：正餐 1 次，多加 1 次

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
	"act": 500,           # 猫会去用、要特别动作。这是开始的价钱，等级越高越贵，看下面 ACT_UP
	"clothes": 500,       # 整件衣服，每个姿势和体型都要画
	"place": 2500,        # 整个庭院
}

## 猫会用的东西：几级（含）以上解锁的卖多少。猫多了赚得也多，所以慢慢涨，存一样都差不多久
const ACT_UP := {20: 600, 28: 700, 36: 800, 42: 900}

# ---- 铲子：跟盆和砂一样，升到就自动换。只省力气，不会多给金币 ----
## carry = 比猫砂的 carry 多装几坨；wide = 左右多远碰得到便便（点）；dig = 要划的距离乘以多少
const SHOVEL: Array[Dictionary] = [
	{"name": "小铲子", "carry": 0, "wide": 48.0, "dig": 1.0},
	{"name": "宽口铲", "carry": 1, "wide": 64.0, "dig": 0.85},
	{"name": "长柄铲", "carry": 2, "wide": 80.0, "dig": 0.7},
]

# ---- 几只猫、大便和猫砂盆 ----
## 第 1 到 5 只猫：全部加起来一天几坨（大便加尿团）、每坨的金币乘多少。再多就照 5 只算
const CAT_POOP: Array[float] = [6.0, 8.5, 11.0, 13.5, 16.0]
const CAT_COIN: Array[float] = [1.0, 1.2, 1.3, 1.4, 1.4]
## 照这个顺序轮流：3 坨里 1 坨大便、2 团尿，所以一只猫一天约 2 坨大便、4 团尿。尿团只在盆里
const DROPS: Array[String] = ["pee", "poop", "pee"]
const DROP_COIN := {"poop": 1.5, "pee": 0.75}                    # 乘在 POOP 上；一天加起来跟全部同价一样
## 盆放得下几坨（大便加尿团），照 0 到 4 级：没有盆、旧纸箱（1 只猫刚好）、塑料盆（2 只）、木边大盆（3 只）、猫厕所（5 只）
const BOX_HOLD: Array[int] = [0, 6, 9, 12, 16]
## 盆满了，大便会拉到草坪，尿就不出现。草坪最多几坨，照几天没来清理：每天来、漏 1 天、漏 2 天、漏 3 天以上
const LAWN: Array[int] = [2, 2, 3, 5]
## 跟人不熟的猫有时不去盆，拉在草坪上：[好感, 拉在草坪的机会]，中间的照比例。不知道好感就用 LAWN_ANY
const LAWN_LOVE := [[0.0, 0.5], [50.0, 0.2], [80.0, 0.03]]
const LAWN_ANY := 0.2
## 可以加一只猫：最新来的那只跟人最熟（好感到 CAT_LOVE，肯翻肚子那一档）的日子，加起来有 CAT_CLOSE 天。中间掉下来只是暂停，不会重算
## 不能写在画面上，只给「有新猫可以来」
const CAT_LOVE := 80.0                                          # 跟 CatCare.STEPS 最后一档一样
const CAT_CLOSE: Array[int] = [3, 7, 10, 14]                    # 第 2、3、4、5 只各要几天
const CAT_DAYS := 18                                            # 照顾规则还没接上、不知道好感的时候：玩了几天就当作最熟
## 盆跟着猫开放：可以有第几只猫（cats）的时候，就可以升级到这个盆。旧纸箱在下面的 LIST，2 级就有
static var BOX_MORE: Array[Dictionary] = [
	{"id": "box2", "name": "塑料盆", "cats": 2, "kind": "box", "ready": true, "when": "第二只猫来的时候"},
	{"id": "box3", "name": "木边大盆", "cats": 3, "kind": "box", "ready": true, "when": "第三只猫来的时候"},
	{"id": "box4", "name": "猫厕所", "cats": 4, "kind": "box", "ready": true, "when": "第四只猫来的时候"},
]
## 盆怎么升级：true = 开放了还要付金币（BOX_PRICE）才换上，0 的自动换；false = 开放了就自动换
static var BOX_BUY := true
const BOX_PRICE: Array[int] = [0, 0, 300, 600, 1000]

## 每样东西。at = 几级；kind：litter / shovel 升到就自动换上，box 只有旧纸箱在这里，其他在 BOX_MORE，way = 新玩法，deco = 装饰、place = 庭院（这两种用金币买）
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
	{"id": "scratcher", "name": "猫抓板", "at": 10, "kind": "deco", "tier": "act", "ready": false, "say": "猫会在上面伸懒腰"},
	{"id": "album", "name": "收集册", "at": 12, "kind": "way", "ready": false},
	{"id": "blanket", "name": "野餐垫", "at": 12, "kind": "deco", "tier": "act", "ready": false, "say": "猫会躺在上面睡"},
	{"id": "succulent", "name": "多肉小盆栽", "at": 14, "kind": "deco", "tier": "plain", "ready": false, "say": "圆圆胖胖的，猫会闻一闻"},
	{"id": "path", "name": "石板路", "at": 14, "kind": "deco", "tier": "plain", "ready": false, "say": "猫会踩着走"},
	{"id": "litter2", "name": "豆腐砂", "at": 16, "kind": "litter", "ready": true},
	{"id": "sign", "name": "木牌", "at": 16, "kind": "deco", "tier": "plain", "ready": false, "say": "上面写着猫的名字"},
	{"id": "fern", "name": "蕨类盆栽", "at": 18, "kind": "deco", "tier": "plain", "ready": false, "say": "叶子垂下来，猫会坐在旁边"},
	{"id": "crab_cactus", "name": "蟹爪兰", "at": 18, "kind": "deco", "tier": "plain", "ready": false, "say": "粉红的花，一串一串垂下来"},
	{"id": "watering", "name": "浇花", "at": 20, "kind": "way", "ready": false},
	{"id": "collar", "name": "铃铛项圈", "at": 20, "kind": "deco", "tier": "plain", "on": "neck", "ready": false, "say": "走路会叮铃响"},
	{"id": "tent", "name": "小帐篷", "at": 22, "kind": "deco", "tier": "act", "ready": false, "say": "猫会钻进去，只露出头"},
	{"id": "bandana", "name": "小领巾", "at": 24, "kind": "deco", "tier": "plain", "on": "neck", "ready": false, "say": "绑在脖子上"},
	{"id": "shovel1", "name": "宽口铲", "at": 24, "kind": "shovel", "ready": false},
	{"id": "hide_seek", "name": "躲猫猫", "at": 26, "kind": "way", "ready": false},
	{"id": "vest", "name": "小背心", "at": 26, "kind": "deco", "tier": "clothes", "on": "body", "ready": false, "say": "穿在身上"},
	{"id": "litter3", "name": "香香砂", "at": 28, "kind": "litter", "ready": true},
	{"id": "sunflower", "name": "向日葵", "at": 28, "kind": "deco", "tier": "plain", "ready": false, "say": "比猫还高，猫会坐在下面"},
	{"id": "autumn", "name": "秋天的庭院", "at": 30, "kind": "place", "tier": "place", "ready": false, "say": "整个庭院换成秋天"},
	{"id": "cat_tree", "name": "猫爬架", "at": 30, "kind": "deco", "tier": "act", "ready": false, "say": "猫会爬上去坐着看庭院"},
	{"id": "bench", "name": "长椅", "at": 32, "kind": "deco", "tier": "plain", "ready": false, "say": "猫会趴在椅子下面"},
	{"id": "sakura", "name": "樱花树", "at": 32, "kind": "deco", "tier": "plain", "ready": false, "say": "花瓣慢慢飘下来"},
	{"id": "bow", "name": "蝴蝶结", "at": 35, "kind": "deco", "tier": "plain", "on": "neck", "ready": false, "say": "戴在脖子上"},
	{"id": "wood_fence", "name": "木栅栏", "at": 37, "kind": "deco", "tier": "plain", "ready": false, "say": "猫会躲在后面露出半只"},
	{"id": "stripes", "name": "条纹上衣", "at": 37, "kind": "deco", "tier": "clothes", "on": "body", "ready": false, "say": "蓝白一条一条"},
	{"id": "brush", "name": "梳毛", "at": 40, "kind": "way", "ready": false},
	{"id": "lamp", "name": "庭院小灯", "at": 40, "kind": "deco", "tier": "plain", "ready": false, "say": "晚上会亮"},
	{"id": "litter4", "name": "云朵砂", "at": 42, "kind": "litter", "ready": true},
	{"id": "umbrella", "name": "小雨伞", "at": 42, "kind": "deco", "tier": "act", "ready": false, "say": "下雨时猫会躲在下面"},
	{"id": "paper_ball", "name": "丢纸球", "at": 44, "kind": "deco", "tier": "act", "ready": false, "say": "丢出去，猫会追"},
	{"id": "scarf", "name": "围巾", "at": 44, "kind": "deco", "tier": "plain", "on": "neck", "ready": false, "say": "软软的，戴在脖子上"},
	{"id": "cat_grass", "name": "猫草盆", "at": 46, "kind": "deco", "tier": "act", "ready": false, "say": "猫会低头咬一咬"},
	{"id": "cape", "name": "小披风", "at": 46, "kind": "deco", "tier": "clothes", "on": "body", "ready": false, "say": "披在背上，跑起来会飘"},
	{"id": "straw_hat", "name": "小草帽", "at": 48, "kind": "deco", "tier": "plain", "on": "head", "ready": false, "say": "戴在头上"},
	{"id": "shovel2", "name": "长柄铲", "at": 48, "kind": "shovel", "ready": false},
	{"id": "seaside", "name": "海边的庭院", "at": 50, "kind": "place", "tier": "place", "ready": false, "say": "整个庭院搬到海边"},
	{"id": "bamboo", "name": "小竹子", "at": 50, "kind": "deco", "tier": "plain", "ready": false, "say": "风一吹就沙沙响"},
	{"id": "beret", "name": "贝雷帽", "at": 52, "kind": "deco", "tier": "plain", "on": "head", "ready": false, "say": "歪歪地戴在头上"},
	{"id": "moth_orchid", "name": "蝴蝶兰", "at": 52, "kind": "deco", "tier": "plain", "ready": false, "say": "花像一排小蝴蝶"},
	{"id": "hoodie", "name": "连帽卫衣", "at": 54, "kind": "deco", "tier": "clothes", "on": "body", "ready": false, "say": "后面有一顶小帽子"},
	{"id": "crown", "name": "小皇冠", "at": 54, "kind": "deco", "tier": "plain", "on": "head", "ready": false, "say": "闪闪的小金冠"},
	{"id": "violet", "name": "非洲紫罗兰", "at": 56, "kind": "deco", "tier": "plain", "ready": false, "say": "小小一盆，紫色的花"},
	{"id": "bowl", "name": "新花色饭碗", "at": 56, "kind": "deco", "tier": "plain", "ready": false, "say": "换个样子吃饭"},
	{"id": "overalls", "name": "牛仔背带裤", "at": 58, "kind": "deco", "tier": "clothes", "on": "body", "ready": false, "say": "胸前有小口袋"},
	{"id": "party_hat", "name": "生日帽", "at": 58, "kind": "deco", "tier": "plain", "on": "head", "ready": false, "say": "尖尖的，有一颗小毛球"},
	{"id": "gerbera", "name": "非洲菊", "at": 60, "kind": "deco", "tier": "plain", "ready": false, "say": "大大一朵，颜色很亮"},
	{"id": "sweater", "name": "毛衣", "at": 60, "kind": "deco", "tier": "clothes", "on": "body", "ready": false, "say": "暖暖的"},
	{"id": "berry_hat", "name": "草莓帽", "at": 62, "kind": "deco", "tier": "plain", "on": "head", "ready": false, "say": "像顶着一颗草莓"},
	{"id": "maple", "name": "枫树", "at": 62, "kind": "deco", "tier": "plain", "ready": false, "say": "叶子红红的，会飘下来"},
	{"id": "beanie", "name": "毛线帽", "at": 64, "kind": "deco", "tier": "plain", "on": "head", "ready": false, "say": "毛茸茸的，戴在头上"},
	{"id": "plaid", "name": "格子衬衫", "at": 64, "kind": "deco", "tier": "clothes", "on": "body", "ready": false, "say": "红红的格子"},
	{"id": "spider_plant", "name": "吊兰", "at": 66, "kind": "deco", "tier": "plain", "ready": false, "say": "长长的叶子垂下来"},
	{"id": "hammock", "name": "吊床", "at": 66, "kind": "deco", "tier": "act", "ready": false, "say": "猫会躺上去慢慢晃"},
	{"id": "frog_hat", "name": "青蛙帽", "at": 68, "kind": "deco", "tier": "plain", "on": "head", "ready": false, "say": "上面有两只圆眼睛"},
	{"id": "air_plant", "name": "空气凤梨", "at": 68, "kind": "deco", "tier": "plain", "ready": false, "say": "不用土，挂着就能活"},
	{"id": "dress", "name": "花裙子", "at": 70, "kind": "deco", "tier": "clothes", "on": "body", "ready": false, "say": "走路裙摆会晃"},
	{"id": "bee_ears", "name": "蜜蜂触角", "at": 70, "kind": "deco", "tier": "plain", "on": "head", "ready": false, "say": "走路会一晃一晃"},
	{"id": "fittonia", "name": "网纹草", "at": 72, "kind": "deco", "tier": "plain", "ready": false, "say": "叶子上有细细的白网"},
	{"id": "suit", "name": "小西装", "at": 72, "kind": "deco", "tier": "clothes", "on": "body", "ready": false, "say": "今天有重要的事"},
	{"id": "xmas_hat", "name": "圣诞帽", "at": 74, "kind": "deco", "tier": "plain", "on": "head", "ready": false, "say": "红红的，尾巴有小毛球"},
	{"id": "calathea", "name": "孔雀竹芋", "at": 74, "kind": "deco", "tier": "plain", "ready": false, "say": "叶子像孔雀的羽毛"},
	{"id": "bridge", "name": "小拱桥", "at": 76, "kind": "deco", "tier": "plain", "ready": false, "say": "猫会走过去"},
	{"id": "chef_hat", "name": "厨师帽", "at": 76, "kind": "deco", "tier": "plain", "on": "head", "ready": false, "say": "高高鼓鼓的"},
	{"id": "raincoat", "name": "雨衣", "at": 78, "kind": "deco", "tier": "clothes", "on": "body", "ready": false, "say": "下雨也不怕"},
	{"id": "peperomia", "name": "圆叶椒草", "at": 78, "kind": "deco", "tier": "plain", "ready": false, "say": "叶子圆圆厚厚的"},
	{"id": "whale_hat", "name": "鲸鱼帽", "at": 80, "kind": "deco", "tier": "plain", "on": "head", "ready": false, "say": "头上趴着一只小鲸鱼"},
	{"id": "pajamas", "name": "睡衣", "at": 80, "kind": "deco", "tier": "clothes", "on": "body", "ready": false, "say": "印满小月亮"},
	{"id": "snapdragon", "name": "金鱼草", "at": 82, "kind": "deco", "tier": "plain", "ready": false, "say": "花像一只只小金鱼"},
	{"id": "bunny_ears", "name": "兔耳朵", "at": 82, "kind": "deco", "tier": "plain", "on": "head", "ready": false, "say": "长长的，软软垂下来"},
	{"id": "pearls", "name": "珍珠项链", "at": 84, "kind": "deco", "tier": "plain", "on": "neck", "ready": false, "say": "一颗一颗圆圆的"},
	{"id": "puffer", "name": "羽绒外套", "at": 84, "kind": "deco", "tier": "clothes", "on": "body", "ready": false, "say": "圆鼓鼓的，很暖"},
	{"id": "roses", "name": "玫瑰花丛", "at": 86, "kind": "deco", "tier": "plain", "ready": false, "say": "猫会躲在后面"},
	{"id": "wand", "name": "换样子的逗猫棒", "at": 86, "kind": "deco", "tier": "act", "ready": false, "say": "尾端是一条小鱼"},
	{"id": "glasses", "name": "圆眼镜", "at": 88, "kind": "deco", "tier": "plain", "on": "face", "ready": false, "say": "看起来很有学问"},
	{"id": "zinnia", "name": "百日菊", "at": 88, "kind": "deco", "tier": "plain", "ready": false, "say": "开很久都不谢"},
	{"id": "bee_suit", "name": "小蜜蜂装", "at": 90, "kind": "deco", "tier": "clothes", "on": "body", "ready": false, "say": "黄黑条纹，背后有小翅膀"},
	{"id": "ribbon_tie", "name": "小领带", "at": 90, "kind": "deco", "tier": "plain", "on": "neck", "ready": false, "say": "细细的一条"},
	{"id": "cornflower", "name": "矢车菊", "at": 92, "kind": "deco", "tier": "plain", "ready": false, "say": "蓝蓝的，风一吹就摇"},
	{"id": "dino", "name": "恐龙装", "at": 92, "kind": "deco", "tier": "clothes", "on": "body", "ready": false, "say": "背上有一排小刺"},
	{"id": "tie", "name": "领结", "at": 94, "kind": "deco", "tier": "plain", "on": "neck", "ready": false, "say": "很正式的样子"},
	{"id": "camellia", "name": "山茶花", "at": 94, "kind": "deco", "tier": "plain", "ready": false, "say": "花瓣一层一层"},
	{"id": "chime", "name": "风铃", "at": 96, "kind": "deco", "tier": "plain", "ready": false, "say": "点一下会响，猫会抬头看"},
	{"id": "lace", "name": "蕾丝领", "at": 96, "kind": "deco", "tier": "plain", "on": "neck", "ready": false, "say": "一圈白白的花边"},
	{"id": "sailor", "name": "水手服", "at": 98, "kind": "deco", "tier": "clothes", "on": "body", "ready": false, "say": "有一个大领子"},
	{"id": "hibiscus", "name": "大红花", "at": 98, "kind": "deco", "tier": "plain", "ready": false, "say": "红红的一大朵"},
	{"id": "charm", "name": "平安符", "at": 100, "kind": "deco", "tier": "plain", "on": "neck", "ready": false, "say": "挂着一个小布袋"},
	{"id": "pumpkin", "name": "南瓜装", "at": 100, "kind": "deco", "tier": "clothes", "on": "body", "ready": false, "say": "圆滚滚的橘色"},
	{"id": "areca", "name": "散尾葵", "at": 102, "kind": "deco", "tier": "plain", "ready": false, "say": "叶子像羽毛一样散开"},
	{"id": "flower_collar", "name": "小花项圈", "at": 102, "kind": "deco", "tier": "plain", "on": "neck", "ready": false, "say": "绕着一圈小花"},
	{"id": "banana", "name": "香蕉树", "at": 104, "kind": "deco", "tier": "plain", "ready": false, "say": "大叶子，猫在下面乘凉"},
	{"id": "cabin", "name": "小木屋", "at": 104, "kind": "deco", "tier": "act", "ready": false, "say": "猫会进去睡觉"},
	{"id": "melon", "name": "西瓜装", "at": 106, "kind": "deco", "tier": "clothes", "on": "body", "ready": false, "say": "绿皮红肉"},
	{"id": "shells", "name": "贝壳项链", "at": 106, "kind": "deco", "tier": "plain", "on": "neck", "ready": false, "say": "海边捡来的贝壳"},
	{"id": "orange_tree", "name": "橘子树", "at": 108, "kind": "deco", "tier": "plain", "ready": false, "say": "结了小橘子，猫在树下休息"},
	{"id": "wreath", "name": "花环", "at": 108, "kind": "deco", "tier": "plain", "on": "head", "ready": false, "say": "戴在头上"},
	{"id": "xmas_suit", "name": "圣诞装", "at": 110, "kind": "deco", "tier": "clothes", "on": "body", "ready": false, "say": "红衣白边"},
	{"id": "coconut", "name": "椰子树", "at": 110, "kind": "deco", "tier": "plain", "ready": false, "say": "高高的，海边的感觉"},
	{"id": "shades", "name": "墨镜", "at": 112, "kind": "deco", "tier": "plain", "on": "face", "ready": false, "say": "看起来很酷"},
	{"id": "new_year", "name": "新年装", "at": 112, "kind": "deco", "tier": "clothes", "on": "body", "ready": false, "say": "红红的，很热闹"},
	{"id": "strawberry", "name": "草莓盆栽", "at": 114, "kind": "deco", "tier": "plain", "ready": false, "say": "结了几颗小草莓"},
	{"id": "mailbox", "name": "信箱", "at": 114, "kind": "deco", "tier": "plain", "ready": false, "say": "点一下小旗会翘起来"},
	{"id": "ear_flower", "name": "耳边小花", "at": 116, "kind": "deco", "tier": "plain", "on": "head", "ready": false, "say": "别在耳朵旁边"},
	{"id": "baju", "name": "马来传统装", "at": 116, "kind": "deco", "tier": "clothes", "on": "body", "ready": false, "say": "过节穿的，腰间围一条布"},
	{"id": "xmas_tree", "name": "圣诞树", "at": 118, "kind": "deco", "tier": "plain", "ready": false, "say": "挂满小灯和小球"},
	{"id": "star_clip", "name": "星星发夹", "at": 118, "kind": "deco", "tier": "plain", "on": "head", "ready": false, "say": "亮亮的一颗星"},
]

static func need(level: int) -> int:
	return NEED[level - 1] if level <= NEED.size() else NEED_LAST

static func price(it: Dictionary) -> int:
	if it.get("kind", "") == "box":
		return BOX_PRICE[int(str(it.id).trim_prefix("box"))] if BOX_BUY else 0
	var out := int(it.get("price", PRICE.get(it.get("tier", ""), 0)))
	if it.get("tier", "") == "act" and not it.has("price"):
		for from: int in ACT_UP:
			if it.at >= from:
				out = ACT_UP[from]
	return out
