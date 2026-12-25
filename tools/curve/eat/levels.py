#!/usr/bin/env python3
"""盆不动（用 eat3 图里的盆），只画里面的猫粮：满 / 中 / 空。单位：1 = 5.3 px，原点 = 盆口中心 (2283,1600)"""
import artlib as A,numpy as np,subprocess,cv2,sys
from artlib import *
from bowl import pen,fill,arc,P0
from PIL import Image
S=5.3;CX,CY=2283,1600;RX,RF,RB=76.3,24.2,18.5
im=cv2.imread(sys.argv[1],-1);g=im[...,:3]
px=lambda x,y:'#%02x%02x%02x'%tuple(int(v) for v in np.median(g[y-5:y+6,x-5:x+6].reshape(-1,3),0)[::-1])
RIM=px(2300,1752);BODY=px(2300,1900);print(RIM,BODY)
c=dict(wall='#eba690',wall2='#cf836c',food='#cf9a69',food2='#b47e52',lite='#e6b98a',speck='#93603c',fl='#b0754a',line='#c98f63')
opening=even(np.vstack([arc(RX,RF,0,P0),arc(RX,RB,P0,2*P0)]),1.5)
clip=lambda i,P,s:f'<clipPath id={i}><polygon points="{f(P)}"/></clipPath><g clip-path="url(#{i})">{s}</g>'
front=np.vstack([[(-RX,-60)],arc(RX,RF,P0,0),[(RX,-60)]])
def back():
    A.R=np.random.default_rng(3)
    q=np.vstack([[(-93,11),(-91.6,3)],arc(91,24.7,P0,2*P0)+[.7,-4],[(93.1,3),(94.8,11)]])
    q=even(q,2.2);q=q+np.convolve(A.R.normal(0,.55,len(q)+4),np.ones(5)/5,'valid')[:,None]*[.6,1]
    return fill(even(np.vstack([q,[(80,20),(-80,20)]]),1.5),RIM)+f'<polyline points="{f(q)}" fill=none stroke="#c88e60" stroke-width=3.5 stroke-linejoin=round stroke-linecap=round />'+wall()
def wall():
    A.R=np.random.default_rng(8)
    s=fill(opening,c['wall'])+fill(ell(0,-17,82,15),c['wall2'],.75,5)+fill(ell(-70,2,15,20),c['wall2'],.4,5)+fill(ell(16,16,52,10),'#f5bda8',.7,6)
    return clip('ci',opening,s)+pen(opening,1.5,'#cc8468')
def mound(lobes,h,ye,w,seed,specks,depth,shadow=True,x0=0):
    """lobes: (左界,右界,鼓多少)；h 中间多高；ye 两边落在哪；w 半宽"""
    A.R=np.random.default_rng(seed);xs=np.linspace(x0-w,x0+w,480);t=(xs-x0)/w
    top=ye-h*(1-np.abs(t)**2.2)**.62
    for l,r,a in lobes:
        u=(xs-(l+r)/2)/((r-l)/2);top-=np.where(abs(u)<1,a*np.sqrt(np.clip(1-u*u,0,1)),0)
    top=np.convolve(np.pad(top,8,'edge'),np.ones(17)/17,'valid');P=even(np.c_[xs,top],1.2)
    body=np.vstack([P,[(xs[-1],40),(xs[0],40)]])
    e=fill(np.vstack([np.c_[xs,top+depth],[(xs[-1],50),(xs[0],50)]]),c['food2'],.4,6)
    for l,r,a in lobes:
        x=(l+r)/2;y=np.interp(x,xs,top);e+=fill(ell(x-(r-l)*.05,y+5.6,(r-l)*.3,3),c['lite'],.85,1.8)
    e+=''.join(fill(ell(x,y,rx,3.4),c['lite'],.33,2) for x,y,rx in LOW if y>y0_(top)+9)
    e+=''.join(f'<ellipse cx={x} cy={y} rx={r} ry={r*.5} transform="rotate({q} {x} {y})" fill="{c["speck"]}" opacity=.55 />' for x,y,r,q in specks)
    n=int(w*1.5)
    for _ in range(n):  # 手绘的小凹凸：软软的深浅点
        x=A.R.uniform(x0-w*.93,x0+w*.93);ty=np.interp(x,xs,top);by=RF*np.sqrt(max(0,1-(x/RX)**2))
        if by-ty<7:continue
        y=A.R.uniform(ty+4,by-1.5);q=A.R.uniform(1.6,3.6)
        e+=fill(ell(x,y+q*.35,q*1.25,q*.6),c['food2'],.5,.55)+fill(ell(x-.3,y-q*.15,q,q*.5),c['lite'],.5,.6)
    e+=f'<polyline points="{f(arc(RX,RF,0,P0))}" fill=none stroke="#96603b" stroke-width=5 opacity=.45 style="filter:blur(2px)" />'
    sh=clip('ch',opening,fill(body+[0,-3],c['wall2'],.6,2.4)) if shadow else ''
    m=fill(body,c['food'])+clip('cf',body,e)+pen(P,1.9,c['fl'],False)
    return sh+clip('cg',front,m)+pen(even(arc(RX,RF,.03,P0-.03)),1.5,'#cc8468',False)
