#!/bin/bash
# CAT_BODY=thin/fat/kitten/old：换身形
# 录曲线猫（真游戏画面，逐帧 PNG）：shots.sh <输出文件夹> <秒数> <宽x高> [动作名，默认 all] [几秒后叫停] [几秒后碰一下猫]
set -e
mkdir -p "$1"; O=$(realpath "$1"); cd "$(dirname "$0")/../.."; rm -f "$O"/f*.png
CAT_CHECK=1 CAT_LOCK=1 CAT_PLAY=${4:-all} CAT_STOP=${5/-/} CAT_POKE=${6:-} timeout 400 xvfb-run -a -s "-screen 0 1600x1800x24" godot4 --path godot --resolution $3 --fixed-fps 30 --write-movie "$O/f.png" --quit-after $(($2*30)) res://curve_test.tscn > "$O/log.txt" 2>&1 || true
grep -E "ERROR|SCRIPT" "$O/log.txt" | head -5 || true
ls "$O"/f*.png | wc -l
