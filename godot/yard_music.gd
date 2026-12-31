class_name YardMusic
extends Node
## 背景的声音：歌、环境声（风、虫、小鸟）。每个时间段一首（SONGS）、一层环境声（AIR），几点换看 YardSky.PARTS，跟画面的光一起换。换歌只改这里。
## 都不打包进 pck，开机不会变慢：publish.sh 把 godot/music/ 的档案放到网页旁边，庭院打开后、用到才下载。下载不到就安静，游戏照玩。
## 网页用浏览器自己的声音（WebAudio）放：头尾接得上，画面卡一下声音也不断；浏览器读不懂 ogg（旧 iPhone）才由 Godot 放，那时只有歌，没有留白、虫和小鸟。
## 手机规定玩家第一次点画面才可以出声，所以等那一下。开关记在存档的 music；环境声也看「音效大小」。

const SONGS := {"late": "bgm_midnight.ogg", "morning": "bgm_morning.ogg", "day": "bgm_day.ogg", "evening": "bgm_evening.ogg", "night": "bgm_night.ogg"}
const SEEK := "bgm_tiptoe.ogg"   # 躲猫猫的时候【建议】；半夜照样放半夜那首，不吵
const LOUD := 0.182              # 我说「全部都大声一点」（12-28），歌、音效、喵一起乘 1.4。半夜那首做的时候就很小声，不要另外放大
const FADE := 1.2                # 开、关时慢慢变大变小（秒）；循环的接口不变
const CHANGE := 3.0              # 时间突然跳了（测试版的按钮）：旧的淡出、新的淡入，重叠着换过去。平常等这一遍播完才换
## 歌后面留白：播 pass 遍 → out 秒淡出（两小节）→ 安静 low 到 high 秒，只剩环境声 → 再来
const REST := {"pass": 2, "out": 5.6, "low": 20.0, "high": 40.0}
## 半夜：播 1 遍，安静久一点，只剩蟋蟀
const REST_LATE := {"pass": 1, "out": 5.6, "low": 40.0, "high": 60.0}
## 这两首本来就小声，不放大它们，歌响着的时候环境声让到几倍，歌停了再回来
const DUCK := {"bgm_midnight.ogg": 0.24, "bgm_tiptoe.ogg": 0.28}
## 环境声。bed = 一直循环的底层 → 多大声；one = 偶尔来一个：[开头的名字, 有几个, 最少隔几秒, 最多几秒, 多大声]
## 歌要盖过它（我说的「背景声都太大声了 bgm要打过背景声」，12-27）：比歌低 12 dB 以上，tools/yard/loud.py 会量，改数字后重跑
const AIR := {
	"morning": {"bed": {"wind_leaves": 0.28}, "one": [["bird_morning", 7, 2.0, 6.0, 0.154]]},
	"day": {"bed": {"wind_leaves": 0.28}, "one": [["bird_day", 5, 6.0, 13.0, 0.154], ["bee", 2, 20.0, 30.0, 0.14]]},
	"evening": {"bed": {"wind_leaves": 0.245, "insects_dusk": 0.42}, "one": [["bird_dusk", 2, 8.0, 14.0, 0.154]]},
	"night": {"bed": {"wind_night": 0.168, "night_crickets": 0.224}, "one": [["frog", 3, 5.0, 11.0, 0.14], ["owl", 2, 22.0, 34.0, 0.112]]},
	"late": {"bed": {"night_crickets": 0.42}, "one": []}}
## 游戏里写不写制作名单。我说「测试版的制作名单 都不要写先」（12-27）；来源写在网页旁边的 CREDITS.txt。换正式版前改回 true，publish.sh 会挡
const SHOW_CREDITS := false
## 制作名单。乐器音色和 CC BY 的录音是授权要求写的，不能拿掉；全文在 godot/music/，跟着网页一起放
const CREDITS := [["音乐", "KittyCatty Day、KittyCatty Night 等"], ["创作", "BonzkBonzk"], ["音效", "为 KittyCatty 做的"],
	["乐器音色", "MuseScore_General SoundFont（MIT License）"], ["", "© S. Christian Collins, Frank Wen, Michael Cowgill"],
	["录音", "都来自 freesound.org，剪过、调过音量，CC BY："],
	["猫叫", "Cat.mp3 — telesik"], ["", "20100423.hungry.cats.02 — dobroide"], ["", "CAT MEOW — xtrgamr"], ["", "garage cat 01 — Kyster"],
	["小鸟", "Port d'Aula-Oiseaux 2、3；BIRDS — Julien Nicolas"], ["", "Daintree Rainforrest Birds 1、2 — digifishmusic"], ["", "voice of birds recorded in the forest — moloch777"],
	["青蛙", "tree frog — reinsamba；FrogsFLP — daveincamas"], ["蜜蜂", "Bumble bee long — CGEffex"],
	["也谢谢", "peridactyloptrix、philsapphire、tuberatanka、"], ["", "aminut、Oneirophile、urupin、keweldog（CC0）"], ["", "bigsoundbank.com"]]

