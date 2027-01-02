#!/usr/bin/env python3
"""歌要盖过环境声：照 yard_music.gd 的数字把每个时段实际播出来的声音混好，用 ffmpeg 量响度（LUFS，耳朵觉得多大声）。
我说的（12-27）：「背景声都太大声了 bgm要打过背景声」。不合格就不导出。用法：tools/yard/loud.py"""
import glob, itertools, json, re, subprocess, sys
import numpy as np

GAP = 12.0          # 歌比环境声（底层 + 偶尔的小鸟）至少高几 dB
SHOT = 6.0          # 单独一声小鸟、青蛙最响那一下，也要比歌低几 dB
MEOW = 2.0          # 喵要比歌高几 dB
RATE = 48000
SECS = 60
src = open('godot/yard_music.gd', encoding='utf8').read()
sound = open('godot/yard_sound.gd', encoding='utf8').read()


def const(name, text=src):
    """GDScript 的常数刚好跟 JSON 一样写法"""
    m = re.search(r'^const %s(?:: [^=]+)? ?:?= ?(\{.*?\}|\S+)(?=\s*(?:#.*)?\n(?:const|var|static|func|#|\n))' % name, text, re.S | re.M)
    return json.loads(m[1])


def decode(path):
    raw = subprocess.run(['ffmpeg', '-v', 'error', '-i', path, '-ac', '2', '-ar', str(RATE), '-f', 'f32le', '-'], capture_output=True, check=True).stdout
    return np.frombuffer(raw, 'f4').reshape(-1, 2)


def measure(x):
    """整段多大声、最响的 0.4 秒多大声"""
    if len(x) < RATE:
        x = np.concatenate([x, np.zeros((RATE - len(x), 2), 'f4')])
    out = subprocess.run(['ffmpeg', '-hide_banner', '-f', 'f32le', '-ar', str(RATE), '-ac', '2', '-i', '-', '-af', 'ebur128', '-f', 'null', '-'],
        input=x.astype('f4').tobytes(), capture_output=True, check=True).stderr.decode()
    return float(re.findall(r'I:\s+(-?[\d.]+)', out)[-1]), max(float(m) for m in re.findall(r'M:\s*(-?[\d.]+)', out))


def db(v):
    return 20 * np.log10(v)


def around(air):
    """一分钟的环境声：底层循环，偶尔的那些每次都用最大声、平均的间隔。回传整段多大声、单独一声最响多大声"""
    mix, top = np.zeros((SECS * RATE, 2), 'f4'), -99.0
    for n, v in air['bed'].items():
        x = decode('godot/music/amb_%s.ogg' % n)
        mix += np.resize(x, mix.shape) * v
    for n, many, low, high, v in air['one']:
        clips = [decode('godot/music/amb_%s%d.ogg' % (n, i + 1)) for i in range(many)]
        top = max([top] + [measure(c)[1] + db(v) for c in clips])
        t, i = (low + high) / 2, 0
        while t < SECS - 6:
            c = clips[i % many]
            at = int(t * RATE)
            mix[at:at + len(c)] += c * v
            t, i = t + (low + high) / 2, i + 1
    return measure(mix)[0], top


songs, air, loud, seek, duck = const('SONGS'), const('AIR'), const('LOUD'), const('SEEK'), const('DUCK')
bad = False


def ok(what, yes):
    global bad
    bad = bad or not yes
    print('%s %s' % ('合格' if yes else '不合格', what))


play = {f: measure(decode('godot/music/' + f))[0] + db(loud) for f in (set(songs.values()) | {seek, const('SONG', open('godot/statue/statue_rule.gd', encoding='utf8').read())}) - {''}}
for part, a in air.items():
    far, top = around(a)
    for f in [songs[part]] + ([] if part == 'late' else [seek]):
        d = db(duck.get(f, 1.0))
        gap, one = play[f] - far - d, play[f] - top - d
        ok('%s %s：歌 %.1f，环境声 %.1f，歌高 %.1f dB%s' % (part, f, play[f], far + d, gap, '；单独一声低 %.1f dB' % one if a['one'] else ''), gap >= GAP and (not a['one'] or one >= SHOT))
    ok('%s 歌停的时候环境声不会比歌大声' % part, far <= play[songs[part]])
meow = const('MEOW', sound)
soft = const('SOFT', sound)          # 软软那声自己有音量
vol = lambda k: soft.get(k, const('MEOW_LOUD', sound))
quiet = min(measure(decode('godot/art/sfx/%s.ogg' % f))[0] + db(vol(k)) for k, l in meow.items() for f in l)
ok('最小声的喵 %.1f，比最大声的歌高 %.1f dB' % (quiet, quiet - max(play.values())), quiet - max(play.values()) >= MEOW)
# 爆音：歌加任何一个音效，或铲屎时两个音效刚好同一刻，加起来不能超过 1
boost = const('BOOST', sound)
top = max(abs(decode('godot/music/' + f)).max() for f in play) * loud
one = {f: decode(f) * boost for f in glob.glob('godot/art/sfx/*.ogg') + glob.glob('godot/art/scoop/snd/*.wav')}
for f in one:
    v = [vol(k) for k, l in meow.items() if any(f.endswith('/%s.ogg' % n) for n in l)]
    if v:
        one[f] = one[f] * (max(v) / boost)


def both(a, b):
    n = max(len(a), len(b))
    x = np.zeros((n, 2), 'f4')
    x[:len(a)] += a
    x[:len(b)] += b
    return abs(x).max()


most = top + max(max(abs(x).max() for x in one.values()), max(both(one[a], one[b]) for a, b in itertools.combinations([f for f in one if '/scoop/' in f], 2)))
ok('不会爆音：最大 %.2f' % most, most <= 1.0)
print('响度全部合格' if not bad else '响度没过')
sys.exit(bad)
