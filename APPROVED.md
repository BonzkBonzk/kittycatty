# 认可版本表（开工前先看）

- 每条 thread 开工前先看这张表。要改表上的共用东西（尤其标「共用」的），**先通知协调者**，不要自己改。
- 只写我（用户）的原话。没有原话就写「没有认可」，不要替我补。我说了新的话，就改那一行。
- 「定版」= 不能动；「可以 / 不错 / 先暂定」= 可以用，改之前要先问我。
- **瘦、中、胖、小猫、老猫全部共用庭院的骨架和动作**（`curve_cat.gd` + `cat_actions/`），由「让所有猫共用庭院的动作」这条 thread 负责，其他 thread 不要自己另做一套。我说「不然每个thread都用不一样的动作」12-25。
- 2026-12-27 02:10 照 main 的实际文件核对「谁在用」（951a6ba）。庭院现在只有中猫。没合并的看分支。

## 猫的动作
| 动作 | 我认可的版本和原话 | 源文件（godot/） | 谁在用 |
|---|---|---|---|
| **走路（以这套为准）** | 「用庭院的动作」12-25 | `cat_actions/walk.gd`，猫是 `curve_cat.gd`；庭院播快 1.6 倍（`yard_cat.gd` 的 TEMPO） | 三个网页（共用） |
| 走路（play/ 旧的一套） | 以前定版：tag walk-v1，「可以了，定版」12-04；换新画风后「先暂定」12-24。**12-25 我改选上面那套** | 12-26 从仓库清掉了；要找回：git tag walk-v1，或 Drive「清理前备份 2026-12-26」 | 不用了，只留档 |
| 5 种睡姿 | 动作：tag sleep-v1，「好，不错」12-04。换新画风后：「先暂定」12-24 。并进同一套时：「其他不错」12-25；走到了直接换成睡姿：「累累走 哪里屁股有线不见了，其他暂定吧」12-26，线已补 | `cat_actions/lie.gd` `sleep_*.gd`、`cat_sleep.gd`、`soft_sleep*.tscn`、`soft_sleep_face.gd` | 三个网页（只有中猫） |
| 打瞌睡、碰到惊醒冒「？」 | 样子：「新的可以了」12-24。惊醒：「ok 不错」12-25 | `cat_actions/doze.gd` | play/、play/curve/、play/yard/ |
| 坐、站起、站着、伸懒腰 | 「先暂定」12-24（看整套录影说的） | `cat_actions/` 的 `sit` `stand_up` `idle` `stretch` | 三个网页；坐姿也是摸头、喵的底（共用） |
| 跑步 | 小样：「可以不错」12-24。之后细修的尾巴、后腿、表情：没有认可。并进同一套时：「其他不错」12-25；**起步、停下：没有认可** | `cat_actions/run.gd`、`cat_run.gd`、`run_face.gd` | play/、play/curve/ |
| 坐下 | **没有认可**（第一版） | `cat_actions/sit_down.gd` | play/yard/ |
| 摸头、奶凶 | 「可以吧 暂定」12-25 | `cat_actions/pet.gd` `refuse.gd`，庭院由 `yard_pet.gd` 接 | play/yard/（只有中猫） |
| 清理完「喵」 | 动作没有单独说过；声音「猫叫 所有都太难听了 给我网站 我自己去找」「声音过后才加」12-25；12-27 Duet 的猫叫先接在测试版，等我听 | `cat_actions/meow.gd` | 铲屎、play/yard/ |
| 低头吃、舔嘴 | 盆：保留第 3 版图的盆，「盆不懂动食物就可以了」12-25。猫粮：没有认可，「猫粮很假 融入不了猫盆」，要有满／中／空（这句说的是旧版，之后重画成一颗颗的；新版在这里没有存到原话）。动作和速度：GAME_NOTES.md 记着我说可以，这里没有存到原话 | `cat_actions/eat.gd` `eat_hungry.gd`、`cat_eat.gd`、`art/eat/` | play/curve/、play/yard/（只有中猫） |

