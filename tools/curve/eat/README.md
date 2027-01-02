# 低头吃：图怎么来的
输入（不在仓库，太大）：Canva 画的低头吃，去背景后的 `eat3_c.png`；从它切出来的盆前面 `bowl_front.png`（放在执行的文件夹）。原图见 ART_IDS.md「低头吃」。
- `body.py eat3_c.png`：拿掉头和盆，补好脖子和胸口 → `eat_body.png`。
- `levels.py eat3_c.png`：程式画 猫粮（同一堆，照顺序拿走：`food0` 小山 … `food24` 剩碎屑）、盆后沿、地上掉的几颗。用到 `bowl.py`、`artlib.py`。
- `shots.sh`：录 `godot/eat_test.tscn`。
画面在 `godot/cat_eat.gd`，动作在 `godot/cat_actions/eat.gd`。身体图和盆目前只有中等成年猫的。
- `skin.sh <趴着的图> <输出>`：把坐着那只猫的毛和线贴到趴着的图上，顺便做 `eat_chest.png`。输入是 body.py 做出来的图、左右各补 40 像素空白。改了坐姿的图或 `cat_eat.gd` 的变形，要重跑。
