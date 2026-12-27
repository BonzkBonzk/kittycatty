#!/usr/bin/env python3
"""大树（照我传的参考图的感觉，不照描）：叶团由一片片小叶子叠成，边缘是叶子尖；亮面黄绿、暗面深绿；树干往上自然分叉，树枝伸进叶子里。
   python3 -B tools/yard/leaf_tree.py   → /tmp/crowns/leaf_green.png。要先 pip install shapely
每片叶子朝叶团外面长，从外圈画到受光的地方，像屋瓦一样一片盖一片；颜色照它对着光的角度从 RAMP 里挑。"""
import os,sys
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from shapely.geometry import Polygon
from shapely.ops import unary_union
import art
from art import C,shape,line,stroke,smooth,even,soft,f,carve
GREEN=['#74945f','#8cab6e','#a9c380','#bfd38f','#d2e09c','#e4ecb0']      # 深 → 亮
def leafp(x,y,a,L,w):
    t=np.linspace(0,1,9);u=np.c_[2*t*(1-t)*.42*L+t*t*L,-2*t*(1-t)*w*L];P=np.vstack([u,u[::-1][1:]*[1,-1]]);c,s=np.cos(a),np.sin(a);return P@np.array([[c,s],[-s,c]])+[x,y]
def tone(v,ramp):
    """v 0–1 → 深到亮之间的颜色"""
    v=float(np.clip(v,0,1))*(len(ramp)-1);i=min(int(v),len(ramp)-2);a,b=(np.array([int(c[k:k+2],16) for k in(1,3,5)]) for c in ramp[i:i+2]);return '#%02x%02x%02x'%tuple(int(round(q)) for q in a+(b-a)*(v-i))
def roundp(x,y,a,L,w):
    """圆一点的叶子（樱花用）"""
    return leafp(x,y,a,L*.92,w*1.45)
def maplep(x,y,a,L,w):
    """枫叶"""
    P=np.array([(0,0),(-.12,.36),(.2,.3),(.26,.62),(.46,.34),(.66,.44),(.66,.2),(1.08,0),(.66,-.2),(.66,-.44),(.46,-.34),(.26,-.62),(.2,-.3),(-.12,-.36)])*L*1.12;c,s=np.cos(a),np.sin(a);return P@np.array([[c,s],[-s,c]])+[x,y]
def needlep(x,y,a,L,w):
    """松针：细长"""
    return leafp(x,y,a,L*1.25,w*.62)
def clump(x,y,rx,ry,dep,L,ramp,leafp=leafp,droop=False):
    """一团叶子：底下一块实心的，外圈叶子尖朝外排满，里面的叶子像瓦片往受光的地方叠。回传 (底, [(外形, 亮度)])"""
    U=art.R.uniform;t=np.linspace(0,2*np.pi,40,endpoint=False);w1,w2=U(0,6.3,2);k=1+.12*np.sin(3*t+w1)+.09*np.sin(5*t+w2);B=np.c_[x+rx*.9*k*np.cos(t),y+ry*.88*k*np.sin(t)];B=smooth(B)
    val=lambda u,v:.5-.2*u-.42*v+dep;o=[]
    turn=(lambda a,u:np.arctan2(1,u*1.5)+U(-.45,.45)) if droop else (lambda a,u:a)      # 松树的叶子都往下、往外垂
    m=int(2*np.pi*np.sqrt((rx*rx+ry*ry)/2)/(L*.42))
    for i in range(int(m*1.9)):
        q=2*np.pi*(i+U(-.5,.5))/m;kk=1+.12*np.sin(3*q+w1)+.09*np.sin(5*q+w2);r=(U(.84,1.02) if i<m else U(.66,.86));u,v=r*kk*np.cos(q),r*kk*np.sin(q)
        a=np.arctan2(v*rx-.25*rx,u*ry)+U(-.75,.75);a=turn(a,u);LL=L*U(.72,1.3);o.append((U(0,1)+(i>=m),leafp(x+rx*u-LL*.5*np.cos(a),y+ry*v-LL*.5*np.sin(a),a,LL,U(.4,.54)),val(u,v)+U(-.13,.1)))
    n=int(rx*ry/(L*L)*5);g=np.pi*(3-5**.5)
    for i in range(n):
        r=.74*np.sqrt((i+.5)/n);q=w1+i*g;u,v=r*np.cos(q)+U(-.1,.1),r*np.sin(q)+U(-.1,.1);a=np.arctan2(v-.35,u)+U(-1,1);a=turn(a,u);LL=L*U(.65,1.25)
        o.append((U(1.2,2.8)-v*.5,leafp(x+rx*u-LL*.5*np.cos(a),y+ry*v-LL*.5*np.sin(a),a,LL,U(.42,.56)),val(u,v)+U(-.13,.15)))
    return B,[(b,c) for _,b,c in sorted(o,key=lambda h:h[0])]
def limb(P,w0,w1):
    P=smooth(P,False);g=np.gradient(P,axis=0);N=np.c_[-g[:,1],g[:,0]]/np.hypot(*g.T)[:,None];w=(w1+(w0-w1)*(1-np.linspace(0,1,len(P)))**.8)[:,None]/2;return Polygon(np.vstack([P+N*w,(P-N*w)[::-1]])).buffer(.1)
LIMBS=[([(-20,-112),(-28,-150),(-50,-184),(-84,-216),(-104,-250)],36,8),([(-2,-112),(2,-165),(-6,-215),(4,-300)],38,12),([(20,-112),(32,-152),(60,-184),(92,-212),(112,-250)],34,7),
       ([(66,-186),(88,-196),(108,-200),(122,-218)],8,3.5),([(-46,-178),(-46,-206),(-36,-244)],11,5),([(8,-168),(24,-204),(30,-244)],11,5)]
