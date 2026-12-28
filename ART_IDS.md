# 美术素材编号（Canva media id）

> **2026-12-01 换了 Canva 账号**（旧的额度用完）。下面旧账号的编号，新账号都打不开了（permission_denied）。
> 要当参考图，就从 Drive 备份重新上传到新账号（create-upload-url → POST 原始 bytes；需要环境允许 www.canva.com）。
> 新账号已上传：
> - 基准奶白站姿：**MAHcetZZQIc**（来自 cream_normal.png）
> - 奶白翻肚皮：**MAHcegYFgmQ**（来自 cream_affection_belly.png）

每次对话都从头开始，这份记录 AI 生成过的图，方便之后继续用（拿来当参考图、再导出高清）。
高清母档在 Google Drive「KittyCatty 素材」：https://drive.google.com/drive/folders/1Yl-LQsqcqXap24vzO0TfLKrz5VXjR2LB

## 备份状态（2026-12-01）
- **全部 AI 原图都已备份到 Drive**「KittyCatty 素材 / Canva 原图（AI 生成，2048px）」：https://drive.google.com/drive/folders/126x4bmmOuFuv5-ao09dWfVNfKmWuk2SH
  - 奶白 5 张（瘦站、瘦睡、瘦舔、胖睡、胖舔）＋ 上层文件夹已有奶白匀称站/睡/舔、胖站（cream_normal/sleep/lick/chubby.png）
  - 橘虎斑 9 张、三花 9 张、黑白 1 张、暹罗 1 张、早期测试 3 张
- 去背景、擦五官后的母档在上层文件夹（*_noface.png、*_cutout.png）。
- Canva 是教育版，随时可能不见：以后每生成一张新图，都要马上导出 2048px 存 Drive。

## 导出高清的方法（2026-12-01 试出来的）
- 一个 Canva 设计只放一张图最稳（create-design，references 只给 1 个 id，format "Poster (18 × 24 in)"），再 export PNG 宽 2048。
- 一个设计放很多张会漏页（试过 5 张、9 张都只出 1–2 页）。
- 下载导出网址需要云端环境 "kittycatty"（允许 export-download.canva.com）。

## 奶白（基准猫，所有其他花色都照它画）
| 姿势 | 苗条 | 匀称 | 圆滚滚 |
|---|---|---|---|
| 站 | MAHcdu9kEbU | MAHccrfxkjc（基准） | MAHccnNiHFY |
| 睡觉 | MAHcdkn7CFQ | MAHccsci1nc | MAHcdktgbzg |
| 舔毛 | MAHcdosvg9Y | MAHccmEQ9sQ | MAHcdocITvY |

## 橘虎斑（已备份 Drive，还没进游戏）
| 姿势 | 苗条 | 匀称 | 圆滚滚 |
|---|---|---|---|
| 站 | MAHcd-8BJks | MAHcdzntu4E | MAHcd8x4nng |
| 睡觉 | MAHcd9ASims | MAHcd17FcUQ | MAHcd97CUNc |
| 舔毛 | MAHcdw2-ZNA | MAHcd-PiRdI | MAHcd2w7CqM |

## 三花（已备份 Drive，还没进游戏）
| 姿势 | 苗条 | 匀称 | 圆滚滚 |
|---|---|---|---|
| 站 | MAHcd72SxBo | MAHcd-8tP84 | MAHcdyAHt3s |
| 睡觉 | MAHcd9VOsVg | MAHcd_gWmZg | MAHcd26cJ-I |
| 舔毛 | MAHcd-bb0HA | MAHcd-Jh2_Y | MAHcdzlt47U |

## 只画了匀称站姿（测试用，已备份 Drive）
- 黑白（tuxedo）：MAHcdytEH0g
- 暹罗：MAHcd8ZQ5Gk

## 早期测试图（已备份 Drive）
- 第一张奶白：MAHccnt2QYg；第一张橘白：MAHccoIjd80；橘白加毛：MAHccsWN8iU

## 撒娇姿势（方法 B 测试，奶白匀称，已备份 Drive）
- 翻肚皮：MAHceJaelIM（Drive：cream_affection_belly.png）
- 歪头蹭蹭：MAHceFuV96Y（Drive：cream_affection_rub.png）

## 逐帧动画：连续帧表（奶白匀称，已备份 Drive）
- 一排 6 帧肚皮朝天左右滚：MAHceT7nb_4（Drive：cream_sheet_roll_row…png）
- 3×2 六个关键姿势（站→趴→侧躺→翻肚皮→另一边→开心侧躺）：MAHcedkW07k（Drive：cream_sheet_roll_grid…png）
- 做法：generate-image 时用 LANDSCAPE 比例，提示"animation sprite sheet … N sequential frames …"，参考图给基准猫＋姿势图；导出用 "Presentation (16:9)" 设计、宽 3200。
- 12 帧肚皮朝天左右滚（2×6）：MAHceTYapdk（Drive：cream_sheet_rock12…png）
- 12 帧站到翻肚皮（2×6）：MAHceXoAzL8（Drive：cream_sheet_down12…png）

## 新账号（2026-12-01 起）
- 上传：12 帧左右滚 MAHcepQxCKQ、12 帧站到翻肚皮 MAHcevqXgzc
- 中间帧：左右滚 MAHceuGGpUk（Drive：cream_sheet_rock_inbetween…）、趴下 MAHcegvuoXk（几乎照抄，未用；Drive：cream_sheet_down_inbetween…）
- 坏帧：k02、k07、k08、k11 三只耳朵，不用。

## 骨骼动画部件表（2026-12-02，奶白，侧面向右）
- 第一版 7 块（头、身体、尾巴、四只脚＋组装参考）：**MAHcikrjr6M**；导出设计 DAHcionRmfU（3200×1800，第 2 页是图）。切好的部件在 assets/cats/cream/rig2/。我觉得部件太少、"太可怕"→ 改画更细的部件表。
- 第二版：头（无耳）、两只耳朵、颈毛、身体前/后半（画了脚，不用）、尾巴 4 节：**MAHcir5fABo**（导出设计 DAHcihba9RQ 第 2 页）。用了头和耳朵。
- 腿 3 节（4 只 × 大腿/小腿/脚掌）：**MAHcis7KeLs**（导出设计 DAHcipT8Bbw 第 2 页）。画成管子，没用。
- 还没备份到 Drive（下次补）。

