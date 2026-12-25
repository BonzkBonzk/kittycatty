extends LieAction
## 肚子朝天睡：先趴下，侧躺，再翻过来
func _init() -> void:
	super()
	path = ["down", "flat", "side", "roll", "belly"]