# (x, y, 半宽, 半高, 亮度)，由后到前。大小不一、左右不对称，中间留深色的缝
CLUMPS=[(0,-276,112,72,-.5),(-88,-226,56,50,-.5),(92,-228,56,50,-.5),(0,-228,72,22,-.55),
        (2,-344,54,34,.03),(-56,-316,50,38,.05),(62,-314,50,38,-.03),(-104,-276,42,38,.02),(12,-300,48,29,.05),(114,-270,40,37,-.03),(-42,-268,50,33,.09),
        (-120,-230,37,38,.01),(124,-226,36,38,-.03),(62,-256,52,36,.08),(8,-217,38,27,.02),(-44,-206,34,25,-.02),(47,-203,31,21,-.05),
        (-122,-184,32,30,-.03),(126,-180,32,29,-.05),(-80,-212,42,32,.07),(86,-212,42,31,.04),(-92,-172,36,25,.03),(98,-170,36,24,0)]
def trunk(w=41,root=22,top=.86):
    P=smooth([(-w*top,-160),(-w*.93,-126),(-w,-50),(-w*1.12,-16),(-w-root,2),(-w*.62,-1),(-w*.25,5),(w*.2,0),(w*.55,6),(w+root,1),(w*1.12,-18),(w,-50),(w*.93,-126),(w*top,-160)])
    base=Polygon(P).buffer(0).difference(Polygon([(-90,-300),(90,-300),(90,-128),(-90,-128)]))
    G=unary_union([base]+[limb(*l) for l in LIMBS]);G=G.buffer(15).buffer(-15).buffer(-1.2).buffer(1.2)      # 树杈的缝藏在叶子里，露出来会像两只眼睛。先胖再瘦：枝和干的夹角自己变成圆弧
    E=even(np.array(max(getattr(G,'geoms',[G]),key=lambda g:g.area).exterior.coords),1.5)
    b=soft(smooth([(w*.45,-190),(w*1.5,-200),(w*1.2,-14),(w*.62,-8)]),C['wood2'],.75,6)
    s=shape(E,C['wood'],C['wood2'],(-8,-3),2.1,5,.6,b)
    for q,c in(([(-24,-20),(-21,-34),(-25,-48)],0),([(25,-22),(28,-44),(24,-66)],1),([(-24,-124),(-30,-148),(-44,-170)],1),([(-3,-126),(-1,-150),(-4,-180)],0),([(18,-124),(25,-146),(40,-168)],1),([(30,-92),(27,-108),(29,-122)],0)):s+=stroke(q,1.7,'#bd8a66' if c else C['wood2'])
    return s
def crown(ramp=GREEN,L=14,clumps=None,leaf=leafp,droop=False,vein=True,deco=None):
    """deco(第几团, x, y, rx, ry, 亮度) → 画在那一团上面的花、果子、雪，会被更前面的叶团盖住"""
    body='';outs=[]
    for ci,(x,y,rx,ry,d) in enumerate(clumps or CLUMPS):
        B,o=clump(x,y,rx,ry,d,L,ramp,leaf,droop);outs+=[Polygon(B).buffer(0)]+[Polygon(p).buffer(.4) for p,_ in o]
        if d>-.3:body+=soft(B+[4,12],ramp[0],.85,5)      # 投在后面叶子上的影子
        art.n+=1;i=art.n;body+=f'<clipPath id=c{i}><polygon points="{f(B)}"/></clipPath><polygon points="{f(B)}" fill="{tone(.34+d,ramp)}"/><g clip-path="url(#c{i})">'+soft((B-[x,y])*.66+[x-rx*.2,y-ry*.38],tone(.74+d,ramp),.9,ry*.2)+soft((B-[x,y])*[1,.45]+[x+rx*.15,y+ry*.75],tone(.1+d,ramp),.8,ry*.2)+'</g>'
        for p,v in o:
            body+=f'<polygon points="{f(p)}" fill="{tone(v,ramp)}" stroke="{tone(v-.3,ramp)}" stroke-width=.8 stroke-opacity=.75 stroke-linejoin=round />'
            if vein and v>.72:q=p[0]+(p[8]-p[0])*np.array([[.14],[.7]]);body+=f'<path d="M{q[0][0]:.1f} {q[0][1]:.1f}L{q[1][0]:.1f} {q[1][1]:.1f}" stroke="{tone(v-.35,ramp)}" stroke-width=.6 opacity=.6 />'
        if deco:body+=deco(ci,x,y,rx,ry,d)
    G=unary_union(outs).buffer(2.5).buffer(-4.2).buffer(1.7);G=[g for g in getattr(G,'geoms',[G]) if g.area>60]
    art.n+=1;u=art.n;s=f'<clipPath id=c{u}>'+''.join(f'<polygon points="{f(np.array(g.exterior.coords))}"/>' for g in G)+f'</clipPath><g clip-path="url(#c{u})">'+''.join(f'<polygon points="{f(np.array(g.exterior.coords))}" fill="{tone(.3,ramp)}"/>' for g in G)+body+'</g>'
    for g in G:s+=line(even(np.array(g.exterior.coords),1.2),1.5,True,True)
    return s
def tree(ramp=GREEN,**q):
    t=trunk();c=crown(ramp,**q);return t+c+carve(-2,-86,23)
if __name__=='__main__':
    art.OUT='/tmp/crowns';art.S={'leaf_green':(tree,None,{})};sys.argv[1:]=list(art.S);art.main()
