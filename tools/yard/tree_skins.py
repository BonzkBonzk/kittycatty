#!/usr/bin/env python3
"""大树的皮肤：樱花、枫叶、橘子、圣诞。拿 art.py 的大树换叶子的颜色、加果子和装饰；同一个随机种子，所以轮廓、树干、猫头跟原本的一模一样。
   python3 -B tools/yard/tree_skins.py   → godot/art/items/tree17_<皮肤>.png（17–19 级，看得到树叶）、tree20_<皮肤>.png（20 级起，树叶在画面外）、drop_<皮肤>.png（飘下来的一片）
不要跟 art.py、items.py 同时跑（共用 /tmp/yard_art）。"""
import os,re,sys
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import numpy as np
import art
from art import C,shape,line,stroke,poly,smooth,even,ell,soft,leaf,blossom,at,cloud,leafy,carve,trunk_,BL,wob,f
art.OUT=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../godot/art/items')
CY,RX,RY=-272,140,84                      # 17 级树冠的中心和大小（art.py 的 TREE）
LEAVES=dict(sakura=('#f7d0cb','#e9b0ad','#fde6df'),maple=('#eeaf7c','#d98a5a','#f7cb95'),orange=(None,None,None),xmas=('#afc79c','#8fae85','#c6d9b3'))
RED='#df7f6c';GOLD='#f3c86f';WHITE='#fffaf2'
spin=lambda x,y,a,k,s:f'<g transform="translate({x:.1f} {y:.1f}) rotate({a:.0f}) scale({k:.2f})">{s}</g>'
def petal():return shape(smooth([(0,5),(-4.2,0),(-3.2,-5),(-.6,-3.8),(2.6,-5.4),(4.4,-.6)]),'#f9cfca','#eba9a6',(-1.2,-1.4),1,.8,.1)
def mleaf(c='#e08a5a',d='#c96c42'):
    P=[(0,-11),(2.6,-6),(6.2,-7.6),(5.6,-3),(10.6,-2.4),(6.6,1.6),(7.4,5.6),(2.4,4.6),(0,6),(-2.4,4.6),(-7.4,5.6),(-6.6,1.6),(-10.6,-2.4),(-5.6,-3),(-6.2,-7.6),(-2.6,-6)]
    return stroke([(0,4),(.6,9),(1.6,13)],1.5,'#b9703f')+shape(poly(P,1.6),c,d,(-1.5,-1.8),1.2,1,.1)+stroke([(0,5),(0,-6)],.9,d)+stroke([(0,3),(5.5,-1)],.8,d)+stroke([(0,3),(-5.5,-1)],.8,d)
def fruit(r=9):
    s=shape(ell(0,0,r,r*.95),'#f6b566','#e2924a',(-r*.3,-r*.35),1.5,r*.2,.2)+soft(ell(-r*.36,-r*.4,r*.24,r*.17),'#ffe9c4',.95,.6)
    return s+stroke([(0,-r*.86),(.6,-r*1.25)],1.7,'#a9805a')+leaf(.4,-r*1.05,.45,r*.1,'#9db97a',True)
def bauble(c,d,r=5.4):
    return shape(poly([(-1.8,-r-2.6),(1.8,-r-2.6),(1.8,-r+.8),(-1.8,-r+.8)],.8),GOLD,w=1,amp=.05)+shape(ell(0,0,r,r),c,d,(-1.6,-1.9),1.3,1,.15)+soft(ell(-r*.35,-r*.4,1.3,1),'#fff',.9,.3)
def star(r):
    P=[(r*(1 if i%2==0 else .52)*np.sin(i*np.pi/5),-r*(1 if i%2==0 else .52)*np.cos(i*np.pi/5)) for i in range(10)]
    return shape(poly(P,r*.28),'#f8d583','#e9b257',(-r*.14,-r*.16),1.6,1.6,.15)
def gift(w,h,c,d,r):
    s=shape(poly([(-w,-h),(w,-h),(w,0),(-w,0)],2),c,d,(-3,-2),1.6,2,.3)
    s+=shape(poly([(-w*.17,-h),(w*.17,-h),(w*.17,0),(-w*.17,0)],.6),r,w=1.1,amp=.1)+shape(poly([(-w-2,-h-6),(w+2,-h-6),(w+2,-h+1),(-w-2,-h+1)],2),c,d,(-3,-1),1.5,1.5,.2)+shape(poly([(-w*.18,-h-6),(w*.18,-h-6),(w*.18,-h+1),(-w*.18,-h+1)],.6),r,w=1.1,amp=.1)
    for q in(-1,1):s+=shape(smooth([(0,-h-6),(q*4,-h-14),(q*11,-h-14),(q*10,-h-7)]),r,w=1.3,amp=.1)
    return s+shape(ell(0,-h-7.5,2.6,2.4),r,w=1.1,amp=.1)
def spots(n,gap,edge=.86,low=.8):
    """树冠里分散的点，彼此至少隔 gap"""
    o=[]
    for _ in range(4000):
        a,b=art.R.uniform(-1,1,2)
        if a*a+b*b<edge**2 and b<low and all(np.hypot((a-p)*RX,(b-q)*RY)>gap for p,q in o):o.append((a,b))
        if len(o)==n:break
    return [(a*RX,CY+b*RY) for a,b in o]
def shed(w,n,make,k=(.8,1.05)):
    """落在树脚下的，左右各一堆，不挡树干中间"""
    s=''
    for i in range(n):
        q=-1 if i%2 else 1;s+=spin(q*(w+art.R.uniform(4,58)),art.R.uniform(3,15),art.R.uniform(-80,80),art.R.uniform(*k),make(i))
    return s