## 站着发呆部件表（2026-12-03，奶白正面，参考 MAHcetZZQIc）
- 第 1 次：MAHcrax9IR4（设计 DAHcrQa-Qro）：线条变成虚线缝线、毛不蓬，没用。Drive：cream_idle_parts_v1_dashed.png
- 第 2 次（用这张）：**MAHcrddmn8A**（设计 DAHcrbtbOAc，第 2 页是图，导出宽 3200）。Drive：cream_idle_parts_v2.png。切好的在 assets/cats/cream/idle/。
- 电脑本机也留一份：D:\Kitty\art_masters\

## 小短腿分层部件（没用，我不满意，2026-12-03，参考 MAHcrvLolyU + MAHcriYOMa4）
- **MAHcrx0EcD4**（设计 DAHcr4tVGYw，第 2 页，导出宽 3200）。Drive：cream_chibi_layers_v1.png；本机 art_masters\。五块：头（含耳、毛领，脸留白）、身体、卷尾巴、前腿、后腿。修过：右耳尖补圆、额头那条线去掉。缩 0.5 → assets/cats/cream/chibi/{head,body,tail,front,hind}.png。

## 小短腿整只猫（网格变形用，已不用，2026-12-03，参考 ChatGPT 图 MAHcriYOMa4）
- **MAHcrvLolyU**（设计 DAHcrlSibBg，第 2 页，导出宽 3200）。Drive：cream_chibi_whole_v1.png；本机 art_masters\。去背景缩 0.6 → assets/cats/cream/chibi/cat.png（987×898）。chibi.html 用这张。

## 小短腿可爱版部件表 第 3 张（2026-12-03，参考我用 ChatGPT 画的 4 格走路图，Canva 上传 MAHcriYOMa4；本机 art_masters\chatgpt_chibi_walk_ref.webp）
- **MAHcrg0NTng**（设计 DAHcrlces6Q，第 2 页，导出宽 3200）。Drive：cream_chibi_parts_v3.png。四块：头身一整块（大头、短胖、脸留白）、卷尾巴、前腿、后腿（两只腿几乎一样，上端切平）。拼好的静态图：art_masters\cream_chibi_assembled_v3.png。

## 小短腿可爱版部件表 第 2 张（2026-12-03，参考 idle 部件表 MAHcrddmn8A）
- **MAHcrl3Prw0**（设计 DAHcruB6rig，第 2 页，导出宽 3200）。Drive：cream_chibi_parts_v2.png；本机 art_masters\。四块：头身一整块（脸留白）、尾巴、前腿、后腿。外框有虚线感。拼好的静态图：art_masters\cream_chibi_assembled_v2.png。

## 小短腿可爱版部件表 第 1 张（没用，2026-12-03，奶白，参考 MAHcetZZQIc）
- **MAHcrpXVGGI**（设计 DAHcrg35Tus，第 2 页是图，导出宽 3200）。Drive：cream_chibi_parts_v1.png；本机 D:\Kitty\art_masters\。五块：头（含耳、无五官）、豆子身体（下缘有毛）、尾巴、前腿、后腿。外框线中间有很淡的白虚线（缩小看不出，可用代码填）。拼好的静态图：art_masters\cream_chibi_assembled_v1.png。

## 侧面走路部件表（2026-12-03，奶白侧面）
- **MAHcrdH0QBo**（设计 DAHcrexnGgU，第 2 页是图，导出宽 3200）。Drive：cream_walk_parts_v1.png；本机 D:\Kitty\art_masters\cream_walk_parts_v1.png。切好的在 assets/cats/cream/walk/（身体前后两半已合成一张 body.png）。

## 睡觉（2026-12-04，奶白侧面趴着蜷起来，参考 Godot 走路猫 MAHcrvLolyU）
- **MAHcs-hlyf4**（设计 DAHcs3K2wdk，第 2 页，导出宽 3200）。Drive：cream_sleep_v1.png；本机 D:\Kitty\art_masters\cream_sleep_v1.png。脸留白（闭眼用代码画）。

## 信任睡（肚子朝天）第 1 次（没用，2026-12-04）
- **MAHcsxFXziU**（设计 DAHcs9bnBGI，第 2 页，导出宽 3200）。参考：走路猫 MAHcrvLolyU、蜷睡 MAHcs-hlyf4、我给的姿势图 MAHcs8jbbgc（本机 art_masters\ref_bellyup_pose.png）。本机 art_masters\cream_bellyup_v1_unused.png。问题：线条细、像虚线缝线，毛不蓬；头太小、身体太长（不是我们的大头短身）；背景是米色不是白（难去背）。

## 信任睡（肚子朝天）第 2 次（用这张，2026-12-04）
- **MAHcs6MDavc**（设计 DAHcswN97cA，第 2 页，导出宽 3200）。只用蜷睡 MAHcs-hlyf4 + 走路猫 MAHcrvLolyU 当画风参考，姿势用文字描述（不给姿势图，避免被它的平涂画风带走）。Drive：cream_bellyup_v2.png；本机 art_masters\cream_bellyup_v2.png。脸留白（头朝左、耳朵在左边，脸要转 90 度用代码画）。线比蜷睡细，但按头一样大缩放后线粗也一样（缩放约 0.72）。

## 更多睡姿（2026-12-04，只用蜷睡 MAHcs-hlyf4 + 走路猫 MAHcrvLolyU 当画风参考，姿势用文字写）
- 趴平伸直：**MAHcs2eGS9w**（设计 DAHcs6HiphQ，第 2 页，宽 3200）。Drive：cream_flat_v1.png。要的是侧躺，画出来是肚子贴地、腿往后伸（不算真正侧躺）。
- 头搁爪上：**MAHcs0EPJtg**（设计 DAHcsw08S0s，第 2 页，宽 3200）。Drive：cream_headpaws_v1.png。
- 甜甜圈（不用，我说尾巴每只猫可能不一样）：MAHcszAH2fY（设计 DAHcs7GyI9c）。Drive：cream_donut_v1.png。
- 本机都在 D:\Kitty\art_masters\。
- 侧躺（重画，用这张）：**MAHcsw5VxIc**（设计 DAHcs1nxr04，第 2 页，宽 3200）。Drive：cream_side_v2.png；本机 art_masters\cream_side_v2.png。头侧着贴地、前后脚放松伸着、尾巴独立在后面。
- 坐着（打瞌睡用）：**MAHcwLWx478**（设计 DAHcwDudwR0，第 2 页，宽 3200）。Drive：cream_sit_v1.png；本机 art_masters\cream_sit_v1.png。侧面坐、头空白（脸用代码画）、尾巴绕在前脚边。原图身体比走路猫大很多，用 prep 缩 0.73 + squash_body 横向（x<520 ×0.75）+ 纵向（下巴下面 ×0.72）。
- 伸懒腰 1（前脚伸、屁股翘）：**MAHcxCINvoo**（设计 DAHcxHELtW8，第 2 页，宽 3200）。Drive：cream_stretch_v1.png；本机 art_masters\cream_stretch_v1.png。prep 缩 0.62。
- 伸懒腰 2（站着、后脚往后伸）：**MAHcxN0FV9k**（设计 DAHcxOSmQS0，第 2 页，宽 3200）。Drive：cream_stretch2_v1.png；本机 art_masters\cream_stretch2_v1.png。prep 缩 0.67 + squash_body 横向（x<990 ×0.62，身体变短跟走路猫一样）。

