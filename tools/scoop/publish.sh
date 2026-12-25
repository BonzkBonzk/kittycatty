#!/bin/bash
# 铲屎样片导出到 play/scoop/（共用 play/ 的引擎，只多一个 pck）。存档检查不合格就不导出。
# 加了新图或新程式：先把它写进 godot/export_presets.cfg 的 Scoop 那一格。
set -e
cd "$(dirname "$0")/../.."; T=$(mktemp -d)
godot4 --headless --path godot --import >/dev/null 2>&1 || true
godot4 --headless --path godot --script res://tools/check_save.gd > "$T/save.log" 2>&1 || true
grep -E "不合格|SCRIPT ERROR" "$T/save.log" && { echo '没有导出，先修好存档'; exit 1; }
grep 全部合格 "$T/save.log"
mkdir -p "$T/web" play/scoop; godot4 --headless --path godot --export-release Scoop "$T/web/index.html" > "$T/export.log" 2>&1
cmp "$T/web/index.wasm" play/index.wasm || { echo 'Godot 版本跟 play/ 的引擎不一样，不能共用'; exit 1; }
cp "$T/web/index.pck" play/scoop/index.pck
N=$(stat -c %s play/scoop/index.pck)
sed -E -e 's#(href|src)="index\.#\1="../index.#g' -e 's#"executable":"index"#"executable":"../index","mainPack":"index.pck"#' -e "s#\"index.pck\":[0-9]+,\"index.wasm\"#\"index.pck\":$N,\"../index.wasm\"#" \
  -e 's#<title>.*</title>#<title>铲屎小游戏</title>#' -e 's#background-color: black#background-color: \#e6e9c0#; s#background-color: \#242424#background-color: \#e6e9c0#' play/index.html > play/scoop/index.html
echo "已导出 play/scoop/（$((N/1024)) KB）"