MAPLE=(('#e08a5a','#c96c42'),(RED,'#c4604f'),(GOLD,'#dda54c'))
def foot(k,w):
    if k=='sakura':return shed(w,20,lambda i:petal())
    if k=='maple':return shed(w,11,lambda i:mleaf(*MAPLE[i%3]),(.75,1))
    if k=='orange':return ''.join(art.sh(x+2,y+7*q,10*q,3*q).replace('class=s ','')+at(x,y,fruit(9),q) for x,y,q in((-w-46,4,1),(-w-27,8,.86),(w+44,6,.96)))
    return at(-w-44,9,gift(17,22,'#f3beb1','#e09c8c',WHITE))+at(w+42,7,gift(14,17,'#b8d4c6','#8fb5a5',GOLD))+at(w+68,12,gift(9.5,11,GOLD,'#dda54c',RED))
def string(P,cols,every=26):
    P=smooth(P,False);s=line(P,2,False,col='#8f7a56');L=list(range(int(every/3),len(P)-4,int(every/1.5)))
    for i,j in enumerate(L):s+=at(P[j][0],P[j][1]+7.4,bauble(*cols[i%len(cols)]))
    return s
BALL=((RED,'#c4604f'),(GOLD,'#dda54c'),('#a9d0d2','#83b1b4'),(WHITE,'#e6d6c2'))
def deco(k,P):
    if k=='sakura':
        s=''
        for i,(x,y) in enumerate(spots(24,24,.9)):s+=blossom(x,y,(4.6,3.6,5.2)[i%3],('cream','pink')[i%4==1],False)
        return s
    if k=='maple':return ''.join(spin(x,y,art.R.uniform(-60,60),art.R.uniform(.8,1.05),mleaf(*MAPLE[i%3])) for i,(x,y) in enumerate(spots(17,30,.88)))
    if k=='orange':return ''.join(blossom(x,y,3,'cream',False) if i%4==3 else at(x,y,fruit(10.5),art.R.uniform(.88,1.05)) for i,(x,y) in enumerate(spots(18,39,.9)))
    art.n+=1;i=art.n;u=np.clip((CY-14-P[:,1])/34,0,1);Q=P+np.c_[np.zeros(len(P)),(15+4*np.sin(P[:,0]/8.5))*u*u*(3-2*u)]      # 雪：树冠减去往下移的自己，只留上缘；越往下越薄，收成尖
    s=f'<clipPath id=c{i}><polygon points="{f(P)}"/></clipPath><mask id=m{i}><rect x=-300 y=-420 width=600 height=420 fill="#fff"/><polygon points="{f(Q)}" fill="#000"/></mask>'
    s+=f'<g clip-path="url(#c{i})"><g mask="url(#m{i})"><polygon points="{f(P)}" fill="{WHITE}"/>'+soft(Q-[0,3],'#dfe6df',.9,2)+'</g></g>'
    s+=string([(-126,-300),(-70,-272),(0,-276),(66,-292),(112,-318)],BALL)+string([(-128,-246),(-62,-214),(10,-214),(78,-232),(131,-268)],BALL[1:]+BALL[:1])
    return s+at(0,-352,star(23))
def skin17(k):
    art.seed('tree17');t=trunk_(41,230,22,.86);b,d,l=LEAVES[k];keep=[]
    raw=art.tufted
    def spy(P,*a):
        o=raw(P,*a);keep.append(o);return o
    art.tufted=spy;c=leafy(cloud(0,CY,RX,RY,9,.085,0,.35),0,CY,RX,RY,[(-.36,-.36,.42),(.34,-.12,.38),(-.4,.32,.28),(.12,.45,.26)],b,d,l);art.tufted=raw
    for a,q in BL:blossom(0,0,2.9,'cream',False)      # 原本的小花不画，但随机数照用掉，后面的猫头才会一样
    cv=carve(-2,-86,23);art.seed('skin_'+k)
    return re.sub(r'<ellipse class=s[^>]*/>','',t)+c+deco(k,keep[-1])+cv+foot(k,41)
def skin20(k):
    art.seed('tree20');t=trunk_(50,300,24,.84);cv=carve(-2,-92,26);art.seed('skin20_'+k);s=re.sub(r'<ellipse class=s[^>]*/>','',t)
    if k=='xmas':
        for i,y in enumerate((-282,-226,-170)):s+=string([(-43,y+1),(-19,y+17),(14,y+19),(42,y+5)],BALL[i+1:]+BALL[:i+1],30)
        s+=string([(-52,-54),(-20,-39),(16,-37),(51,-50)],BALL,30)
    return s+cv+foot(k,50)
DROP=dict(sakura=petal,maple=mleaf,orange=lambda:leaf(-5,0,.3,1.1,'#9db97a',True),xmas=lambda:shape(ell(0,0,3.4,3.2),WHITE,'#dfe6e2',(-1,-1),1,.8,.1))
art.S={f'tree{l}_{k}':(lambda k=k,g=g:g(k),None,dict(part=f'tree{l}')) for k in LEAVES for l,g in((17,skin17),(20,skin20))}
art.S.update({f'drop_{k}':(g,None,dict(part='tree')) for k,g in DROP.items()})
if __name__=='__main__':sys.argv[1:]=[a for a in sys.argv[1:] if a in art.S] or list(art.S);art.main()
