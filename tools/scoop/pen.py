# 跟庭院同一支笔：浅棕软线、平涂、淡阴影（函式来自庭院草图的 draw.py / detail.py / pano.py）。只负责画法，不画东西。
import numpy as np
R=np.random.default_rng(7);L=2;n=0
C=dict(lawn='#e6e9c0',lawn2='#dae1ae',leaf='#c6d49c',leaf2='#b2c487',cream='#fdf0df',cream2='#f3dcc3',
 roof='#f0c3a6',roof2='#e4ac8c',water='#c9e3df',water2='#b0d3d0',wood='#dcb08a',wood2='#cb9a74',line='#c8936a',pink='#f3beb1')
LIGHT='#d8e2ae';DEEP='#9db473';GR='#a9ba7c'
def seed(k):
    global R;R=np.random.default_rng(k)
soft=lambda P,c,o=1,b=3:f'<polygon points="{f(P)}" fill="{c}" opacity="{o}" style="filter:blur({b}px)"/>'
def at(x,y,s,k=1,r=0):return f'<g transform="translate({x} {y}) rotate({r}) scale({k})">{s}</g>'
def f(p):return ' '.join(f'{a:.1f},{b:.1f}' for a,b in p)
def smooth(P,closed=True,step=1.5):
    """Catmull-Rom through the points, even spacing"""
    P=np.array(P,float);Q=np.vstack([P[-1],P,P[:2]]) if closed else np.vstack([2*P[0]-P[1],P,2*P[-1]-P[-2]])
    o=[]
    for i in range(1,len(Q)-2):
        a,b,c,d=Q[i-1:i+3];t=np.linspace(0,1,40,endpoint=False)[:,None]
        o.append(.5*(2*b+(c-a)*t+(2*a-5*b+4*c-d)*t*t+(3*b-a-3*c+d)*t**3))
    o=np.vstack(o+[P[:1] if closed else P[-1:]]);return even(o,step)
def even(o,step=1.5):
    s=np.r_[0,np.cumsum(np.hypot(*np.diff(o,axis=0).T))];k=np.linspace(0,s[-1],max(8,int(s[-1]/step)))
    return np.c_[np.interp(k,s,o[:,0]),np.interp(k,s,o[:,1])]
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
def sh(x,y,rx,ry):return f'<ellipse cx={x} cy={y} rx={rx} ry={ry} fill="#c5cf95" opacity=.75 style="filter:blur(2.5px)"/>'
def tuft(x,y,k=1):return ''.join(stroke([(x+a*k,y),(x+(a*1.5+b*.4)*k,y-5*k),(x+(a*2+b)*k,y-h*k)],1.5,'#a9ba7c') for a,b,h in((-3,-2,8),(0,0,12),(3,2,9)))
def dome(x,y,rx,ry,k=5):
    k=int(R.integers(4,7));e=np.r_[0,np.cumsum(R.uniform(.7,1.3,k))];e=np.pi*1.08-e/e[-1]*np.pi*1.16;o=[];sx=R.uniform(-.08,.08)
    for a,b in zip(e[:-1],e[1:]):
        u=np.linspace(0,1,24,endpoint=False);t=a+(b-a)*u;q=.93+R.uniform(.09,.15)*np.sin(np.pi*u)**.8
        o.append(np.c_[x+rx*(q*np.cos(t)+sx*np.sin(t)),y-ry*q*np.sin(t)*(1 if k!=4 else .93)])
    o=np.vstack(o);p,q=o[-1],o[0];t=np.linspace(0,np.pi,30);c=(p+q)/2
    o=np.vstack([o,np.c_[c[0]+(p[0]-q[0])/2*np.sign(np.cos(t))*abs(np.cos(t))**.7,c[1]+ry*.24*np.sin(t)]]);return even(np.vstack([o,o[:1]]))
def tufted(P,amp=1.6,lam=15,cover=.45):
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
    base=base or C['leaf'];dark=dark or C['leaf2'];light=light or LIGHT
    e=soft(ell(x+rx*.25,y+ry*.62,rx*.95,ry*.42),dark,.75,rx*.09+3)
    for a,b,q in clumps:
        cx,cy,cr=x+rx*a,y+ry*b,rx*q
        e+=soft(ell(cx+cr*.12,cy+cr*.36,cr*.95,cr*.5),dark,.75,3)+soft(tufted(cloud(cx,cy,cr,cr*.66,6,.1,0,.3*a*9),2,11,.7),light,.8,1.3)
    s=shape(tufted(P,1.9,15,.55),base,dark,(-8,-12),1.9,5,.5,e)
    for i,(a,b,q) in enumerate(clumps):
        cx,cy,cr=x+rx*a,y+ry*b,rx*q
        s+=marks(cx+cr*.3,cy+cr*.62,3,cr*.13+2.2,-.25)
        if L==2:
            s+=marks(cx-cr*.62,cy+cr*.28,2,cr*.11+2.2,.7)
            for u,v,t in((-.2,-.12,.6),(.12,-.3,-.5),(.5,.1,.3)):s+=leaf(cx+cr*u,cy+cr*v,t,.8,dark)
        else:s+=leaf(cx-cr*.15,cy,.5,.8,dark)
    return s