## 2026-12-07 补备份到 Drive（我说"定版的素材都要放 Drive"）
- 走路猫原图 cream_chibi_whole_v1.png（之前写已备份，其实 Drive 里没有，这次补上）：Drive id 12Qo2LxWVZ-sCJCk0e84FEhXmNhjjB_sL
- 游戏里用的定版走路猫（去背景 987×898，= godot/art/cat.png）：cream_walk_cat_FINAL_cutout_987x898.png，Drive id 1fpX2-uo4bHrkbzTxMxyKgyqeTZkUE_Wx
- 规矩：每张我认可的图，马上存 Drive + 记在这里；没认可的只留在本机 art_masters\。

## 部件猫（没用，2026-12-07）
- Canva 部件表 身体 MAHc-7zDRFM（设计 DAHc-6ENtUU）、腿 MAHc-2GsBvI（设计 DAHc-wUsJpQ）：腿细长身体瘦，我说像外星人。本机 art_masters\cream_rig_body_v1.png、cream_rig_legs_v1.png，不传 Drive。

## 伸懒腰关键图（2026-12-07，趴低打哈欠）
- 第 1 次 MAHc-4J7Qd0：猫变瘦、头小腿长，不用。
- 第 2 次 MAHc-3iOTrc：比例对，但姿势是趴着（屁股没翘），不用。
- 第 3 次 MAHc-4FPdrI（设计 DAHc-2_oYnE）：姿势对，但线细、毛不蓬、头小、尾巴直，不用。本机 art_masters\cream_bow_v1.png。
- 第 4 次 MAHc-_1jMkI：用第 3 次的姿势 + 走路猫画法重画。**定版**（我说"可以，可爱"）。本机 art_masters\cream_bow_v2.png，Drive id 1hB1D0Zcb41L6kO7NBCzqFpZjSRRxCDwv。

## 2026-12-07 深夜：Canva 额度用完，我要换账号
- 新账号打不开上面所有 MAH… 编号。要当参考图，就从 Drive / 本机 art_masters\ 重新上传：走路猫 cream_chibi_whole_v1.png、趴低打哈欠 cream_bow_v2.png（这两张是画新姿势的参考）。
- 定版图都已在 Drive「KittyCatty 素材」；游戏里切好的图在仓库 godot/art/（GitHub 有备份）。

## 坐着打瞌睡 / 后腿往后蹬（2026-12-07，没过）
- 坐 MAHc-2-mQaY：毛的位置全错：大毛领长在后颈和背上，胸前反而光滑；脸留白加上脸颊毛在后面，头看起来像背对着。我只查了比例，没查毛，被我指出。不用。
- 后腿蹬 MAHc-x9hgKI：腿细长、身体长，不像走路猫。不用。
- 新账号参考图：走路猫 MAHdD4YkmVE、趴低打哈欠 MAHdEFHNDSs。
- 坐 第 2 次 MAHdEN5cSmQ（设计 DAHdEDPPh2w，第 2 页）：胸前毛领对了，但线细（走路猫是粗绳线）、头比走路猫小、身体瘦高、头往上抬不是打瞌睡低头；后脑还是一撮大毛。不用。本机 art_masters\cream_sit2_v1.png。
- 坐 第 3 次 MAHdEDcMw0E（设计 DAHdEDQM31U）：只参考趴低图、要低头。结果只有一只耳朵、横在头前面像角；线细、腿细长。不用。本机 art_masters\cream_sit3_v1.png。
- 结论：脸留空白时 AI 搞不清头朝哪，三次都乱。改成让它画闭眼的脸，我再把五官擦掉（游戏脸仍用代码画）。
- 坐 第 4 次 MAHdEDvak8k（设计 DAHdEMu74RM）：画了闭眼脸，头大毛蓬，但是正面坐（走路猫是侧面）、线细。不用。本机 cream_sit4_v1.png。
- 坐 第 5 次 MAHdEJt47ao（设计 DAHdEMmTK2A）：第 4 次改成侧面朝右。比例、毛、头都对，但尾巴是长毛尾拖地（走路猫是短卷尾）。不用。本机 cream_sit5_side.png。
- 坐 第 6 次 MAHdELFVJT8（设计 DAHdEMHxobI）：第 5 次只换成短卷尾。**定版**（我说"图片是不错的"）。Drive：cream_sit6_side.png 1Ge8JM9Ur-K_H7QqRQClusNpBZDu9Ggvv、擦脸加粗版 cream_sit6_side_fixed_noface.png 1jJPZrjUD83X5ygFSasG83UKX-70wFdX6。本机 cream_sit6_side.png；处理后 cream_sit6_side_fixed.png（去背景、擦五官、线加粗 4px、颜色往走路猫调）。处理程序：tools/art/SitFix4.cs（找出不碰边框的五官块→扩 12px→扩散填色；墨色灰度膨胀加粗）。
  - 2026-12-08 重新处理成 cream_sit6_side_v2.png（本机）：加粗那版的线糊掉了纹理、比新走路猫粗、偏红棕，换图会看出来。改成**不加粗**（原图线宽缩到游戏大小 19.5px，走路猫 19.9px），擦脸框 1750,760,2212,950（再宽会碰到下巴轮廓、糊一块），线和耳朵粉色用直方图配色对到 cream_walk_mid_fixed.png（tools/art/HistMatch.cs）。放进游戏缩放 0.51（头宽和走路猫一样）。