LOW=[(-42,5,11),(-14,8,12),(17,2,12),(46,9,10),(4,17,11)];y0_=lambda t:t.min()
SP=[(-50,0,2.6,-8),(-31,7,2.5,5),(-14,-2,2.3,-5),(6,8,2.7,6),(25,-5,2.5,8),(44,4,2.5,-6),(-60,7,1.9,0),(28,14,2,-4),(-10,17,2,3)]
FULL=dict(lobes=[(-73,-48,3),(-48,-17,5),(-17,14,3.6),(14,45,5.4),(45,73,3.4)],h=18,ye=1,w=75.6,seed=2,depth=17,specks=SP)
CAT=dict(lobes=[(-73,-50,3),(-50,-19,4.6),(-19,10,6.6),(10,43,4.6),(43,73,3.6)],h=14,ye=1,w=75.6,seed=2,depth=17,specks=SP)
MID=dict(lobes=[(-58,-32,3),(-32,-3,4.4),(-3,28,5),(28,58,3)],h=17,ye=19,w=63,seed=4,depth=12,specks=[(-30,13,2.4,-6),(-8,9,2.4,6),(12,16,2.4,-4),(32,12,2.1,5)])
def heap():
    """满出来：堆成小山，前面盖过盆边一点"""
    A.R=np.random.default_rng(12);W0=80;xs=np.linspace(-W0,W0,520);t=xs/W0
    top=4-50*np.clip(np.cos(t*np.pi/2),0,1)**.8*(1+.05*np.sin(t*3+.6))
    for l,q,a in [(-78,-56,4),(-56,-33,5),(-33,-11,4.5),(-11,14,5),(14,36,4.5),(36,58,5),(58,78,4)]:
        u=(xs-(l+q)/2)/((q-l)/2);top-=np.where(abs(u)<1,a*np.sqrt(np.clip(1-u*u,0,1)),0)
    top=np.convolve(np.pad(top,7,'edge'),np.ones(15)/15,'valid')
    bot=4+24*np.sqrt(np.clip(1-t*t,0,1))
    for l,q,a in [(-74,-50,2),(-50,-22,3.2),(-22,4,2.2),(4,33,3.4),(33,55,2.2),(55,75,2)]:
        u=(xs-(l+q)/2)/((q-l)/2);bot+=np.where(abs(u)<1,a*np.sqrt(np.clip(1-u*u,0,1)),0)
    bot=np.convolve(np.pad(bot,7,'edge'),np.ones(15)/15,'valid')
    P=even(np.vstack([np.c_[xs,top],np.c_[xs,bot][::-1]]),1.2)
    e=fill(np.vstack([np.c_[xs,top*.35+bot*.65+3],[(W0,60),(-W0,60)]]),c['food2'],.5,8)
    e+=fill(ell(-14,-27,34,13),c['lite'],.5,9)
    pts=[]
    for _ in range(3000):
        x=A.R.uniform(-75,75);ty=np.interp(x,xs,top);by=np.interp(x,xs,bot);y=A.R.uniform(ty+3,by-2.5)
        if by-ty>7 and all((x-a)**2+(1.5*(y-b))**2>62 for a,b in pts):pts.append((x,y))
    for x,y in sorted(pts,key=lambda p:p[1]):
        if A.R.random()<.36:continue
        q=A.R.uniform(1.7,4.4);x+=A.R.uniform(-1,1)
        e+=fill(ell(x,y+q*.35,q*1.25,q*.62),c['food2'],.6,.6)+fill(ell(x-.3,y-q*.15,q,q*.52),c['lite'],.55,.65)
    for x,y in pts[::9]:e+=f'<ellipse cx={x+3:.1f} cy={y+2:.1f} rx=2.4 ry=1.2 fill="{c["speck"]}" opacity=.55 />'
    sh=fill(P+[0,2.6],'#d58d6c',.55,1.8)
    out=sh+fill(P,c['food'])+clip('cp',P,e)+f'<polygon points="{f(P)}" fill=none stroke="{c["fl"]}" stroke-width=1.8 stroke-linejoin=round />'
    # 满出来的几颗：挂在盆边、掉在地上
    for x,y,q,a in[(-47,28,5.2,-12),(-37,33,3.8,10),(25,35,5.4,6),(37,32.5,4,-14),(69,18.5,4.2,-20),(-112,80,4.8,8),(-101,88,3.2,-10),(110,84,4.4,-6)]:
        K=ell(0,0,q,q*.72,10);t=np.radians(a);K=K@np.array([[np.cos(t),np.sin(t)],[-np.sin(t),np.cos(t)]])+[x,y]
        out+=fill(ell(x+.8,y+q*.62,q*1.1,q*.4),'#d8a77c' if abs(x)>95 else '#d58d6c',.6,1)+fill(K,c['food'])+fill(ell(x-q*.2,y-q*.22,q*.5,q*.24),c['lite'],.85,.7)+f'<polygon points="{f(K)}" fill=none stroke="{c["fl"]}" stroke-width=1.3 stroke-linejoin=round />'
    return out