## 猫的样子
| 东西 | 我认可的版本和原话 | 源文件（godot/） | 谁在用 |
|---|---|---|---|
| 画风 | 选了四格图（12-24，这里没有存到原话） | `art/curve/src/ref_soft.png` | 全部（共用） |
| 脸 | 「新的可以了」12-24，眼睛不再改 | `cat_face.gd` | 所有动作（共用） |
| 泡泡、Z、「？」 | 跟着打瞌睡认可 | `cat_fx.gd` | 打瞌睡、睡姿、伸懒腰、摸头（共用） |
| 曲线猫身体 | 「先暂定」12-24 | `curve_cat.gd`、`curve_art.gd`（peel.py 生成） | 睡姿、跑步、吃饭时低头的身体以外的全部动作（共用） |
| 瘦、中、胖的样子 | 「可以了」12-25（静态图 three_bodies_v5） | `art/curve/src/soft_thin_walk.png` `soft_fat_walk.png` | play/curve/；庭院只有中 |
| 老猫坐着的图 | 先说「老猫坐着的没有其他猫松散的样子啊」，改松毛后「可以了」12-25（静态图 old_sit_v4） | Drive `soft_old_sit_v4.png`，编号在 `ART_IDS.md` | play/curve/ |
| 体型数目 | 「好，小猫只有一个体型，中猫有三个，老猫也用一个吧」12-25 | 总共 5 只 | 全部（共用） |
| 瘦、胖、小猫、老猫走路和站 | 「可以，小猫快一点，老猫慢一点」，改好后「好，暂定」12-25 | `curve_art_thin/fat/kitten/old.gd`（`tools/curve/peel_body.py` 生成），快慢 = `BODY` 的 `pace`；用法 `tools/curve/BODIES.md` | play/curve/ |
| 瘦、胖、小猫趴低的图 | 「Okay 待定」12-26（静态图 three_bow_v1） | `art/curve/src/soft_*_bow.jpg`，编号在 ART_IDS.md | play/curve/ |
| 四只的坐下、站起来、打瞌睡、伸懒腰、累累走 | **没有认可**；12-26 说老猫累累走「尾巴有问题 然后脸下方的线断了」、胖猫起身「未通过去改吧」，已改，等我再看 | `tools/curve/poses.py` 描线，`curve_art_*.gd` | play/curve/ |
| 小猫吃饭、被摸头 | 「其他的都 不错」12-27；吃饭时胸口的线改好后「小猫好暂定吧」12-27 | `cat_actions/eat.gd`、`pet.gd`、`cat_eat.gd`，数字在 `curve_art_kitten.gd` 的 BODY | play/curve/ |
| 瘦、胖、小猫、老猫蜷着睡的图 | 「好，没事。暂定吧 这些最后最后再打磨 细节」12-26（静态图 five_sleep_v2）；瘦和小猫的头照我说的改小了 | `art/curve/src/soft_*_sleep.png`，对位 `tools/curve/sleep_bodies/`，编号在 ART_IDS.md | play/curve/（动作还没认可） |
| 老猫趴低的图 | 姿势「可以，只是趴着 表情很奇怪啊」；嘴「先暂定吧 到时候打磨」12-25 | `soft_old_bow_d.png`（编号在 ART_IDS.md） | play/curve/ |
| 小猫 | 图：「小猫可以」12-24；「画小猫和老猫的图片可以 可是thread用着不知道那里的动作 庭院的不错 应该需要和其他thread合并 一起做吧」12-25。走路小样（旧动作）：不用，改用庭院那套 | `art/curve/src/soft_kitten.png`；原稿和做法在 PR 11 | play/curve/，还没接庭院 |
| 老猫 | 图：第 7 版，同上那句 12-25。走路看上面「走路和站」那行 | `art/curve/src/soft_old.png`；原稿和做法在 PR 11 | play/curve/，还没接庭院 |
| 小猫 6 个故事动作：闻手、躲起来、退后、洗澡、甩水、上猫砂盆 | 没有认可（12-27 做好，等我看） | `cat_actions/sniff.gd` `hide.gd` `back_off.gd` `wash.gd` `shake_off.gd` `litter.gd`、`cat_props.gd` | play/curve/，还没接庭院 |

