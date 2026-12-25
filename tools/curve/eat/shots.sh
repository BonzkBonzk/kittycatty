set -e
# 录「吃饭」：shots.sh <输出文件夹，绝对路径> [宽] [高] [几格] [hungry]，30 fps
R=$(cd "$(dirname "$0")/../../.." && pwd)
O=$1; W=${2:-860}; H=${3:-870}; N=${4:-450}
mkdir -p $O; rm -f $O/f*.png; T=$(mktemp -d); cp -r $R/godot $T/godot
sed -i "s/viewport_width=390/viewport_width=$W/; s/viewport_height=844/viewport_height=$H/" $T/godot/project.godot
timeout 280 xvfb-run -a -s "-screen 0 1600x1800x24" godot4 --path $T/godot --fixed-fps 30 --write-movie $O/f.png --quit-after $N res://eat_test.tscn -- $5 $6 > $O/log.txt 2>&1 || true
rm -rf $T; grep -E "ERROR|error" -A2 $O/log.txt | head -20; ls $O/f*.png | wc -l
