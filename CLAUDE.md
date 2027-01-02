# KittyCatty 猫猫游戏

## 目的
- 猫主题的养成游戏。主要目的是学技术：学会用 AI 把想法做成东西，并能判断做得好不好。不是为了赚钱。
- 每次交东西用 1–3 句白话讲这次用了什么原理、为什么这样做，让我学到东西。不要长篇教学。

## 每次开新对话先做
1. 先拿最新 main，读 TASKS.md（任务板）。没做完的事只看这一份；一件事只有一个负责的，没写你的名字就不要碰。
2. 读 GAME_NOTES.md（现在的状态、我的动画需求、动作清单、有效的决定、下一步）。
3. 跟玩法有关的，再读 GAME_DESIGN.md（玩法和阶段）。
4. 做故事线、教学、文字、签到、任务、小店、金币、养猫规则之前，先读 GAME_STORY_AND_RULES.md。
5. 不重复问这几份里已经写了的事。
6. NOTES_ARCHIVE.md 平时**不读**；要查旧版本记录、旧方案、某个决定的来龙去脉时才读。

## 仓库里有什么
- `godot/`：**现在的主力**。Godot 4 工程，猫的动画都在这里做（骨骼、换图、代码脸、毛色着色器）。`godot/tools/build_*.gd` 生成各个场景，`godot/art/` 是游戏用的图。
- `play/`：Godot 导出的网页版，网址 https://bonzkbonzk.github.io/kittycatty/play/ 。我在 iPhone 看的就是这个。动画检查合格就开 PR、重新导出到这里，我直接在网页看，不用录影给我；我说不行再改。
- `index.html` + `assets/cats/`：旧的纯网页版（第②阶段第一版：领养、饱肚、好感、撸猫、喂食，存 localStorage）。网址 https://bonzkbonzk.github.io/kittycatty/ 。动画不再在这里做；Godot 版做好后再决定怎么合并。
- `tools/art/`：处理图片的小工具（C#，例如 HistMatch、FillMatch、Fit、Legs）。
- `.claude/skills/`：项目 skill（cat-anim-check 逐帧检查等）；`.claude/settings.json`：给我看图、用 Canva 画图前自动提醒检查清单。
- `ACTION_NOTES.md`：还没做的 30 个动作怎么动；做动作前先读那一个。
- `ART_IDS.md`：所有 Canva 图的编号和 Drive 备份位置。
- `old/`：不再用但不删的东西（测试页、草稿图、spine-test、ludo_keys、seethrough）。git 也有历史。
- 原图母档在仓库外：`D:\Kitty\art_masters\`，定版图另存 Google Drive「KittyCatty 素材」。

## 要新图时：自动画图（art-auto 分支）
单独的分支，不合并进 main。推提示词上去，GitHub Actions 就用 OpenAI 画好，图推回同一个分支。用来画物品、植物、小东西、小图标。
1. 另开一个资料夹拿这个分支：`git fetch origin art-auto:refs/remotes/origin/art-auto && git worktree add -B art-auto ../art-auto origin/art-auto`。
2. 写 `prompts/<批>/<名字>.txt`：只写画什么、样子、颜色。画风不用写，`prompts/style.txt` 会自动加上。最上面一定要有 `@ref refs/matte.png`（游戏里哑光的东西；`style_reference.png` 有反光，不要用）。要照某张图的样子画，下面再加一行 `@ref refs/<图>.png`。
3. commit、`git push origin art-auto`。一次最多画 12 张，其余的下次推 `prompts/` 才画；出错就停，不自动重试；画过的不会重画，要重画就换名字（`fern-v2.txt`），同一样最多三次。
4. 约两分钟后 `git pull origin art-auto`：图在 `out/<批>/<名字>.png`，结果在 `log/runs.md`。
5. **自己看过才用**：缩到游戏里的大小，跟旁边的东西摆在庭院上比，线的颜色、粗细、毛边要像一家人。没有比旧的好就留旧的。我不要光泽感和 AI 感：有白色反光、线太细太滑、每个像同一个模子，就重画。
6. 放进游戏：在 `tools/yard/drawn.py` 加一行（`SWAP` 换旧图，`POT` 小店盆栽），跑 `python3 tools/yard/drawn.py <art-auto 的资料夹> <名字>`。新东西还要加进 `grow_table.gd`、`yard_goods.gd`、`yard_touch.gd`、`yard_sound.gd`、`yard_wind.gd`、`export_presets.cfg`。
- 同一个分支也能请 GPT 看图、挑程式的错（只挑，不写）：推 `asks/<名字>.json`，答案在 `answers/<名字>.md`，格式看那个分支的 README。答案要自己核对过才算。仓库是公开的，只放游戏的东西。
- 不要用来做：猫的图和动作、写程式、故事、音乐。APPROVED.md 里「定版」「共用」的图也不换。
- key 和服务器地址放在仓库的 Secrets，只有画图那个流程读得到。**不要问我要，不要写进任何档案、记录、commit。** 也不要换成别的 key。

## 技术和限制
- 动画和以后的游戏用 Godot 4，导出成网页（GitHub Pages，main 分支）。不用 Unity。
- 平时用 iPhone 玩和看（Safari、加到主画面）。电脑：Windows、RTX 4050 6GB、32GB RAM，需要时可以用。
- 以后可能包成 iOS App：全部离线能玩、不依赖外部网址、直屏优先、手指点击友好。
- 进度存本机（localStorage），读写要防错；会丢进度的情况先告诉我。

## 做法
- 玩法已定（GAME_DESIGN.md），按阶段做；一个阶段我玩过说可以，才做下一个。
- 一条 thread 只做一件事，从最新 main 开分支、开 PR，不直接 push 到 main。
- 动作：检查合格就开 PR 合并、放上网页给我看，不用录影给我。其他画面或玩法有变：先给我看截图，我说可以才合并。纯笔记、检查工具、不影响画面的修正：检查通过后 AI 可以自己合并，再告诉我；改检查标准要先问我。
- 一次只合并一条；合并前先并入最新 main、重跑检查。合并后确认网页真的更新了，才给我网址。
- 我的想法有问题（太复杂、手机不好玩、会卡），直接说"我不建议"和原因，再给替代做法。决定由我做。
- 动画给我看之前，先照 GAME_NOTES.md 的检查清单自己逐帧检查（用 cat-anim-check），跑完自动检查（check.py、shape.py；曲线猫用 publish.sh），再用 cat-animation-review 盲看。缺一项都不能说"完成"。

## 记录
- GAME_NOTES.md 是这个项目的记忆，**控制在 10KB 以内**，只放现在有效的东西。每次改完一起更新"现在的状态"和"下一步"。
- 只是讨论、没改代码也一样：我做了决定，就自动更新 GAME_NOTES.md 并提交；我随口说的新想法先记进 GAME_DESIGN.md，不等于现在做。
- 版本记录（日期、改了什么）、过时的决定、旧方案写进 NOTES_ARCHIVE.md（加在最上面的版本记录里），不要塞回 GAME_NOTES.md。GAME_NOTES.md 快超过 10KB 时，把过时的内容搬去 NOTES_ARCHIVE.md。
- GAME_NOTES.md 开头的"现在的状态"写最后更新日期（马来西亚时间）和一段现状。我的另一个 AI 顾问会读这份和 commit 记录。
- 代码和笔记的备份就是 GitHub；选用的原图另存 Google Drive「KittyCatty 素材」，编号写进 ART_IDS.md。
- 做坏的图、录影先别丢：当下登记到 `/mnt/project-files/story/credits/失败记录.md`（日期、是什么、怎么坏、后来怎样、档案），图和录影放旁边的「失败品」文件夹，再备份到 Google Drive「KittyCatty 素材／失败品」，下载核对过才算备份好。真猫照片、别人的图、授权不清楚的不放。

## 交流
- 中文，轻松，先给结果，简短。
