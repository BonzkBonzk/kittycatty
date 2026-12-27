#!/usr/bin/env python3
"""大树的新树冠：几团圆圆的叶子前后叠起来，后面的深、前面的亮，树枝从树干伸进叶子里。
   python3 -B tools/yard/crowns.py   → /tmp/crowns/ 的比较图用（选好形状才接进 tree_skins.py）。要先 pip install shapely
每团 = (x, y, 半宽, 半高, 几个圆边, 前后 0–2)，由后到前画；外框是全部叶团合起来的边，所以只有一条顺的线。"""
import os,re,sys
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from shapely.geometry import Polygon
from shapely.ops import unary_union
import tree_skins as T,art
from art import C,shape,line,smooth,even,ell,soft,at,wob,f,blossom,trunk_,carve
def puff(x,y,rx,ry,n,bulge=.36):
    """一圈圆弧围成的叶团，圆弧有大有小"""
    w=art.R.uniform(.82,1.2,n);e=np.r_[0,np.cumsum(w)];e=e/e[-1]*2*np.pi+art.R.uniform(0,6.3);V=np.c_[x+rx*np.cos(e),y+ry*np.sin(e)];o=[]
    for p,q in zip(V[:-1],V[1:]):
        c=np.hypot(*(q-p));h=c*bulge;r=(c*c/4+h*h)/(2*h);m=(p+q)/2;N=np.array([q[1]-p[1],p[0]-q[0]])/c;z=m-N*(r-h)
        a0=np.arctan2(*(p-z)[::-1]);d=(np.arctan2(*(q-z)[::-1])-a0)%(2*np.pi);t=a0+d*np.linspace(0,1,26,endpoint=False);o.append(np.c_[z[0]+r*np.cos(t),z[1]+r*np.sin(t)])
    o=np.vstack(o);return even(np.vstack([o,o[:1]]),1.5)
def scale(P,k,dx=0,dy=0):
    c=(P.max(0)+P.min(0))/2;return (P-c)*k+c+[dx,dy]
def bough(P,w0,w1):
    R=P[0][0]>0      # 右边那枝在暗面
    P=smooth(P,False);g=np.gradient(P,axis=0);N=np.c_[-g[:,1],g[:,0]]/np.hypot(*g.T)[:,None];w=np.linspace(w0,w1,len(P))[:,None]/2;o=np.vstack([P+N*w,(P-N*w)[::-1]])
    return shape(even(np.vstack([o,o[:1]])),'#cc9c78' if R else C['wood'],'#c4936d' if R else C['wood2'],(-3,-3),1.8,2.5,.3)
def tufts(p,ink):
    """叶团暗的那一边几片小叶子，方向不一，免得看成脸"""
    x,y,rx,ry=p[:4];U=art.R.uniform
    return ''.join(art.leaf(x+rx*a+U(-3,3),y+ry*b+U(-3,3),U(-1.2,1.2),rx*.0155,ink) for a,b in ((.5,.12),(.3,.5),(-.12,.62),(.66,.4))[:4 if p[5]==2 else 2]).replace('<polygon','<polygon opacity=.6')
def join(P,w0,w1,c):
    """树枝接树干的地方盖掉树干那条边线，枝和干才是连着的"""
    P=smooth(P,False);P=P[:int(len(P)*.42)];g=np.gradient(P,axis=0);N=np.c_[-g[:,1],g[:,0]]/np.hypot(*g.T)[:,None];w=np.linspace(w0-5,w0*.8-4.5,len(P))[:,None]/2
    return soft(np.vstack([P+N*w,(P-N*w)[::-1]]),c,1,.7)
def crown(puffs,col,ink,boughs=(),deco=None):
    """回传 (树枝, 树冠, 每团的外形)。col = 三层颜色 [(底, 暗, 亮)]，ink = 叶团之间的线"""
    B=''.join(bough(*b) for b in boughs);Q=[wob(puff(*p[:5]),.5,70) for p in puffs]
    U=unary_union([Polygon(q).buffer(.01) for q in Q]);U=max(U.geoms,key=lambda g:g.area) if U.geom_type!='Polygon' else U;E=even(np.array(U.exterior.coords),1.5)
    art.n+=1;u=art.n;s=f'<clipPath id=c{u}><polygon points="{f(E)}"/></clipPath><g clip-path="url(#c{u})"><polygon points="{f(E)}" fill="{col[0][1]}"/>'
    for q,p in zip(Q,puffs):
        b,d,l=col[p[5]];art.n+=1;i=art.n;rx,ry=p[2],p[3]
        s+=soft(scale(q,1,3,6),col[0][1],.7,5)                                          # 投在后面那团上的影子
        s+=f'<clipPath id=c{i}><polygon points="{f(q)}"/></clipPath><polygon points="{f(q)}" fill="{b}"/><g clip-path="url(#c{i})">'
        s+=f'<path fill-rule=evenodd fill="{d}" opacity=.85 style="filter:blur({ry*.13:.1f}px)" d="M-900-900H1900V1900H-900Z M{f(scale(q,1,-rx*.13,-ry*.24))}Z"/>'
        s+=soft(scale(q,.62,-rx*.16,-ry*.2),l,.8,ry*.1)+tufts(p,ink)+'</g>'+(deco(p) if deco else '')
        s+=line(q,1.35,True,True,ink)
    s+='</g>'+line(E,2.1,True,True)
    return B,s,Q
