# KittyCatty 猫猫游戏

## 目的
- 猫主题的养成游戏。主要目的是学技术：学会用 AI 把想法做成东西，并能判断做得好不好。不是为了赚钱。
- 每次改动用一两句话说明"改了什么、为什么"，让我学到东西。不要长篇教学。

## 每次开新对话先做
1. 读 GAME_NOTES.md（现在的状态、我的动画需求、动作清单、有效的决定、下一步）。
2. 读 GAME_DESIGN.md（玩法和阶段）。
3. 不重复问这两份里已经写了的事。
4. NOTES_ARCHIVE.md 平时**不读**；要查旧版本记录、旧方案、某个决定的来龙去脉时才读。

## 仓库里有什么
- `godot/`：**现在的主力**。Godot 4 工程，猫的动画都在这里做（骨骼、换图、代码脸、毛色着色器）。`godot/tools/build_*.gd` 生成各个场景，`godot/art/` 是游戏用的图。
- `play/`：Godot 导出的网页版，网址 https://bonzkbonzk.github.io/kittycatty/play/ 。我在 iPhone 看的就是这个。改完动画要重新导出到这里再 push。
- `index.html` + `assets/cats/`：旧的纯网页版（第②阶段第一版：领养、饱肚、好感、撸猫、喂食，存 localStorage）。网址 https://bonzkbonzk.github.io/kittycatty/ 。动画不再在这里做；Godot 版做好后再决定怎么合并。
- `tools/art/`：处理图片的小工具（C#，例如 HistMatch、FillMatch、Fit、Legs）。
- `.claude/skills/`：项目 skill（cat-anim-check 逐帧检查等）；`.claude/settings.json`：给我看图、用 Canva 画图前自动提醒检查清单。
- `ART_IDS.md`：所有 Canva 图的编号和 Drive 备份位置。
- `old/`：不再用但不删的东西（测试页、草稿图、spine-test、ludo_keys、seethrough）。git 也有历史。
- 原图母档在仓库外：`D:\Kitty\art_masters\`，定版图另存 Google Drive「KittyCatty 素材」。

## 技术和限制
- 动画和以后的游戏用 Godot 4，导出成网页（GitHub Pages，main 分支）。不用 Unity。
- 平时用 iPhone 玩和看（Safari、加到主画面）。电脑：Windows、RTX 4050 6GB、32GB RAM，需要时可以用。
- 以后可能包成 iOS App：全部离线能玩、不依赖外部网址、直屏优先、手指点击友好。
- 进度存本机（localStorage），读写要防错；会丢进度的情况先告诉我。

## 做法
- 玩法已定（GAME_DESIGN.md），按阶段做；一个阶段我玩过说可以，才做下一个。
- 一次只改一两样东西。改完 AI 自己 commit、push 到 main（不用叫我开 PR），然后告诉我网址。
- 我的想法有问题（太复杂、手机不好玩、会卡），直接说"我不建议"和原因，再给替代做法。决定由我做。
- 动画给我看之前，先照 GAME_NOTES.md 的检查清单自己逐帧检查（用 cat-anim-check）。

## 记录
- GAME_NOTES.md 是这个项目的记忆，**控制在 10KB 以内**，只放现在有效的东西。每次改完一起更新"现在的状态"和"下一步"。
- 只是讨论、没改代码也一样：我做了决定或说了新想法，就自动更新 GAME_NOTES.md 并提交。
- 版本记录（日期、改了什么）、过时的决定、旧方案写进 NOTES_ARCHIVE.md（加在最上面的版本记录里），不要塞回 GAME_NOTES.md。GAME_NOTES.md 快超过 10KB 时，把过时的内容搬去 NOTES_ARCHIVE.md。
- GAME_NOTES.md 开头的"现在的状态"写最后更新日期（马来西亚时间）和一段现状。我的另一个 AI 顾问会读这份和 commit 记录。
- GitHub 就是备份。

## 交流
- 中文，轻松，先给结果，简短。