## 坐→伸懒腰的中间图（2026-12-08，我选"站起来顺便伸懒腰"）
- 第 1 次 MAHdETILZp8（设计 DAHdESAGM2w）：要"刚开始伸、胸口只压一半"，画出来是完整的趴低伸懒腰（前脚贴地、胸贴地），填色偏白、线细。原因：给了伸懒腰图当参考，AI 照抄参考的姿势。不用。本机 cream_stretchstart_v1.png。下次：不给伸懒腰图当参考；改要一个完整、常见的姿势。
- 第 2 次 MAHdEUgu1nc（设计 DAHdEaTf9MM）：要"刚站起来、四脚挤在身体下"（参考坐姿 + 走路猫），画出来是普通站姿（脚没挤在一起），尾巴往下弯。不用。本机 cream_standcompact_v1.png。结论：从头画时 AI 只画它熟的标准姿势。下次：只给 1 张定版图，用"在这张图上只改一处"的编辑方式。
- 第 3 次 MAHdEQCjzdA：只给坐姿图，"只改屁股抬起一半"。缩图就看得出又画成完全站好、尾巴变长，没导出。不用。结论：三种问法 AI 都画不出"一半"的姿势，停下来换方法，不再盲目用额度。
- 第 4 次 MAHdEeEV5Vg（我选"两个都试"）：从走路猫改成"正要坐下、屁股低一半"。缩图是整只趴低蹲着（四条腿都弯、身体贴近地面），不是半坐。不用，没导出。之后改用骨骼做（见 GAME_NOTES）。

## 坐→站中间图、新画法走路猫（2026-12-08）
- 站 MAHdEER_MYM（设计 DAHdEPg6bk0）：要"站到一半"画成全站，腿细长身体长。不用。本机 cream_stand7_v1.png。
- 三格序列 坐/起身/站 MAHdEGpXnV4（设计 DAHdEDtEN9A）：中间格只是屁股略低，不算过渡。本机 cream_sit2stand_sheet_v1.png。
- 我选"用新画法重做走路猫，但要保留原本的样子"。
- 新走路猫 第 1 次 MAHdEPRhsSA（设计 DAHdEOKEa9w）：身体瘦、腿长、头小。不用。本机 cream_walk_new_v1.png。
- 新走路猫 第 2 次 MAHdEHCYa_A（设计 DAHdEB2-4lc）：胖圆、短腿、大头、短卷尾，和坐姿同画法。我说这只算**胖**（原本的算中）。留作胖猫参考。本机 cream_walk_new_v2.png。
- 新走路猫"中" MAHdEIRH0rc（设计 DAHdED5G4h8）：原本身形 + 新画法。叠图和原本走路猫几乎完全重合。**定版**（我说"好"）。Drive：cream_walk_mid_v1_FINAL.png 1iKjx1rn8YyWWkcxFGCfobzzR2vC1Hi7p；胖猫参考 cream_walk_fat_ref_v2.png 1aPPfvuA1CchkjSQP6caMAm65rcGikJmG。本机 cream_walk_mid_v1.png；擦脸版 cream_walk_mid_fixed.png（tools/art/SitFix7.cs，脸框 1815,590,2295,832，线色往原本走路猫调）。叠图工具 tools/art/Overlay.cs。
- 进游戏：缩放 0.6、位移 (-462,-79) 放进 1010x898 → godot/art/cat.png（四只脚和旧图对齐，tools/art/Fit.cs、Legs.cs 量）。骨架点重量（Col.cs、Dbg.cs 画点检查）。代码脸整体移 (+28,+36)，到画里原本脸的位置。

## 四格图画风：表情和睡姿（2026-12-24）
- 导出用的设计 DAHeljzq0rs（set_background 换图 → 导出宽 3200）。参考图：画风 MAHelpfxDvc（四格图裁出来的）、旧睡姿 MAHellDV7MM。
- 表情表 第 1 版 MAHel9FLLsQ：8 种。用梦里偷笑、愣住、大哈欠；「撑着」「快睡着」「泪眼」眼皮斜切，像在生气，不用。Drive：soft_faces_v1.png 1wOanJaC07VOnsO0-k04_olVzu8grGK-F。
- 表情表 第 2 版 MAHelwIxq6I：用安心闭眼、睡着嘴微张、圆圆泪眼、放松笑；第 1、2、6 个头眼皮还是斜切，不用。Drive：soft_faces_v2.png 1QJKaCDPLOORNbrGgj4rjVGRnNgeJXZL1。
- 蜷着睡 MAHelhUklHk（没有脸，脸用上面的表情）。Drive：soft_sleep_v1.png 1sNoKBrjbtUjgnocNPL0iFfUFyLNQHqhD。没给参考图的测试 MAHelvAOwBg 不用。
- 头搁爪上 MAHel98arg8。Drive：soft_sleep_paws_v1.png 15TIOii8c2pMXVnlUJIOeel_3nFHOCA8O。
- 侧躺 MAHel7xxYHY。Drive：soft_sleep_side_v1.png 1MHfLLVoaISlRiUd6GSoPEpCYAdEf8YFQ。
- 肚子朝天 MAHel1PR0zs。Drive：soft_sleep_belly_v1.png 1qSaWfXVy7ac9ucyuhZNY6Aer6tFMuk01。
- 趴平 MAHel17Vch8（prep_pose.py 要加 even）。Drive：soft_sleep_flat_v1.png 1GkG0vIl3FM6V8GhVX7ssdhMQSHbd8lOk。
- 其他睡姿的参考图（旧图）：肚子朝天 MAHel9ohBO8、侧躺 MAHel_yvAU4、趴平 MAHel8xk9PE、头搁爪上 MAHel3M-MKg。

