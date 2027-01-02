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
## 猫叫：照嘴张多久分（meow.gd 的 mews：0 长的、1 短的、2 两声里的第二声），所以声音停的时候嘴也刚好合上。小猫叫自己的（kit 开头，跟开头故事同一批录音）
const MEOW := {"meow0": ["meow_adult1", "meow_adult2", "meow_adult7"], "meow1": ["meow_adult3", "meow_adult5", "meow_adult6"], "meow2": ["meow_adult4", "meow_adult7", "meow_ask1"],
	"kit0": ["meow_kitten1", "meow_kitten2"], "kit1": ["kitten_short1", "kitten_short2"], "kit2": ["meow_kitten2", "kitten_short2"],
	"kit_soft": ["kitten_soft"], "meow_soft": ["meow_ask1", "meow_adult5"]}          # 摸得舒服时软软一声（代替呼噜，我说的 12-29）
const BOOST := 1.4               # 音效整体多大声（铲屎小游戏也一样）；再大，几个音效叠在一起会爆音
const MEOW_LOUD := 0.84          # 录音本来比点击声响很多
const SOFT := {"kit_soft": 3.3, "meow_soft": 0.68}          # 这两种多大声：照 loud.py，要比歌高 2 dB；小猫那声录得很小声，所以放大
## 点庭院的东西发什么声音：名字开头 → 哪一种。没写的 = leaves
const OF := {"plate": "crate", "stone": "stone", "path": "stone", "chest": "crate", "crate": "crate", "bench": "crate", "cabin": "crate", "wood_fence": "crate", "scratcher": "crate", "tent": "crate",
	"pond": "water", "goldfish": "water", "fountain": "water", "swing": "rope", "hammock": "rope", "succulent": "pot", "fern": "pot", "crab_cactus": "pot", "spider_plant": "pot", "bamboo": "pot", "violet": "pot", "gerbera": "pot", "air_plant": "pot", "fittonia": "pot", "calathea": "pot", "peperomia": "pot", "cornflower": "pot", "strawberry": "pot", "snapdragon": "pot", "zinnia": "pot", "moth_orchid": "pot", "camellia": "pot", "hibiscus": "pot", "areca": "pot", "banana": "pot", "coconut": "pot", "sunflower": "pot", "pot_": "pot",
	"lamp": "toggle", "star_lights": "toggle", "chime": "star"}
## 小铲子把东西放下来：硬的木头、陶的、软的
const PUT := {"crate": "put_wood", "pot": "put_clay", "stone": "put_clay", "toggle": "put_clay", "rope": "put_wood"}

var _all := {}                   # 名字 → 播放器
var _last := {}                  # 每一种上次是第几个

## 动作说的猫叫（meow0…），这只猫该用哪一种
static func voice(n: String, kitten: bool) -> String:
	return n.replace("meow", "kit") if kitten else n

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
	var many: int = MEOW[n].size() if MEOW.has(n) else KINDS[n]
	if many == 1:
		return MEOW[n][0] if MEOW.has(n) else n
	var i := randi() % many
	if _last.get(n, -1) == i:
		i = (i + 1 + randi() % (many - 1)) % many
	_last[n] = i
	if MEOW.has(n):
		return MEOW[n][i]
	return "%s%d" % [n, i + 1]

## far = 离画面多远，小声几成
func play(n: String, pitch := 1.0, far := 1.0) -> void:
	var v := loud() * far
	if v <= 0.0 or not KINDS.has(n) and not MEOW.has(n):
		return
	var f := choose(n)
	if not _all.has(f):
		_all[f] = AudioStreamPlayer.new()
		_all[f].stream = load(DIR + f + ".ogg")
		_all[f].max_polyphony = 2
		add_child(_all[f])
	_all[f].volume_linear = v * (SOFT[n] if SOFT.has(n) else MEOW_LOUD if MEOW.has(n) else BOOST)
	_all[f].pitch_scale = pitch * (1.0 if n.begins_with("jingle") else randf_range(1.0 - JITTER, 1.0 + JITTER))
	_all[f].play()
