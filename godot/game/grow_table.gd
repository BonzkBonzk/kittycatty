class_name GrowTable
extends RefCounted
## 庭院等级、解锁、价格的唯一一张表：觉得哪里太快太慢、太贵太便宜，只改这里。改完跑 tools/grow_sim.gd 看节奏

# ---- 经验 ----
## 玩什么都有经验（我说的，2026-12-30：「让玩家玩东西都有经验值 提升的感觉」）。跟猫玩的还是没有金币。
## 照顾：每天第一次才算，再做一次还是正常做，只是不再加
const CARE := {"clean": 15, "feed": 5}
const EXTRA: Array[int] = [50, 20, 15]                           # 头三天（真的有清理的日子）第一次清理完多送
## 玩：同一样今天第 1 次、第 2 次……各给多少，写几个就是给几次，之后只有猫的反应。换着玩比一直玩同一样多
## 玩的全部加起来一天最多 PLAY_MAX，所以一直刷也只比平常玩快一点
const PLAY := {
	"pet": [2],                                                  # 摸得舒服满 PET_SECS 秒
	"hide": [3, 1, 1],                                           # 找到躲起来的猫
	"statue": [3, 1, 1],                                         # 木头猫玩完一局。还没接进庭院，接的时候叫 YardGrow.played("statue")
	"wand": [3, 1, 1],                                           # 逗猫棒玩一阵子。还没接进庭院
	"job": [2, 2, 2, 2, 2, 2],                                   # 做完一件小纸条的事
}
const PLAY_MAX := 15
const PET_SECS := 4.0
## 很久才有一次的，不算在 PLAY_MAX 里
const RARE := {"nails": 5, "land": 10}                           # 剪完指甲（约 10 天一次）、铲开一块杂草
## 1 升 2、2 升 3……要多少；表用完之后每级都是 NEED_LAST，等级没有上限。
## 普通玩一天约 27（照顾 20、玩 7），只照顾 20，全部玩满 35
const NEED: Array[int] = [20, 50, 35, 40, 50, 55, 55, 65, 65, 65, 80, 80, 80, 80, 90, 90, 90, 90, 100]
const NEED_LAST := 100
## 2026-12-30 以前的表，只用来把旧存档这一级走了几成换算过来（YardGrow._ruler）
const NEED_OLD: Array[int] = [10, 20, 15, 15, 20, 20, 20, 25, 25, 25, 30, 30, 30, 30, 35, 35, 35, 35, 40]
const UPS_A_DAY := 1                                            # 第一天不限；之后一天最多升几级，多的经验留着

# ---- 金币 ----
## 签到卡：7 格，每格的金币，要一天比一天多。最后一格不看这里，看下面的礼物
const LOGIN: Array[int] = [5, 10, 15, 20, 25, 30, 0]
const POOP: Array[float] = [1.5, 1.75, 2.0, 2.25, 2.5]       # 平均一坨（大便和尿团一起算），照猫砂盆 0 到 4 级。看 YardGrow.poop_worth()
## 连续签满 7 格就送一样小店里的装饰，隔天换新卡、换一样。照这个顺序，前一个价钱的全部有了才送下一个（可以买了、还没有的随机抽），更贵的要自己存
static var LOGIN_GIFT: Array[int] = [300, 500]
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

# ---- 杂草：花金币铲开，庭院变长 ----
## 每块分上下两半，after = 要先开哪一个。我说「好，先暂定」（2026-12-28）；边界在 godot/weeds/weeds.gd。不放进 LIST，小店才不会卖、签到也不会送。开了哪几块记在 GameSave.d.yard.land
const LAND: Array[Dictionary] = [
	{"id": "left1a", "at": 7, "price": 100, "after": ""},  # 池塘在这里，要赶在 8 级的金鱼和喂鱼之前
	{"id": "left1b", "at": 18, "price": 200, "after": "left1a"},
	{"id": "left2a", "at": 27, "price": 300, "after": "left1a"},
	{"id": "left2b", "at": 36, "price": 400, "after": "left2a"},
	{"id": "right1a", "at": 45, "price": 500, "after": ""},
	{"id": "right1b", "at": 54, "price": 600, "after": "right1a"},
	{"id": "right2a", "at": 63, "price": 700, "after": "right1a"},
	{"id": "right2b", "at": 72, "price": 800, "after": "right2a"},
]

