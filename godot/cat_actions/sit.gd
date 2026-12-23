extends CatAction
## 坐着：只有呼吸、眨眼、尾巴（这些由 player 加，每个动作都有）
func _init() -> void:
	from = "sit"
	to = "sit"
	length = 2.0
	loop = true
