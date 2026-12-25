#!/usr/bin/env python3
"""猫盆：用程式画。同一个盆 + 满 / 中 / 空 三种猫粮，分层输出：
 bowl_back  整个盆（含内壁）   猫画在它前面
 food_full / food_mid / food_empty  盆里的东西
 bowl_front 盆的前半边（盖住猫的下巴）"""
import artlib as A,numpy as np,subprocess
from artlib import *
S=5.3                         # 1 单位 = 5.3 px
OX,OY,RX,RY=0,0,72,18.5       # 盆口
C2=dict(body='#f3c4a8',body2='#e2a382',rim='#fbdcc8',wall='#dfa184',wall2='#c98869',food='#c48e60',food2='#a8734a',lite='#dba877',speck='#94633f',fl='#a37048',mark='#e3a486')
W=3.1
def arc(rx,ry,a0,a1,cy=0,k=40):
    t=np.linspace(a0,a1,k);return np.c_[rx*np.cos(t),cy+ry*np.sin(t)]
P0=np.pi
outer=np.vstack([arc(83,26.5,P0,2*P0,-1),[(87,12),(92,30),(96,46)],arc(96.5,25,.12,P0-.12,53),[(-96,46),(-92,30),(-87,12)]])
outer=even(np.vstack([outer,outer[:1]]),1.5)
A.R=np.random.default_rng(3);outer=wob(outer,.55,90)
opening=even(np.vstack([arc(RX,RY,0,2*P0)]),1.5)
clip=lambda i,P,s:f'<clipPath id={i}><polygon points="{f(P)}"/></clipPath><g clip-path="url(#{i})">{s}</g>'
fill=lambda P,c,o=1,b=0:f'<polygon points="{f(P)}" fill="{c}" opacity="{o}"'+(f' style="filter:blur({b}px)"' if b else '')+'/>'
def pen(P,w,col=None,closed=True):
    """软铅笔线：粗细只慢慢变一点，跟猫的线一样"""
    m=len(P);Q=np.vstack([P[-3:-1],P,P[1:3]]) if closed else P;d=np.gradient(Q,axis=0);d=d[2:-2] if closed else d
    N=np.c_[-d[:,1],d[:,0]]/(np.hypot(*d.T)[:,None]+1e-6);V=w*(1+.16*noise(m,70,closed)+.07*noise(m,6,closed))/2
    if not closed:e=np.minimum(np.arange(m),np.arange(m)[::-1])/8;V=V*np.clip(e,.15,1)**.6
    return f'<polygon class=l points="{f(np.vstack([P+N*V[:,None],(P-N*V[:,None])[::-1]]))}" fill="{col or C["line"]}"/>'
def base():
    A.R=np.random.default_rng(3)
    s=fill(outer,C2['body'])
    side=fill(ell(84,46,36,44),C2['body2'],.6,13)+fill(ell(0,84,100,14),C2['body2'],.6,6)+fill(ell(-92,46,14,34),C2['body2'],.35,6)+fill(ell(-34,42,34,13),'#fbd9c4',.75,9)
    rim=np.vstack([arc(83,26.5,P0,2*P0,-1),arc(83.5,25,0,P0,1.5)])
    side+=fill(rim+[0,3.2],C2['body2'],.55,2.2)+fill(rim,C2['rim'],1,.7)
    # little paw, same family as the paw on the coin
    m=ell(0,57,9,6.4)
    toes=[(-11,49.5,3.5,4),(-4.1,45.2,3.6,4.3),(4.1,45.2,3.6,4.3),(11,49.5,3.5,4)]
    side+=fill(m,C2['mark'],.95,.5)+''.join(fill(ell(*q),C2['mark'],.95,.5) for q in toes)
    s+=clip('co',outer,side)
    inner=fill(opening,C2['wall'])+fill(ell(0,-15,78,13),C2['wall2'],.8,4)+fill(ell(-62,2,16,17),C2['wall2'],.4,5)+fill(ell(20,13,50,9),'#edb99c',.6,5)
    s+=clip('ci',opening,inner)
    return s
def lines(front=False):
    A.R=np.random.default_rng(5)
    s=pen(outer,W)
    s+=pen(even(arc(RX,RY,0,2*P0)),W*.55,'#bd8059')
    return s
