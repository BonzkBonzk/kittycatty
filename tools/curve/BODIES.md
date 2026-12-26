# 换身形（瘦、中、胖、小猫、老猫）

五只猫用同一副骨架（`curve_cat.gd`）和同一套动作（`cat_actions/`），只换图。

**怎么用**：猫进场景之前设 `cat.art`，不设就是中猫。
```gdscript
var c := CurveCat.new()
c.art = preload("res://curve_art_fat.gd")   # thin / fat / kitten / old
add_child(c)                                 # 进场景后才读得到 c.mine
c.scale = Vector2.ONE * 你的倍数 * c.mine.size    # 小猫 .78、老猫 .94、瘦胖 1
# 脚底高度是 c.mine.foot（中猫 888.6）
```

**改过的共用档**
- `curve_cat.gd`：原本写死的 `CurveArt.` 改成 `art.`；身形差别放在 `mine`（每项的意思写在旁边），由各自图档的 `BODY` 盖过去；远侧脚轮廓交叉时用 `_ladder` 补色（只有另外四只会用到）。
- `cat_face.gd`：多了 `grin`、`whiskers`（老猫的嘴和长胡须），预设值不改变原本的脸。
- `cat_player.gd`：走路快慢乘上 `mine.pace`（小猫 1.25、老猫 .7，其他 1），`speed` 也一起乘。地面速度 = `player.speed` × 猫的缩放（包括 `mine.size`）。
- `cat_actions/`、`curve_art.gd` 没动。
- 中猫逐格比对：全部动作 324 格一样。以后改这几个档，也要保证中猫一样。

**写新动作时**
- 用 `art.XXX`，不要写 `CurveArt.XXX`，不然换身形会露出中猫的图。
- 四只都有站、坐、趴低的图（坐和趴低描线在 `poses.py`）：`walk` `walk_tired` `idle` `sit` `sit_down` `stand_up` `doze` `stretch` 都能用。小猫还能 `eat` `eat_hungry`（BODY 的 `eat`：盆的位置大小、鼻子、背的点）和 `pet`（BODY 的 `head`、`ears`；图用 `prep_ears_body.py` 做）；其他三只还不能。蜷着睡 `sleep_curl` 也能用，图在 `art/curve_<身形>/sleep.png`、BODY 的 `bed`；换掉一只猫时要叫 `player.clear()`。跑步、另外四种睡姿、吃饭、摸头（`run` `sleep_paws/flat/side/belly` `eat*` `pet` `refuse`）只有中猫有图：先问 `player.can("run")`，不行就用 `walk`、`doze`。
- 只有小猫会的动作（开头故事用）：名单在 `CatPlayer.KITTEN`。猫以外的东西（玩家的手…）放在 `cat_props.gd`，动作用 `o.props` 说画什么；场景要先设 `player.props = CatProps.beside(cat)` 才看得到。
- 自己看或录影：`CAT_BODY=fat`；网页 `window.catBody('fat')`。

**重新剥图**：描线在 `bodies.py`，跑 `python3 tools/curve/peel_body.py <名字>`，再 `--import`。`curve_art_<名字>.gd` 是生成的，不要手改。
