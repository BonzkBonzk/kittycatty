#!/bin/bash
# 每天的信的独立测试页 play/mail-test/。工程抄一份到临时资料夹，在那里加导出设定，所以 export_presets.cfg 和庭院的档案都不用改。
set -e
cd "$(dirname "$0")/../.."; T=$(mktemp -d); D=play/mail-test; trap 'rm -rf "$T"' EXIT
godot4 --headless --path godot --import >"$T/import.log" 2>&1 || true
TZ=Asia/Kuala_Lumpur timeout 170 godot4 --headless --path godot --fixed-fps 60 --script res://tools/check_mail.gd >"$T/check.log" 2>&1 || { grep -E "不合格|ERROR" "$T/check.log"; echo '没有导出。先修好再来。'; exit 1; }
! grep ERROR "$T/check.log" || exit 1
cp -r godot "$T/godot"; mkdir -p "$T/web"
python3 -I - "$T/godot" <<'P'
import glob, os, re, sys
g = sys.argv[1]
p = g + '/export_presets.cfg'
s = open(p, encoding='utf-8').read()
a = s.index('name="Yard"'); a = s.rindex('[preset.', 0, a); b = s.index('[preset.3]')
y = s[a:b].replace('[preset.2', '[preset.0').replace('name="Yard"', 'name="Mail"').replace('custom_features="yard"', 'custom_features=""')
more = ['res://post/mail_demo.tscn', 'res://post/mail_demo.gd', 'res://post/mail.gd', 'res://post/paper.gd', 'res://post_art.gd', 'res://post_letter.gd'] + ['res://art/post/%s.png' % n for n in 'letter letter_back sheet pocket flap stamp stamp_on stamp_big mark crown warn warn_box red mail_plain mail_plain_in'.split()] + [f for f in ['res://art/items/mailbox_s.png'] if f not in y]
# 动作档常常新加，庭院的清单可能还没跟上：全部带上
more += ['res://cat_actions/' + os.path.basename(f) for f in sorted(glob.glob(g + '/cat_actions/*.gd')) if os.path.basename(f) not in y]
y = y.replace('PackedStringArray(', 'PackedStringArray(' + ', '.join('"%s"' % f for f in more) + ', ', 1).replace('include_filter="', 'include_filter="art/post/kinds.json,', 1)
open(p, 'w', encoding='utf-8').write(y)
p = g + '/project.godot'
s = open(p, encoding='utf-8').read()
s, n = re.subn(r'run/main_scene=.*', 'run/main_scene="res://post/mail_demo.tscn"', s, count=1)
assert n
open(p, 'w', encoding='utf-8').write(s)
P
godot4 --headless --path "$T/godot" --export-release Mail "$T/web/index.html" >"$T/export.log" 2>&1
cmp "$T/web/index.wasm" play/index.wasm || { echo 'Godot 版本跟 play/ 的引擎不一样，不能共用'; exit 1; }
# 打包好的那一份自己跑一下，漏了图看得出来
(cd "$T" && YARD_SAVE=kittycatty_test_mailpck timeout 60 godot4 --headless --main-pack "$T/web/index.pck" --quit-after 60 >"$T/pck.log" 2>&1) || true
! grep -m3 ERROR "$T/pck.log" || { echo '没有导出。打包漏了东西。'; exit 1; }
cp "$T/web/index.pck" $D/index.pck
sed -i -E "s/PCK_SIZE = [0-9]+/PCK_SIZE = $(stat -c %s $D/index.pck)/" $D/index.html; ls -la $D