def crumbs():
    A.R=np.random.default_rng(6);s=''
    for x,y,rx,ry in((-9,10,5.4,3.6),(5.5,13.5,4.2,2.9),(20,9,2.3,1.6),(-25,12.5,1.9,1.3),(-2,17,1.4,1)):
        P=ell(x,y,rx,ry,9);s+=fill(ell(x+1.2,y+ry*.85,rx*1.15,ry*.6),c['wall2'],.75,1)+fill(P,c['food'])+fill(ell(x-rx*.2,y-ry*.3,rx*.45,ry*.3),c['lite'],.8,.6)+(pen(P,.8,c['fl']) if rx>3 else '')
    return s
def CHEEK():
    A.R=np.random.default_rng(5)
    ck=np.array([(65.2,-24),(64.3,-21),(62,-18),(58,-15.4),(52,-13)])
    rim=fill(np.vstack([ck,[(52,0),(77.7,3),(78.7,-8),(74,-12),(69,-15),(65,-17.5)]]),RIM,1,.6)
    return fill(ell(-4,-13,66,7),'#e9b78f',.42,4)+rim+f'<polyline points="{f(ck)}" fill=none stroke="#cf9a6c" stroke-width=2.6 stroke-linecap=round stroke-linejoin=round />'
KC=['#e6b47a','#dfa86b','#ecc08c','#d99f62'];KL='#b27a49';KB='#b07a4a'
KR=np.random.default_rng(21)
def kib(x,y,q,sh=.55,dark=0,floor=False,kind=''):
    """一颗猫粮：圆圆的、不太整齐，有亮面、暗面和细线"""
    n=A.R.integers(5,8);t=np.linspace(0,2*P0,26)[:-1];k=1+.07*np.sin(3*t+A.R.uniform(0,6))+.05*np.sin(2*t+A.R.uniform(0,6))
    a=A.R.uniform(-.5,.5);u=np.c_[np.cos(t)*q*k,np.sin(t)*q*.76*k];K=u@np.array([[np.cos(a),np.sin(a)],[-np.sin(a),np.cos(a)]])+[x,y]
    if kind:
        q*=1.22 if kind=='fish' else 1.04
        g=KR.uniform(-.45,.45);rot=np.array([[np.cos(g),np.sin(g)],[-np.sin(g),np.cos(g)]]);m=KR.choice([-1,1]);z=lambda P:np.array(P,float)*q*[m,1]@rot+[x,y]
        A.R.integers(4);col=KC[KR.integers(4)];ln=f'fill=none stroke="{KL}" stroke-linejoin=round stroke-linecap=round '
        if kind=='fish':   # 小鱼形饼干：身体 + 尾巴 + 眼睛
            u=np.linspace(.42,2*P0-.42,30);b=np.c_[-.22+np.cos(u)*.95,np.sin(u)*.68]
            K=z(np.vstack([b,[[.92,-.5],[1.22,-.66],[1.36,-.5],[1.2,0],[1.36,.5],[1.22,.66],[.92,.5]]]))
            ex=f'<circle cx={z([[-.7,-.14]])[0][0]:.2f} cy={z([[-.7,-.14]])[0][1]:.2f} r={q*.115:.2f} fill="#8a5a34" />'+f'<polyline points="{f(z([[-.32,-.36],[-.2,0],[-.32,.36]]))}" {ln} stroke-width=.85 opacity=.75 />'
            hi=fill(z([[-.5,-.46],[.1,-.5],[.3,-.38],[-.3,-.3]]),'#f7d9ac',.8,.6)
        else:              # 圆饼形：扁圆 + 中间一圈浅凹
            u=np.linspace(0,2*P0,30)[:-1];K=z(np.c_[np.cos(u)*1.12,np.sin(u)*.86]);h=z(np.c_[np.cos(u)*.5,np.sin(u)*.36])
            hi=fill(z([[-.75,-.42],[-.1,-.72],[.4,-.62],[-.4,-.4]]),'#f7d9ac',.8,.6);ex=fill(h,'#b9773f',.32,.7)+f'<polygon points="{f(h)}" {ln} stroke-width=.7 opacity=.5 />'
        s=fill(K+[.3,q*.3],'#d8a77c' if floor else '#8d5630',sh,.9)+fill(K,col)+fill((K-[x,y])*[.8,.45]+[x,y+q*.3],'#b9773f',.3,.9)+hi+ex
        if dark>0:s+=fill(K,'#9a5f35',dark)
        return s+f'<polygon points="{f(K)}" {ln} stroke-width=1.05 />'
    s=fill(ell(x+.3,y+q*.42,q*1.12,q*.72),'#d8a77c' if floor else '#8d5630',sh,.9)
    s+=fill(K,KC[A.R.integers(4)])
    lo=(K-[x,y])*[.86,.5]+[x+q*.05,y+q*.32]
    s+=fill(lo,'#b9773f',.38,.9)+fill(ell(x-q*.24,y-q*.27,q*.44,q*.2),'#f7d9ac',.7,.9)
    if dark>0:s+=fill(K,'#9a5f35',dark)
    return s+f'<polygon points="{f(K)}" fill=none stroke="{KL}" stroke-width=1.05 stroke-linejoin=round />'
