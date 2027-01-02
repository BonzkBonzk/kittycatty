#!/bin/bash
# 坐着那只猫的毛和线，画到趴着的图上（skin.sh <原来趴着的图.png> <输出.png>）。换图那一刻两张就一样，胸毛、线的粗细都不跳。
# 先在工程的副本里拍一张「换图那一刻、没有头、没有盆、透明底」的坐着的猫，再用 cat_eat.gd 同一套变形倒过来贴（skin.py）
set -e
O=$(realpath "$2"); I=$(realpath "$1"); H=$(cd "$(dirname "$0")" && pwd); T=$(mktemp -d); cp -r "$H/../../../godot" "$T/godot"
python3 - "$T/godot" <<'P'
import sys
d=sys.argv[1]; p=d+'/curve_cat.gd'; s=open(p).read(); s=s.replace("	draw_set_transform_matrix(_head_xf())\n	_head()\n","",1); open(p,'w').write(s)
open(d+'/skin.gd','w').write('''extends "res://curve_test.gd"
var n := 0
func _process(_d: float) -> void:
	if n == 0:
		while player.eat._s.is_empty() or player.eat._s.body < 0.5:
			_step(1.0 / 30.0)
		get_viewport().transparent_bg = true
		player.eat.visible = false
		cat.visible = true
		cat.modulate.a = 1.0
		cat.transform = Transform2D.IDENTITY
		cat.queue_redraw()
		cam.zoom = Vector2(1.5, 1.5)
		cam.position = Vector2(60, 560)
		print("SKIN ", JSON.stringify(Array(player.eat._sit_shape()).map(func(v: Vector2) -> Array: return [v.x, v.y])))
	n += 1
	if n == 6:
		get_viewport().get_texture().get_image().save_png("res://skin.png")
		get_tree().quit()
func _draw() -> void:
	pass
''')
t=open(d+'/curve_test.tscn').read().replace('res://curve_test.gd','res://skin.gd'); import re; t=re.sub(r' uid="[^"]*"','',t); open(d+'/skin.tscn','w').write(t)
P
CAT_PLAY=eat xvfb-run -a -s "-screen 0 1800x1500x24" godot4 --path "$T/godot" --resolution 1500x1200 res://skin.tscn > "$T/log" 2>&1 || true
grep -E "SCRIPT|ERROR" -A2 "$T/log" | head || true
python3 "$H/skin.py" "$I" "$T/godot/skin.png" "$T/log" "$H/../../../godot/cat_eat.gd" "$O"; rm -rf "$T"