const JS := """
(() => {
  if (window.catMusic) return;
  const raw = {}, bufs = {}, lost = {}, loops = {}, going = {};
  let dim = 1, ctx = window.catAC || null, want = { url: '', duck: 1 }, now = null, busy = '', quiet = 0, hard = 0, ones = [], vol = 0;
  const amb = k => k.startsWith('amb_');
  const rnd = (a, b) => a + Math.random() * (b - a);
  const M = window.catMusic = { bad: false, touched: !!ctx, shots: [],
    state: () => (now ? now.url : '') + ' ' + (ctx ? ctx.state : 'none') + (now ? '' : quiet > (ctx ? ctx.currentTime : 0) ? ' rest' : ''),
    info: () => ({ song: now && now.url, left: now && now.rest ? now.t + now.rest.pass * now.len - ctx.currentTime : -1, gain: now ? now.g.gain.value : 0,
      rest: ctx ? Math.max(0, quiet - ctx.currentTime) : 0, want: want.url, loops: Object.keys(loops).filter(k => loops[k].s && loops[k].v > 0), air: +Object.keys(loops).filter(k => amb(k) && loops[k].g).reduce((m, k) => Math.max(m, loops[k].g.gain.value), 0).toFixed(2), ones: ones.map(o => o.n), shots: M.shots.length, bufs: Object.keys(bufs) }) };
  // 下载失败：30 秒后才再试，不会一直敲
  const get = u => raw[u] = raw[u] || (lost[u] > performance.now() ? null : fetch(u).then(r => { if (!r.ok) throw 0; return r.arrayBuffer(); }).catch(() => { raw[u] = null; lost[u] = performance.now() + 30000; return null; }));
  let fine = false;                                    // 有没有读得懂过任何一个
  const open = (u, song) => going[u] = going[u] || read(u, song).finally(() => { going[u] = null; });
  const read = async (u, song) => {
    if (bufs[u]) return bufs[u];
    const d = await get(u);
    if (!d || !ctx) return null;
    raw[u] = null;
    try { bufs[u] = await new Promise((ok, no) => { const p = ctx.decodeAudioData(d, ok, no); if (p && p.catch) p.catch(no); }); fine = true; return bufs[u]; }
    catch (e) { lost[u] = performance.now() + 1e9; if (song || !fine) { M.bad = true; quit(); } return null; }
  };
  const quit = () => { if (now) off(0.3); for (const k in loops) M.loop(k, '', 0, 0.3); ones = []; };
  const ramp = (g, v, f) => { const t = ctx.currentTime; g.cancelScheduledValues(t); g.setValueAtTime(g.value, t); g.linearRampToValueAtTime(v, t + f); };
  const off = f => { const o = now; now = null; ramp(o.g.gain, 0, f); o.s.stop(ctx.currentTime + f + 0.1); lean(f); };
  // 很小声的歌（半夜、踮脚）响着的时候，环境声让一让，不然盖过去
  const under = () => now ? now.duck : 1;
  const level = k => loops[k].v * (amb(k) ? under() : 1);
  const lean = f => { for (const k in loops) if (amb(k) && loops[k].g) ramp(loops[k].g.gain, level(k), f); };
  // from = 从第几秒开始（试听「快播完」用）
  const start = (url, buf, f, from) => {
    const s = ctx.createBufferSource(), g = ctx.createGain(), t = ctx.currentTime;
    s.buffer = buf; s.loop = true; g.gain.value = 0; s.connect(g); g.connect(ctx.destination); s.start(0, from || 0);
    now = { url, s, g, t: t - (from || 0), len: buf.duration, rest: want.rest, duck: want.duck, soft: 0 };
    ramp(g.gain, want.loud * dim, f); lean(f);
    for (const k in bufs) if (/^bgm_/.test(k) && k !== url) delete bufs[k];          // 解开的歌很大，只留正在放的
  };
  const song = () => {
    const t = ctx.currentTime, url = want.url;
    if (now && now.url !== url && url) get(url);
    if (now) {
      const sum = t - now.t;
      if (now.url !== url) {
        if (hard || !now.rest) {
          if (!url) { off(want.fade); quiet = hard = 0; }
          else if (bufs[url]) { off(want.fade); start(url, bufs[url], want.fade); hard = 0; }
          else if (busy !== url) { busy = url; open(url, true).then(() => { busy = ''; }); }
          return;
        }
        now.soft = now.soft || now.t + Math.ceil(sum / now.len) * now.len;             // 等这一遍播完
        if (t >= now.soft) { off(now.rest.out); quiet = t + now.rest.out + 2; }
        return;
      }
      now.soft = hard = 0;
      if (now.rest && sum >= now.rest.pass * now.len) {
        const r = now.rest; off(r.out); quiet = t + r.out + rnd(r.low, r.high);
      }
      return;
    }
    if (!url) { for (const k in bufs) if (/^bgm_/.test(k)) delete bufs[k]; return; }
    if (t < quiet && !hard) return;
    if (bufs[url]) { start(url, bufs[url], hard ? want.fade : 2); hard = 0; quiet = 0; }
    else if (busy !== url) { busy = url; open(url, true).then(() => { busy = ''; }); }
  };
  const one = o => {
    let i = Math.floor(Math.random() * o.many); if (i === o.last) i = (i + 1) % o.many; o.last = i;
    const u = 'amb_' + o.n + (i + 1) + '.ogg';
    open(u).then(b => { if (!b || !ctx || ctx.state !== 'running' || !ones.includes(o) || vol <= 0) return;
      const s = ctx.createBufferSource(), g = ctx.createGain(); s.buffer = b; s.playbackRate.value = rnd(0.96, 1.04); g.gain.value = o.v * vol * under() * rnd(0.6, 1);
      if (ctx.createStereoPanner) { const p = ctx.createStereoPanner(); p.pan.value = rnd(-0.7, 0.7); s.connect(p); p.connect(g); } else s.connect(g);
      g.connect(ctx.destination); s.start(); M.shots.push(u); if (M.shots.length > 40) M.shots.shift(); });
  };
  // 一直循环的：name 是第几层，同一个 url 再叫只改大小
  M.loop = (name, url, v, f) => {
    const l = loops[name] = loops[name] || { v: 0 };
    l.v = v; l.f = f; if (url) l.url = url;
    if (l.g && ctx) { ramp(l.g.gain, level(name), f); if (v <= 0) { l.s.stop(ctx.currentTime + f + 0.1); l.s = l.g = null; } }
    else if (v > 0) run(name);
  };
  const run = k => { const l = loops[k]; if (!ctx || M.bad || l.s || l.busy || l.v <= 0) return; l.busy = true;
    open(l.url).then(b => { l.busy = false; if (!b || l.s || l.v <= 0 || M.bad) return;
      l.s = ctx.createBufferSource(); l.g = ctx.createGain(); l.s.buffer = b; l.s.loop = true; l.g.gain.value = 0; l.s.connect(l.g); l.g.connect(ctx.destination); l.s.start(); ramp(l.g.gain, level(k), l.f); }); };
  M.play = (url, loud, fade, rest, now_, duck) => { if (now_ && url !== want.url) hard = 1; want = { url, loud, fade, rest: rest || null, duck: duck || 1 }; if (url) get(url); tick(); };
  // 小游戏里，歌跟着玩到哪里变大变小：k = 平常的几倍
  M.dim = (k, f) => { dim = k; if (now && ctx && now.url === want.url) ramp(now.g.gain, want.loud * k, f); };
  M.warm = u => { get(u); };          // 先下载好
  M.air = (bed, list, v) => { vol = v;
    for (const k in loops) if (amb(k) && !(k in bed)) M.loop(k, '', 0, 3);
    for (const k in bed) M.loop(k, k + '.ogg', bed[k] * v, 3);
    if (JSON.stringify(list) !== M.list) { M.list = JSON.stringify(list); ones = list.map(a => ({ n: a[0], many: a[1], low: a[2], high: a[3], v: a[4], last: -1, at: 0 })); } };
  M.skip = () => { if (!now) return false; const u = now.url, r = now.rest, b = bufs[u]; if (!r || !b) return false; off(0.3); start(u, b, 0.3, b.duration - 8); now.t -= (r.pass - 1) * now.len; return true; };
  function tick() {
    if (!ctx || M.bad || ctx.state !== 'running') return;
    const t = ctx.currentTime;
    song();
    for (const k in loops) run(k);
    if (vol > 0) for (const o of ones) { if (!o.at) o.at = t + rnd(o.low, o.high); else if (t >= o.at) { o.at = t + rnd(o.low, o.high); one(o); } }
  }
  setInterval(() => { try { tick(); } catch (e) { console.warn('catMusic ' + e); } }, 250);
  const touch = () => { M.touched = true;
    if (!ctx) { const A = window.AudioContext || window.webkitAudioContext; if (!A) { M.bad = true; return; } try { ctx = new A(); } catch (e) { M.bad = true; return; } }
    if (ctx.state !== 'running') { const p = ctx.resume(); if (p && p.catch) p.catch(() => {}); } };
  for (const e of ['pointerup', 'touchend', 'mousedown', 'keydown']) window.addEventListener(e, touch, { capture: true, passive: true });
  document.addEventListener('visibilitychange', () => { if (ctx) document.hidden ? ctx.suspend() : ctx.resume(); });
})()
"""