def pile(xs,top,bot,q,seed,clipfront=True,gap=1.28):
    A.R=np.random.default_rng(seed);T=lambda x:np.interp(x,xs,top);B=lambda x:np.interp(x,xs,bot);x0,x1=xs[0],xs[-1]
    base=np.vstack([np.c_[xs,top+q*.8],np.c_[xs,bot][::-1]]);pts=[]
    x=x0+q*.6
    while x<x1-q*.5:       # 先沿着山顶排一圈，轮廓就是一颗颗的
        pts.append((x,T(x)+q*.62+A.R.uniform(-.7,1.1)));sl=abs(T(x+1)-T(x));x+=q*A.R.uniform(1.35,1.75)/np.hypot(1,sl)
    for _ in range(9000):
        x=A.R.uniform(x0+q*.6,x1-q*.6);a,b=T(x)+q*.9,B(x)+(q*.3 if clipfront else -q*.55)
        if b<=a:continue
        y=A.R.uniform(a,b)
        if all(((x-u)/1.)**2+((y-v)*1.28)**2>(q*gap)**2 for u,v in pts):pts.append((x,y))
    s=fill(base,KB)
    KD=[];kr=np.random.default_rng(seed+50)
    for i,(x,y) in enumerate(pts):   # 约三成换形状，同形状不挨在一起
        k='';o=kr.random()
        room=B(x)-y>q*.7 and y-T(x)>q*.35 and abs(x)<x1-q*1.6
        if room and o<.62:
            w='fish' if o<.34 else 'disc'
            if all(np.hypot(x-a,(y-b)*1.3)>q*(2.7 if e==w else 2.1) for a,b,e in KD):k=w;KD.append((x,y,w))
        pts[i]=(x,y,k)
    print('颗粒',len(pts),'换形状',len(KD))
    for x,y,kd in sorted(pts,key=lambda p:p[1]+(q*.8 if p[2] else 0)):
        d=(y-T(x))/max(1,B(x)-T(x));s+=kib(x,y,q*A.R.uniform(.8,1.16),dark=.13*max(0,d-.55)/.45,kind=kd)
    return s
