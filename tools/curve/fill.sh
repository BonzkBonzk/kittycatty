#!/bin/bash
# 有没有哪一格填不了色（整个身体会闪一下变透明）。录影 1 秒 30 格会刚好跳过去，手机的时间不整齐就会碰到，所以用很细的时间差空跑（不录影）。
cd "$(dirname "$0")/../.."
one() { n=$(CAT_LOCK=1 CAT_BODY=$1 CAT_PLAY=$2 timeout 300 godot4 --headless --path godot --fixed-fps $3 --quit-after ${4:-1500} res://curve_test.tscn 2>&1 | grep -cE "could not be filled|SCRIPT ERROR"); [ "$n" = 0 ] || echo "不合格  $1 $2：$n 格填不了色"; }
export -f one
out=$({ for b in mid thin fat kitten old; do echo $b walk 173; echo $b walk_tired 173; echo $b stretch 211; echo $b sit_down 211 1100; echo $b stand_up 211 900; echo $b doze 97 2200; done; echo kitten eat 97 3400; echo kitten eat_hungry 211 3000; echo kitten sniff 211 1100; echo kitten back_off 211 800; echo kitten shake_off 211 800; echo kitten wash 97 1100; echo kitten litter 97 2200; echo kitten hide 97 2200; echo kitten snack 211 2300; echo kitten follow 97 1700; for a in pounce_hit pounce_miss pounce_flop bat groom drink listen listen_stand lie_down refuse sleep_paws sleep_flat sleep_side sleep_belly belly pet_chin pet_cheek pet_back pet_tail; do echo kitten $a 97 1300; done; echo kitten run 173 1300; echo kitten toy 97 3000; for b in kitten mid thin fat; do echo $b held 211 1500; echo $b held_stand 211 1500; done; } | xargs -P 4 -L 1 bash -c 'one "$@"' _)
[ -z "$out" ] && echo "合格  每一格都填得了色" || { echo "$out"; exit 1; }
