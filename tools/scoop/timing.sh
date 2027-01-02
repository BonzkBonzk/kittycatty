#!/bin/bash
# 量每一级清完同样 6 坨要几秒（自动玩，不甩歪，不录影）。升级要一级比一级快。换一组便便：SEED=7 timing.sh
cd "$(dirname "$0")/../.."; T=$(mktemp -d)
one() {                                    # 盆,砂 名字；各用自己的存档夹，才能同时跑
  local n=${1/,/}; mkdir -p "$T/$n"
  XDG_DATA_HOME=$T/$n SCOOP_BOT=1 SCOOP_SEED=${SEED:-5} SCOOP_LEVEL=$(( ${1%,*} > 0 )) SCOOP_OWN=$1 timeout 120 \
    godot4 --headless --path godot --fixed-fps 60 --quit-after 6000 res://scoop/yard_demo.tscn > "$T/$n.log" 2>&1
  echo "$2：$(grep -m1 BOT "$T/$n.log" || echo 没跑完)$(grep -m1 'SCRIPT ERROR' "$T/$n.log")" > "$T/$n.out"
}
one 0,0 草坪 & one 1,0 纸箱+碎报纸 & one 1,1 纸箱+普通砂 & wait
one 2,2 塑料盆+豆腐砂 & one 3,3 木边盆+香香砂 & one 4,4 猫厕所+云朵砂 & wait
cat "$T"/*.out