fr=lambda xs:RF*np.sqrt(np.clip(1-(xs/RX)**2,0,1))
def bowlpile(h,ye,w,q,seed,bump=(),shadow=True):
    xs=np.linspace(-w,w,400);t=xs/w;top=ye-h*(1-abs(t)**2.2)**.62
    for x,rx,a in bump:top-=a*np.exp(-((xs-x)/rx)**2)
    sh=clip('ch',opening,fill(np.vstack([np.c_[xs,top-3],[(w,40),(-w,40)]]),c['wall2'],.6,2.4)) if shadow else ''
    return sh+clip('cg',front,pile(xs,top,fr(xs),q,seed))+pen(even(arc(RX,RF,.03,P0-.03)),1.5,'#cc8468',False)
def heap3(q,hh,seed,w=80,over=25):
    xs=np.linspace(-w,w,500);t=xs/w;top=3-hh*np.clip(np.cos(t*P0/2),0,1)**.85;bot=4+over*np.sqrt(np.clip(1-t*t,0,1))
    s=fill(np.vstack([np.c_[xs,top],np.c_[xs,bot][::-1]])+[0,2.6],'#d58d6c',.55,1.8)+pile(xs,top,bot,q,seed,False)
    return s
def loose(q,L):
    global KR
    KR=np.random.default_rng(4);A.R=np.random.default_rng(77);return ''.join(kib(x,y,q*.98,.45,floor=abs(x)>95,kind=k) for x,y,k in L)
def left(q):
    global KR
    KR=np.random.default_rng(1);A.R=np.random.default_rng(6);return ''.join(kib(x,y,k*q,.4,kind='fish' if k==1 else '') for x,y,k in((-10,9,1),(7.5,14.5,.88),(21,8.5,.5),(-26,12.5,.4),(-1,18.5,.3)))
QK=7
RIM3=[(-46,30,''),(24,34.5,'disc'),(38,31.5,'')]
N=24                    # 几层：food0 = 小山，food24 = 剩的碎屑。每层只少几颗，其他的原地不动
def field():
    """一整堆猫粮只摆一次，每颗有自己的号码；吃的时候照顺序拿走，所以是真的一颗一颗变少，不是换一张新图"""
    q=QK;xs=np.linspace(-82,82,656);keys=[]
    for hh,w in((51,80),(40,80),(30,78)):keys.append(np.where(abs(xs)<w,3-hh*np.clip(np.cos(xs/w*P0/2),0,1)**.85,30))
    for h,ye,w in((20,2,75),(18,8,71),(17,14,67),(17,19,62),(12,21,46),(0,30,30)):
        t=np.clip(abs(xs)/w,0,1);keys.append(np.where(abs(xs)<w,ye-h*(1-t**2.2)**.62,30))
    keys=np.array(keys);top=lambda u:keys[int(min(u,7.999))]*(1-(min(u,7.999)%1))+keys[int(min(u,7.999))+1]*(min(u,7.999)%1)
    bot=4+25*np.sqrt(np.clip(1-(xs/80)**2,0,1));T=lambda u,x:np.interp(x,xs,top(u));B=lambda x:np.interp(x,xs,bot)
    rg=np.random.default_rng(5);pts=[];x=-80+q*.6
    while x<80-q*.5:
        pts.append((x,T(0,x)+q*.62+rg.uniform(-.7,1.1)));x+=q*rg.uniform(1.35,1.75)/np.hypot(1,abs(T(0,x+1)-T(0,x)))
    for _ in range(16000):
        x=rg.uniform(-76,76);a,b=T(0,x)+q*.9,B(x)-q*.55
        if b<=a:continue
        y=rg.uniform(a,b)
        if all((x-u)**2+((y-v)*1.28)**2>(q*1.24)**2 for u,v in pts):pts.append((x,y))
    us=np.linspace(0,8,321);gone=[]
    for x,y in pts:
        g=next((u for u in us if T(u,x)+q*.45>y),8);gone.append(g+.55*abs(x)/76+rg.uniform(0,.12))      # 靠近嘴的先吃
    order=np.argsort(gone);rank=np.empty(len(pts),int);rank[order]=np.arange(len(pts))
    kinds=[];KD=[]
    for x,y in pts:
        o=rg.random();w='fish' if o<.2 else 'disc' if o<.38 else ''
        if w and all(np.hypot(x-a,(y-b)*1.3)>q*(2.6 if e==w else 2.1) for a,b,e in KD) and abs(x)<70:KD.append((x,y,w));kinds.append(w)
        else:kinds.append('')
    draw=sorted(range(len(pts)),key=lambda i:pts[i][1]+(q*.8 if kinds[i] else 0));out={};info=[]
    def one(i):
        global KR
        A.R=np.random.default_rng(1000+i);KR=np.random.default_rng(3000+i);x,y=pts[i];d=(y-T(0,x))/max(1,B(x)-T(0,x))
        return kib(x,y,q*A.R.uniform(.8,1.16),dark=.10*max(0,d-.55)/.45,kind=kinds[i])
    art=[one(i) for i in range(len(pts))];hidden=left(q)
    for n in range(N):
        eaten=round(n*len(pts)/N);u=gone[order[eaten]] if n else 0
        t=top(max(0,u-.25))+q*1.25;base=np.vstack([np.c_[xs,np.minimum(t,bot)],np.c_[xs,bot][::-1]])
        keep=[i for i in draw if rank[i]>=eaten]
        s=fill(base,KB)+''.join(art[i] for i in keep)
        near=[pts[i][1]-q*.8 for i in keep if abs(pts[i][0]+4)<12];info.append(min(near) if near else 12)
        if n<6:s=fill(base+[0,2.6],'#d58d6c',.55,1.8)+s
        else:s=clip('cg',front,(hidden if n>16 else '')+s)+pen(even(arc(RX,RF,.03,P0-.03)),1.5,'#cc8468',False)
        out['food%d'%n]=s+(loose(q,RIM3[0 if n<2 else 1 if n<4 else 2:]) if n<6 else '')
    out['food%d'%N]=left(q);info.append(12);print('共',len(pts),'颗；鼻子碰到的高度',[round((CY+y*S-1872)*.475+863) for y in info]);return out
