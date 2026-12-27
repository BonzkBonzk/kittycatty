#!/usr/bin/env python3
"""大树的皮肤：樱花、枫叶、橘子、圣诞。拿 leaf_tree.py 的大树换叶子的形状和颜色、加花果和装饰，树干和猫头不变；圣诞把叶团排成松树。tree17_green = 平常的绿树。
   python3 -B tools/yard/tree_skins.py   → godot/art/items/tree17_<皮肤>.png（17–19 级，看得到树叶）、tree20_<皮肤>.png（20 级起，树叶在画面外）、drop_<皮肤>.png（飘下来的一片）
不要跟 art.py、items.py 同时跑（共用 /tmp/yard_art）。"""
import os,re,sys
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import numpy as np
import art,leaf_tree
from art import C,shape,line,stroke,poly,smooth,even,ell,soft,leaf,blossom,at,carve,trunk_,f
art.OUT=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../godot/art/items')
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
RAMP=dict(sakura=['#dc9a9d','#e9b3b3','#f2c8c5','#f8dad5','#fdeae4','#fff6f0'],maple=['#b8603f','#cf7a4c','#e2955b','#efb06c','#f6c985','#fbe0a4'],orange=['#6d9159','#86a968','#a0be79','#b8cf8b','#cddd98','#e1ebad'],xmas=['#557f68','#6a947a','#82a98c','#9cbea0','#b6d1b4','#cfe2c8'])
U=lambda a,b:art.R.uniform(a,b)
def sakura(i,x,y,rx,ry,d):
    if d<-.3:return ''
    s=''
    for a in(-2.3,-1.3,-.4,.9)[:4 if rx>44 else 2]:                 # 一簇簇开在受光的上缘
        a+=U(-.25,.25);k=U(.5,.82);cx=x+rx*k*np.cos(a);cy=y+ry*k*np.sin(a);t=U(0,6.3);r0=U(4.4,5.6)
        for j in range(int(art.R.integers(1,5))):
            r=r0 if j==0 else r0*U(.62,.88);q=0 if j==0 else (r0+r)*1.3;t+=U(1.1,1.9);s+=spin(cx+q*np.cos(t),cy+q*.8*np.sin(t),U(0,72),1,blossom(0,0,r,'pink' if j==1 else 'cream',False))
    return s
def orange(i,x,y,rx,ry,d):
    if d<-.3:return ''
    s=''
    for a,b in((-.3,-.05),(.42,.3))[:2 if rx>44 else 1]:
        px,py=x+rx*(a+U(-.15,.15)),y+ry*(b+U(-.2,.2));s+=soft(ell(px+1.5,py+4,10,9),RAMP['orange'][0],.7,2.5)+at(px,py,fruit(9.5),U(.9,1.1))
        for q in(-2.5,-.7):s+=f'<polygon points="{f(leaf_tree.leafp(px+U(-2,2),py-8,q+U(-.3,.3),U(11,14),.5))}" fill="{RAMP["orange"][3]}" stroke="{RAMP["orange"][1]}" stroke-width=.8 />'      # 叶子压住果子的上缘，像长在里面
    return s
def maple(i,x,y,rx,ry,d):
    """几片看得清楚的红叶、黄叶，免得整棵一个颜色"""
    return '' if d<-.3 else ''.join(spin(x+rx*(a+U(-.15,.15)),y+ry*(b+U(-.15,.15)),U(-70,70),U(.8,1.05),mleaf(*MAPLE[(i+j)%3])) for j,(a,b) in enumerate(((-.45,-.1),(.2,-.45),(.45,.3))[:3 if rx>44 else 2]))
PINE=[(0,-205,122,34,-.5),(0,-262,82,40,-.5),(0,-318,40,34,-.5)]+[(-108,-196,40,24,0),(108,-196,40,24,-.04),(-56,-190,44,25,.03),(58,-190,44,25,0),(0,-200,46,27,.03)]+[(-74,-246,40,25,.03),(74,-246,40,25,-.03),(-26,-242,42,26,.05),(32,-243,40,26,.02)]+[(-42,-294,34,24,.04),(42,-294,34,24,-.02),(0,-290,36,25,.06)]+[(0,-332,30,28,.06)]
def snow(i,x,y,rx,ry,d):
    if i not in(3,4,5,7,8,9,10,12,13,15):return ''
    n=6;w=rx*.72;top=[(x-w+2*w*k/n,y-ry*(.42+.5*np.sin(np.pi*k/n))+U(-1,1)) for k in range(n+1)];low=[(x+w-2*w*(k+.5)/n,y-ry*(.2+.25*np.sin(np.pi*(k+.5)/n))+(4 if k%2 else -2.5)+U(-1,1)) for k in range(n)]
    return shape(smooth(top+low),WHITE,'#d8e4e0',(-2,-4),1.1,2,.2)
def garlands():
    s=''
    for y,w,b in((-306,42,7),(-256,86,12),(-206,124,17)):s+=string([(-w,y),(-w*.5,y+b),(0,y+b*1.35),(w*.5,y+b),(w,y)],BALL[(-y//50)%4:]+BALL[:(-y//50)%4],30)
    return s+at(0,-366,star(21))
SKIN=dict(sakura=dict(leaf=leaf_tree.roundp,vein=False,deco=sakura),maple=dict(leaf=leaf_tree.maplep,vein=False,L=15,deco=maple),orange=dict(deco=orange),xmas=dict(leaf=leaf_tree.needlep,droop=True,vein=False,clumps=PINE,deco=snow))
def skin17(k):
    art.seed('leaf_green');s=leaf_tree.tree(RAMP[k],**SKIN[k]);art.seed('skin_'+k);return s+(garlands() if k=='xmas' else '')+foot(k,41)
def green17():art.seed('leaf_green');return leaf_tree.tree()
def skin20(k):
    art.seed('tree20');t=trunk_(50,300,24,.84);cv=carve(-2,-92,26);art.seed('skin20_'+k);s=re.sub(r'<ellipse class=s[^>]*/>','',t)
    if k=='xmas':
        for i,y in enumerate((-282,-226,-170)):s+=string([(-43,y+1),(-19,y+17),(14,y+19),(42,y+5)],BALL[i+1:]+BALL[:i+1],30)
        s+=string([(-52,-54),(-20,-39),(16,-37),(51,-50)],BALL,30)
    return s+cv+foot(k,50)
DROP=dict(sakura=petal,maple=mleaf,orange=lambda:leaf(-5,0,.3,1.1,'#9db97a',True),xmas=lambda:shape(ell(0,0,3.4,3.2),WHITE,'#dfe6e2',(-1,-1),1,.8,.1))
art.S={f'tree{l}_{k}':(lambda k=k,g=g:g(k),None,dict(part=f'tree{l}')) for k in RAMP for l,g in((17,skin17),(20,skin20))}
art.S.update({f'drop_{k}':(g,None,dict(part='tree')) for k,g in DROP.items()})
art.S['tree17_green']=(green17,None,dict(part='tree17'))
if __name__=='__main__':sys.argv[1:]=[a for a in sys.argv[1:] if a in art.S] or list(art.S);art.main()
