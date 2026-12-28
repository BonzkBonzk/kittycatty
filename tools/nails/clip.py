#!/usr/bin/env python3
"""指甲剪（前刀、后刀两张）：python3 tools/nails/clip.py -> godot/art/nails/clip_f.png、clip_b.png。
每张 100×160 点、5 倍大；刀口在 (50,26)，转轴在刀口下面 36 点。画法借用 tools/scoop/pen.py。"""
import os, subprocess, sys, tempfile
import numpy as np
R_ = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, R_ + '/../scoop')
import pen
from pen import *

def clipper(parts=(1,-1),close=0):
    """剪刀式指甲剪：刀口（小圆洞）在 (0,0)，手把往右下"""
    s=''
    for m in parts:
        s0=s;s=''
        h=ell(m*17,96,17,22,16);hole=ell(m*17,96,9.5,14,14)
        g=shape(poly([(m*2,30),(m*10,34),(m*17,78),(m*8,80),(-m*3,44)],4),C['pink'],C['roof2'],(-2,-3),1.7,2,.2)
        g+=f'<path fill-rule=evenodd fill="{C["pink"]}" d="M{f(h)}Z M{f(hole)}Z"/>'+f'<path fill="none" stroke="#fbdcd0" stroke-width=2.4 stroke-linecap=round d="M{m*17-9} 84Q{m*17-13} 96 {m*17-9} 106" opacity=.9 />'+line(even(np.vstack([h,h[:1]])),1.9)+line(even(np.vstack([hole,hole[:1]])),1.6)
        b=smooth([(-m*3,42),(m*9,36),(m*15,16),(m*12,-6),(m*5,-15),(m*1.5,-13),(m*2,-8),(m*7,-2),(m*6,5),(m*1.5,9),(m*1,24)])
        s+=g+shape(b,'#eef0ec','#c9cfcb',(-2.5,-2.5),1.7,1.6,.15,soft(ell(m*8,14,1.8,10),'#ffffff',.95,.8))
        s=s0+f'<g transform="rotate({-m*close} 0 36)">{s}</g>'
    return s+(shape(ell(0,36,5,5),'#f2cf8a','#e6b96f',(-1.2,-1.2),1.5,1,.1) if 1 in parts else '')
FILT='<filter id=b x=-5% y=-5% width=110% height=110%><feTurbulence type=fractalNoise baseFrequency=.28 numOctaves=2 seed=9 /><feDisplacementMap in=SourceGraphic scale=1.05 /></filter>'

O = os.path.abspath(R_ + '/../../godot/art/nails') + '/'; T = tempfile.mkdtemp() + '/'
for n, m in (('clip_f', 1), ('clip_b', -1)):
    pen.seed(5)
    open(T + n + '.html', 'w').write(f'<!doctype html><style>body{{margin:0;background:transparent}}svg{{display:block}}.l{{filter:url(#b)}}</style><svg width=100 height=160 viewBox="-50 -26 100 160">{FILT}{clipper((m,))}</svg>')
js = "const {chromium}=require('playwright');(async()=>{const b=await chromium.launch();const p=await b.newPage({viewport:{width:100,height:160},deviceScaleFactor:5});for(const n of['clip_f','clip_b']){await p.goto('file://%s'+n+'.html');await p.waitForTimeout(200);await p.screenshot({path:'%s'+n+'.png',omitBackground:true})}await b.close()})()" % (T, O)
subprocess.run(['node', '-e', js], check=True)
