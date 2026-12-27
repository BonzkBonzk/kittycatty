#!/usr/bin/env python3
"""逗猫棒的羽毛：跟庭院物品同一套画法（tools/yard/art.py）。python3 tools/curve/toy_art.py → godot/art/toy/
原点 = 绳子绑着的地方，羽毛往下垂。棒子借已经认可的 art/items/wand_stick.png。"""
import os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '../yard'))
import numpy as np, art
from art import *
import items
def feather(a, n, c, d, rib):
    L, W = n, n * .215; t = np.linspace(0, 1, 16)
    w = W * np.sin(np.pi * t ** .8) ** .8; w[8] *= .72; w[12] *= .6; bend = 5 * np.sin(np.pi * t)
    left = [(b - q, 6 + L * u) for u, q, b in zip(t, w, bend)]; right = [(b + q * .92, 6 + L * u) for u, q, b in zip(t, w, bend)]
    s = shape(smooth(left + right[::-1][1:-1]), c, d, (-3, -3), 1.7, 2.2, .35)
    s += stroke([(b, 6 + L * u) for u, b in zip(t[:14], bend)], 1.5, rib)
    for u in (.27, .4, .6, .74):
        k = int(u * 15); b = bend[k]
        s += stroke([(b, 6 + L * u), (b - w[k] * .7, 6 + L * u + 11)], .8, rib) + stroke([(b, 6 + L * u), (b + w[k] * .66, 6 + L * u + 11)], .8, rib)
    return f'<g transform="rotate({a})">{s}</g>'
def tuft_():
    s = feather(24, 40, '#f9d98e', '#e9b45f', '#cf9550') + feather(-24, 42, '#f7c3b5', '#e59c8a', '#cf7f6e') + feather(0, 54, '#bfe0de', '#8fbfbe', '#6f9fa3')
    return s + items.ball(0, 4, 5.4, '#f2c76e', '#d99f45') + stroke([(-3.4, 5.4), (0, 6.6), (3.4, 5.4)], 1.2, '#a9743a')
art.S = {'feather': (tuft_, None, dict(part='toy'))}
art.OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../godot/art/toy')
if __name__ == '__main__': sys.argv[1:] = list(art.S); art.main(); os.remove(art.OUT + '/kinds.json')