# ---- 任务：想多玩一下的人，多赚一点金币。经验看上面的 PLAY ----
const JOB_SHOW := 3                                             # 一次看到几个
const JOB_MAX := 3                                              # 一天最多做几个
const JOB_COINS := 6

# ---- 补做：没来的日子不白送，而是积多一点事情，回来做完就追得上 ----
const LATE_A_DAY := 2                                           # 漏一天积几件
const LATE_MAX := 6                                             # 最多积几件（3 天）
const LATE_XP := 10                                             # 两件 = 一天照顾的经验
const LATE_COINS := 2                                           # 要比每天来赚的少，不然会有人故意不来

## 任务和补做的种类。job = 会出现在任务里；late = 会当补做的事；ready 跟下面 LIST 的一样，画面接好才改成 true
## needs = 要先有这样东西（装饰要买了，玩法要解锁了）；cat = 猫会不会自己有反应：无 / 现有动作
## 只放打理庭院的，不放任何要对猫做动作才算完成的（摸、喂、玩、找猫、看猫睡）；文字不能提到好感
const JOBS: Array[Dictionary] = [
	{"id": "hidden_poop", "name": "找到藏起来的便便", "job": true, "late": true, "cat": "无", "ready": false},
	{"id": "leaves", "name": "扫一扫落叶", "job": true, "late": true, "cat": "无", "ready": true},
	{"id": "fence", "name": "把歪掉的栅栏扶正", "job": true, "late": true, "cat": "无", "ready": true},
	{"id": "lost_yarn", "name": "找回猫弄丢的毛线球", "job": true, "late": false, "cat": "无", "ready": true},
	{"id": "twigs", "name": "捡一捡小树枝", "job": true, "late": false, "cat": "无", "ready": true},
	{"id": "pond", "name": "把池塘边擦干净", "job": true, "late": false, "cat": "无", "ready": true},
	{"id": "wash_bowl", "name": "把饭碗洗一洗", "job": true, "late": false, "cat": "无", "ready": false},
	{"id": "pat_cushion", "name": "把软坐垫拍干净", "job": true, "late": false, "needs": "cushion", "cat": "无", "ready": false},
	{"id": "spin", "name": "让小风车转起来", "job": true, "late": false, "needs": "pinwheel", "cat": "现有", "ready": false},
	{"id": "move_one", "name": "帮一样东西换个位置", "job": true, "late": false, "needs": "arrange", "cat": "现有", "ready": false},
	{"id": "fish", "name": "去池塘喂鱼", "job": true, "late": false, "needs": "fish_feed", "cat": "现有", "ready": false},
	{"id": "water", "name": "帮花浇水", "job": true, "late": false, "needs": "watering", "cat": "无", "ready": false},
]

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

