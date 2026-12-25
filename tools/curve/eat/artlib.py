#!/usr/bin/env python3
"""庭院的每件东西：用程式画（不用 AI 生图），一件一张透明 PNG + 一份资料 kinds.json。
   python3 tools/yard/art.py            全部重画到 godot/art/yard/
   python3 tools/yard/art.py bush1 ...  只重画这几件（每件有自己的随机种子，其他的不会变）
每件东西的原点 (0,0) = 脚底线正中间。影子另存一张（<名字>_s.png），永远铺在地上，不会盖到猫。
能躲进去的东西多一层后片（<名字>_b.png），猫夹在前后两层中间。摆在哪里写在 layout.json，不在这里。"""
import json,os,subprocess,sys,zlib
import numpy as np
from PIL import Image
OUT=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../godot/art/yard')
K=1.4        # 1 画图单位 = 1.4 庭院点（430 x 932 = 一个手机画面）
PX=2.5       # 1 庭院点 = 2.5 像素
W,H=1400,666
R=np.random.default_rng(7);n=0
C=dict(lawn='#e6e9c0',lawn2='#dae1ae',leaf='#c6d49c',leaf2='#b2c487',cream='#fdf0df',cream2='#f3dcc3',
 roof='#f0c3a6',roof2='#e4ac8c',water='#c9e3df',water2='#b0d3d0',wood='#dcb08a',wood2='#cb9a74',line='#c8936a',pink='#f3beb1')
LIGHT='#d8e2ae';DEEP='#9db473';GR='#a9ba7c';GRAIN='#c08d66'
at=lambda x,y,s,k=1:f'<g transform="translate({x} {y}) scale({k})">{s}</g>'
soft=lambda P,c,o=1,b=3:f'<polygon points="{f(P)}" fill="{c}" opacity="{o}" style="filter:blur({b}px)"/>'
def f(p):return ' '.join(f'{a:.1f},{b:.1f}' for a,b in p)
def even(o,step=1.5):
    s=np.r_[0,np.cumsum(np.hypot(*np.diff(o,axis=0).T))];k=np.linspace(0,s[-1],max(8,int(s[-1]/step)))
    return np.c_[np.interp(k,s,o[:,0]),np.interp(k,s,o[:,1])]
def smooth(P,closed=True,step=1.5):
    """Catmull-Rom through the points, even spacing"""
    P=np.array(P,float);Q=np.vstack([P[-1],P,P[:2]]) if closed else np.vstack([2*P[0]-P[1],P,2*P[-1]-P[-2]])
    o=[]
    for i in range(1,len(Q)-2):
        a,b,c,d=Q[i-1:i+3];t=np.linspace(0,1,40,endpoint=False)[:,None]
        o.append(.5*(2*b+(c-a)*t+(2*a-5*b+4*c-d)*t*t+(3*b-a-3*c+d)*t**3))
    o=np.vstack(o+[P[:1] if closed else P[-1:]]);return even(o,step)
def poly(P,r=5):
    """straight-sided shape with softly rounded corners"""
    P=np.array(P,float);o=[]
    for i,p in enumerate(P):
        a,b=P[i-1],P[(i+1)%len(P)];ra=min(r,np.hypot(*(a-p))/2.2);rb=min(r,np.hypot(*(b-p))/2.2)
        A=p+(a-p)/np.hypot(*(a-p))*ra;B=p+(b-p)/np.hypot(*(b-p))*rb;t=np.linspace(0,1,8)[:,None]
        o.append((1-t)**2*A+2*t*(1-t)*p+t*t*B)
    o=np.vstack(o);return even(np.vstack([o,o[:1]]))
def noise(m,scale,closed):
    t=np.arange(m)*1.5;L=m*1.5;v=np.zeros(m)
    for w in (1,.6,.4):
        k=2*np.pi*(max(1,round(L/(scale*w)))/L if closed else 1/(scale*w));v+=w*np.sin(k*t+R.uniform(0,6.3))
    return v/2
def wob(P,amp=1.1,scale=60,closed=True):
    m=len(P);return P+np.c_[noise(m,scale,closed),noise(m,scale,closed)]*amp
def line(P,w=1.9,closed=True,taper=False,col=None):
    # like the cat's line: presses and lifts, a few near-breaks
    m=len(P);d=np.gradient(P,axis=0);N=np.c_[-d[:,1],d[:,0]]/(np.hypot(*d.T)[:,None]+1e-6)
    n1=noise(m,38,closed);W=w*.82*np.clip(1+.6*n1+.15*noise(m,8,closed),.28,1.6)/2
    if not closed or taper:
        e=np.minimum(np.arange(m),np.arange(m)[::-1])/max(4,min(14,m/3));W=W*np.clip(e,.12,1)**.6
    return f'<polygon class=l points="{f(np.vstack([P+N*W[:,None],(P-N*W[:,None])[::-1]]))}" fill="{col or C["line"]}"/>'
def shape(P,fill,shade=None,off=(-7,-9),w=1.9,blur=3,amp=1.1,extra='',rim=0):
    """flat fill, soft shade on the lower right (shape minus itself moved up-left), outline"""
    global n;n+=1;P=wob(P,amp);s=f'<clipPath id=c{n}><polygon points="{f(P)}"/></clipPath><polygon points="{f(P)}" fill="{fill}"/><g clip-path="url(#c{n})">'
    if shade:s+=f'<path fill-rule=evenodd fill="{shade}" style="filter:blur({blur}px)" d="M-900-900H1900V1900H-900Z M{f(P+np.array(off))}Z"/>'
    return s+extra+'</g>'+line(P,w,taper=True)
def ell(x,y,rx,ry,k=14):
    t=np.linspace(0,2*np.pi,k,endpoint=False);return smooth(np.c_[x+rx*np.cos(t),y+ry*np.sin(t)])
def stroke(P,w=1.7,col=None):return line(wob(smooth(P,False),.4,30,False),w,False,col=col)
def cloud(x,y,rx,ry,lobes,a=.1,flat=0,rot=0,sq=.22):
    """round clump: a few big soft bumps"""
    e=np.r_[0,np.cumsum(R.uniform(.75,1.25,lobes))];e=e/e[-1]*2*np.pi+rot;o=[]
    for i in range(lobes):
        u=np.linspace(0,1,24,endpoint=False);t=e[i]+(e[i+1]-e[i])*u;r=1-a+a*1.6*np.sin(np.pi*u)**.75
        o.append(np.c_[x+rx*r*np.cos(t),y+ry*r*np.sin(t)])
    o=np.vstack(o)
    if flat:o[:,1]=np.where(o[:,1]>y+flat,y+flat+(o[:,1]-y-flat)*sq,o[:,1])
    return even(np.vstack([o,o[:1]]))
