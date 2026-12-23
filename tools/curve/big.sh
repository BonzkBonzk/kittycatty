#!/bin/bash
# 高清录影（手机真实清晰度 1170x2532；shots.sh 只有 390 宽，看不到线条细节）：big.sh <输出文件夹> <整数秒> <动作> [帧号...]
# 在临时副本里改尺寸，不动工程
set -e
mkdir -p "$1"; O=$(realpath "$1"); cd "$(dirname "$0")/../.."; T=$(mktemp -d); cp -r godot "$T/godot"
sed -i 's/viewport_width=390/viewport_width=1170/; s/viewport_height=844/viewport_height=2532/' "$T/godot/project.godot"
rm -f "$O"/f*.png
CAT_LOCK=1 CAT_PLAY=$3 timeout 110 xvfb-run -a -s "-screen 0 1600x2800x24" godot4 --path "$T/godot" --fixed-fps 30 --write-movie "$O/f.png" --quit-after $(($2*30)) res://curve_test.tscn > "$O/log.txt" 2>&1 || true
rm -rf "$T"; grep -E "ERROR|SCRIPT" "$O/log.txt" | head -5 || true; ls "$O"/f*.png | wc -l