def blossom(x,y,r,c='cream',lv=True):
    s=''
    if lv:s+=leaf(x-r,y+r,2.5,.8,C['leaf2'],True)+leaf(x+r,y+r,.6,.8,C['leaf2'],True)
    for i in range(5):
        t=i*1.2566-1.57;s+=shape(ell(x+r*1.05*np.cos(t),y+r*.98*np.sin(t),r*.8,r*.76,8),C[c],w=1,amp=.12)
    return s+f'<circle cx={x} cy={y} r={r*.44:.1f} fill="#e9b777"/>'
def flower3(x,y,r=4,c='cream',h=18):
    s=stroke([(x,y),(x+1.5,y+h*.5),(x,y+h)],1.6,GR)+leaf(x+.8,y+h*.7,-.5,.85,C['leaf2'],True)
    if L==2:s+=leaf(x+.8,y+h*.8,3.6,.8,C['leaf2'],True)
    return s+blossom(x,y,r,c,False)
def tulip(x,y,c='pink',h=22):
    s=stroke([(x,y),(x+1,y+h*.5),(x,y+h)],1.7,GR)+leaf(x+.5,y+h*.9,-1.1,1.25,C['leaf'],True)
    return s+shape(poly([(x-5.5,y-6),(x-2.5,y-2.5),(x,y-8),(x+2.5,y-2.5),(x+5.5,y-6),(x+4.5,y+5),(x-4.5,y+5)],2),C[c],C['roof2'] if c=='pink' else C['cream2'],(-2,-2),1.2,1,.15)
def fence3(x0,x1,y,h=66,gap=31):
    s=f'<rect x={x0} y={y-5} width={x1-x0} height=13 fill="#c5cf95" opacity=.75 style="filter:blur(3px)"/>'
    for r in(.74,.3):s+=shape(poly([(x0,y-h*r-4.5),(x1,y-h*r-4.5),(x1,y-h*r+4.5),(x0,y-h*r+4.5)],2),C['wood'],C['wood2'],(0,-4),1.4,1.5,.8)
    x=x0+4;i=0
    while x<x1:
        t=y-h+R.uniform(-3,3);b=y+R.uniform(-1,2);w=20
        s+=shape(poly([(x,t+9),(x+w/2,t-2),(x+w,t+9),(x+w,b),(x,b)],3.5),C['cream'],C['cream2'],(-5,-5),1.6,2.5,.6)
        s+=stroke([(x+6,t+20),(x+7,t+32),(x+6,t+43)],1.05,'#e3c3a0')
        if L==2 or i%3==1:s+=stroke([(x+13,t+30),(x+12.4,t+41),(x+13.4,t+54)],1.05,'#e3c3a0')
        for q in((.74,) if L==1 else (.74,.3)):
            if L==2 or i%2==0:s+=f'<circle cx={x+w/2} cy={y-h*q:.1f} r=1.4 fill="{C["line"]}"/>'
        if L==2 and i%4==2:s+=f'<ellipse cx={x+11} cy={t+24} rx=2.6 ry=3.4 fill="none" stroke="#e3c3a0" stroke-width=1.1 />'
        x+=gap;i+=1
    return s
def stone3(x,y,a,moss=False,q=.6):
    """uneven flat slab, warm grey so the cream cat stands out; no gloss"""
    k=R.integers(6,9);t=np.sort((np.arange(k)+R.uniform(-.28,.28,k))*2*np.pi/k);rr=R.uniform(.86,1.1,k)
    P=smooth(np.c_[x+a*rr*np.cos(t),y+a*q*rr*np.sin(t)]);e=soft(P*[.8,.72]+[x*.2-a*.08,y*.28-a*.1],'#f1e9db',.9,2)
    if moss:e+=soft(ell(x+a*.55,y+a*q*.7,a*.55,a*.26),C['leaf'],.95,1)
    s=sh(x+2,y+a*.5,a,a*.3)+shape(P,'#e8decd','#cdbfa9',(-3,-4.5),1.7,1.6,.4,e)
    if L==2 and a>16:s+=stroke([(x-a*.45,y-a*.05),(x-a*.2,y+a*.06),(x-a*.05,y+a*.02)],1,'#c3ae95')
    return s
def yarn(x,y,r=14):
    s=sh(x+3,y+r*.85,r,4)+shape(ell(x,y,r,r*.97),C['pink'],C['roof2'],(-4,-5),1.7,2.5,.3,soft(ell(x-5,y-6,4,3),'#fbd9cd',1,1.5))
    for a in((-.75,-.2),(-.35,.2),(.05,.6))[:3 if L==2 else 2]:s+=stroke([(x-r*.85,y+r*a[0]+3),(x,y+r*(a[0]+a[1])/2+4),(x+r*.8,y+r*a[1])],1.2)
    if L==2:s+=stroke([(x-r*.3,y-r*.85),(x+r*.25,y-r*.1),(x+r*.4,y+r*.8)],1.2)
    return s+stroke([(x+r*.8,y+r*.55),(x+r*1.6,y+r*.95),(x+r*2.3,y+r*.6),(x+r*3,y+r*.95)],1.5,'#dc9b8a')
def fallen(x,y,a,c):return f'<ellipse cx={x+5} cy={y+4} rx=7 ry=2.4 fill="#c5cf95" opacity=.8 />'+leaf(x,y,a,1.15,c,True)
def grass(x,y,n=4,w=26):return ''.join(tuft(x-w/2+w*i/(n-1)+R.uniform(-2,2),y+R.uniform(-2,2),R.uniform(.7,1.1)) for i in range(n))
