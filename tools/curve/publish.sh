#!/bin/bash
# 曲线猫导出到 play/curve/：先录真游戏、自动检查，全部合格才导出。不合格就停，不能跳过。
set -e
cd "$(dirname "$0")/../.."; T=$(mktemp -d)
godot4 --headless --path godot --import >/dev/null 2>&1 || true
tools/curve/shots.sh "$T/shots" 10 390x844
python3 tools/curve/check.py "$T/shots" || { echo '没有导出。先修好再来。'; exit 1; }
mkdir -p "$T/web"; godot4 --headless --path godot --export-release Curve "$T/web/index.html" >"$T/export.log" 2>&1
cmp "$T/web/index.wasm" play/index.wasm || { echo 'Godot 版本跟 play/ 的引擎不一样，不能共用'; exit 1; }
cp "$T/web/index.pck" play/curve/index.pck
sed -i -E "s/\"index.pck\":[0-9]+/\"index.pck\":$(stat -c %s play/curve/index.pck)/" play/curve/index.html
echo "已导出 play/curve/（录影在 $T/shots，要自己从头看一遍才给用户看）"; echo "$T/shots" > /tmp/curve_shots_dir
