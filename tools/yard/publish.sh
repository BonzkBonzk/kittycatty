#!/bin/bash
# 庭院导出到 play/yard/；publish.sh long = 加长的试玩版，导出到 play/yard-long/（存档分开）。先快转 4 个小时检查猫有没有卡住、穿过东西，合格才导出。引擎跟 play/ 共用，不另放一份。
set -e
cd "$(dirname "$0")/../.."; T=$(mktemp -d); P=Yard; D=play/yard; [ "$1" != long ] || { P=YardLong; D=play/yard-long; export YARD_LONG=1; }
godot4 --headless --path godot --import >/dev/null 2>&1 || true
for s in 1 2 3 4; do (YARD_SEED=$s godot4 --headless --path godot --script res://tools/check_yard.gd --fixed-fps 30 >"$T/$s.log" 2>&1 || touch "$T/fail") & done; wait
grep -hE "合格|躲过|ERROR" "$T"/*.log; [ ! -e "$T/fail" ] && ! grep -q ERROR "$T"/*.log || { echo '没有导出。先修好再来。'; exit 1; }
mkdir -p "$T/web" $D; godot4 --headless --path godot --export-release $P "$T/web/index.html" >"$T/export.log" 2>&1
cmp "$T/web/index.wasm" play/index.wasm || { echo 'Godot 版本跟 play/ 的引擎不一样，不能共用'; exit 1; }
# 打包好的那一份自己跑一下：漏了图（export_presets.cfg 的清单没加）在工程里看不出来，网页会整只猫不见
(cd "$T" && timeout 60 YARD_SAVE=kittycatty_test_pck godot4 --headless --main-pack "$T/web/index.pck" --quit-after 60 >"$T/pck.log" 2>&1) || true
! grep -q "SCRIPT ERROR" "$T/pck.log" || { grep -m2 "SCRIPT ERROR" "$T/pck.log"; echo '没有导出。打包漏了东西。'; exit 1; }
[ -e $D/index.html ] || sed "s/<title>.*<\/title>/<title>KittyCatty 庭院（加长试玩）<\/title>/" play/yard/index.html > $D/index.html
cp "$T/web/index.pck" $D/index.pck
sed -i -E "s/\"index.pck\":[0-9]+/\"index.pck\":$(stat -c %s $D/index.pck)/" $D/index.html
ls -la $D