var cat: YardCat                 # 看它是不是在玩躲猫猫
var game := ""                   # 正在玩的小游戏自己的歌（YardStatue 给）；"" = 照时间
var _web := OS.has_feature("web")
var _song := "-"                 # 现在叫它放的歌
var _air := "-"
var _was := Vector2.ZERO         # 上次看的时候：游戏几点、真的过了几秒。差很多 = 时间被跳了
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
	if _tick > 0.5:
		_tick = 0.0
		_choose()
		if _web and _own == null and bool(JavaScriptBridge.eval("catMusic.bad", true)):
			_own_player()

## 现在该放哪一首
static func song(seeking := false) -> String:
	if not on():
		return ""
	return SEEK if seeking and YardSky.part() != "late" else SONGS[YardSky.part()]

## 环境声多大：音乐关掉也一起安静，再照音效大小
static func air() -> float:
	return YardSound.loud() if on() else 0.0

func _choose() -> void:
	var is_ := Vector2(fmod(GameSave.now(), 864000.0), Time.get_ticks_msec() / 1000.0)
	var jump := absf((is_.x - _was.x) - (is_.y - _was.y)) > 300.0
	_was = is_
	_set_air()
	var s := game if game != "" and on() else song(cat != null and cat.playing())
	if s == _song:
		return
	var seek := _once(s) or _once(_song)
	var fade := 1.0 if seek else FADE if not on() or _song in ["", "-"] else CHANGE
	var at_once := jump or seek or not on() or _song in ["", "-"]
	_song = s
	if _own != null:
		_own_song()
	elif _web:
		JavaScriptBridge.eval("catMusic.play(%s,%f,%f,%s,%s,%f)" % [JSON.stringify(s), LOUD, fade, "null" if _once(s) else JSON.stringify(REST_LATE if s == SONGS.late else REST), at_once, DUCK.get(s, 1.0)], true)