## 物件和玩法
| 东西 | 我认可的版本和原话 | 源文件（godot/） | 谁在用 |
|---|---|---|---|
| 庭院画面 | 加长庭院 + 中央大树的静态图：「可以」「都暂定吧，先让游戏跑起来」12-27（接进游戏后还没说） | `yard.gd`、`yard_tree.gd`、`yard_layout.json`、`art/yard/` | play/yard/（共用） |
| 庭院的饭碗、猫砂盆 | 没有单独说过 | 饭碗 `yard_food.gd` + `art/eat/`，猫砂盆 `yard_litter.gd` + `art/scoop/`（旧的 `art/yard/food.png` `litter.png` 不再显示） | play/yard/ |
| 猫砂盆的形状：B 猫耳盆（后面高、前面低、两只小耳朵） | 我从 A、B 两张静态图选了「B 猫耳盆」12-27（接进游戏后还没说） | `tools/scoop/art.py` 的 `box()`、`art/scoop/box1–4`、`cat_props.gd` 的 `_box_back` `_box_front` | 庭院、铲屎、小猫上猫砂盆（先放测试版） |
| 铲屎玩法和画面 | 「好先暂定」12-25；试过网页「可以不错」12-26 | `scoop/scoop.gd`、`art/scoop/` | play/yard/（`yard_litter.gd` 接），play/scoop/ 样片 |
| 小店画面（棚子、柜台、面板） | v3「可以了」12-27（静态图） | `yard_shop.gd`、`tools/yard/shop_art.py`、`art/shop/` | play/yard/ |
| 小店接进庭院：买东西、21 样的位置、猫怎么用 | 「我觉得很好，只是桥太奇怪了」12-27（静态图；桥拿掉了） | `yard_goods.gd`、`yard_shop.gd` | play/yard/ |
| 存档、旧小店 | 没有认可（我还没看过小店） | `game/save.gd` `game/shop.gd` | 存档：庭院、铲屎（共用）；旧小店：只在铲屎样片 |
| 第一批物品图：水果木箱、软坐垫、猫抓板、野餐垫、小风车、猫耳信箱、日记 | 「其他的ok」12-27（静态图） | `art/items/`、`tools/yard/items.py` | 还没接 |
| 池塘金鱼（缩小、在水里） | 「鱼再变小吧」「鱼应该融入进池塘里面吧」，改好后「好都可以」12-27（静态图） | `art/items/goldfish1.png` `goldfish2.png` | 还没接 |
| 第二批物品图：石板路、木栅栏、猫草盆、纸球、长椅、庭院小灯、多肉小盆栽、向日葵 | 「好都可以」12-27（静态图） | `art/items/`、`tools/yard/items.py`、`paper_ball.py` | 还没接 |
| 第三批物品图：小雨伞、小帐篷、猫爬架、新花色饭碗、新款逗猫棒、风铃、吊床、小拱桥、小木屋、小喷泉、星星灯串 | 「可以」12-27（静态图） | `art/items/`、`tools/yard/items.py`、`bowl_skin.py` | 还没接 |
| 双手抱起来、吃地上的鸡肉、跟着停下看你、脏小猫 | 「动作不错」12-27（动作不再改，只换手的图） | `cat_actions/held.gd` `held_stand.gd` `snack.gd` `follow.gd`、`curve_cat.gd` 的 `MUD`、`art/mud/` | play/curve/；开头故事要用 |
| 开头故事（19 幕试玩版：剧情、字幕、画面、声音） | 「故事开头暂定吧」12-28 | 规则和字幕在 `GAME_STORY_AND_RULES.md`；试玩版在仓库外 | 还没接进游戏，下一步接测试版 |
| 大树新样子（绿树，茂密的叶子） | 「好，暂定」12-27（静态图） | `art/yard/tree5–17`、`tools/yard/leaf_tree.py` | 还没放上网页（先放测试版） |
| 大树四种皮肤：樱花、枫叶、橘子、圣诞 | 「好，暂定」12-27（静态图） | `art/items/tree<等级>_<皮肤>`、`tools/yard/tree_skins.py` | 还没接 |
| 猫砂盆皮肤 6 种：南瓜、小木屋、鱼、草莓、小船、蘑菇 | 「6种可以吧」12-28（静态图） | `art/scoop/skins/`、`tools/scoop/skins.py` | 还没接 |
| 玩家的手：毛衣袖的手（抱猫、洗澡、闻手同一双）；手套皮肤以后做 | 三种静态图里选「1 毛衣袖的手」12-27；放进动作后我还没看 | `art/hand/`、`tools/art/hand.py`、`cat_props.gd` 的 `_paint_hand` | play/curve/；故事、庭院共用 |
| 铲杂草：4 种草、小铲子、篮子、小青蛙、三步的样子 | 「好」12-28（静态图；同一句要求调低价格）；能玩的「铲杂草 不错」「顺吧」12-28；分上下八半、价钱「好，先暂定」12-28 | `art/weeds/`、`tools/yard/weeds.py`、`godot/weeds/` | play/weed-test/ |
| 手套皮肤特别版 4 款：毛线、猫掌、草莓、夜空 | 「手套皮肤可以」12-28（静态图） | `art/glove/` 的 stripe2、paw2、berry2、sky，`tools/art/glove.py`；第一版 stripe、paw、berry、star 不用，留着 | 还没接（接法在 NOTES_ARCHIVE 12-28） |
| 剪指甲小游戏（正面、共用的猫脸、难度） | 「剪指甲可以暂定了」12-29（能玩的版本） | `godot/nails/nails.gd`、`art/nails/`、`tools/nails/` | play/nail-test/、play/yard-test/ |
| 每天的信（信纸、邮票、第 7 格的皇冠）、普通信箱、信箱皮肤 6 种（吐司机、贪吃鱼、蘑菇、月亮、牛奶盒、热气球） | 「其他的还可以」12-28（静态图；同一句要求小纸条的背景换成树干）；能玩的我还没看 | `post_letter.gd`、`post/mail.gd`、`art/post/`、`tools/yard/post_art.py` | play/mail-test/；皮肤还没接 |
| 小纸条：夹在大树上、背景是放大的树干、三张纸条 | 「好，可以」12-29（静态图）；五件小事的玩法「五件事 玩法是可以」12-30 | `post_notes.gd`、`post/chores.gd`、`post/chore_spot.gd`、`art/post/` | play/note-test/ |
