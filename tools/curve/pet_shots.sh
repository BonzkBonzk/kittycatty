#!/bin/bash
# 录「被摸头」：pet_shots.sh <输出文件夹> <love|shy> <秒数> [宽 高]。SCENE=refuse_test = 录「不给摸」。DOT=0 = 不画手指圆点（跑 shape.py 用）。在临时副本里改尺寸，不动工程（同 big.sh）
set -e
mkdir -p "$1"; O=$(realpath "$1"); cd "$(dirname "$0")/../.."; T=$(mktemp -d); cp -r godot "$T/godot"; rm -f "$O"/f*.png
sed -i "s/viewport_width=390/viewport_width=${4:-720}/; s/viewport_height=844/viewport_height=${5:-860}/" "$T/godot/project.godot"
PET=$2 timeout 300 xvfb-run -a -s "-screen 0 1600x1800x24" godot4 --path "$T/godot" --fixed-fps 30 --write-movie "$O/f.png" --quit-after $(($3*30)) res://${SCENE:-pet_test}.tscn > "$O/log.txt" 2>&1 || true
rm -rf "$T"; grep -E "ERROR" -A2 "$O/log.txt" | head -12 || true; ls "$O"/f*.png | wc -l
