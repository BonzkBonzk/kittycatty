# 瘦、胖、小猫、老猫蜷着睡的图（2026-12-26，图暂定，已接进动作）

图在 `godot/art/curve/src/soft_<名字>_sleep.png`：透明底、没有脸，毛色线色已照 `prep_pose.py` 对好。数字在 `pose.json`：

| 栏 | 意思 | 对应 |
|---|---|---|
| `face` | 鼻子在图里的位置 | `cat_sleep.gd` POSES 的 `face`、`build_sleep.gd` SOFT 的 `face` |
| `face_rot` | 脸歪多少（弧度） | `rot`、`face_rot` |
| `face_scale` | 脸的大小（中猫 1.12） | `face_scale` |
| `ground` | 地面在图里的高度 | `_ground()` |

- **大小已经对好**：四张跟中猫的 `art/soft/sleep.png` 同一个比例，用同一个 `SIZE`（0.9）就可以，**不要再乘 `mine.size`**（小猫会变太小）。
- 都朝右，不用翻。脸用 `cat_face.gd`：`open` 0、`slack` .9、`turn` 0、`roll` 0、`blush` .8。
- 老猫：闭眼、放松的小嘴 = `calm` 1、`gape` 1（跟趴低同一张脸），`blush` .35；长胡须要收短（左边 4 根横 .72、直 .55，右边 3 根是左边的镜像），不然会画到脚上。画法见 `face.gd.txt`、`oldf.gd.txt`。
- 呼吸、耳朵、尾巴要弯的位置在 `build_sleep.gd` 的 `soft_sleep_<身形>`；换图后重跑它（`ONLY=soft_sleep_fat` 只做一张）。游戏用的图是 `art/curve_<身形>/sleep.png`（从 src 复制）。
- 头宽（中猫 100）：瘦 91、小猫 71；占整只长度：瘦 51%、小猫 50%、中猫 57%。趴着时身体被头挡住，头要比坐姿的比例略小才不显大。

重做：原图在 Drive（编号在 `ART_IDS.md`），放进同一个工作文件夹，照 `*_v2.py` → `kitten_v3.py` → `headfix.py` → `build.py`（加脸、排图）→ `pack.py`（出图和 `pose.json`）。脚本里的路径是当时云端的，重跑要改。

以后打磨（我说「这些最后最后再打磨」）：中猫尾巴比其他四只粗很多；小猫睡着尾巴尖还翘着；老猫的老态。
