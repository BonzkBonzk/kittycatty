#!/bin/bash
# 录铲屎样片（真游戏画面 + 声音）：shots.sh <输出.mp4> <0 草坪 | 1 塑料盆 | 2 猫厕所> [宽x高] [1 | miss]
set -e
O=$(realpath -m "$1"); cd "$(dirname "$0")/../.."; T=$(mktemp -d)
SCOOP_BOT=${4:-1} SCOOP_SEED=${SEED:-5} SCOOP_LEVEL=$2 timeout 900 xvfb-run -a -s "-screen 0 1600x2000x24" godot4 --path godot --resolution ${3:-585x1266} --fixed-fps 30 --write-movie "$T/f.avi" --quit-after 1800 res://scoop/yard_demo.tscn > "$T/log.txt" 2>&1 || true
grep -E "ERROR|SCRIPT|at:|BOT" "$T/log.txt" | sort | uniq -c | head -20
ffmpeg -loglevel error -y -i "$T/f.avi" -c:v libx264 -crf 19 -pix_fmt yuv420p -c:a aac -movflags +faststart "$O"; ffprobe -v error -show_entries format=duration -of csv=p=0 "$O"
