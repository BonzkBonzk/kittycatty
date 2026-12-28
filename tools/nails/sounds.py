"""指甲剪「咔」一声，程式合成：python3 tools/nails/sounds.py -> godot/art/nails/snip.wav"""
import os, wave
import numpy as np
SR = 32000; t = np.arange(int(SR * .16)) / SR; R = np.random.default_rng(4); x = np.zeros(len(t))
for at, amp, f in ((0, .45, 3100), (.042, 1, 2300)):                  # 刀口先碰到，再合上
    k = int(at * SR); d = t[:len(t) - k]; n = R.normal(size=len(d))
    x[k:] += amp * (n * np.exp(-d / .004) + .55 * np.sin(2 * np.pi * f * d) * np.exp(-d / .012) + .3 * np.sin(2 * np.pi * f * 1.62 * d) * np.exp(-d / .008) + .5 * np.sin(2 * np.pi * 420 * d) * np.exp(-d / .014))
F = np.fft.rfft(x); q = np.fft.rfftfreq(len(x), 1 / SR); x = np.fft.irfft(F * np.exp(-(np.maximum(0, q - 6500) / 2500) ** 2), len(x)); x = x / abs(x).max() * .5; x[-200:] *= np.linspace(1, 0, 200)
w = wave.open(os.path.join(os.path.dirname(__file__), '../../godot/art/nails/snip.wav'), 'wb'); w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x * 32767).astype('<i2').tobytes())