## 瘦猫和胖猫（2026-12-24，等我看，不是定版）
- 做法：参考图 = 游戏里的中等猫 MAHepqOMWqo（画风和脸）+ 以前的胖猫 MAHdEHCYa_A 重新上传 MAHepoeTceE（体型）→ generate-image。导出用设计 DAHepiE2Dys。
- 胖 MAHepv4JgLU。Drive：soft_fat_walk_v1.png 10MUsfc_qEmSIrNoRGFpb4-bsh8CxfWSg。
- 微胖 MAHepjVKFLo（身体短一点、腿露多一点）。Drive：soft_fat_walk_v2_slimmer.png 12Uj63T4bBo5k1UNb9qdAlhMHJeZfdA8x。
- 胖 v3 MAHepoKeoEU（头跟中等重合，身体比 v1 短一点、腿露多一点）。Drive：soft_fat_walk_v3.png 1VBhc0pPdE2pRryHMWo-nJpw6eYbGVDXC。不用，留着参考。
- **现在给我看的胖**：v4 = 胖 MAHepv4JgLU 用软件把头转正、腿拉长一点（没有 Canva 编号）。Drive：soft_fat_walk_v4.png 1erWDLyEPYDOs6MKmVQZ--Knkzw5o46Dc。
- **现在给我看的瘦**：v7 = MAHep4BRdtc 用软件修右脸颊、身体肥一点点、背线直接接到后脑（没有 Canva 编号）。Drive：soft_thin_walk_v7.png 1aU0tz-pTuK43sCLStU-4lEI_PDF55lQH；背线修之前 soft_thin_walk_v6.png 1JeX8U1bnrSlIEd77VATAY3bMIELNTFpq；修之前 soft_thin_walk_v3.png 1pL43S2PmYG5IbA2PXEYNtYU4d_GukD7u。
- 瘦的不用：MAHep-A4K8o（太瘦）、收脸的两种（我说太丑、脸四四方方）、重画的 MAHep0vFKAc 和 MAHep3ryABc。

## 抗拒的反应：举起的前脚、往两边的耳朵（2026-12-24）
- 做法：平常坐姿（没有脸，1600x1200）当参考 MAHepqRR2cU → 重画整个姿势 → `tools/curve/prep_react.py` 只取要换的部分。导出用的设计 DAHepnoknBA。
- 举起前脚 MAHepxS14Ik。Drive：art_masters/cream_sit_paw_up_v1.png 1ImYlq0aodeevAknqcuDciiUjT-Yhbr6R。
- **现在用的：往外张一点的耳朵 MAHeq_umINU**（切图时耳根往中间挪 14 格、耳尖再挪 36 格；同一张图拉高一点 = 半压的耳朵 `c_head_ears_mid.png`，参数 10 36 24）。Drive：art_masters/cream_sit_annoyed_ears_v1.png 1UblxD6LoHtVf9ZREjHrzo_UEwhJYKPMb。
- 不用了（位置太靠头侧）：往两边的耳朵 MAHep4cC898。Drive：art_masters/cream_sit_airplane_ears_v1.png 1zp7vGR1j55HfaLaDXGeH_P6m9UvAj3O3。
- 不用的耳朵：MAHep6MHWZ4、MAHep8-_wpc（压太低，像戴帽子）、MAHep8dJwOA、MAHepwCxquI（头顶变平）、MAHeq20k3Nc（太大）、MAHeqzxz8k8、MAHeqzb24ME、MAHeq-Xzn7M、MAHeqxK0gAo、MAHeqxe2lWs、MAHeqyo1TaM、MAHeq1XaAik（太开）、MAHeq-JatHs（太直太长）。

## 小猫和老猫（2026-12-24～25）
- Canva 设计 DAHepiE2Dys 第 4、5 页；参考 = 成年猫 MAHepqOMWqo。
- 小猫（我说可以；做法在 PR 11 分支 tools/age/README.md）：Drive soft_kitten_v1.png 1nXo9by_TtwAQQNO2kYl0rVOgZ-r2JXZb；修好的 soft_kitten_final_v1.png 15lWKkp-QlBm-R0ejfjVxRuJjDdktkNL9。
- 老猫第 7 版（我 12-25 说「画小猫和老猫的图片可以」）= Canva MAHeq7FgoHU 的身体 + 代码改过的脸。Drive：原图 soft_old_v6.png 1iUGIEms8H8GfmGxgphrml6phjV2uMLRT；完成 soft_old_final_v7.png 1kQ2K9iijr6QhrW4loHIdm_mRD0fLENrx。第 6 版 soft_old_final_v6.png 1dfGJTd3-DTUvKciX-29oQUqI3LFC9m1t 不用。
- 老猫旧版，不用：第 2 版 soft_old_final_v2.png 1zc3LDPQ7nYviXaRgrUTQFUMebd3rCk59（看不出老）；第 4 版 轻 MAHeqw9wrsg 195_TGteeg2MdAYclYkuA5z8_A0-5_fmv、重 MAHeq0GbMxE 1T8IL6w-1FZvqSlz6v1Pj4LB3yu2Y_U5Y（灰嘴像口罩）；第 5 版 MAHeq5kvyIQ（耳朵太平，头太宽）；第 6 版另一张 MAHeq_9FT3U（没用）。

## 四只坐着的图（2026-12-25，老猫「可以了」；瘦、胖、小猫我没有单独说，跟老猫趴低一起问时回「可以」）
- 做法：参考图 = 坐着的中猫 MAHeufreNOI + 各自站着的图 → generate-image，导出用设计 DAHepiE2Dys 第 2 页。瘦和老画得太高，头以下用程序压矮，脸没动。
- 瘦 MAHeuUNpSwk（压矮后没有 Canva 编号）。Drive：soft_thin_sit_v2.png 14wF2sJr8TH7mNqXrgUjsggrPfdFsSlQp。
- 胖 MAHeuyUnd34。Drive：soft_fat_sit_v1.png 1mwjSHaWR-f5kcaoq1fGrt2JuiUCwBXiF。
- 小猫 MAHevA_rMvQ。Drive：soft_kitten_sit_v2.png 1iNQud9B3ynsuK16QcUuPevJM_olgy2VN。
- 老猫 MAHevAEcXIk 右边那只（压矮后没有 Canva 编号）。Drive：soft_old_sit_v2.png 1Ek28nAvPphiP6vWXV14nuYpYc49evuj-。同一张左边的小猫画成半蹲，不用。
- 老猫 v4（**我 12-25 说「可以了」**）：背和胸口的松毛从站着的老猫搬过来。Drive：soft_old_sit_v4.png 1_eYwCPu8ZJQLFQ2Mb_VjXFckvdTPWVE4。v2（肩膀毛太高）、v3（太整齐）1ff2RVTxQdDN2JQfqXmbGupxv7R-s90Q7 不用。

