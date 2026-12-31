#!/bin/bash
# 木头猫的独立试玩页 play/statue-test/。工程抄一份到临时资料夹，在那里加导出设定，所以 export_presets.cfg 和庭院的档案都不用改。
set -e
cd "$(dirname "$0")/../.."; T=$(mktemp -d); D=play/statue-test; trap 'rm -rf "$T"' EXIT
godot4 --headless --path godot --import >"$T/import.log" 2>&1 || true
for a in bot play end; do (STATUE_ONLY=$a timeout 170 godot4 --headless --path godot --fixed-fps 60 --script res://tools/check_statue.gd >"$T/check_$a.log" 2>&1 || touch "$T/fail") & done; wait
cat "$T"/check_*.log >"$T/check.log"; [ ! -e "$T/fail" ] || { grep -E "不合格|ERROR" "$T/check.log"; echo '没有导出。先修好再来。'; exit 1; }
grep -E "SCRIPT ERROR|res://" "$T/check.log" && exit 1
cp -r godot "$T/godot"; mkdir -p "$T/web"
python3 -I - "$T/godot" <<'P'
import glob, os, re, sys
g = sys.argv[1]
# 只装木头猫用到的档，不带庭院，手机开得快
need = ['statue/statue.gd', 'statue/statue_demo.gd', 'statue/statue_demo.tscn', 'art/scoop/chip.png', 'art/hand/hand.png', 'art/hand/thumb.png']
need += ['art/yard/%s.png' % n for n in ['bush2', 'bush2_s', 'pot_pink', 'pot_pink_s', 'tree20_s']] + ['art/statue/' + n for n in ['bg.jpg', 'tree.webp', 'cover.webp']]
need += ['art/sfx/run_step%d.ogg' % n for n in (1, 2, 3, 4)] + ['art/sfx/%s.ogg' % n for n in set(re.findall(r'(?:_play|_mew)\("(\w+)"', open(g + '/statue/statue.gd', encoding='utf-8').read()))]
missing = [f for f in need if not os.path.exists(g + '/' + f)]
assert not missing, missing
src = {re.search(r'^class_name (\w+)', open(f, encoding='utf-8').read(), re.M).group(1): f for f in glob.glob(g + '/**/*.gd', recursive=True) if re.search(r'^class_name (\w+)', open(f, encoding='utf-8').read(), re.M)}
seen, todo = set(), [f for f in need if f.endswith('.gd')]
while todo:                                             # 顺着 class 名字和 load 把用到的程式找齐
    f = todo.pop()
    if f in seen: continue
    seen.add(f); t = open(g + '/' + f, encoding='utf-8').read()
    for n in set(re.findall(r'\b[A-Z]\w+', t)) & set(src): todo.append(os.path.relpath(src[n], g))
    for r in re.findall(r'res://([\w/.-]+\.\w+)', t):
        if os.path.exists(g + '/' + r) and not r.startswith('tools/'):
            need.append(r)
            if r.endswith('.gd'): todo.append(r)
need = sorted(set(need) | seen)
p = g + '/export_presets.cfg'
s = open(p, encoding='utf-8').read()
a = s.index('name="Yard"'); a = s.rindex('[preset.', 0, a); b = s.index('[preset.3]')
y = s[a:b].replace('[preset.2', '[preset.0').replace('name="Yard"', 'name="Statue"').replace('custom_features="yard"', 'custom_features=""')
y = re.sub(r'PackedStringArray\([^)]*\)', lambda m: 'PackedStringArray(' + ', '.join('"res://%s"' % f for f in need) + ')', y, count=1)
y = re.sub(r'include_filter="[^"]*"', 'include_filter="art/scoop/kinds.json"', y, count=1)
open(p, 'w', encoding='utf-8').write(y)
p = g + '/project.godot'
s = open(p, encoding='utf-8').read()
s, n = re.subn(r'run/main_scene=.*', 'run/main_scene="res://statue/statue_demo.tscn"', s, count=1)
assert n
open(p, 'w', encoding='utf-8').write(s); print(len(need), '个档')
P
godot4 --headless --path "$T/godot" --export-release Statue "$T/web/index.html" >"$T/export.log" 2>&1
cmp "$T/web/index.wasm" play/index.wasm || { echo 'Godot 版本跟 play/ 的引擎不一样，不能共用'; exit 1; }
# 打包好的那一份自己跑一下，漏了图看得出来
(cd "$T" && STATUE_SAVE=kittycatty_test_statuepck timeout 60 godot4 --headless --main-pack "$T/web/index.pck" --quit-after 60 >"$T/pck.log" 2>&1) || true
if grep -m3 -E "SCRIPT ERROR|Failed|No loader|Cannot open" "$T/pck.log"; then echo '没有导出。打包漏了东西。'; exit 1; fi
cp "$T/web/index.pck" $D/index.pck; sed "/^呼噜 Purr/,+1d" godot/music/CREDITS.txt >$D/CREDITS.txt; cp godot/art/font/OFL.txt $D/FONT_LICENSE.txt      # 猫叫是 CC BY，来源要跟着网页
sed -i -E "s/PCK_SIZE = [0-9]+/PCK_SIZE = $(stat -c %s $D/index.pck)/" $D/index.html; ls -la $D