# ---- 三种形状。树干顶在 y=-230，树冠底大约在 -200
BO=[([(-30,-146),(-50,-184),(-84,-238)],23,10),([(28,-152),(52,-190),(82,-242)],20,9)]
SHAPES={
 'A':([(-4,-312,74,54,8,0),(-76,-272,48,42,7,0),(76,-276,50,42,7,0),(30,-302,56,44,8,1),(-38,-292,58,46,8,1),(70,-246,42,33,7,1),(-70,-242,44,33,7,2),(4,-254,56,40,8,2)],BO),
 'B':([(2,-334,54,36,7,0),(-32,-306,48,36,7,1),(36,-310,48,35,7,1),(-104,-246,42,31,7,0),(104,-252,42,31,7,0),(-84,-236,40,28,7,2),(84,-240,40,28,7,2),(2,-262,56,42,8,2)],BO),
 'C':([(2,-354,34,24,6,0),(-32,-322,46,34,7,0),(36,-322,46,34,7,0),(4,-322,42,32,7,1),(-54,-276,48,38,7,1),(58,-280,48,38,7,1),(4,-280,54,40,8,1),(-46,-242,44,29,7,2),(50,-244,44,29,7,2),(2,-252,42,31,7,2)],BO),
}
GREEN=[('#b9cc8f','#a3b97a','#c4d49c'),('#c3d39b','#acc084','#d0dda9'),('#cddba6','#b3c68b','#dce6b8')]
SAKURA=[('#efbdb9','#e0a09f','#f4cac5'),('#f5cdc8','#e6acaa','#fadad4'),('#fadcd6','#ecb9b5','#fff0ea')]
def flowers(p):
    """花一簇一簇开在每团叶子受光的上缘，不平均撒；画在自己那团上，会被前面的叶团盖住"""
    s='';x,y,rx,ry=p[:4];U=art.R.uniform;L=(-2.35,-1.45,-.6) if p[5]==2 and rx>50 else (-2.1,-.9) if p[5] else (-1.6,)
    for a in L:
        a+=U(-.2,.2);k=U(.68,.84);cx=x+rx*k*np.cos(a);cy=y+ry*k*np.sin(a);n=int(art.R.integers(2,5));t=U(0,6.3);r0=U(3.9,4.9)
        for i in range(n):
            r=r0 if i==0 else r0*U(.6,.85);d=0 if i==0 else (r0+r)*1.35;t+=U(1.1,1.9)
            s+=T.spin(cx+d*np.cos(t),cy+d*.8*np.sin(t),U(0,72),1,blossom(0,0,r,'pink' if i==1 else 'cream',False))
    for _ in range(2 if p[5]==2 else 1):s+=T.spin(x+rx*U(-.6,.6),y+ry*U(-.1,.6),U(-90,90),.6,f'<polygon points="{f(smooth([(0,5),(-4.2,0),(-3.2,-5),(-.6,-3.8),(2.6,-5.4),(4.4,-.6)]))}" fill="#efb9b5"/>')
    return s
def tree(k,col,ink,deco=None,foot='',seed=0):
    art.seed('tree17');t=trunk_(41,230,22,.86);art.leafy(art.cloud(0,-272,140,84,9,.085,0,.35),0,-272,140,84,[(-.36,-.36,.42),(.34,-.12,.38),(-.4,.32,.28),(.12,.45,.26)])
    for _ in art.BL:blossom(0,0,2.9,'cream',False)
    cv=carve(-2,-86,23);art.seed(f'crown_{k}{seed}');P,b=SHAPES[k];B,c,Q=crown(P,col,ink,b,deco)
    J=join(*b[0],C['wood'])+join(*b[1],'#cc9c78')
    return B+re.sub(r'<ellipse class=s[^>]*/>','',t)+J+c+cv+(T.foot(foot,41) if foot else '')
if __name__=='__main__':
    art.OUT='/tmp/crowns'
    art.S={f'{k}_green':(lambda k=k:tree(k,GREEN,'#9db07a'),None,{}) for k in SHAPES};art.S.update({f'{k}_sakura':(lambda k=k:tree(k,SAKURA,'#d99a94',flowers,'sakura'),None,{}) for k in SHAPES})
    sys.argv[1:]=list(art.S);art.main()
