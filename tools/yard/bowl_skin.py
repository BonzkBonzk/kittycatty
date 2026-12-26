#!/usr/bin/env python3
"""新花色饭碗：拿 art/eat/ 的盆换颜色、加一圈小鱼花纹。大小和位置完全一样，换图就能用，吃饭动作不用改。
   python3 tools/yard/bowl_skin.py   → godot/art/items/bowl_mint_back.png、bowl_mint_bowl.png、bowl_mint.png（小店看的整个盆）"""
import os,sys
import numpy as np
from PIL import Image,ImageDraw,ImageFilter
D=os.path.dirname(os.path.abspath(__file__));E=D+'/../../godot/art/eat/';O=D+'/../../godot/art/items/'
def skin(n):
    im=Image.open(E+n+'.png').convert('RGBA');a=np.asarray(im,float);r,g,b=a[...,0],a[...,1],a[...,2]
    line=np.clip((222-r)/14,0,1) if n=='bowl' else np.clip((206-r)/8,0,1)      # 棕色描线不换
    L=(r*.3+g*.59+b*.11);t=np.clip((L-150)/(222-150),0,1)[...,None]
    new=(1-t)*np.array([112,164,164])+t*np.array([222,240,236]);o=a.copy();o[...,:3]=a[...,:3]*line[...,None]+new*(1-line[...,None])
    return Image.fromarray(o.astype(np.uint8),'RGBA')
def fish(k,c):
    S=4;im=Image.new('RGBA',(int(80*k*S),int(48*k*S)),(0,0,0,0));d=ImageDraw.Draw(im);q=lambda *v:[x*k*S for x in v]
    d.ellipse(q(4,8,54,40),fill=c);d.polygon(q(46,24,74,8,68,24,74,40),fill=c);d.ellipse(q(15,18,21,24),fill='#7a4d33')
    return im.resize((im.width//S,im.height//S),Image.LANCZOS)
back,bowl=skin('back'),skin('bowl')
for i in range(5):
    u=(i-2)/2.35;x=344+u*300;y=150+20*(1-u*u);f=fish(1.35*(1-.16*u*u),(255,246,232,255) if i%2==0 else (247,195,181,255)).rotate(-u*-11 if 0 else u*11,expand=True,resample=Image.BICUBIC)
    bowl.alpha_composite(f,(round(x-f.width/2),round(y-f.height/2)))
back.save(O+'bowl_mint_back.png');bowl.save(O+'bowl_mint_bowl.png')
B=(425.6,653.3,487.3,147.2);W=(404.0,734.3,528.2,217.1);k=.125*2.5*3                     # 整个盆给小店看，放大 3 倍
c=Image.new('RGBA',(round(560*k),round(330*k)),(0,0,0,0))
for im,(x,y,w,h) in((back,B),(bowl,W)):c.alpha_composite(im.resize((round(w*k),round(h*k)),Image.LANCZOS),(round((x-390)*k),round((y-640)*k)))
c.crop(c.getbbox()).save(O+'bowl_mint.png')