## 每样东西。at = 几级，0 = 不锁等级（打扮、植物、只换样子的），一开始就能买；kind：litter / shovel 升到就自动换上，box 只有旧纸箱在这里，其他在 BOX_MORE，
## way = 新玩法，deco = 装饰、place = 庭院（这两种用 price 那么多金币买）
## 要加新的，照样子写一行，锁等级的照等级排，不锁的放最后；写错了 check_grow 会说哪一行。on = 戴在猫的哪里（neck / head / face / body），没有就是摆在庭院；act = 猫会去用
## note = 小店给玩家看的小备注，24 个字以内，不提好感，猫不说人话；say = 给做图和动作的人看的
## 不锁的照特别程度定价：普通 300、漂亮 500、最特别 900；衣服 500、750、1200。ready = 图、动作、画面都接好了；false 的不会显示，也不能买
static var LIST: Array[Dictionary] = [
	{"id": "box1", "name": "旧纸箱", "at": 2, "kind": "box", "ready": true},
	{"id": "crate", "name": "水果木箱", "at": 2, "kind": "deco", "price": 80, "act": true, "ready": true, "say": "猫会躲在后面，露出半只", "note": "水果吃完了，箱子归猫猫了"},
	{"id": "pinwheel", "name": "小风车", "at": 4, "kind": "deco", "price": 80, "ready": true, "say": "点一下就会转", "note": "风来了，它就转呀转"},
	{"id": "litter1", "name": "普通砂", "at": 6, "kind": "litter", "ready": true},
	{"id": "cushion", "name": "软坐垫", "at": 6, "kind": "deco", "price": 500, "act": true, "ready": true, "say": "猫会在上面打瞌睡", "note": "软绵绵的，坐下去就不想起来"},
	{"id": "fish_feed", "name": "喂鱼", "at": 8, "kind": "way", "ready": false},
	{"id": "goldfish", "name": "池塘金鱼", "at": 8, "kind": "deco", "price": 300, "ready": true, "say": "猫会坐在池边看", "note": "放心，只看不吃……应该吧"},
	{"id": "scratcher", "name": "猫抓板", "at": 10, "kind": "deco", "price": 500, "act": true, "ready": true, "say": "猫会在上面伸懒腰", "note": "抓这个就好，沙发会谢谢你"},
	{"id": "blanket", "name": "野餐垫", "at": 12, "kind": "deco", "price": 500, "act": true, "ready": true, "say": "猫会躺在上面睡", "note": "铺好了，就差一只猫猫躺上来"},
	{"id": "path", "name": "石板路", "at": 14, "kind": "deco", "price": 300, "ready": true, "say": "猫会踩着走", "note": "一块一块，刚好放下四只小脚"},
	{"id": "litter2", "name": "豆腐砂", "at": 16, "kind": "litter", "ready": true},
	{"id": "wood_fence", "name": "木栅栏", "at": 18, "kind": "deco", "price": 300, "ready": true, "say": "猫会躲在后面露出半只", "note": "挡不住猫猫，但是很好看"},
	{"id": "watering", "name": "浇花", "at": 20, "kind": "way", "ready": false},
	{"id": "cat_grass", "name": "猫草盆", "at": 22, "kind": "deco", "price": 600, "act": true, "ready": true, "say": "猫会低头咬一咬", "note": "猫猫的专属小沙拉"},
	{"id": "shovel1", "name": "宽口铲", "at": 24, "kind": "shovel", "ready": false},
	{"id": "litter3", "name": "香香砂", "at": 28, "kind": "litter", "ready": true},
	{"id": "paper_ball", "name": "丢纸球", "at": 30, "kind": "deco", "price": 700, "act": true, "ready": false, "say": "丢出去，猫会追", "note": "一团废纸，一整个下午的快乐"},
	{"id": "autumn", "name": "秋天的庭院", "at": 30, "kind": "place", "price": 2500, "ready": false, "say": "整个庭院换成秋天", "note": "叶子红了，踩上去沙沙响"},
	{"id": "bench", "name": "长椅", "at": 32, "kind": "deco", "price": 350, "ready": true, "say": "猫会趴在椅子下面", "note": "你坐一半，猫猫坐一大半"},
	{"id": "lamp", "name": "庭院小灯", "at": 36, "kind": "deco", "price": 400, "ready": true, "say": "晚上会亮", "note": "留一盏灯，等你回来"},
	{"id": "brush", "name": "梳毛", "at": 40, "kind": "way", "ready": false},
	{"id": "litter4", "name": "云朵砂", "at": 42, "kind": "litter", "ready": true},
	{"id": "umbrella", "name": "小雨伞", "at": 42, "kind": "deco", "price": 900, "act": true, "ready": true, "say": "下雨时猫会躲在下面", "note": "下雨了，伞下留了一个猫猫的位子"},
	{"id": "tent", "name": "小帐篷", "at": 44, "kind": "deco", "price": 900, "act": true, "ready": true, "say": "猫会钻进去，只露出头", "note": "今晚在庭院露营吧"},
	{"id": "cat_tree", "name": "猫爬架", "at": 46, "kind": "deco", "price": 900, "act": true, "ready": false, "say": "猫会爬上去坐着看庭院", "note": "站得高，才看得到晚餐在哪里"},
	{"id": "shovel2", "name": "长柄铲", "at": 48, "kind": "shovel", "ready": false},
	{"id": "seaside", "name": "海边的庭院", "at": 50, "kind": "place", "price": 3500, "ready": false, "say": "整个庭院搬到海边", "note": "这么大的沙滩，猫猫会不会误会呢？"},
	{"id": "chime", "name": "风铃", "at": 54, "kind": "deco", "price": 500, "ready": true, "say": "点一下会响，猫会抬头看", "note": "叮铃，是风在打招呼"},
	{"id": "hammock", "name": "吊床", "at": 58, "kind": "deco", "price": 950, "act": true, "ready": true, "say": "猫会躺上去慢慢晃", "note": "晃呀晃，晃到梦里去"},
	{"id": "cabin", "name": "小木屋", "at": 62, "kind": "deco", "price": 950, "act": true, "ready": true, "say": "猫会进去睡觉", "note": "猫猫也有自己的家啦"},
	{"id": "fountain", "name": "小喷泉", "at": 66, "kind": "deco", "price": 500, "ready": true, "say": "水会一直流，猫会坐在旁边看", "note": "哗啦啦，庭院会唱歌了"},
	{"id": "star_lights", "name": "星星灯串", "at": 70, "kind": "deco", "price": 500, "ready": true, "say": "晚上会亮，一闪一闪", "note": "把星星摘下来，挂在庭院里"},
	{"id": "bridge", "name": "小拱桥", "at": 74, "kind": "deco", "price": 500, "ready": false, "say": "猫会走过去", "note": "过了桥，就是池塘的另一边"},
	# 一开始就能玩的
	{"id": "hide_seek", "name": "躲猫猫", "at": 0, "kind": "way", "ready": true},
	{"id": "arrange", "name": "移东西", "at": 0, "kind": "way", "ready": true},          # 点园艺小铲子
	# 只换样子的（skin）：不锁等级
	{"id": "bowl", "name": "新花色饭碗", "at": 0, "kind": "deco", "skin": true, "price": 450, "ready": true, "say": "换个样子吃饭", "note": "换了新碗，饭好像更香了"},
	{"id": "wand", "name": "新款逗猫棒", "at": 0, "kind": "deco", "skin": true, "price": 900, "act": true, "ready": false, "say": "尾端是一条小鱼", "note": "换个样子，又是全新的猎物"},
	# 植物：不锁等级
	{"id": "succulent", "name": "多肉小盆栽", "at": 0, "kind": "deco", "price": 300, "ready": true, "say": "圆圆胖胖的，猫会闻一闻", "note": "胖嘟嘟的，跟某只猫有点像"},
	{"id": "fern", "name": "蕨类盆栽", "at": 0, "kind": "deco", "price": 300, "ready": false, "say": "叶子垂下来，猫会坐在旁边", "note": "毛茸茸的叶子，绿色的小尾巴"},
	{"id": "crab_cactus", "name": "蟹爪兰", "at": 0, "kind": "deco", "price": 300, "ready": false, "say": "粉红的花，一串一串垂下来", "note": "名字像螃蟹，其实是一朵花"},
	{"id": "spider_plant", "name": "吊兰", "at": 0, "kind": "deco", "price": 300, "ready": false, "say": "长长的叶子垂下来", "note": "长长的叶子，风一吹就挥手"},
	{"id": "bamboo", "name": "小竹子", "at": 0, "kind": "deco", "price": 300, "ready": false, "say": "风一吹就沙沙响", "note": "种在这里，会不会引来熊猫呢？"},
	{"id": "violet", "name": "非洲紫罗兰", "at": 0, "kind": "deco", "price": 300, "ready": false, "say": "小小一盆，紫色的花", "note": "小小一盆，紫得刚刚好"},
	{"id": "gerbera", "name": "非洲菊", "at": 0, "kind": "deco", "price": 300, "ready": false, "say": "大大一朵，颜色很亮", "note": "每一朵都在对你笑"},
	{"id": "air_plant", "name": "空气凤梨", "at": 0, "kind": "deco", "price": 300, "ready": false, "say": "不用土，挂着就能活", "note": "不用泥土，喝一口空气就饱了"},
	{"id": "fittonia", "name": "网纹草", "at": 0, "kind": "deco", "price": 300, "ready": false, "say": "叶子上有细细的白网", "note": "叶子上画了一张小地图"},
	{"id": "calathea", "name": "孔雀竹芋", "at": 0, "kind": "deco", "price": 300, "ready": false, "say": "叶子像孔雀的羽毛", "note": "孔雀把羽毛忘在花盆里了"},
	{"id": "peperomia", "name": "圆叶椒草", "at": 0, "kind": "deco", "price": 300, "ready": false, "say": "叶子圆圆厚厚的", "note": "圆圆的叶子，圆圆的心情"},
	{"id": "snapdragon", "name": "金鱼草", "at": 0, "kind": "deco", "price": 300, "ready": false, "say": "花像一只只小金鱼", "note": "这条金鱼不用住在水里"},
	{"id": "zinnia", "name": "百日菊", "at": 0, "kind": "deco", "price": 300, "ready": false, "say": "开很久都不谢", "note": "陪你开很久很久的花"},
	{"id": "cornflower", "name": "矢车菊", "at": 0, "kind": "deco", "price": 300, "ready": false, "say": "蓝蓝的，风一吹就摇", "note": "从天空借来的一点蓝色"},
	{"id": "sunflower", "name": "向日葵", "at": 0, "kind": "deco", "price": 500, "ready": true, "say": "比猫还高，猫会坐在下面", "note": "它追太阳，猫猫追影子"},
	{"id": "moth_orchid", "name": "蝴蝶兰", "at": 0, "kind": "deco", "price": 500, "ready": false, "say": "花像一排小蝴蝶", "note": "像一排蝴蝶停在这里休息"},
	{"id": "camellia", "name": "山茶花", "at": 0, "kind": "deco", "price": 500, "ready": false, "say": "花瓣一层一层", "note": "安安静静地，开得很认真"},
	{"id": "hibiscus", "name": "大红花", "at": 0, "kind": "deco", "price": 500, "ready": false, "say": "红红的一大朵", "note": "热热闹闹的红，一看就很有精神"},
	{"id": "areca", "name": "散尾葵", "at": 0, "kind": "deco", "price": 500, "ready": false, "say": "叶子像羽毛一样散开", "note": "自己带来一片阴凉"},
	{"id": "banana", "name": "香蕉树", "at": 0, "kind": "deco", "price": 500, "ready": false, "say": "大叶子，猫在下面乘凉", "note": "香蕉还没熟，先借猫猫乘凉"},
	{"id": "coconut", "name": "椰子树", "at": 0, "kind": "deco", "price": 500, "ready": false, "say": "高高的，海边的感觉", "note": "种下它，就闻到海的味道"},
	{"id": "strawberry", "name": "草莓盆栽", "at": 0, "kind": "deco", "price": 500, "ready": false, "say": "结了几颗小草莓", "note": "数一数，今天红了几颗？"},
	{"id": "roses", "name": "玫瑰花丛", "at": 0, "kind": "deco", "price": 900, "ready": false, "say": "猫会躲在后面", "note": "送给庭院里最可爱的那一只"},
	{"id": "orange_tree", "name": "橘子树", "at": 0, "kind": "deco", "price": 900, "ready": false, "say": "结了小橘子，猫在树下休息", "note": "树上有橘子，树下有橘猫？"},
	{"id": "maple", "name": "枫树", "at": 0, "kind": "deco", "price": 900, "ready": false, "say": "叶子红红的，会飘下来", "note": "捡一片最红的，夹进日记里"},
	{"id": "xmas_tree", "name": "圣诞树", "at": 0, "kind": "deco", "price": 900, "ready": false, "say": "挂满小灯和小球", "note": "最上面的星星，猫猫已经盯上了"},
	{"id": "sakura", "name": "樱花树", "at": 0, "kind": "deco", "price": 900, "ready": false, "say": "花瓣慢慢飘下来", "note": "花瓣落在鼻子上，要打喷嚏了"},
	# 脖子：不锁等级
	{"id": "collar", "name": "铃铛项圈", "at": 0, "kind": "deco", "price": 300, "on": "neck", "ready": false, "say": "走路会叮铃响", "note": "叮铃叮铃，是谁来了呢？"},
	{"id": "bandana", "name": "小领巾", "at": 0, "kind": "deco", "price": 300, "on": "neck", "ready": false, "say": "绑在脖子上", "note": "系上它，今天也要去冒险"},
	{"id": "bow", "name": "蝴蝶结", "at": 0, "kind": "deco", "price": 300, "on": "neck", "ready": false, "say": "戴在脖子上", "note": "打个结，把可爱绑起来"},
	{"id": "scarf", "name": "围巾", "at": 0, "kind": "deco", "price": 300, "on": "neck", "ready": false, "say": "软软的，戴在脖子上", "note": "绕一圈，再绕一圈，暖暖的"},
	{"id": "ribbon_tie", "name": "小领带", "at": 0, "kind": "deco", "price": 300, "on": "neck", "ready": false, "say": "细细的一条", "note": "猫猫上班去，工作是睡觉"},
	{"id": "tie", "name": "领结", "at": 0, "kind": "deco", "price": 500, "on": "neck", "ready": false, "say": "很正式的样子", "note": "今晚的晚餐，请正式一点"},
	{"id": "lace", "name": "蕾丝领", "at": 0, "kind": "deco", "price": 500, "on": "neck", "ready": false, "say": "一圈白白的花边", "note": "城堡里走出来的小猫猫"},
	{"id": "flower_collar", "name": "小花项圈", "at": 0, "kind": "deco", "price": 500, "on": "neck", "ready": false, "say": "绕着一圈小花", "note": "把春天戴在脖子上"},
	{"id": "charm", "name": "平安符", "at": 0, "kind": "deco", "price": 500, "on": "neck", "ready": false, "say": "挂着一个小布袋", "note": "愿猫猫每天平平安安"},
	{"id": "shells", "name": "贝壳项链", "at": 0, "kind": "deco", "price": 900, "on": "neck", "ready": false, "say": "海边捡来的贝壳", "note": "靠近一点，听得到海浪声"},
	{"id": "pearls", "name": "珍珠项链", "at": 0, "kind": "deco", "price": 900, "on": "neck", "ready": false, "say": "一颗一颗圆圆的", "note": "贵气的猫猫，走路都慢一点"},
	# 头上：不锁等级
	{"id": "straw_hat", "name": "小草帽", "at": 0, "kind": "deco", "price": 300, "on": "head", "ready": false, "say": "戴在头上", "note": "太阳好大，猫猫有自己的影子"},
	{"id": "beanie", "name": "毛线帽", "at": 0, "kind": "deco", "price": 300, "on": "head", "ready": false, "say": "毛茸茸的，戴在头上", "note": "耳朵也要暖暖的"},
	{"id": "beret", "name": "贝雷帽", "at": 0, "kind": "deco", "price": 300, "on": "head", "ready": false, "say": "歪歪地戴在头上", "note": "今天的猫猫是一位画家"},
	{"id": "chef_hat", "name": "厨师帽", "at": 0, "kind": "deco", "price": 300, "on": "head", "ready": false, "say": "高高鼓鼓的", "note": "今日菜单：鱼、鱼，还有鱼"},
	{"id": "ear_flower", "name": "耳边小花", "at": 0, "kind": "deco", "price": 300, "on": "head", "ready": false, "say": "别在耳朵旁边", "note": "路过的风，帮它别上一朵花"},
	{"id": "party_hat", "name": "生日帽", "at": 0, "kind": "deco", "price": 300, "on": "head", "ready": false, "say": "尖尖的，有一颗小毛球", "note": "今天是谁的大日子呀？"},
	{"id": "bee_ears", "name": "蜜蜂触角", "at": 0, "kind": "deco", "price": 500, "on": "head", "ready": false, "say": "走路会一晃一晃", "note": "嗡嗡嗡，这只蜜蜂不会飞"},
	{"id": "xmas_hat", "name": "圣诞帽", "at": 0, "kind": "deco", "price": 500, "on": "head", "ready": false, "say": "红红的，尾巴有小毛球", "note": "礼物呢？猫猫就是礼物呀"},
	{"id": "star_clip", "name": "星星发夹", "at": 0, "kind": "deco", "price": 500, "on": "head", "ready": false, "say": "亮亮的一颗星", "note": "昨晚掉下来的那颗，在这里"},
	{"id": "berry_hat", "name": "草莓帽", "at": 0, "kind": "deco", "price": 500, "on": "head", "ready": false, "say": "像顶着一颗草莓", "note": "小心，看起来太好吃了"},
	{"id": "frog_hat", "name": "青蛙帽", "at": 0, "kind": "deco", "price": 500, "on": "head", "ready": false, "say": "上面有两只圆眼睛", "note": "四只眼睛一起看着你"},
	{"id": "bunny_ears", "name": "兔耳朵", "at": 0, "kind": "deco", "price": 500, "on": "head", "ready": false, "say": "长长的，软软垂下来", "note": "猜猜看，是兔子还是猫猫？"},
	{"id": "whale_hat", "name": "鲸鱼帽", "at": 0, "kind": "deco", "price": 900, "on": "head", "ready": false, "say": "头上趴着一只小鲸鱼", "note": "头上住着一只小小的鲸鱼"},
	{"id": "wreath", "name": "花环", "at": 0, "kind": "deco", "price": 900, "on": "head", "ready": false, "say": "戴在头上", "note": "整个庭院的花，都想戴在它头上"},
	{"id": "crown", "name": "小皇冠", "at": 0, "kind": "deco", "price": 900, "on": "head", "ready": false, "say": "闪闪的小金冠", "note": "其实猫猫本来就是国王"},
	# 脸上：不锁等级
	{"id": "glasses", "name": "圆眼镜", "at": 0, "kind": "deco", "price": 300, "on": "face", "ready": false, "say": "看起来很有学问", "note": "看起来读过很多书的样子"},
	{"id": "shades", "name": "墨镜", "at": 0, "kind": "deco", "price": 500, "on": "face", "ready": false, "say": "看起来很酷", "note": "别问，今天的猫猫很酷"},
	# 衣服：不锁等级
	{"id": "vest", "name": "小背心", "at": 0, "kind": "deco", "price": 500, "on": "body", "ready": false, "say": "穿在身上", "note": "出门散步，穿这件刚刚好"},
	{"id": "stripes", "name": "条纹上衣", "at": 0, "kind": "deco", "price": 500, "on": "body", "ready": false, "say": "蓝白一条一条", "note": "数一数，猫猫身上有几条线？"},
	{"id": "plaid", "name": "格子衬衫", "at": 0, "kind": "deco", "price": 500, "on": "body", "ready": false, "say": "红红的格子", "note": "周末的猫猫，有点文艺"},
	{"id": "hoodie", "name": "连帽卫衣", "at": 0, "kind": "deco", "price": 500, "on": "body", "ready": false, "say": "后面有一顶小帽子", "note": "帽子是用来装零食的吧？"},
	{"id": "sweater", "name": "毛衣", "at": 0, "kind": "deco", "price": 500, "on": "body", "ready": false, "say": "暖暖的", "note": "抱起来更暖了"},
	{"id": "overalls", "name": "牛仔背带裤", "at": 0, "kind": "deco", "price": 500, "on": "body", "ready": false, "say": "胸前有小口袋", "note": "口袋里藏了什么呢？"},
	{"id": "pajamas", "name": "睡衣", "at": 0, "kind": "deco", "price": 500, "on": "body", "ready": false, "say": "印满小月亮", "note": "一天要睡很久，睡衣当然要好看"},
	{"id": "raincoat", "name": "雨衣", "at": 0, "kind": "deco", "price": 500, "on": "body", "ready": false, "say": "下雨也不怕", "note": "滴答滴答，一滴都淋不到"},
	{"id": "puffer", "name": "羽绒外套", "at": 0, "kind": "deco", "price": 750, "on": "body", "ready": false, "say": "圆鼓鼓的，很暖", "note": "圆滚滚的，分不清是毛还是衣服"},
	{"id": "cape", "name": "小披风", "at": 0, "kind": "deco", "price": 750, "on": "body", "ready": false, "say": "披在背上，跑起来会飘", "note": "庭院的和平，由它来守护"},
	{"id": "dress", "name": "花裙子", "at": 0, "kind": "deco", "price": 750, "on": "body", "ready": false, "say": "走路裙摆会晃", "note": "转一圈，裙摆就开花了"},
	{"id": "sailor", "name": "水手服", "at": 0, "kind": "deco", "price": 750, "on": "body", "ready": false, "say": "有一个大领子", "note": "池塘号，准备出发！"},
	{"id": "suit", "name": "小西装", "at": 0, "kind": "deco", "price": 750, "on": "body", "ready": false, "say": "今天有重要的事", "note": "今天有重要的事：吃饭"},
	{"id": "melon", "name": "西瓜装", "at": 0, "kind": "deco", "price": 750, "on": "body", "ready": false, "say": "绿皮红肉", "note": "夏天最可爱的一颗西瓜"},
	{"id": "pumpkin", "name": "南瓜装", "at": 0, "kind": "deco", "price": 750, "on": "body", "ready": false, "say": "圆滚滚的橘色", "note": "不给点心，就赖着不走"},
	{"id": "bee_suit", "name": "小蜜蜂装", "at": 0, "kind": "deco", "price": 750, "on": "body", "ready": false, "say": "黄黑条纹，背后有小翅膀", "note": "今天的工作是巡视每一朵花"},
	{"id": "xmas_suit", "name": "圣诞装", "at": 0, "kind": "deco", "price": 1200, "on": "body", "ready": false, "say": "红衣白边", "note": "圣诞装会不会召唤圣诞老人呢？"},
	{"id": "dino", "name": "恐龙装", "at": 0, "kind": "deco", "price": 1200, "on": "body", "ready": false, "say": "背上有一排小刺", "note": "很凶哦！真的很凶哦！"},
	{"id": "new_year", "name": "新年装", "at": 0, "kind": "deco", "price": 1200, "on": "body", "ready": false, "say": "红红的，很热闹", "note": "红红火火，来年也要一起玩"},
	{"id": "baju", "name": "马来传统装", "at": 0, "kind": "deco", "price": 1200, "on": "body", "ready": false, "say": "过节穿的，腰间围一条布", "note": "过节啦，穿得漂漂亮亮去拜访"},
]

static func need(level: int) -> int:
	return NEED[level - 1] if level <= NEED.size() else NEED_LAST

static func price(it: Dictionary) -> int:
	if it.get("kind", "") == "box":
		return BOX_PRICE[int(str(it.id).trim_prefix("box"))] if BOX_BUY else 0
	return int(it.get("price", 0))