## 趴低（伸懒腰）的图（2026-12-25）
老猫：姿势「可以，只是趴着 表情很奇怪啊」，改嘴后「先暂定吧 到时候打磨」。瘦、胖、小猫：「Okay 待定」（12-26）。
- 参考图 = 趴低的中猫 MAHevdGgcPI + 各自站着的图。画完把脸擦掉，再用 `cat_face.gd` 画脸，跟中猫一样闭眼打哈欠（老猫的嘴另外做）。`*_blank.png` 是没有脸的，接进骨架用这张。
- 老猫 MAHevfxk3DM，尾巴用程序缩小。Drive：**暂定** soft_old_bow_d.png 1trf69YmNw2uE0dBerSDJ1vr3gpbmpSf9（闭着、松松的嘴）；没有脸 soft_old_bow_blank.png 1aX-bcu1hYmSBUtB4tnvHMRmJ0iVqHog-。以后打磨可用：嘴边淡淡变白 soft_old_bow_f.png 1KYIiSzDOg_Q2jM5MeQNY-fFB2qMQ2JDJ。旧：soft_old_bow_v2.png 1Rns4C82QYdbT7TcZPFOho8iumqOhWxBZ。
- 胖 MAHevg_1O2U，身体后半缩到 88%、毛色对齐坐姿。Drive：soft_fat_bow_v4.png 1JsN7-T5Go0ILLgSO_nEoydeeAgwjnMzs；没有脸 soft_fat_bow_v3_blank.png 1CuE8B1RDmPj3_mUQ9sBOV75tFEVCbWi1；原图 soft_fat_bow_v1.png 1AoMWteC5TTwjTXj2G-DIENbYfy4uawjj。
- 瘦 MAHevvnc-Wk。Drive：soft_thin_bow_v3.png 1Le5C7O7yeC3LifboZKk7_UZ20BGOuQCa；没有脸 soft_thin_bow_blank.png 1pItDKeHlFRpJ8HMX7eh_YPnTAT-HlV5v；原图 soft_thin_bow_v1.png 1ZMEIrgzhbSVvJlnRW09srGJgM9O3vqjD。
- 小猫 MAHewJekkMg，多画的一条尾巴擦掉、身体和尾巴缩小。Drive：soft_kitten_bow_v3.png 1pIUyrO15tsBRVtKjsVkIl6TkmiLphHJv；没有脸 soft_kitten_bow_v3_blank.png 1HwaY6S697b9H21JmwT2a7A3SgbTgvaN3；原图 soft_kitten_bow_v1.png 1HoNJdFuuU9GYuRN2WSV8KTVB2wY2H5Tc。
- 没选用的旧版本、做图脚本、五种身形／吃饭／庭院的源文件：Drive「art_masters/补传 2026-12-25（旧版本和做图脚本）」1OIWZaSzF7ua7PNxCOBJcNFPMyzhXSwzc，里面有 README。

## 四只蜷着睡（2026-12-26，「好，没事。暂定吧 这些最后最后再打磨 细节」；胖、老之前说「好，都可以」）
- 参考图 = 蜷着睡的中猫 MAHew65VJDU（旧编号 MAHelhUklHk 打不开）+ 各自坐着的图（瘦 MAHexOIgLvI、胖 MAHew2Ptt9E、小 MAHexEd1Ouk、老 MAHexI2yJh8）。导出用设计 DAHepiE2Dys 第 10 页（宽 3200；两只一张的宽 6400 再拆）。画完用程序修，脸用 `cat_face.gd` 画。做法和对位数字：`tools/curve/sleep_bodies/`。
- 胖 MAHew2pzZS8。Drive：**现在用** soft_fat_sleep_v6.png 1Ca1sQa7vIHdjgg8rh6FcP695jTKg1_N3；原图 soft_fat_sleep_v5.png 1NU5n4q3P2W_yWqG-ev_9MhrTwuEhRLjl。不用：第一次画的 MAHewyeE4GU（v1 1bSXARpwELrY96pUX0EnstVZZfLnZwLnA、v2、v3，只是变长不是胖）。
- 老 MAHexDauADc。Drive：**现在用** soft_old_sleep_v2.png 17QZxfcvAz4kmQD27sgXdkew2KMsezLvc；原图 soft_old_sleep_v1.png 1ezxgp1sJwuKLM9dyRL5IC1vtjaYpwip7。
- 瘦和小猫是同一张 MAHexIChAOA（左小猫、右瘦猫）。Drive：瘦 **现在用** soft_thin_sleep_v3.png 1EsWXBEHWBaXwYReSAFCN-7fVlaD_wV58，原图 soft_thin_sleep_v1.png 1y_if3aDpxZU8loNgGlUb7gj3vk9nXWhw；小猫 **现在用** soft_kitten_sleep_v4.png 17LhK8mWYku6ON0AwK1FOl2XiLZ12cjsW，原图 soft_kitten_sleep_v1.png 1pz6En2ERsyUVdYnDPoT4oiBNjeriOSH9。中间版本 v2 头太大，不用。

## 躺下、翻身的过渡姿势（2026-12-25，切图 tools/curve/prep_mid.py）
- **不再用**（12-25，我说到了直接换睡姿）：下面两张过渡图搬到 `old/godot/soft/`。
- 趴着、头还抬着 MAHeuYcJCgY → `art/soft/lie_down.png`。
- 翻身翻到一半 MAHeu3NikFU → `art/soft/lie_roll.png`。
- 参考图：坐着 MAHeuaoHUrI、三种睡姿 MAHeuRHSmVg。导出用的设计 DAHeuZNFvaE（宽 3200）。Drive：art_masters/soft_lie_down_v1.png、soft_lie_roll_v1.png。

## 低头吃和舔嘴（2026-12-25）
- Canva 设计 DAHepiE2Dys 第 6～9 页。参考 = 成年猫坐姿。
- **现在用的低头吃：MAHettF4ULM**（盆和身体；猫粮用 `tools/curve/eat/levels.py` 重画）。Drive：原图 soft_eat_v3.png 1dOoVAmX8b4msw5YqLGUP-W3o32terouC；换好猫粮 soft_eat_v4_kibble.png 1uiEJse95IBZqBHSmdhjreTrPgy4m2XCx。
- 舔嘴（参考用，动画的舌头是代码画的）：MAHeq9qpbT0。Drive：soft_lick_v1.png 1JVCJAsP8h9BO_8dmSQmZ2N6-DVqZZ1ia；换好盆 soft_lick_v2.png 1SImP1M-vijaO5CNoLkp3QWsVS6hlzwW2。
- 不用：低头吃 MAHeq-uraqs（猫粮假）、MAHeto-R2VI（猫粮太圆）、MAHeqwb_QgY（耳朵掉到两侧）。

