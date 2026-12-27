#!/bin/bash
# 曲线猫导出到 play/curve/：先录真游戏、自动检查，全部合格才导出。不合格就停，不能跳过。
set -e
cd "$(dirname "$0")/../.."; T=$(mktemp -d); echo "$T" > /tmp/curve_shots_dir
godot4 --headless --path godot --import >/dev/null 2>&1 || true
stop() { echo '没有导出。先修好再来。'; exit 1; }
godot4 --headless --path godot --script res://tools/check_actions.gd 2>&1 | tee "$T/act.log" | grep 合格 || true
! grep -qE "不合格|ERROR" "$T/act.log" && grep -q 合格 "$T/act.log" || stop
godot4 --headless --path godot --script res://tools/check_held.gd > "$T/held.log" 2>&1 && ! grep -q ERROR "$T/held.log" || { grep -E '不合格|ERROR' "$T/held.log"; stop; }      # 抱起来、洗脏小猫、吃鸡肉：由游戏控制的那条路
tools/curve/fill.sh || stop          # 细的时间差空跑：有没有哪一格身体没上色
# 身形跟定版量着比（sit_down 我还没点头，先不量，说可以后用 shape.py learn 存标准）：坐着的动作用 sit，会变形的用各自的标准。新动作要在这里加一行
shape() { case $1 in sit|doze|poke|meow) m=sit;; stand_up|idle|stretch|walk) m="like stretch";;
  # 跑步和睡姿：只量已经跑起来、已经睡着的那段（起步、躺下、起来没有定版可以比，靠看）
  run) python3 tools/curve/shape.py like run $(ls "$T/run"/*.png | sed -n '45,95p;') --out "$T/run_shape.png"; return;;
  sleep_*) mkdir -p "$T/$1_as"; python3 tools/curve/pick.py "$T/$1" 380 440 "$T/$1_as" $1; python3 tools/curve/shape.py like $1 "$T/$1_as"/*.png --out "$T/$1_shape.png"; return;;
  *) return 0;; esac; python3 tools/curve/shape.py $m "$T/$1" --out "$T/$1_shape.png"; }
# 每个动作单独录、单独检查，最后才是连起来的整段（动作 秒数 几秒后叫停 几秒后碰一下猫）。poke = 打瞌睡时碰它
J=(); while read -r a s x k; do (tools/curve/shots.sh "$T/$a" $s 390x844 ${a/poke/doze} ${x:--} $k >/dev/null; python3 tools/curve/check.py "$T/$a" > "$T/$a.txt" 2>&1 || touch "$T/fail"; shape $a >> "$T/$a.txt" 2>&1 || touch "$T/fail"; ) & J+=($!); sleep .4; done <<'L'
sit 4
meow 4
doze 36
poke 20 - 13.5
stand_up 4
sit_down 5
idle 4
stretch 7
walk 6 3
run 6 3.5
walk_tired 14
sleep_curl 20 15
sleep_paws 20 15
sleep_flat 20 15
sleep_side 20 15
sleep_belly 20 15
eat_hungry 17
eat 40
all 100
L
wait "${J[@]}"
for a in sit doze poke meow stand_up sit_down idle stretch walk run walk_tired sleep_curl sleep_paws sleep_flat sleep_side sleep_belly eat_hungry eat all; do echo "== $a"; grep -v '^合格' "$T/$a.txt"; done
# CAT_PROPS=0：只录猫自己（草丛会盖住身体和眼睛，量不到）；有草丛的样子要自己看
# 另外四只：同样的动作，用各自的基准（stand_<身形>.json）量；shape.py 还没有它们的标准，等我点头才存
for b in thin fat kitten old; do export CAT_BODY=$b CAT_PROPS=0; J=(); while read -r a s x k; do (tools/curve/shots.sh "$T/$b/$a" $s 390x844 ${a/poke/doze} ${x:--} $k >/dev/null; python3 tools/curve/check.py "$T/$b/$a" > "$T/$b/$a.txt" 2>&1 || touch "$T/fail"; echo "== $b $a"; grep -v '^合格' "$T/$b/$a.txt") & J+=($!); sleep .4; done < <([ $b != kitten ] || printf 'eat 34\neat_hungry 16\nsniff 6\nsniff_shy 6\nhide 22\nback_off 5\nshake_off 5\nwash 11\nlitter 22\nsnack 9\nfollow 9\npounce_hit 7\npounce_miss 7\npounce_flop 9\nbat 8\ngroom 11\ndrink 11\nlisten 4\nlisten_stand 4\nlie_down 16 12\nrefuse 12\nbelly 15\npet_chin 9\npet_cheek 9\npet_back 9\npet_tail 9\nsleep_paws 20 15\nsleep_flat 20 15\nsleep_side 20 15\nsleep_belly 20 15\nrun 6 3.5\n'; [ $b = old ] || printf 'held 7\nheld_stand 7\n'; cat <<'L'
sit 4
doze 20
poke 20 - 13.5
stand_up 4
sit_down 5
idle 4
stretch 7
walk 6 3
walk_tired 8
sleep_curl 20 15
all 60
L
)
wait "${J[@]}"; done; unset CAT_BODY CAT_PROPS
[ ! -e "$T/fail" ] || stop
mkdir -p "$T/web"; godot4 --headless --path godot --export-release Curve "$T/web/index.html" >"$T/export.log" 2>&1
cmp "$T/web/index.wasm" play/index.wasm || { echo 'Godot 版本跟 play/ 的引擎不一样，不能共用'; exit 1; }
# 打包好的那一份自己跑一下：漏了图（export_presets.cfg 的清单没加）在工程里看不出来，网页会整只猫不见
(cd "$T" && timeout 60 godot4 --headless --main-pack "$T/web/index.pck" --quit-after 60 >"$T/pck.log" 2>&1) || true
! grep -q "SCRIPT ERROR" "$T/pck.log" || { grep -m2 "SCRIPT ERROR" "$T/pck.log"; echo '没有导出。打包漏了东西。'; exit 1; }
cp "$T/web/index.pck" play/curve/index.pck
sed -i -E "s/\"index.pck\":[0-9]+/\"index.pck\":$(stat -c %s play/curve/index.pck)/" play/curve/index.html
echo "已导出 play/curve/（录影在 $T/<动作>，要自己从头看一遍才给用户看）"
