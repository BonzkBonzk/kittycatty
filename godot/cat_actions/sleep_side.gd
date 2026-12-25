extends LieAction
## 侧躺着睡：先趴下，再翻过去
func _init() -> void:
	super()
	path = ["down", "flat", "side"]
