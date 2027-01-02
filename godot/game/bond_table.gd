class_name BondTable
extends RefCounted
## 养成（爱心、习惯、零食、外出、小惊喜、睡不着、邀请）的唯一一张表：要调只改这里。规则在 GAME_STORY_AND_RULES.md 第 13 节。
## 改完跑 tools/check_bond.gd；动到零食价钱跑 tools/treat_sim.gd；动到多久一次跑 tools/bond_sim.gd。
## 【定】【说好】= 用户说的  【建议】= 可以先照做，用户以后可能改  【问】= 还没定，先放一个好改的值

static var all_ready := false               # 测试用：当作画面全部接好了

# ---- 爱心。只升不降；点数只在程式里用，任何数字、进度、「还差多少」都不能写在画面上【定】 ----
const DAY := {"feed": 3, "clean": 3, "play": 4}      # 【建议】一天最多 10 点，每样只算第一次；play = 任何一种互动，不一定要摸
const HEARTS: Array[int] = [10, 30, 60, 100, 150, 210, 290, 400, 550, 750]      # 【建议】累计几点亮第几颗
const OLD_FULL := 210                       # 【建议】旧存档：现有好感满 100 换这么多点（= 6 颗）
const MET_SECS := 3.0                       # 【建议】摸或玩满几秒才算今天有互动，不小心碰到一下不算
const TREAT_IS_PLAY := false                # 【问】喂零食算不算互动。先不算：不然等于用金币买爱心
## 每一颗开放什么【建议】。ready 跟 GrowTable.LIST 一样：画面和动作接好才改成 true，没接好的 can() 一直是 false
static var UNLOCK: Array[Dictionary] = [
	{"id": "page", "heart": 1, "ready": false, "say": "日记多一页「它的爱心」"},
	{"id": "come_name", "heart": 2, "ready": false, "say": "叫名字会跑来"},
	{"id": "outing", "heart": 2, "ready": false, "say": "开始会外出"},
	{"id": "know_toy", "heart": 3, "ready": false, "say": "日记写出它爱玩什么"},
	{"id": "know_treat", "heart": 4, "ready": false, "say": "日记写出它爱吃什么"},          # 【定】第 4 颗，留时间给玩家自己试
	{"id": "highfive", "heart": 4, "ready": false, "say": "开始学击掌（用户还没点头，先不做）"},
	{"id": "know_pet", "heart": 5, "ready": false, "say": "日记写出它爱被摸哪里"},
	{"id": "know_sleep", "heart": 6, "ready": false, "say": "日记写出它爱睡哪里"},
	{"id": "know_sky", "heart": 6, "ready": false, "say": "日记写出它喜欢什么天气"},
	{"id": "lean_on", "heart": 6, "ready": false, "say": "会靠着你睡"},
	{"id": "jump", "heart": 7, "ready": false, "say": "跳上木箱、栅栏"},
	{"id": "bring", "heart": 8, "ready": false, "say": "会叼东西来给你"},
	{"id": "branch", "heart": 9, "ready": false, "say": "爬上大树的树枝"},
	{"id": "keepsake", "heart": 10, "ready": false, "say": "只属于它的纪念品，买不到"},
]

# ---- 你怎么养，它就变成怎么样【说好】。没有好坏，不告诉玩家 ----
const WAY_DAYS := 14                        # 【建议】看最近约几天，慢慢变
const WAY_SECS := 60.0                      # 【建议】一天摸（或玩）满几秒，那天就算满
## 每个倾向满的时候，RoutineTable.ACTS 里那些动作出现的机会乘多少【建议】。没写的不变
const WAY_ACTS := {
	"play": {"chase": 2.0, "zoom": 2.0, "stroll": 1.5, "nod": 0.7},        # 常陪它玩：更活泼
	"pet": {"come": 2.0, "roll": 1.6, "sun": 0.8},                        # 常摸它：更黏人
	"alone": {"sun": 1.8, "pond": 1.6, "watch": 1.3, "come": 0.6},        # 没有互动的日子多：独立一点，自己晒太阳
}

# ---- 零食【说好】4 种，每只猫最爱一种，玩家自己试出来 ----
## price【定】：全部 3 金币（刚好一张小纸条），跟 5、8 的比较在 BOND_NOTES.md。四种同价：最爱是随机的，不同价等于有的猫比较贵
static var TREATS: Array[Dictionary] = [
	{"id": "fish", "name": "小鱼干", "price": 3},
	{"id": "chicken", "name": "鸡肉条", "price": 3},
	{"id": "shrimp", "name": "冻干虾", "price": 3},
	{"id": "pumpkin", "name": "南瓜泥", "price": 3},
]
const TREAT_DAY := 3                        # 【建议】一只猫一天最多几份
const TREAT_BAG := 20                       # 【建议】每种最多存几份

# ---- 一天里不要太多 ----
const DAY_MOST := 2                         # 【问】小惊喜、外出、睡不着三样加起来，一天最多几件
const APART := 90                           # 【建议】两件事（含邀请）至少隔几秒，不会挤在一起
const VISIT_GAP := 600                      # 关掉超过几秒再打开，算新的一次；跟 RoutineTable 一样

