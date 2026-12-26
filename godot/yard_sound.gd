class_name YardSound
extends Node
## 庭院的音效。YardTalk.play("leaves") 就会从那一种里随便挑一个，不会连着两次一样，高低再差一点点（JITTER），听起来不会像机器。
## 大小只有一个总开关：存档的 sfx（0 关、0.4 小、1 大），铲屎小游戏也听它的。背景音乐另外管（yard_music.gd）。

const DIR := "res://art/sfx/"
const JITTER := 0.04
const SIZES: Array[float] = [0.0, 0.4, 1.0]          # 关、小、大
## 名字 → 有几个声音
const KINDS := {"bowl_fill": 2, "close": 1, "crate": 1, "heart": 1, "jingle_buy": 1, "jingle_level": 1, "leaves": 3, "no": 1, "open": 1, "pick_up": 1, "pot": 2,
	"put_clay": 1, "put_grass": 1, "put_wood": 1, "rope": 2, "shop_open": 1, "spade": 1, "star": 1, "stone": 2, "tab": 2, "toggle": 1, "water": 3, "yes": 1}
## 点庭院的东西发什么声音：名字开头 → 哪一种。没写的 = leaves
const OF := {"stone": "stone", "path": "stone", "chest": "crate", "crate": "crate", "bench": "crate", "cabin": "crate", "wood_fence": "crate", "scratcher": "crate", "tent": "crate",
	"pond": "water", "goldfish": "water", "fountain": "water", "swing": "rope", "hammock": "rope", "succulent": "pot", "sunflower": "pot", "pot_": "pot",
	"lamp": "toggle", "star_lights": "toggle", "chime": "star"}
## 小铲子把东西放下来：硬的木头、陶的、软的
const PUT := {"crate": "put_wood", "pot": "put_clay", "stone": "put_clay", "toggle": "put_clay", "rope": "put_wood"}

var _all := {}                   # 名字 → 播放器
var _last := {}                  # 每一种上次是第几个

static func loud() -> float:
	var v: Variant = GameSave.d.get("sfx", 1.0)
	return clampf(v, 0.0, 1.0) if v is float or v is int else 1.0

static func of(kind: String) -> String:
	for k: String in OF:
		if kind.begins_with(k):
			return OF[k]
	return "leaves"

static func put(kind: String) -> String:
	return "put_clay" if kind == "food" else "put_wood" if kind == "litter" else PUT.get(of(kind), "put_grass")

## 这次放哪个档
func choose(n: String) -> String:
	var many: int = KINDS[n]
	if many == 1:
		return n
	var i := randi() % many
	if _last.get(n, -1) == i:
		i = (i + 1 + randi() % (many - 1)) % many
	_last[n] = i
	return "%s%d" % [n, i + 1]

func play(n: String, pitch := 1.0) -> void:
	var v := loud()
	if v <= 0.0 or not KINDS.has(n):
		return
	var f := choose(n)
	if not _all.has(f):
		_all[f] = AudioStreamPlayer.new()
		_all[f].stream = load(DIR + f + ".ogg")
		_all[f].max_polyphony = 2
		add_child(_all[f])
	_all[f].volume_linear = v
	_all[f].pitch_scale = pitch * (1.0 if n.begins_with("jingle") else randf_range(1.0 - JITTER, 1.0 + JITTER))
	_all[f].play()
