#!/bin/bash
# 庭院导出。publish.sh test → 测试版 play/yard-test/（新东西先放这里）；publish.sh → 正式版 play/yard/，用户看过测试版说可以才跑，两边会一样。
# 先快转 4 个小时检查猫有没有卡住、穿过东西，合格才导出。引擎跟 play/ 共用，不另放一份。
set -e
cd "$(dirname "$0")/../.."; T=$(mktemp -d); D=play/yard; [ "$1" != test ] || D=play/yard-test
[ "$D" = play/yard-test ] || grep -q 'SHOW_CREDITS := true' godot/yard_music.gd || { echo '正式版要有制作名单：先把 yard_music.gd 的 SHOW_CREDITS 改回 true'; exit 1; }
godot4 --headless --path godot --import >/dev/null 2>&1 || true
# 1、3 = 新玩家，只开中间一块；其他整个庭院都开
for s in 1 2 3 4; do (YARD_LAND=$([ $((s % 2)) = 1 ] || echo all) YARD_SEED=$s godot4 --headless --path godot --script res://tools/check_yard.gd --fixed-fps 30 >"$T/$s.log" 2>&1 || touch "$T/fail") & done; wait
# 小店的东西全部摆出来再走一遍，和小店本身的检查
for s in 5 6 7; do (YARD_LAND=all YARD_FULL=1 YARD_SEED=$s godot4 --headless --path godot --script res://tools/check_yard.gd --fixed-fps 30 >"$T/$s.log" 2>&1 || touch "$T/fail") & done
(godot4 --headless --path godot --script res://tools/check_hide.gd --fixed-fps 30 >"$T/hide.log" 2>&1 || touch "$T/fail") &
(YARD_LAND=all YARD_AGE=adult godot4 --headless --path godot --script res://tools/check_hide.gd --fixed-fps 30 >"$T/hide2.log" 2>&1 || touch "$T/fail") &
(YARD_LAND=all YARD_MOVED=1 YARD_FULL=1 YARD_SEED=8 godot4 --headless --path godot --script res://tools/check_yard.gd --fixed-fps 30 >"$T/8.log" 2>&1 || touch "$T/fail") &
(godot4 --headless --path godot --script res://tools/check_land.gd --fixed-fps 30 >"$T/land.log" 2>&1 || touch "$T/fail") &
(timeout 200 godot4 --headless --path godot --script res://tools/check_weeds.gd --fixed-fps 60 >"$T/weeds.log" 2>&1 || { sed 's/^ *//' "$T/weeds.log" | grep 不合格; touch "$T/fail"; }) &
(timeout 300 godot4 --headless --path godot --script res://tools/check_yard_nails.gd --fixed-fps 60 >"$T/nails.log" 2>&1 || touch "$T/fail") &
(timeout 200 godot4 --headless --path godot --script res://tools/check_xp.gd --fixed-fps 60 >"$T/xp.log" 2>&1 || touch "$T/fail") &      # 玩什么都有经验
(timeout 300 godot4 --headless --path godot --script res://tools/check_yard_statue.gd --fixed-fps 60 >"$T/statue.log" 2>&1 || touch "$T/fail") &      # 木头猫：来邀请、不理它、玩完给经验
for a in kitten adult; do (STROKE_AGE=$a timeout 300 godot4 --headless --path godot --script res://tools/check_stroke.gd --fixed-fps 60 >"$T/stroke_$a.log" 2>&1 || touch "$T/fail") & done
for a in kitten adult; do (ERRAND_AGE=$a timeout 400 godot4 --headless --path godot --script res://tools/check_errand.gd --fixed-fps 60 >"$T/errand_$a.log" 2>&1 || touch "$T/fail") & done
(YARD_LAND=all godot4 --headless --path godot --script res://tools/check_move.gd --fixed-fps 30 >"$T/move.log" 2>&1 || touch "$T/fail") &
(godot4 --headless --path godot --script res://tools/check_scoop.gd --fixed-fps 30 >"$T/scoop.log" 2>&1 || touch "$T/fail") &
(godot4 --headless --path godot --script res://tools/check_hand.gd --fixed-fps 30 >"$T/hand.log" 2>&1 || touch "$T/fail") &
(YARD_AGE=adult godot4 --headless --path godot --script res://tools/check_hand.gd --fixed-fps 30 >"$T/hand2.log" 2>&1 || touch "$T/fail") &
(timeout 200 godot4 --headless --path godot --script res://tools/check_status.gd --fixed-fps 60 >"$T/status.log" 2>&1 || touch "$T/fail") &      # 猫的状态、爱心、大便大小、花洒
(godot4 --headless --path godot --script res://tools/check_sound.gd >"$T/sound.log" 2>&1 || touch "$T/fail") &
(python3 tools/yard/loud.py >"$T/loud.log" 2>&1 || touch "$T/fail") &      # 歌有没有盖过环境声
(godot4 --headless --path godot --script res://tools/check_sky.gd >"$T/sky.log" 2>&1 || touch "$T/fail") &
(godot4 --headless --path godot --script res://tools/check_talk.gd >"$T/talk.log" 2>&1 || touch "$T/fail") &
(godot4 --headless --path godot --script res://tools/check_teach.gd --fixed-fps 30 >"$T/teach.log" 2>&1 || touch "$T/fail") &
for a in kitten adult; do (MOMENT_AGE=$a timeout 400 godot4 --headless --path godot --script res://tools/check_moment.gd --fixed-fps 60 >"$T/moment_$a.log" 2>&1 || touch "$T/fail") & done      # 小事件、庭院里的信
(TZ=UTC timeout 200 godot4 --headless --path godot --script res://tools/check_traces.gd --fixed-fps 30 >"$T/traces.log" 2>&1 || touch "$T/fail") &      # 你不在的时候
(godot4 --headless --path godot --script res://tools/check_shop.gd --fixed-fps 60 >"$T/shop.log" 2>&1 || touch "$T/fail") & wait
# 夜里边缘漏光：要真的画出来看，没有萤幕的电脑用 xvfb
X=; [ -n "$DISPLAY" ] || X='xvfb-run -a -s "-screen 0 900x1900x24"'
export YARD_LAND=all; eval "$X" godot4 --path godot --rendering-driver opengl3 --resolution 860x1864 --audio-driver Dummy --fixed-fps 30 --script res://tools/check_glow.gd >"$T/glow.log" 2>&1 || touch "$T/fail"; unset YARD_LAND
grep -hE "^合格$|全部合格|不合格|躲过|ERROR" "$T"/*.log; [ ! -e "$T/fail" ] && ! grep -q ERROR "$T"/*.log || { echo '没有导出。先修好再来。'; exit 1; }
mkdir -p "$T/web" $D; godot4 --headless --path godot --export-release Yard "$T/web/index.html" >"$T/export.log" 2>&1
cmp "$T/web/index.wasm" play/index.wasm || { echo 'Godot 版本跟 play/ 的引擎不一样，不能共用'; exit 1; }
# 打包好的那一份自己跑一下：漏了图（export_presets.cfg 的清单没加）在工程里看不出来，网页会整只猫不见
(cd "$T" && YARD_SAVE=kittycatty_test_pck timeout 60 godot4 --headless --main-pack "$T/web/index.pck" --quit-after 60 >"$T/pck.log" 2>&1) || true
! grep -q "SCRIPT ERROR" "$T/pck.log" || { grep -m2 "SCRIPT ERROR" "$T/pck.log"; echo '没有导出。打包漏了东西。'; exit 1; }
cp "$T/web/index.pck" $D/index.pck
cp godot/music/*.ogg godot/music/*License.md godot/music/CREDITS.txt play/yard-test/          # 音乐不打包，庭院打开后才下载
[ "$D" = play/yard-test ] || cp godot/music/*.ogg godot/music/*License.md godot/music/CREDITS.txt $D/
if [ "$D" = play/yard-test ]; then                       # 测试版的页面是拿正式版那一页改的，这里只有游戏和 test.js
  sed -i -E "s/PCK_SIZE = [0-9]+/PCK_SIZE = $(stat -c %s $D/index.pck)/" $D/index.html; ls -la $D
  NODE_PATH=${NODE_PATH:-$(npm root -g)} node tools/yard/check_panel.js >"$T/panel.log" || { grep 不合格 "$T/panel.log"; echo '测试面板有按钮坏了，先不要合并。'; exit 1; }          # 手机大小，每个按钮都要有反应
  tail -1 "$T/panel.log"; exit
fi
cp "$T/web/index.pck" play/yard-test/index.pck; sed -i -E "s/PCK_SIZE = [0-9]+/PCK_SIZE = $(stat -c %s $D/index.pck)/" play/yard-test/index.html
sed -i -E "s/\"index.pck\":[0-9]+/\"index.pck\":$(stat -c %s $D/index.pck)/" $D/index.html
ls -la $D
