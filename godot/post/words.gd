class_name PostWords
extends Node2D
## 信和小纸条里跳出来的一句话：用共用的字幕样子（subtitle.gd），过一会儿自己淡掉。
## 庭院自己的 YardTalk.say 换成同一个样子以后，这里可以拿掉。

var yard: Node2D
var words := ""
var t := 99.0
var stay := 3.6

func setup(y: Node2D) -> void:
	yard = y
	yard.talk.add_child(self)

func say(s: String, long := 3.6) -> void:
	words = s
	t = 0.0
	stay = long
	yard.talk.toast_t = 99.0            # 庭院那句让开，不要两句叠在一起

func _process(d: float) -> void:
	t += d
	visible = t < stay + 0.4
	queue_redraw()

func _draw() -> void:
	Subtitle.put(self, words, Vector2(yard.talk.wide / 2.0, yard.talk.tall - yard.talk.low - 82.0), smoothstep(0.0, 0.2, t) * (1.0 - smoothstep(stay, stay + 0.4, t)), 20, minf(yard.talk.wide - 16.0, 420.0))