## 物品图第一批（2026-12-27，「其他的ok」，金鱼照我说的缩小了）
- 程式画的，没有 Canva 编号。整包（图、kinds.json、画图脚本）在 Drive「KittyCatty 素材」：items_batch1_2026-12-27.tgz 1NCjX2cLAnfDirgqh24I41jhSBAerciHX。

## 物品图第二批、金鱼、纸球（2026-12-27，「好都可以」）
- 整包在 Drive「KittyCatty 素材」：items_batch2_2026-12-27.tgz 1dLeHZg1gt9S0SxTXqjVrrfKtpgnlJmej（图、画图脚本、纸球原图、换了小鱼的池塘图）。
- Canva MAHe2WIANz8（参考图 = 坐着的猫 MAHeuaoHUrI，只取画风），导出用设计 DAHepiE2Dys 第 11 页。`tools/yard/paper_ball.py` 去底、缩小、补线。

## 物品图第三批（2026-12-27，「可以」）
- 程式画的，没有 Canva 编号。整包在 Drive「KittyCatty 素材」：items_batch3_2026-12-27.tgz 1E-h-A6af0v_i7TZngkaAFqC4gdiUAsWS。

## 小猫张开的耳朵、吃饭（2026-12-27）
- 张开的耳朵 MAHe2R8EXt4（用了，`godot/art/curve_kitten/head_ears*.png`）；趴着吃 MAHe2b3wDxI（没用）。设计 DAHepiE2Dys 第 2 页。Drive：soft_kitten_ears_v1.png 1FuBf55k3jBKDNQ7hgYUqXV1hWtuw1MSl、soft_kitten_eat_v1.png 1oOVHv4UxERufZgXds40e3-RDaQ21fRTF。

## 小店的图（2026-12-27，「可以了」）
- 棚子、矮栅栏、面板、格子、爱心，程式画的（`tools/yard/shop_art.py`），没有 Canva 编号。整包在 Drive「KittyCatty 素材」：shop_art_2026-12-27.tgz 1kdWpBFG4kYQmv4TMoeXgAXTxYFC57wL4。

## 音乐（2026-12-27）
- Drive「KittyCatty 素材/音乐」1cRndQqjXcy_LO1Xou3qu7K0PDYI2dpUr：bgm_morning（暂定）1huYsMVHQn87WszUDBmexnppW9-yOB_d5、bgm_evening（暂定）1yHvtcWq5eAllgzsGCugJxwF1kXXvsf-t、bgm_day 1f7xMaY0uzXEtdSnMxuvFW9tTouXi8rqI、bgm_night 1J98wxlpf4NakIyYzLx7PdcnGAbAUDD2x、bgm_night 旧版 1MO0nns_mOir1QMhZJuP4pUtTxhFrYtkb、bgm_warm_quiet 1BnRY62NLojzl5Ial9HA5ZKfZ__oExTxh、bgm_warm_warm 1b2DEI7ZWPdeM1W7gi2fhkxPanDPSaiiE、bgm_warm_full 19lAg-5utMdd8_WiyJNdiYnlxzQLj59v0。
- 2026-12-28 补（同一个文件夹，只备份，还没放进游戏）：bgm_xmas 11dPhiRimAA52IjqzkxgBXWV6-vjtwbiF、bgm_cny 1p5JN-98lX0lAOMMIqZQmg1afCBOqcuOX、bgm_worry 1fn-lBf7WLcXp3fb8rKuNu_2RscNqDA3J、bgm_meow 1KRSNevfL0ki8lw_pSSgf7sv8_6n3WF_Y。

## 片尾花絮影片（2026-12-28，第 6 版，还没定）
- Drive「KittyCatty 素材/片尾花絮影片」15TV-C18lqSy05-_e2jTHgSL2_bNzVbDl：花絮影片_v6.mp4（5 分 40 秒，19060423 字节）。连接器一次最多约 7 MB，所以原样拆成 3 份：part00 1cEC_4rVGzfXK4Wnzz3nRHb5jjsGMCv_b、part01 1MUx3jc1CqpnOr4SKQWAFMIetKQOMEY5B、part02 1bET0hztP0VT8DtR8JIlH1tRFhE53mUjM。接回去的方法和 SHA-256 在同一个文件夹的「怎样还原.txt」。

## 大树新样子和四种皮肤（2026-12-27，「好，暂定」）
- 程式画的，没有 Canva 编号。Drive「KittyCatty 素材」：tree_skins_2026-12-27_1.tgz 1pXfLAR5F2hajo9dZ_8-prA2_zjYAlAW7（图和脚本）、tree_skins_2026-12-27_2_preview.tgz 1fbelamyjiDXQFzr0m3brw7lAL3UYo3gP（预览）。
- 补齐等级（同一天）：tree_all_levels_2026-12-27_1.tgz 1MpdjAoWFmteDFd3tKeBSv_BkA1XF1FNt（绿树和脚本）、_2 17NAOvOxQBeqAe_vgoLQ9IcWyh-2pDUVK（皮肤 17 级）、_3 1qreoAv3u1mA8dUek3xniLt-UAR72UPOf（20 级起）、_4 1nOiE6-_FkAXGKmE7zdbnURVASDnx8tRZ（1–14 级）。

## 玩家的手（2026-12-27，选了「1 毛衣袖的手」）
- MAHe6YiSoe8（浅蓝底，两只手掌朝上，毛衣袖），设计 DAHepiE2Dys 第 12 页。Drive「KittyCatty 素材」：hand_sweater_v1.png 1D1TlOaLlu9ZGjvIpJkbMX0e6b9eIeafj。游戏用的 `godot/art/hand/` 由 `tools/art/hand.py` 做。
- 粉红手套的样子（以后的皮肤，程式画的）：hold_hands_glove_ref.png 1lg4J2sWjaejEI7ttR7TGHf9KksBvgLGt。