## 躲猫猫、小游戏的歌：马上换、一直循环，中间不留白
static func _once(s: String) -> bool:
	return s == SEEK or s != "" and s == StatueRule.SONG

## 现在这首变成几倍大声
func dim(k: float, secs: float) -> void:
	if _own != null:
		create_tween().tween_property(_own, "volume_linear", LOUD * k, secs)
	elif _web:
		JavaScriptBridge.eval("catMusic.dim(%f,%f)" % [k, secs], true)

## 等一下可能要放：先下载
func warm(s: String) -> void:
	if _web and s != "" and on():
		JavaScriptBridge.eval("catMusic.warm(%s)" % JSON.stringify(s), true)

func _set_air() -> void:
	var a: Dictionary = AIR[YardSky.part()]
	var bed := {}
	for n: String in a.bed:
		bed["amb_" + n] = a.bed[n]
	var say := "catMusic.air(%s,%s,%f)" % [JSON.stringify(bed), JSON.stringify(a.one), air()]
	if say == _air:
		return
	_air = say
	if _web and _own == null:
		JavaScriptBridge.eval(say, true)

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
	var for_ := _song
	var ask := HTTPRequest.new()
	add_child(ask)
	ask.request_completed.connect(func(_r: int, code: int, _h: PackedStringArray, data: PackedByteArray) -> void:
		ask.queue_free()
		if code == 200 and for_ == _song:
			var s := AudioStreamOggVorbis.load_from_buffer(data)
			if s != null:
				s.loop = true
				var turn := create_tween()
				if _own.playing:                         # 换歌：先慢慢变小
					turn.tween_property(_own, "volume_linear", 0.0, CHANGE / 2.0)
				turn.tween_callback(func() -> void:
					if for_ == _song:
						_own.stream = s
						_own.volume_linear = 0.0
						_own.play())
				turn.tween_property(_own, "volume_linear", LOUD, FADE))
	ask.request(str(JavaScriptBridge.eval("new URL(%s,location.href).href" % JSON.stringify(name_), true)))
