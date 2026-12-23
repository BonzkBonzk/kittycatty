#!/bin/bash
# 录曲线猫（真游戏画面，逐帧 PNG）：shots.sh <输出文件夹> <秒数> <宽x高> [起始秒]
set -e
mkdir -p "$1"; O=$(realpath "$1"); cd "$(dirname "$0")/../.."; rm -f "$O"/f*.png
CAT_LOCK=1 CAT_T=${4:-} timeout 100 xvfb-run -a -s "-screen 0 1600x1800x24" godot4 --path godot --resolution $3 --fixed-fps 30 --write-movie "$O/f.png" --quit-after $(($2*30)) res://curve_test.tscn 2>&1 | grep -E "ERROR|SCRIPT|at:|bad" | head -20 || true
ls "$O"/f*.png | wc -l