## 剪指甲小游戏（暂定 2026-12-29）
- **能玩的版本用的图**（脸已擦掉，用 `cat_face.gd` 画）（`godot/art/nails/`）：由下面两张正面原图拆成零件，`python3 tools/nails/art.py <坐着.png> <前脚放手上.png>`；指甲剪 `tools/nails/clip.py`、声音 `sounds.py` 是程式做的；指甲、嘴、眼皮在 `nails.gd` 里画。
- 抽回手的前脚：MAHfBBk7B9g（设计 DAHepiE2Dys，页 id PB15Yf3ZHGc1W2Dp，Drive nail_front_back_v1.png 1Pp4PY0crKQSlWXdtQfskrYPKFykvu-2a）。盲看说像香肠，没用，改成把伸出来那只前脚抬起来。
- **现在用正面版（第 4 版）**，两张都在设计 DAHepiE2Dys：正面坐着举前脚 MAHe9vYguOw（页 id PBS5f0xCpKZy1rK4，Drive nail_front_kitten_v1.png 131kydEUIsflmHkVYKp8sEJh40sKIoPP-）；前脚放在毛衣袖的手上 MAHe9tjAbv4（页 id PBKBtB6PhZsRsp2Z，Drive nail_front_paw_v1.png 1d0flYAtHWXFz1ZrsFnnjEbQVaaWaGiPN）。指甲、指甲剪、嘴、闭眼是程式画的。草稿图和脚本：nail_game_draft_v4_2026-12-28.tgz 1Bl-Zf9tNKy9k2MBE3Nsv5WetHx06AeEi。
- 下面几条是侧面的旧版，不用了，留底。
- 举起来的爪子 + 毛衣袖的手：Canva MAHe9PNgcuw（参考图 = 毛衣袖的手 MAHe6YiSoe8 + 小猫坐姿 MAHevA_rMvQ），设计 DAHepiE2Dys 第 13 页。Drive「KittyCatty 素材」：nail_paw_v1.png 1kuOWN-sKHRrU6RUMgStNY7IVc046MPU0。
- 现在用的前臂和爪子（没有手）：Canva MAHe9DHGkc0，设计 DAHepiE2Dys 第 15 页（页 id PBJ4hX0VMpm50Zv9；这个设计几条 thread 共用，放图要认页 id）。Drive：nail_arm_v1.png 1dXwDf1-ynA-yBkJ-jx9f7Hi6WBhWe3z4。上面 MAHe9PNgcuw 那张不用了，留底。
- 玩家的手是现有的毛衣袖的手（godot/art/hand/），指甲、指甲剪是程式画的，猫是现有的坐姿图、骨架和脸。草稿图和拼图脚本第 3 版：nail_game_draft_v3_2026-12-28.tgz 1P0qUj2xryRXRne0vtdo3RlUPLgSmgEm0。

## 手套皮肤（2026-12-28，用第二版，「手套皮肤可以」，没接进游戏）
- 参考图都是 MAHe6YiSoe8（玩家的手）。条纹 MAHe9BdeK0s；猫掌 MAHe9LDPSOc（原图米黄色，游戏图换成灰白）；左手草莓＋右手星星同一张 MAHe9LOu-yg。导出用设计 DAHepiE2Dys（页名 hands，照图认页，不要认第几页）。
- Drive「KittyCatty 素材」：glove_stripe_v1.png 1L8jeQi5uEvWZfBXck5YVhLuO54p4wg-L、glove_paw_v1.png 1TRTKLbvrGwExgYOXeICkAnpF6xjVdJlg、glove_strawberry_star_v1.png 1BSQ2SNfCHfBSCd5ypXgpVHYB6hnf2Rg2。
- 游戏图 `godot/art/glove/<stripe|paw|berry|star>/` 的 hand、thumb、back 由 `tools/art/glove.py` 做：
  - stripe：`stripe <图>`
  - paw：`paw <图> plain fur=230,220,214`
  - star：`star <图> mirror crease light=0.15,246,236,250`
  - berry：`berry <图> crease seed light=0.35,255,216,210 leaf=164,188,130`
- **第二版（手腕有立体装饰）**：左手草莓＋右手夜空 MAHe9URm-Cc（页 PBsf96b8QQ6wKygd），Drive glove_strawberry_sky_v2.png 11W4I3zu72JcwXwwPPEqUKV7YyV2tN1CG；左手毛线＋右手猫掌 MAHe9pk25vU（页 PB6C6W8V2fnX1ftJ），Drive glove_stripe_paw_v2.png 1745zHp1ucr7RHgpd2qgJf-18GCutAB5E。
  - berry2：`berry2 <图> deco=1140 crease light=0.25,255,216,210`
  - sky：`sky <图> mirror deco=1140 crease light=0.12,246,236,250`
  - stripe2：`stripe2 <图> cut`；paw2：`paw2 <图> cut plain fur=230,220,214`（对齐和剪下来的外框在 `tools/art/glove_cut.json`）

## 猫砂盆皮肤 6 种（2026-12-28，「6种可以吧」）
- 程式画的，没有 Canva 编号。Drive「KittyCatty 素材」：box_skins_2026-12-28.tgz 1H2nSJ_6lcJcPJDIawehGfnR7bmr8fxvU（图和脚本）。

## 小猫趴着和四种睡姿（2026-12-28）
- 参考图：小猫坐着 MAHe9p9xeDo、蜷着 MAHe9tmthjc，姿势照中猫（肚子朝天 MAHe9vEDvhQ）。设计 DAHepiE2Dys 第 22–24 页，导出宽 3200，`tools/curve/prep_pose.py` 去底，都没有脸。用在 `godot/art/curve_kitten/`。
- 醒着趴 + 搁爪睡 MAHe9vAAh3U → `lie.png`、`sleep_paws.png`。Drive：soft_kitten_lie_paws_v1.png 1aGnl9MUtn77LZ8NFk-FXAaM86fNkzcpW。
- 趴平 + 侧躺 MAHe9kJ6lAc → `sleep_flat.png`、`sleep_side.png`。Drive：soft_kitten_flat_side_v1.png 1_eWt4sJfBIv0brfa5AwJ5bIHQjDnYLuL。
- 肚子朝天 MAHe9i0TMxU → `sleep_belly.png`。Drive：soft_kitten_belly_v1.png 1qwEw7XkLo2y12bFtMMHjPNGxNZIH4F6Z。

## 木头猫小游戏（试玩 2026-12-29）
没有新画的图。`art/statue/` 的 bg、tree、cover（遮眼的手）从旧网页试玩页拆出来；捧猫的手用 `art/hand/`。