# ---- 小惊喜：一天最多一个，7 天内不重复【建议】 ----
const AGAIN := 7                            # 同一种要隔几天
const CHANCE := 0.75                        # 【问】每天有小惊喜的机会。不是 1：每天都有就猜得到了
const BACK_DAYS := 3                        # 【问】几天没来，回来一定马上碰到一个
const WAIT := [40, 180]                     # 打开后几秒才出现；回来的那天是 0
## 野生猫猫的两种样子算同一种惊喜。needs：empty_bowl 盆空着 / sun 真的白天、没下雨 / two 有两只猫以上，空的 = 随时
## on = "pet" 的，摸着猫的时候才会发生；wait = 不照 WAIT，打开后几秒就来（盆等一下就被补满了）
static var SURPRISES: Array[Dictionary] = [
	{"id": "bowl_sit", "name": "坐在空饭盆里", "needs": "empty_bowl", "wait": 4, "ready": false},
	{"id": "leaf_head", "name": "头上顶着叶子", "needs": "", "ready": false},
	{"id": "box_butt", "name": "纸箱只露屁股", "needs": "", "ready": false},
	{"id": "shadow", "name": "扑自己的影子", "needs": "sun", "ready": false},
	{"id": "tree_butt", "name": "躲树后面露屁股", "needs": "", "ready": false},
	{"id": "stray", "name": "野生猫猫经过", "needs": "", "ready": false},
	{"id": "jealous", "name": "吃醋，挤到手下面", "needs": "two", "on": "pet", "ready": false},
]
const STRAY := "stray"                      # 野生猫猫的便便，d.poop.list 里的 cat 写这个；它不是玩家的猫
const STRAY_MEET := 0.3                     # 【问】刚好碰见的机会，其他时候只看到它留下的
const STRAY_USED := 4                       # 【问】碰见第几次开始小声哈气、边哈气边吃

const JEALOUS_SECS := 20.0                  # 【建议】这次摸同一只多久，另一只会挤过来

# ---- 外出 ----
## 栅栏门、脚印、摇铃跑回来都接好，才把上面 UNLOCK 的 outing 改成 true
const OUT_EVERY := [2, 3]                   # 【建议】隔几天一次。【问】整个庭院一起算，不是每只猫各算，不然养 5 只天天有猫不在
const OUT_SECS := [20 * 60, 120 * 60]       # 【建议】出去多久
const OUT_KITTEN := true                    # 【问】还没长大的小猫会不会自己外出。2 颗约第 3 天就有，那时还是小猫
const OUT_FROM := 7                         # 【问】早上几点以后才出门
const OUT_TO := 22                          # 【建议】晚上几点以后不出门；要在这之前回来
const OUT_STAY := 300                       # 【问】一天只开一次游戏的人，等不到「关掉再开」：陪了这么久它就当着你的面出门
const OUT_SKIP := 3                         # 【问】每次都只开一下下的人：等了几个有来的日子还没出去过，就当作它已经去过、叼了东西回来
const CALL_SECS := 10                       # 【建议】摇铃后几秒跑回来
const NEW_FIRST := 0.7                      # 【问】有几成机会叼没看过的
## 叼回来的小东西，第一批 20 样【建议，名字可以改】。不能卖，放进收集册
const FINDS: Array[Dictionary] = [
	{"id": "leaf", "name": "叶子"}, {"id": "button", "name": "扣子"}, {"id": "shell", "name": "贝壳"}, {"id": "feather", "name": "羽毛"},
	{"id": "acorn", "name": "橡果"}, {"id": "pebble", "name": "圆石头"}, {"id": "ribbon", "name": "旧丝带"}, {"id": "bottle_cap", "name": "汽水瓶盖"},
	{"id": "marble", "name": "玻璃弹珠"}, {"id": "clover", "name": "四叶草"}, {"id": "pinecone", "name": "松果"}, {"id": "bead", "name": "小珠子"},
	{"id": "coin_old", "name": "生锈的旧硬币"}, {"id": "key", "name": "小钥匙"}, {"id": "peg", "name": "晒衣夹"}, {"id": "seed", "name": "相思豆"},
	{"id": "ticket", "name": "旧车票"}, {"id": "bell_small", "name": "掉了的小铃铛"}, {"id": "paper_boat", "name": "纸船"}, {"id": "dandelion", "name": "蒲公英"},
]

# ---- 睡不着，要哄它睡【定】 ----
static var NIGHT_READY := false             # 「翻来翻去睡不着」和哄睡做好才开
const NIGHT_EVERY := [2, 4]                 # 【建议】隔几天一次，平均三天
const NIGHT_FROM := 20                      # 【建议】几点到几点
const NIGHT_TO := 23

# ---- 猫来邀请你玩。没有金币，不理它就自己去玩，没有红点，不扣任何东西 ----
const INVITE_WAIT := [90, 240]              # 【建议】打开后几秒来找你
const INVITE_FROM := 7                      # 【建议】几点到几点才邀请，太晚不找你玩
const INVITE_TO := 23
const INVITE_SECS := 40                     # 【建议】等你多久，没理就走开
## 【问】整个庭院一天一次，不是每只猫各一次
static var GAMES: Array[Dictionary] = [
	{"id": "wand", "name": "逗猫棒", "ready": false},
	{"id": "hide_seek", "name": "躲猫猫", "ready": false},
	{"id": "statue", "name": "一二三，木头猫", "ready": false},           # 在试，用户说好玩才开
	{"id": "butterfly", "name": "追蝴蝶", "ready": false},                # 还没点头
	{"id": "highfive", "name": "击掌", "ready": false},                   # 还没点头，而且要 4 颗爱心
]
