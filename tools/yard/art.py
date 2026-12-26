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
def sh(x,y,rx,ry):return f'<ellipse class=s cx={x} cy={y} rx={rx} ry={ry} fill="#c5cf95" opacity=.75 style="filter:blur(2.5px)"/>'
def tufted(P,amp=1.9,lam=15,cover=.55):
    """small leaf tips along parts of the outline, like the tufts on the cat's cheek"""
    P=even(P,1.2);m=len(P);d=np.gradient(P,axis=0);N=np.c_[d[:,1],-d[:,0]]/(np.hypot(*d.T)[:,None]+1e-6)
    if np.sum((P-P.mean(0))*N)<0:N=-N
    st=np.cumsum(R.uniform(.7,1.35,m//int(lam/1.2)+3)*lam/1.2);k=np.searchsorted(st,np.arange(m));a=np.r_[0,st][k];b=st[k];t=(np.arange(m)-a)/(b-a)
    on=(R.uniform(size=len(st))<cover)[k];h=R.uniform(.6,1.25,len(st))[k]
    v=np.where(t<.62,(t/.62)**.8,((1-t)/.38)**.8)*on*h*amp;v[-12:]*=np.linspace(1,0,12)
    return P+N*v[:,None]
def marks(x,y,n=3,r=6,rot=0,w=1.35):
    """a few little leaf bumps in one stroke"""
    o=[]
    for i in range(n):
        t=np.linspace(np.pi,0,8);q=r*(1-.12*abs(i-(n-1)/2));o.append(np.c_[(i-(n-1)/2)*r*1.75+q*np.cos(t),-q*.75*np.sin(t)+abs(i-(n-1)/2)*r*.45])
    P=even(np.vstack(o),1);c,s=np.cos(rot),np.sin(rot);return line(P@np.array([[c,s],[-s,c]])+[x,y],w,False)
def leaf(x,y,a,k=1,c=None,ol=False):
    P=smooth([(0,0),(4*k,-3*k),(10*k,0),(4*k,3*k)]);P=P@np.array([[np.cos(a),np.sin(a)],[-np.sin(a),np.cos(a)]])+[x,y]
    return shape(P,c,w=1.1,amp=.1) if ol else f'<polygon points="{f(P)}" fill="{c or DEEP}"/>'
def leafy(P,x,y,rx,ry,clumps,base=None,dark=None,light=None):
    """foliage: tufted edge, two or three light/dark clumps, a few leaf strokes, clean in between"""
    clumps=[(a+R.uniform(-.1,.1),b+R.uniform(-.09,.09),q*R.uniform(.85,1.15)) for a,b,q in clumps]
    base=base or C['leaf'];dark=dark or C['leaf2'];light=light or LIGHT
    e=soft(ell(x+rx*.25,y+ry*.62,rx*.95,ry*.42),dark,.75,rx*.09+3)
    for a,b,q in clumps:
        cx,cy,cr=x+rx*a,y+ry*b,rx*q
        e+=soft(ell(cx+cr*.12,cy+cr*.36,cr*.95,cr*.5),dark,.75,3)+soft(tufted(cloud(cx,cy,cr,cr*.66,6,.1,0,.3*a*9),2,11,.7),light,.8,1.3)
    s=shape(tufted(P),base,dark,(-8,-12),1.55,5,.5,e)
    for i,(a,b,q) in enumerate(clumps):
        cx,cy,cr=x+rx*a,y+ry*b,rx*q
        s+=marks(cx+cr*.3,cy+cr*.62,3,cr*.13+2.2,-.25)
        s+=marks(cx-cr*.62,cy+cr*.28,2,cr*.11+2.2,.7)
        for u,v,t in((-.2,-.12,.6),(.12,-.3,-.5),(.5,.1,.3)):s+=leaf(cx+cr*u,cy+cr*v,t,.8,dark)
    return s
def tuft(x,y,k=1):return ''.join(stroke([(x+a*k,y),(x+(a*1.5+b*.4)*k,y-5*k),(x+(a*2+b)*k,y-h*k)],1.5,'#a9ba7c') for a,b,h in((-3,-2,8),(0,0,12),(3,2,9)))
def grass(x,y,n=4,w=26):return ''.join(tuft(x-w/2+w*i/(n-1)+R.uniform(-2,2),y+R.uniform(-2,2),R.uniform(.7,1.1)) for i in range(n))
def blossom(x,y,r,c='cream',lv=True):
    s=''
    if lv:s+=leaf(x-r,y+r,2.5,.8,C['leaf2'],True)+leaf(x+r,y+r,.6,.8,C['leaf2'],True)
    for i in range(5):
        t=i*1.2566-1.57;s+=shape(ell(x+r*1.05*np.cos(t),y+r*.98*np.sin(t),r*.8,r*.76,8),C[c],w=1,amp=.12)
    return s+f'<circle cx={x} cy={y} r={r*.44:.1f} fill="#e9b777"/>'
def flower(x,y,r=4,c='cream',h=18):
    s=stroke([(x,y),(x+1.5,y+h*.5),(x,y+h)],1.6,GR)+leaf(x+.8,y+h*.7,-.5,.85,C['leaf2'],True)
    s+=leaf(x+.8,y+h*.8,3.6,.8,C['leaf2'],True)
    return s+blossom(x,y,r,c,False)
def tulip(x,y,c='pink',h=22):
    s=stroke([(x,y),(x+1,y+h*.5),(x,y+h)],1.7,GR)+leaf(x+.5,y+h*.9,-1.1,1.25,C['leaf'],True)
    return s+shape(poly([(x-5.5,y-6),(x-2.5,y-2.5),(x,y-8),(x+2.5,y-2.5),(x+5.5,y-6),(x+4.5,y+5),(x-4.5,y+5)],2),C[c],C['roof2'] if c=='pink' else C['cream2'],(-2,-2),1.2,1,.15)
def berries(pts):
    s=''
    for x,y in pts:
        s+=shape(ell(x,y,4.8,4.6,8),C['pink'],C['roof2'],(-1.5,-2),1.2,.8,.2)+f'<circle cx={x-1.4} cy={y-1.6} r=1.1 fill="#fff6ee"/>'
        s+=leaf(x+3,y+4,.6,.75,C['leaf2'],True)
    return s
def dome(x,y,rx,ry,k=5):
    k=int(R.integers(4,7));e=np.r_[0,np.cumsum(R.uniform(.7,1.3,k))];e=np.pi*1.08-e/e[-1]*np.pi*1.16;o=[];sx=R.uniform(-.08,.08)
    for a,b in zip(e[:-1],e[1:]):
        u=np.linspace(0,1,24,endpoint=False);t=a+(b-a)*u;q=.93+R.uniform(.09,.15)*np.sin(np.pi*u)**.8
        o.append(np.c_[x+rx*(q*np.cos(t)+sx*np.sin(t)),y-ry*q*np.sin(t)*(1 if k!=4 else .93)])
    o=np.vstack(o);p,q=o[-1],o[0];t=np.linspace(0,np.pi,30);c=(p+q)/2
    o=np.vstack([o,np.c_[c[0]+(p[0]-q[0])/2*np.sign(np.cos(t))*abs(np.cos(t))**.7,c[1]+ry*.24*np.sin(t)]]);return even(np.vstack([o,o[:1]]))
def bush(x,y,rx,ry,b=()):
    B=y+ry*.45;s=sh(x+5,B+ry*.42,rx*.98,ry*.24)
    s+=leafy(dome(x,B,rx,ry*1.35),x,y,rx,ry,[(-.3,-.22,.42),(.34,.06,.36)]+([(-.5,.42,.26)]))+berries([(x+rx*a,y+ry*c) for a,c in b])
    for i in range(6):q=x-rx*.85+i*rx*(1.7/5);s+=tuft(q,B+ry*.42+R.uniform(-1,3),.7)
    return s
def tree():
    s=sh(8,2,84,17)
    bark=soft(smooth([(12,-140),(30,-140),(32,-20),(14,-10)]),C['wood2'],.8,4)
    s+=shape(smooth([(-21,-140),(-20,-60),(-27,-18),(-48,3),(-14,-3),(4,6),(18,-3),(46,1),(28,-20),(21,-60),(24,-140)]),C['wood'],C['wood2'],(-9,-2),2,4,.8,bark)
    s+=stroke([(-8,-92),(-6,-66),(-9,-40)],1.4,C['wood2'])+stroke([(6,-70),(8,-48),(5,-26)],1.4,C['wood2'])
    s+=stroke([(-15,-52),(-14,-34),(-18,-18)],1.3,C['wood2'])+shape(ell(3,-98,5,7,8),C['wood2'],w=1.4,amp=.3)+soft(ell(-30,-3,14,5),C['leaf2'],.9,1.5)
    s+=leafy(cloud(0,-206,128,112,9,.085,0,.35),0,-206,128,112,[(-.36,-.36,.4),(.32,-.1,.36),(-.42,.3,.28)]+([(.12,.42,.26),(.4,-.55,.24)]))
    for x,y in((-86,-232),(-30,-262),(30,-176),(-56,-150)):s+=blossom(x,y,2.9,'cream',False)
    return s
def swing():
    s=sh(-92,4,30,6)
    for a in(-112,-74):s+=stroke([(a,-140),(a-.6,-80),(a,-26)],1.7)
    return s+shape(poly([(-122,-30),(-64,-30),(-62,-20),(-124,-20)],3),C['wood'],C['wood2'],(-2,-4),1.6,1,.4)
def stone(x,y,a,moss=False,q=.6):
    """uneven flat slab, warm grey so the cream cat stands out; no gloss"""
    k=R.integers(6,9);t=np.sort((np.arange(k)+R.uniform(-.28,.28,k))*2*np.pi/k);rr=R.uniform(.86,1.1,k)
    P=smooth(np.c_[x+a*rr*np.cos(t),y+a*q*rr*np.sin(t)]);e=soft(P*[.8,.72]+[x*.2-a*.08,y*.28-a*.1],'#f1e9db',.9,2)
    if moss:e+=soft(ell(x+a*.55,y+a*q*.7,a*.55,a*.26),C['leaf'],.95,1)
    s=sh(x+2,y+a*.5,a,a*.3)+shape(P,'#e8decd','#cdbfa9',(-3,-4.5),1.7,1.6,.4,e)
    if a>16:s+=stroke([(x-a*.45,y-a*.05),(x-a*.2,y+a*.06),(x-a*.05,y+a*.02)],1,'#c3ae95')
    return s
def fish(x,y,k,c,a=0):
    T=lambda q:[(m*k,n*abs(k)) for m,n in q]
    return at(x,y,f'<g transform="rotate({a})">'+shape(smooth(T([(15,0),(9,-7),(-2,-7),(-12,-1),(-21,-7),(-18,0),(-21,8),(-12,2),(-2,7),(9,7)])),c,w=1.5,amp=.2)+f'<circle cx={8*k} cy=-1.5 r=1.1 fill="#7a4d33"/></g>')
def lily(x,y,r):return shape(ell(x,y,r,r*.52),C['leaf'],C['leaf2'],(-3,-4),1.6,2,.4)+stroke([(x+1,y),(x+r*.4,y-r*.25),(x+r*.7,y-r*.36)],1.8,C['water'])
def pond(x,y):
    P=smooth([(-134,-6),(-108,-56),(-42,-82),(42,-80),(108,-54),(134,2),(110,56),(40,82),(-48,80),(-114,50)])
    e=soft(ell(8,26,92,40),C['water2'],.75,12)+soft(ell(-30,-52,58,8),'#e4f3ef',.9,4)+soft(ell(68,-14,28,5),'#e4f3ef',.8,3)
    s=sh(6,12,142,86)+shape(P,C['water'],C['water2'],(6,12),1.8,6,1.1,e);w='#f6fcf9'
    for a,b,c in((-92,-28,30),(-10,-48,34),(48,36,30),(-40,60,34),(-16,8,26),(70,-34,22)):s+=stroke([(a,b),(a+c/2,b-4),(a+c,b)],1.7,w)
    for r in(13,21):s+=stroke([(56+r*np.cos(t),2+r*.42*np.sin(t)) for t in np.linspace(.3,3.6,9)],1.2,w)
    from items import sunk                    # 鱼在水里面：盖一层水色，水底有影子
    s+=sunk(fish(0,0,.95,C['roof'],-14),-44,-18)+sunk(fish(0,0,-.85,C['cream'],16),54,-2)+sunk(fish(0,0,.8,C['pink'],8),4,42)
    s+=lily(-84,18,20)+lily(-58,32,13)+lily(86,-26,15)+blossom(-90,10,4.2,'pink',False)
    for i,t in enumerate(np.linspace(0,6.28,17,endpoint=False)):
        if i!=12:s+=stone(136*np.cos(t),82*np.sin(t),R.uniform(12,19),i%2==0,.66)
    return at(x,y,s)
def bed(x0,x1,y):
    s=shape(smooth([(x0,y),(x0+50,y-9),((x0+x1)/2,y-6),(x1-40,y-8),(x1,y+6),(x1-24,y+27),((x0+x1)/2,y+30),(x0+26,y+28)]),C['wood'],C['wood2'],(-5,-7),1.7,4,1)
    n=int((x1-x0-30)/23)
    for i in range(n):
        x=x0+22+i*23;k=i%3;yy=y+2+(i%2)*5
        s+=(tulip(x,yy-16,'pink',26) if k==0 else flower(x,yy-20,4.7,'cream',30) if k==1 else tulip(x,yy-13,'cream',23))+tuft(x+10,yy+13,.75)
    for i in range(int((x1-x0)/29)):s+=stone(x0+16+i*29,y+31+i%2*2,13,i%3==0,.6)
    return s
def pot(x,y,k,c):
    s=sh(2,22,20,6)+leafy(cloud(0,-20,22,18,6,.1,0,.4),0,-20,22,18,[(-.2,-.2,.5)])
    for a,b in((-9,-24),(3,-31),(10,-18))+(((-14,-14),)):s+=blossom(a,b,3,c,False)
    s+=shape(poly([(-16,-6),(16,-6),(12,22),(-12,22)],4),C['roof'],C['roof2'],(-4,-3),1.7,2,.4,soft(ell(-7,8,2.2,8),'#f9dcc8',1,1.2))+shape(poly([(-19,-11),(19,-11),(19,-2),(-19,-2)],4),C['roof'],C['roof2'],(-2,-3),1.6,1.5,.3)
    return at(x,y,s,k)
def can(x,y,k=1.25):
    s=sh(2,15,22,5)+shape(poly([(10,-2),(30,-19),(34,-15),(13,8)],2),C['water'],C['water2'],(-2,-3),1.5,1,.2)+shape(poly([(26,-22),(32,-26),(41,-15),(35,-12)],2),C['water'],w=1.5,amp=.2)
    s+=stroke([(-12,-8),(-28,-7),(-27,8),(-15,9)],3)+shape(poly([(-14,-12),(12,-12),(15,14),(-17,14)],4),C['water'],C['water2'],(-4,-3),1.7,2,.3,soft(ell(-7,0,2.4,8),'#f2faf7',1,1))+shape(ell(-1,-12,13,3.6),C['water2'],w=1.4,amp=.2)
    return at(x,y,s,k)
def yarn(x,y,r=14):
    s=sh(x+3,y+r*.85,r,4)+shape(ell(x,y,r,r*.97),C['pink'],C['roof2'],(-4,-5),1.7,2.5,.3,soft(ell(x-5,y-6,4,3),'#fbd9cd',1,1.5))
    for a in((-.75,-.2),(-.35,.2),(.05,.6)):s+=stroke([(x-r*.85,y+r*a[0]+3),(x,y+r*(a[0]+a[1])/2+4),(x+r*.8,y+r*a[1])],1.2)
    s+=stroke([(x-r*.3,y-r*.85),(x+r*.25,y-r*.1),(x+r*.4,y+r*.8)],1.2)
    return s+stroke([(x+r*.8,y+r*.55),(x+r*1.6,y+r*.95),(x+r*2.3,y+r*.6),(x+r*3,y+r*.95)],1.5,'#dc9b8a')
def litter(x,y):
    s=sh(x+2,y+17,37,7)+shape(poly([(x-34,y-12),(x+34,y-12),(x+30,y+18),(x-30,y+18)],9),C['roof'],C['roof2'],(-4,-7),1.8,2,.6)
    return s+shape(ell(x,y-11,32,9.5),C['cream2'],'#e5cba8',(3,4),1.6,2,.5)+''.join(f'<circle cx={x+a} cy={y-11+b} r=1 fill="{C["wood"]}"/>' for a,b in((-15,1),(-6,4),(4,0),(13,3),(20,-1)))
def bowl(x,y,k=1):
    T=lambda q:[(x+a*k,y+b*k) for a,b in q]
    return shape(smooth(T([(-15,-5),(-18,8),(0,11),(18,8),(15,-5),(0,-8)])),C['roof'],C['roof2'],(-3*k,-2*k),1.6,1.5,.3)+shape(ell(x,y-5*k,14.5*k,4.8*k),C['wood2'],w=1.5,amp=.2)
def crate(x,y,k,what):
    s=sh(3,24,46,8)
    for a,b,c in((-26,-13,'leaf'),(-9,-18,'pink'),(9,-15,'leaf'),(26,-13,'pink')) if what else ():s+=shape(ell(a,b,12,11),C[c],C['leaf2'] if c=='leaf' else C['roof2'],(-3,-3),1.6,2,.4,soft(ell(a-4,b-4,3,2),'#fff6ee',.8,1))
    s+=shape(poly([(-42,-10),(42,-10),(40,24),(-40,24)],4),C['wood'],C['wood2'],(-5,-6),1.8,3,.6)+stroke([(-40,7),(0,8),(40,7)],1.5)
    for a,b,c in((-30,-2,20),(6,-1,18),(-24,16,16),(12,15,20)):s+=stroke([(a,b),(a+c/2,b+1.5),(a+c,b)],1,GRAIN)
    for a in(-36,36):s+=f'<circle cx={a} cy=-2 r=1.3 fill="{C["line"]}"/><circle cx={a} cy=15 r=1.3 fill="{C["line"]}"/>'
    return at(x,y,s,k)
def posts(x,y):
    s=sh(-128,3,12,4)+sh(128,3,12,4)
    for a in(-128,128):s+=shape(poly([(a-5,-150),(a+5,-150),(a+5,2),(a-5,2)],3),C['wood'],C['wood2'],(-3,0),1.7,2,.6)
    s+=stroke([(-126,-140),(-60,-131),(0,-128),(60,-131),(126,-140)],1.6)
    s+=sh(-66,2,34,5)+sh(20,2,40,5)
    s+=shape(smooth([(-98,-134),(-66,-131),(-36,-130),(-34,-90),(-37,-52),(-66,-48),(-96,-54),(-99,-94)]),C['cream'],C['cream2'],(-7,-8),1.8,4,.8)
    s+=shape(smooth([(-12,-128),(22,-128),(60,-131),(62,-96),(58,-66),(24,-60),(-12,-64),(-14,-96)]),C['water'],C['water2'],(-7,-8),1.8,4,.8)
    for a in(74,96):s+=shape(smooth([(a,-133),(a+12,-134),(a+12,-112),(a+19,-104),(a+14,-97),(a+2,-101)]),C['pink'],C['roof2'],(-3,-3),1.5,1,.3)
    return at(x,y,s)
def clothesline(x,y):
    k=posts(0,0);s=k
    a=k.rfind('<clipPath',0,k.rfind('<clipPath'))
    s=k[:a]+f'<g transform="translate(24 -40) scale(.72)">'+k[a:]+'</g>'
    for a,b,h in((-84,-120,40),(-52,-118,48),(6,-112,30),(42,-112,30)):s+=stroke([(a,b),(a+2,b+h/2),(a-1,b+h)],1.1,'#d9b896' if a<-20 else '#9cc3c0')
    for a in(-90,-44,-6,54):s+=shape(poly([(a-2,-138),(a+2,-138),(a+2,-124),(a-2,-124)],1),C['wood'],w=1,amp=.1)
    for a in(-128,128):s+=stroke([(a,-130),(a+1,-80),(a,-20)],1,GRAIN)
    return at(x,y,s)
def cab(x,y):
    s=sh(x+2,y+11,19,6)+shape(tufted(cloud(x,y,19,14,6,.12,0,R.uniform(0,2)),1.5,8,.6),C['leaf'],C['leaf2'],(-4,-5),1.6,2,.3)+shape(ell(x,y-2,10,8,8),LIGHT,C['leaf'],(-2,-3),1.3,1.5,.3)
    return s+stroke([(x-13,y-2),(x-9,y+5),(x-3,y+8)],1.1,GR)+stroke([(x+13,y-3),(x+10,y+4),(x+4,y+8)],1.1,GR)
def carrot(x,y):
    s=shape(ell(x,y+2,6,5,8),'#efb98e','#dfa074',(-2,-2),1.4,1,.2)
    for a,h in((-8,15),(0,20),(8,15)):s+=leaf(x,y,-np.pi/2+a*.07,h/9,C['leaf'],True)
    return s
def veg(x,y):
    s=shape(poly([(-112,-62),(110,-68),(126,58),(-122,64)],20),C['wood'],C['wood2'],(-6,-8),1.9,5,1.4)
    for a in(-20,24):s+=stroke([(-112,a+3),(0,a),(114,a-3)],1.5,C['wood2'])
    for a,b in((-90,-26),(-20,-24),(70,-28),(-60,18),(40,16),(100,20),(-96,50),(10,52)):s+=f'<ellipse cx={a} cy={b} rx=3 ry=1.6 fill="{C["wood2"]}"/>'
    for i in range(4):s+=carrot(-84+i*54,-40-i)
    for i in range(4):s+=cab(-84+i*56,0-i)
    for i in range(4):s+=carrot(-88+i*58,40-i)
    return at(x,y,s)
def deck(x,y,w=250):
    s=f'<rect class=s x={-w/2-6} y=-8 width={w+12} height=110 fill="#c5cf95" opacity=.8 style="filter:blur(4px)"/>'
    s+=shape(poly([(-w/2,0),(w/2,0),(w/2+10,110),(-w/2-10,110)],6),C['wood'],C['wood2'],(0,-8),1.9,4)
    for b in(20,42,64):s+=stroke([(-w/2+3,b),(0,b+1),(w/2-3,b)],1.5)
    for a,b,c in((-100,10,34),(20,9,40),(-40,31,36),(70,32,30),(-90,52,30)):s+=stroke([(a,b),(a+c/2,b+1.8),(a+c,b)],1,GRAIN)
    for a in(-w/2+9,w/2-9):
        for b in(10,31):s+=f'<circle cx={a} cy={b} r=1.4 fill="{C["line"]}"/>'
    return at(x,y,s+shape(poly([(-46,14),(46,14),(54,110),(-54,110)],10),C['pink'],C['roof2'],(-3,-4),1.6,3,.7)+stroke([(-36,23),(0,24),(36,23)],1.5,C['cream']))
def fence(x0,x1,y,h=66,gap=31):
    s=f'<rect class=s x={x0} y={y-5} width={x1-x0} height=13 fill="#c5cf95" opacity=.75 style="filter:blur(3px)"/>'
    for r in(.74,.3):s+=shape(poly([(x0,y-h*r-4.5),(x1,y-h*r-4.5),(x1,y-h*r+4.5),(x0,y-h*r+4.5)],2),C['wood'],C['wood2'],(0,-4),1.4,1.5,.8)
    x=x0+4;i=0
    while x<x1:
        t=y-h+R.uniform(-3,3);b=y+R.uniform(-1,2);w=20
        s+=shape(poly([(x,t+9),(x+w/2,t-2),(x+w,t+9),(x+w,b),(x,b)],3.5),C['cream'],C['cream2'],(-5,-5),1.6,2.5,.6)
        s+=stroke([(x+6,t+20),(x+7,t+32),(x+6,t+43)],1.05,'#e3c3a0')
        s+=stroke([(x+13,t+30),(x+12.4,t+41),(x+13.4,t+54)],1.05,'#e3c3a0')
        for q in(.74,.3):
            s+=f'<circle cx={x+w/2} cy={y-h*q:.1f} r=1.4 fill="{C["line"]}"/>'
        if i%4==2:s+=f'<ellipse cx={x+11} cy={t+24} rx=2.6 ry=3.4 fill="none" stroke="#e3c3a0" stroke-width=1.1 />'
        x+=gap;i+=1
    return s
def fallen(x,y,a,c):return f'<ellipse class=s cx={x+5} cy={y+4} rx=7 ry=2.4 fill="#c5cf95" opacity=.8 />'+leaf(x,y,a,1.15,c,True)
def reeds():
    s=''
    for a,h in((-8,54),(3,70),(14,46)):s+=stroke([(a,0),(a+1,-h*.5),(a+4,-h)],2.2,GR)+shape(ell(a+4,-h,4.2,10,8),C['wood'],C['wood2'],(-2,-2),1.4,1,.2)
    return s+leaf(-2,2,-1.9,3.2,C['leaf'],True)+leaf(10,2,-1.1,2.8,C['leaf'],True)
def sign():
    s=sh(1,0,12,3)+shape(poly([(-3,-34),(3,-34),(3,1),(-3,1)],2),C['wood'],w=1.4,amp=.3)+shape(poly([(-25,-54),(25,-56),(26,-32),(-24,-30)],4),C['cream'],C['cream2'],(-3,-4),1.6,2,.4)
    return s+shape(smooth([(-8,-46),(9,-47),(0,-35)]),'#efb98e',w=1.2,amp=.2)+leaf(0,-47,-1.9,.8,C['leaf'],True)+leaf(1,-47,-1.1,.8,C['leaf'],True)
def bushy(rx,ry,b=()):return bush(0,-ry*.74,rx,ry,b)
def bush_back(rx,ry):
    """darker leaves behind the cat: it sits IN the bush, not behind a cardboard bush"""
    return leafy(dome(rx*.06,-ry*.62,rx*.82,ry*1.24),rx*.06,-ry*.8,rx*.8,ry*.95,[(.1,-.75,.3)],C['leaf2'],'#a0b476','#c3d195')
# --- the row at the back: six kinds of tree, all a little greyer than the garden bushes
B1,B2,B3='#bccb93','#a7ba7c','#cbd8a2'
def trunk(w,h):return shape(smooth([(-w*.8,-h),(-w,-h*.4),(-w*1.5,1),(0,3),(w*1.5,1),(w,-h*.4),(w*.8,-h)]),C['wood'],C['wood2'],(-3,0),1.4,2,.4)
def t_round():return trunk(8,60)+leafy(cloud(0,-98,60,56,7,.09,0,.3),0,-98,60,56,[(-.3,-.35,.42),(.34,.05,.34)],B1,B2,B3)
def t_oval():return trunk(6,40)+leafy(cloud(0,-104,35,80,8,.07,0,.2),0,-104,35,80,[(-.2,-.5,.55),(.2,.1,.5)],B2,'#98ad6f','#bccb93')
def t_cone():
    s=trunk(6,30)
    for y,rx,h in((-22,47,58),(-58,38,54),(-94,27,52)):
        P=smooth([(0,y-h),(rx*.45,y-h*.42),(rx,y-3),(rx*.55,y+6),(0,y+3),(-rx*.55,y+6),(-rx,y-3),(-rx*.45,y-h*.42)])
        s+=shape(tufted(P,1.6,12,.5),'#a9bf8b','#94ab77',(-6,-7),1.5,4,.5)+marks(-rx*.2,y-h*.3,3,4.5)+marks(rx*.35,y-8,2,4)
    return s
def t_pop():
    """small round crown on a long trunk"""
    return trunk(4.5,82)+leafy(cloud(0,-112,40,38,6,.09,0,.8),0,-112,40,38,[(-.2,-.3,.5)],B3,B1,'#dde6b8')
def t_twin():
    s=trunk(7,70)+stroke([(2,-34),(14,-54),(24,-70)],5,C['wood2'])
    return s+leafy(cloud(28,-84,40,34,6,.1,0,.5),28,-84,40,34,[(.1,-.2,.45)],B2,'#98ad6f',B1)+leafy(cloud(-18,-104,48,42,6,.1,0,.1),-18,-104,48,42,[(-.2,-.25,.46)],B1,B2,B3)
def t_low(rx,ry,k):return leafy(dome(0,-ry*.2,rx,ry),0,-ry*.5,rx,ry*.6,[(-.35,-.2,.42),(.35,.05,.3)],*((B2,'#98ad6f',B1) if k else (B1,B2,B3)))
def t_flower():
    s=trunk(6,58)+leafy(cloud(0,-92,46,42,7,.1,0,.6),0,-92,46,42,[(-.25,-.3,.45),(.3,.1,.35)],'#ecc9bb','#dfb3a3','#f6ddd2')
    return s
def laundry():return shape(cloud(2,-44,31,13,5,.1),C['cream'],C['cream2'],(-4,-5),1.6,2,.4)+shape(cloud(-16,-47,15,10,4,.1),C['water'],C['water2'],(-3,-3),1.5,2,.3)
def crate_back():return shape(poly([(-40,-41),(40,-41),(41,-22),(-41,-22)],3),C['wood2'],'#b98a66',(0,5),1.6,3,.4)
def food():return bowl(0,-9,1.05)+''.join(f'<circle cx={a*1.05} cy={-9+b*1.05} r=1.9 fill="#b98258" stroke="#a06d48" stroke-width=.6 />' for a,b in((-9,-5.5),(-4.5,-7),(0,-5),(4.5,-7),(9,-5.5),(2.5,-3.4),(-6.5,-3.6)))
def ground():
    s=f'<rect x=-20 y=-20 width={W+40} height={H+40} fill="{C["lawn"]}"/>'
    s+=soft(wob(smooth([(-60,-40),(1460,-40),(1460,128),(1100,120),(760,132),(400,119),(-60,130)]),5,120),'#d3deaa',.9,9)
    for x,y,a,b,c in((330,440,130,40,0),(620,520,150,40,0),(840,380,130,34,0),(1000,560,150,40,0),(1320,400,90,34,0),(120,600,120,30,0),(480,390,110,26,1),(720,360,110,24,1),(900,490,110,26,1),(380,570,110,26,1),(1180,600,110,22,1)):s+=soft(wob(ell(x,y,a,b),6,160),'#eff0cf' if c else C['lawn2'],.75,7)
    return s
F={'fixed':True}

# ---- 中央的大树：从小树枝长到老树，每个阶段一张图。数字和升级的叶子由 yard_tree.gd 画上去，这里只刻猫头 ----
DK='#a8734f'
def cathead(x,y,r):
    P=[(-.98,.1),(-.93,-.45),(-.86,-1.12),(-.38,-.78),(0,-.83),(.38,-.78),(.86,-1.12),(.93,-.45),(.98,.1),(.62,.68),(0,.86),(-.62,.68)]
    return smooth([(x+a*r,y+b*r) for a,b in P])
def carve(x,y,r):
    P=cathead(x,y,r);return line(P+[.9,1.2],2.2,col='#efcba6')+f'<polygon points="{f(P)}" fill="#c9966f" opacity=.55 />'+line(P,2.4,col=DK)
def plaque(x):
    s=sh(1,1,11,3)+shape(poly([(-2.6,-26),(2.6,-26),(2.6,1),(-2.6,1)],1.5),C['wood'],C['wood2'],(-1.5,0),1.4,1,.2)
    return at(x,13,s+shape(cathead(0,-36,17),'#e8c39d',C['wood2'],(-3,-3),1.7,2,.3))
def sapling(h,w,boughs,leaves):
    s=sh(3,2,16+w,5)+shape(ell(0,1,11+w,5),'#d9b48f',C['wood2'],(-2,-2),1.4,1.5,.4)
    s+=shape(smooth([(-w,0),(-w*.8,-h*.45),(-w*.3,-h),(w*.45,-h),(w*.75,-h*.45),(w,0)]),C['wood'],C['wood2'],(-1.6,0),1.6,1,.3)
    for q in boughs:s+=stroke(q,3,C['line'])
    for x,y,a,k in leaves:s+=leaf(x,y,a,k,C['leaf'],True)
    return s+tuft(-10-w,4,.7)+tuft(9+w,5,.8)+plaque(43)
def trunk_(w,h,root,top=.86):
    P=smooth([(-w*top,-h),(-w*.93,-h*.55),(-w,-h*.22),(-w*1.12,-16),(-w-root,2),(-w*.62,-1),(-w*.25,5),(w*.2,0),(w*.55,6),(w+root,1),(w*1.12,-18),(w,-h*.22),(w*.93,-h*.55),(w*top,-h)])
    b=soft(smooth([(w*.45,-h),(w*1.1,-h),(w*1.2,-14),(w*.62,-8)]),C['wood2'],.75,3+w*.06)
    s=sh(8,4,w*1.32+root,8+w*.12)+shape(P,C['wood'],C['wood2'],(-6-w*.18,-3),2.1,4+w*.04,.8,b)
    for i in range(int(w/6)):                       # 树皮的纹，越老越多越深
        x=R.uniform(-.82,.8)*w;y=-R.uniform(8,h*.9);l=R.uniform(14,20+w*.5)
        if abs(x)<w*.62 and -132<y-l/2<-38:continue        # 不划到刻字
        s+=stroke([(x,y),(x+R.uniform(1,4),y-l/2),(x-R.uniform(0,3),y-l)],R.uniform(1.3,1.5+w*.012),C['wood2'] if i%3 else '#bd8a66')
    return s
def crown(y,rx,ry,bl):
    return leafy(cloud(0,y,rx,ry,9,.085,0,.35),0,y,rx,ry,[(-.36,-.36,.42),(.34,-.12,.38),(-.4,.32,.28),(.12,.45,.26)])+''.join(blossom(a*rx,y+b*ry,2.9,'cream',False) for a,b in bl)
BL=((-.63,-.26),(.28,-.54),(.59,.17),(-.37,.5))
def moss(P):return shape(tufted(smooth(P),1.6,9,.7),C['leaf'],C['leaf2'],(-3,-4),1.4,2,.4)
def hollow(k=1):
    P=smooth([(28,-206),(42,-190),(44,-168),(30,-152),(14,-160),(10,-184),(16,-200)])
    return at(0,0,shape(P,'#b98a66','#8f6245',(4,6),3,4,.4)+stroke([(4,-198),(2,-172),(12,-148)],1.5,C['wood2'])+stroke([(50,-200),(53,-172),(44,-146)],1.5,C['wood2']),k)
def feet_moss(w,n):
    s=moss([(-w-26,3),(-w-9,-12),(-w+6,-20),(-w+18,-9),(-w+30,-13),(-w+34,2),(-w+4,5)])
    return s+(moss([(w-20,4),(w-8,-9),(w+6,-13),(w+26,1),(w+4,6)]) if n>1 else '')
def side_moss(w):return moss([(-w+9,-168),(-w+18,-176),(-w+32,-170),(-w+36,-158),(-w+28,-150),(-w+21,-138),(-w+12,-146)])
def shroom(x,y,k,c='pink'):
    s=shape(poly([(-2.6,-9),(2.6,-9),(3.2,1),(-3.2,1)],1.5),C['cream'],C['cream2'],(-1.5,0),1.3,1,.2)
    s+=shape(smooth([(-10,-8),(-7,-15),(0,-18),(7,-15),(10,-8),(0,-6)]),C[c],C['roof2'],(-2,-3),1.5,1.5,.3)
    for a,b in((-4,-12),(2,-14),(5,-10)):s+=f'<circle cx={a} cy={b} r=1.2 fill="#fff6ee"/>'
    return at(x,y,s,k)
def big(w,root,r,extra='',top=300):return trunk_(w,top,root)+extra+carve(-w*.05,-92+(26-r)*.6 if w>25 else -52,r)
# 几级开始用: (怎么画, 树干半宽, 刻字 x,y,r, 到下一张之前再长大多少)
TREE={
 1:(lambda:sapling(62,3.4,[[(0,-26),(10,-35),(17,-45)],[(-1,-38),(-9,-46),(-13,-55)]],[(0,-62,1.9,1.5),(1,-61,.75,1.5),(17,-45,.55,1.4),(-13,-55,2.3,1.4),(11,-36,-.3,1.1)]),4,(43,-23,17),1.18),
 3:(lambda:sapling(88,4.4,[[(0,-36),(12,-47),(20,-60)],[(-1,-50),(-12,-60),(-18,-72)],[(1,-66),(9,-74),(12,-84)]],[(0,-88,1.9,1.6),(1,-87,.8,1.6),(20,-60,.6,1.5),(20,-59,-.4,1.3),(-18,-72,2.4,1.5),(-17,-70,3.3,1.3),(12,-84,.4,1.4),(-9,-57,1.6,1.2),(11,-46,-.2,1.2)]),5,(43,-23,17),1.12),
 5:(lambda:sapling(112,6,[[(0,-48),(12,-58),(19,-70)],[(-1,-56),(-12,-66),(-17,-76)]],[])+crown(-104,42,34,()),7,(43,-23,17),1.18),
 7:(lambda:sapling(134,9,[],[])+crown(-132,60,48,BL[:2]),10,(43,-23,17),1.18),
 10:(lambda:trunk_(23,130,17,.9)+crown(-158,92,70,BL)+carve(0,-52,16),23,(0,-52,16),1.2),
 14:(lambda:trunk_(33,170,20,.88)+crown(-212,120,82,BL)+carve(-1,-70,20),33,(-1,-70,20),1.12),
 17:(lambda:trunk_(41,230,22,.86)+crown(-272,140,84,BL)+carve(-2,-86,23),41,(-2,-86,23),1.1),
 20:(lambda:trunk_(50,300,24,.84)+carve(-2,-92,26),50,(-2,-92,26),1.16),
 30:(lambda:trunk_(62,300,27,.85)+feet_moss(62,1)+carve(-3,-92,30),62,(-3,-92,30),1.1),
 40:(lambda:trunk_(71,300,29,.86)+hollow()+feet_moss(71,1)+carve(-4,-92,32),71,(-4,-92,32),1.07),
 50:(lambda:trunk_(78,300,30,.86)+hollow()+feet_moss(78,2)+side_moss(78)+carve(-4,-92,34),78,(-4,-92,34),1),
 100:(lambda:trunk_(78,300,30,.86)+hollow()+feet_moss(78,2)+side_moss(78)+shroom(-52,-4,1.15)+shroom(-36,1,.8,'cream')+shroom(66,-1,.95)+carve(-4,-92,34),78,(-4,-92,34),1),
}
def chest():return at(0,0,shape(poly([(-37,-44),(37,-44),(42,-29),(-42,-29)],3),'#e8c39d',C['wood'],(-3,-3),1.6,2,.4)+stroke([(-36,-36),(0,-35),(38,-36)],1,GRAIN),.88)+crate(0,-21,.88,False)
def trowel():
    s=sh(2,1,10,3)+shape(smooth([(-6,-15),(6,-15),(7,-5),(3,2),(-3,2),(-7,-5)]),'#d5dbd3','#aab5ad',(-2,-2),1.5,1,.2)+stroke([(0,-14),(0,-22)],3.2,'#9aa69e')
    return s+shape(poly([(-3.4,-40),(3.4,-40),(2.8,-21),(-2.8,-21)],3),'#e9b777','#cf9550',(-1.5,0),1.5,1,.2)+shape(ell(0,2,11,3.6),'#d9b48f',C['wood2'],(-2,-1),1.3,1,.3)
def hide(x,y,shows):return {'x':x,'y':y,'shows':shows}
# 名字: (怎么画, 后片, 资料)。资料：layer ground/stand；block=[半宽,深] 脚底挡路的范围（庭院点）；hide=猫坐进去的位置（离脚底线多远）
S={
 'bush1':(lambda:bushy(62,50,((-.5,.35),(-.02,.5),(.45,-.25),(.1,-.5))),lambda:bush_back(62,50),dict(block=[76,30],hide=hide(0,-34,'ears'))),
 'bush2':(lambda:bushy(58,48),lambda:bush_back(58,48),dict(block=[72,30],hide=hide(0,-32,'ears'))),
 'bush3':(lambda:bushy(58,46,((-.4,.3),(.3,.1))),lambda:bush_back(58,46),dict(block=[72,30],hide=hide(0,-32,'ears'))),
 'bush4':(lambda:bushy(62,48,((-.5,.35),(.4,-.2),(.05,.45))),lambda:bush_back(62,48),dict(block=[76,30],hide=hide(0,-32,'ears'))),
 'bush5':(lambda:bushy(56,44),lambda:bush_back(56,44),dict(block=[70,28],hide=hide(0,-30,'ears'))),
 'tree':(lambda:at(0,0,tree(),1.12),None,dict(F,block=[48,16],hide=hide(0,-24,'tail'))),
 'swing':(lambda:at(103,0,swing(),1.12),None,dict(F,sway=1.2,pivot=-220)),
 'pond':(lambda:pond(0,0),None,dict(F,layer='ground',block=[205,122,122],water=[190,116])),
 'reeds':(reeds,None,F),
 'clothesline':(lambda:clothesline(0,0),None,{}),
 'laundry':(lambda:crate(0,-24,1,0),lambda:crate_back()+laundry(),dict(block=[60,13],hide=hide(0,-16,'half'))),
 'fruit':(lambda:crate(0,-24,1,1),None,dict(block=[52,22],hide=hide(0,-24,'half'))),
 'flowerbed':(lambda:bed(-95,95,-34),None,dict(block=[136,56])),
 'pot_cream':(lambda:pot(0,-22,1,'cream'),None,dict(block=[28,12])),
 'pot_pink':(lambda:pot(0,-22,1,'pink'),None,dict(block=[28,12])),
 'can':(lambda:can(0,-14,1),None,dict(block=[36,12])),
 'veg':(lambda:veg(0,-60),None,dict(layer='ground',block=[166,182])),
 'sign':(sign,None,dict(block=[8,6])),
 'litter':(lambda:litter(0,-18),None,dict(block=[52,24],keep=True)),
 'food':(food,None,dict(block=[28,12],keep=True)),
 'yarn':(lambda:yarn(0,-14),None,dict(block=[22,12])),
 'deck':(lambda:deck(0,0),None,dict(F,layer='ground')),
 'fence':(lambda:fence(-10,W+10,0,72),None,dict(F,layer='ground')),
 'stone1':(lambda:stone(0,0,26,True,.54),None,dict(layer='ground')),
 'stone2':(lambda:stone(0,0,23,False,.54),None,dict(layer='ground')),
 'stone3':(lambda:stone(0,0,20,True,.54),None,dict(layer='ground')),
 'tuft1':(lambda:tuft(0,0,1.15),None,dict(layer='ground')),
 'tuft2':(lambda:tuft(0,0,1),None,dict(layer='ground')),
 'grass3':(lambda:grass(0,0,3,27),None,dict(layer='ground')),
 'grass4':(lambda:grass(0,0,4,36),None,dict(layer='ground')),
 'grass5':(lambda:grass(0,0,5,45),None,dict(layer='ground')),
 'daisy_cream':(lambda:flower(0,-15,4,'cream',15),None,dict(layer='ground')),
 'daisy_pink':(lambda:flower(0,-15,4,'pink',15),None,dict(layer='ground')),
 'leaf_green':(lambda:fallen(0,0,.5,C['leaf']),None,dict(layer='ground')),
 'leaf_gold':(lambda:fallen(0,0,-.4,'#ecd9a0'),None,dict(layer='ground')),
 'back_round':(t_round,None,dict(F,layer='back')),'back_oval':(t_oval,None,dict(F,layer='back')),'back_cone':(t_cone,None,dict(F,layer='back')),
 'back_pop':(t_pop,None,dict(F,layer='back')),'back_twin':(t_twin,None,dict(F,layer='back')),'back_flower':(t_flower,None,dict(F,layer='back')),
 'back_low1':(lambda:t_low(66,50,0),None,dict(F,layer='back')),'back_low2':(lambda:t_low(52,40,1),None,dict(F,layer='back')),'back_low3':(lambda:t_low(80,44,1),None,dict(F,layer='back')),
}
S.update({f'tree{l}':(q[0],None,dict(F,stage=l,half=round(q[1]*K,1),carve=[round(v*K,1) for v in q[2]],to=q[3])) for l,q in TREE.items()})
S.update({'chest':(chest,None,dict(block=[52,22])),'trowel':(trowel,None,dict(block=[12,8]))})
SVG='<svg width=0 height=0 style=position:absolute><filter id=b x=-5% y=-5% width=110% height=110%><feTurbulence type=fractalNoise baseFrequency=.28 numOctaves=2 seed=9 /><feDisplacementMap in=SourceGraphic scale=1.05 /></filter></svg>'
def seed(name):
    global R;R=np.random.default_rng(zlib.crc32(name.encode())%9973)
def main():
    os.makedirs(OUT,exist_ok=True);tmp=os.path.join('/tmp','yard_art');os.makedirs(tmp,exist_ok=True)
    names=[a for a in sys.argv[1:] if a in S] or list(S);jobs=[]
    def page(id,body,w,h,ox,oy,k,css):
        open(f'{tmp}/{id}.html','w').write(f'<!doctype html><meta charset=utf8><style>body{{margin:0}}.l{{filter:url(#b)}}{css}</style>{SVG}<svg width={w} height={h} viewBox="{-ox} {-oy} {w/K} {h/K}">{body}</svg>');jobs.append([id,w,h,k])
    for m in names:
        w,h,ox,oy=(2020,220,10,100) if m=='fence' else (640,720,228,400)
        if m=='fence':ox=0
        seed(m);body=S[m][0]();page(m,body,w,h,ox,oy,PX,'.s{display:none}')
        if 'class=s' in body:page(m+'_s',body,w,h,ox,oy,PX,'svg *:not(.s):not(g){display:none}')
        if S[m][1]:seed(m+'_b');page(m+'_b',S[m][1](),w,h,ox,oy,PX,'')
    if not sys.argv[1:]:seed('ground');page('ground',ground(),1960,932,0,0,1,'')
    json.dump(jobs,open(f'{tmp}/jobs.json','w'));subprocess.run(['node',os.path.join(os.path.dirname(os.path.abspath(__file__)),'shot.js'),tmp],check=True)
    kf=f'{OUT}/kinds.json';kinds=json.load(open(kf)) if os.path.exists(kf) else {}
    def crop(id,ox,oy):
        im=Image.open(f'{tmp}/{id}.png').convert('RGBA');b=im.getchannel('A').point(lambda v:255 if v>2 else 0).getbbox();b=(b[0]-2,b[1]-2,b[2]+2,b[3]+2)
        im.crop(b).save(f'{OUT}/{id}.png');return [round(b[0]/PX-ox*K,2),round(b[1]/PX-oy*K,2)]
    for m in names:
        ox,oy=(0,100) if m=='fence' else (228,400);k={'layer':'stand',**S[m][2],'at':crop(m,ox,oy)}
        for x in('_s','_b'):
            if os.path.exists(f'{tmp}/{m}{x}.png') and any(j[0]==m+x for j in jobs):k['at'+x]=crop(m+x,ox,oy)
        kinds[m]=k
    json.dump(kinds,open(kf,'w'),ensure_ascii=False,indent=1)
    if not sys.argv[1:]:Image.open(f'{tmp}/ground.png').convert('RGB').save(f'{OUT}/ground.png')
if __name__=='__main__':main()