R_=dict(back=back(),floor=loose(QK,[(-112,80,''),(-98,88,'fish'),(111,84,'disc')]),**field())
VX,VY,VW,VH=-135,-75,270,185
def render():
    for k,s in R_.items():open('l_'+k+'.html','w').write(f'''<body style="margin:0;background:transparent"><style>.l{{filter:url(#b)}}</style><svg width=0 height=0 style=position:absolute><filter id=b x=-5% y=-5% width=110% height=110%><feTurbulence baseFrequency=.16 numOctaves=2 seed=4 /><feDisplacementMap in=SourceGraphic scale=.8 /></filter></svg><svg width={VW*S:.0f} height={VH*S:.0f} viewBox="{VX} {VY} {VW} {VH}">{s}</svg>''')
    js="const {chromium}=require('playwright');(async()=>{const b=await chromium.launch();const p=await b.newPage({viewport:{width:%d,height:%d}});for(const k of %s){await p.goto('file://'+process.cwd()+'/l_'+k+'.html');await p.screenshot({path:'l_'+k+'.png',omitBackground:true})}await b.close()})()"%(VW*S,VH*S,list(R_))
    subprocess.run(['node','-e',js],check=True)
if __name__=='__main__':
    render()
    import os;D=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../../godot/art/eat/');os.makedirs(D,exist_ok=True);F=.62;K=.475
    def save(n,im,x0,y0):   # im 在 eat3 图的坐标，左上角 (x0,y0)
        p=im.astype(np.float32);ys,xs=np.where(p[...,3]>2);l,r,t,bb=xs.min()-6,xs.max()+7,ys.min()-6,ys.max()+7
        l=max(l,0);t=max(t,0);p=p[t:bb,l:r].copy();p[...,:3]*=p[...,3:]/255;q=cv2.resize(p,None,fx=F,fy=F,interpolation=cv2.INTER_AREA);q[...,:3]/=np.maximum(q[...,3:],1)/255
        cv2.imwrite(D+n+'.png',np.clip(q,0,255).astype(np.uint8));print('"%s": Rect2(%.1f, %.1f, %.1f, %.1f),'%(n,(x0+l-1390)*K+243,(y0+t-1872)*K+863,p.shape[1]*K,p.shape[0]*K))
    for k in R_:save(k,cv2.imread('l_'+k+'.png',-1),CX+VX*S,CY+VY*S)
    save('bowl',cv2.imread('bowl_front.png',-1),0,0)