def mound(bumps,y0,seed,specks,lights):
    """one soft heap: round lumps joined in one outline"""
    A.R=np.random.default_rng(seed)
    xs=np.linspace(bumps[0][0]-bumps[0][2],bumps[-1][0]+bumps[-1][2],420)
    top=np.full(len(xs),y0+0.)
    for x,y,rx,ry in bumps:
        d=1-((xs-x)/rx)**2;top=np.minimum(top,np.where(d>0,y+ry-ry*np.sqrt(np.clip(d,0,1)),1e3))
    k=np.ones(9)/9;top=np.convolve(np.pad(top,4,'edge'),k,'valid')
    P=even(np.c_[xs,top],1.2);P=np.array(P);body=np.vstack([P,[(xs[-1],40),(xs[0],40)]])
    s=fill(body+[0,-3.5],C2['wall2'],.75,2.5)+fill(body,C2['food'])
    e=''.join(fill(ell(x+2,y+ry*1.0,rx*.8,ry*.45),C2['food2'],.38,2.6)+fill(ell(x-rx*.16,y+ry*.32,rx*.5,ry*.2),C2['lite'],.85,1.7) for x,y,rx,ry in bumps)
    e+=fill(even(arc(RX+3,RY+1,.05,P0-.05,3.2)),C2['food2'],0)
    e+=''.join(f'<ellipse cx={x} cy={y} rx={r} ry={r*.5} transform="rotate({a} {x} {y})" fill="{C2["speck"]}" opacity=.75 />' for x,y,r,a in specks)
    s+=clip('cf',body,e)+pen(P,W*.55,C2['fl'],False)
    return s
FULL=dict(bumps=[(-61,-4,15,15),(-41,-11,19,18),(-15,-13,18,18),(12,-13,20,18),(38,-12,19,18),(60,-5,15,15)],y0=12,seed=2,
 specks=[(-45,1,2.6,-8),(-24,7,2.5,5),(-9,-1,2.3,-5),(9,9,2.7,6),(22,-1,2.4,8),(41,3,2.5,-6),(-52,7,2,0),(30,10,2,-4)],lights=0)
MID=dict(bumps=[(-43,7,14,10),(-22,1,18,13),(5,-1,19,14),(29,2,16,13),(46,8,12,9)],y0=16,seed=4,specks=[(-22,11,2.3,-6),(-5,8,2.4,6),(13,12,2.3,-4),(27,13,1.9,5)],lights=0)
def crumbs():
    A.R=np.random.default_rng(6);s=''
    for x,y,rx,ry,a in((-11,9.5,4.6,3,-.2),(1,12,3.6,2.4,.3),(16,8.5,2,1.4,0),(-24,11,1.6,1.1,0)):
        s+=fill(ell(x+1,y+ry*.8,rx*1.15,ry*.6),C2['wall2'],.7,1)
        P=ell(x,y,rx,ry,9);s+=fill(P,C2['food'])+fill(ell(x-rx*.2,y-ry*.3,rx*.45,ry*.3),C2['lite'],.8,.6)+(line(P,W*.42,taper=True,col=C2['fl']) if rx>3 else '')
    return s
inside=lambda s:clip('cin',opening,s)
FR=np.vstack([[(-120,0)],arc(RX,RY,P0,0,0),[(120,0),(120,120),(-120,120)]])   # everything in front of the opening's near edge
near=pen(even(arc(RX,RY,.0,P0)),W*.55,'#bd8059',False)
def make():
    b=base()+lines();r=dict(bowl_back=b)
    r['bowl_front']=clip('cfr',FR,b)
    foods=dict(full=mound(**FULL),mid=mound(**MID),empty=crumbs())
    for k,v in foods.items():r['food_'+k]=inside(v)+near;r['bowl_'+k]=b+inside(v)+near
    return r
if __name__=='__main__':
    html=lambda s:f'''<body style="margin:0;background:transparent"><style>.l{{filter:url(#b)}}</style><svg width=0 height=0 style=position:absolute><filter id=b x=-5% y=-5% width=110% height=110%><feTurbulence baseFrequency=.16 numOctaves=2 seed=4 /><feDisplacementMap in=SourceGraphic scale=.8 /></filter></svg><svg width={220*S:.0f} height={130*S:.0f} viewBox="-110 -40 220 130">{s}</svg>'''
    r=make()
    for k,v in r.items():open(k+'.html','w').write(html(v))
    js="const {chromium}=require('playwright');(async()=>{const b=await chromium.launch();const p=await b.newPage({viewport:{width:%d,height:%d}});for(const k of %s){await p.goto('file://'+process.cwd()+'/'+k+'.html');await p.screenshot({path:k+'.png',omitBackground:true})}await b.close()})()"%(220*S,130*S,list(r))
    subprocess.run(['node','-e',js],check=True)
