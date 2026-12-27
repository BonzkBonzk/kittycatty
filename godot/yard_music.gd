class_name YardMusic
extends Node
## 背景音乐：从头到尾一直循环，比点击声、铲屎声小。每个时间段一首（SONGS），几点换看 YardSky.PARTS，跟画面的光一起换。换歌只改这里。
## 歌不打包进 pck，开机不会变慢：publish.sh 把 godot/music/ 的歌放到网页旁边，庭院打开后才下载。
## 网页用浏览器自己的声音（WebAudio）放：头尾接得上，画面卡一下声音也不断；浏览器读不懂 ogg（旧 iPhone）才由 Godot 放。
## 手机规定玩家第一次点画面才可以出声，所以等那一下。开关记在存档的 music。

const SONGS := {"late": "", "morning": "bgm_morning.ogg", "day": "bgm_day.ogg", "evening": "bgm_evening.ogg", "night": "bgm_night.ogg"}      # 早上、傍晚两首是【暂定】。半夜不放音乐（我说的，12-27），等蟋蟀声来了放蟋蟀。晚上那首本来就小声一点，不用调
const LOUD := 0.13               # 整首平均约 -33 dB；点击声约 -23 dB
const FADE := 1.2                # 开、关时慢慢变大变小（秒）；循环的接口不变
const CHANGE := 3.0              # 玩到一半换时间段：旧的淡出、新的淡入，重叠着换过去
## 制作名单。乐器音色那几行是授权要求附上的，不能拿掉；MIT 授权全文在 godot/music/，跟着网页一起放
const CREDITS := [["音乐", "KittyCatty Day"], ["", "KittyCatty Night"], ["创作", "BonzkBonzk"], ["音效", "为 KittyCatty 做的"], ["乐器音色", "MuseScore_General SoundFont"], ["", "© S. Christian Collins, Frank Wen,"], ["", "Michael Cowgill（MIT License）"]]

const JS := """
(() => {
  if (window.catMusic) return;
  const songs = {}, ready = {};
  let ctx = null, want = '', now = null, loud = 0, fade = 1;
  const M = window.catMusic = { bad: false, touched: false, state: () => (now ? now.url : '') + ' ' + (ctx ? ctx.state : 'none') };
  const get = u => songs[u] = songs[u] || fetch(u).then(r => { if (!r.ok) throw 0; return r.arrayBuffer(); }).catch(() => { songs[u] = null; return null; });
  const stop = () => { if (!now) return; const o = now; now = null;
    o.g.gain.setTargetAtTime(0, ctx.currentTime, fade / 4); o.s.stop(ctx.currentTime + fade * 2); };
  async function go() {
    if (!ctx || M.bad) return;
    if (!want) stop();
    if (!want || now && now.url === want) return;
    const url = want, data = await get(url);
    if (!data) return;
    let buf;
    try { buf = await (ready[url] = ready[url] || new Promise((ok, no) => ctx.decodeAudioData(data, ok, no))); }
    catch (e) { M.bad = true; return; }
    if (want !== url || now && now.url === url) return;
    if (now) { delete ready[now.url]; delete songs[now.url]; stop(); }          // 新的好了才换，旧的不留在记忆体
    const s = ctx.createBufferSource(), g = ctx.createGain();
    s.buffer = buf; s.loop = true; g.gain.value = 0; s.connect(g); g.connect(ctx.destination); s.start();
    g.gain.setTargetAtTime(loud, ctx.currentTime, fade / 4);
    now = { url, s, g };
  }
  M.play = (url, l, f) => { want = url; loud = l; fade = f; if (url) get(url); go(); };
  const touch = () => { M.touched = true;
    if (!ctx) { const A = window.AudioContext || window.webkitAudioContext; if (!A) { M.bad = true; return; } ctx = new A(); }
    if (ctx.state !== 'running') ctx.resume();
    go(); };
  for (const e of ['pointerup', 'touchend', 'mousedown', 'keydown']) window.addEventListener(e, touch, { capture: true, passive: true });
  document.addEventListener('visibilitychange', () => { if (ctx) document.hidden ? ctx.suspend() : ctx.resume(); });
})()
"""

var _web := OS.has_feature("web")
var _song := "-"                 # 现在叫它放的歌
var _own: AudioStreamPlayer      # 由 Godot 放的时候才有
var _tick := 0.0

func _ready() -> void:
	if _web:
		JavaScriptBridge.eval(JS, true)
	_choose()

static func on() -> bool:
	return bool(GameSave.d.get("music", true))

func flip() -> void:
	GameSave.d.music = not on()
	GameSave.save()
	_choose()

func _process(d: float) -> void:
	_tick += d
	if _tick > 2.0:
		_tick = 0.0
		_choose()
		if _web and _own == null and bool(JavaScriptBridge.eval("catMusic.bad", true)):
			_own_player()

## 现在该放哪一首
static func song() -> String:
	if not on():
		return ""
	return SONGS[YardSky.part()]

func _choose() -> void:
	var s := song()
	if s == _song:
		return
	var fade := FADE if not on() or _song in ["", "-"] else CHANGE
	_song = s
	if _own != null:
		_own_song()
	elif _web:
		JavaScriptBridge.eval("catMusic.play(%s,%f,%f)" % [JSON.stringify(s), LOUD, fade], true)

func _own_player() -> void:
	_own = AudioStreamPlayer.new()
	_own.volume_linear = LOUD
	_own.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
	add_child(_own)
	_own_song()

func _own_song() -> void:
	var name_ := _song
	if name_ == "":
		_own.stop()
		return
	var ask := HTTPRequest.new()
	add_child(ask)
	ask.request_completed.connect(func(_r: int, code: int, _h: PackedStringArray, data: PackedByteArray) -> void:
		ask.queue_free()
		if code == 200 and name_ == _song:
			var s := AudioStreamOggVorbis.load_from_buffer(data)
			if s != null:
				s.loop = true
				var turn := create_tween()
				if _own.playing:                         # 换歌：先慢慢变小
					turn.tween_property(_own, "volume_linear", 0.0, CHANGE / 2.0)
				turn.tween_callback(func() -> void:
					if name_ == _song:
						_own.stream = s
						_own.volume_linear = 0.0
						_own.play())
				turn.tween_property(_own, "volume_linear", LOUD, FADE))
	ask.request(str(JavaScriptBridge.eval("new URL(%s,location.href).href" % JSON.stringify(name_), true)))
