#!/usr/bin/env python3
"""小店的图：围栏外的棚子、面板、格子、爱心。跟 art.py 同一套画法。
   python3 tools/yard/shop_art.py [名字 ...]   画到 godot/art/shop/
原点：stall = 脚底线正中间；面板和格子 = 左上角。大小写成庭院点（除以 K 才是画图单位）。"""
import os,sys
import art
from art import *
C=art.C;PAPER='#fffaf0';INK='#cf9d78'
def rect(w,h,r,fill,shade=None,y0=-300,col=None,lw=1.7):
    """左上角在 (-w/2, y0) 的圆角纸片（图纸下半边不够高，所以往上画，存好以后 kinds.json 里再搬回原点）"""
    a=w/K/2;b=h/K;t=y0/K
    P=poly([(-a,t),(a,t),(a,t+b),(-a,t+b)],r/K);s=f'<polygon points="{f(P+[0,2.4])}" fill="#a0784f" opacity=.2 style="filter:blur(2.4px)"/>'
    old=C['line'];C['line']=col or INK;s+=shape(P,fill,shade,(-3,-4),lw,3,.7);C['line']=old
    return s
def heart(k,fill,shade):
    P=smooth([(0,-4.6),(3.4,-8),(8,-7.6),(9.6,-3),(6.6,2.6),(0,8.4),(-6.6,2.6),(-9.6,-3),(-8,-7.6),(-3.4,-8)])*k
    return shape(P,fill,shade,(-1.6,-2),1.5,1.2,.15)
def on_table(y):
    """桌上摆的：毛线球、小鱼干罐、两个罐头、小盆花。四样，中间留空，不要挤"""
    B='#8a5a3c';s=''
    for x,w in((-43,10),(-18,9),(12,10),(41,8)):s+=f'<ellipse cx={x+1} cy={y+.6} rx={w} ry=2 fill="#a0784f" opacity=.35 />'
    s+=shape(ell(-43,y-8.4,9,8.8),'#f2b3a8','#e2968a',(-2,-3),1.5,1,.2)
    for q in([(-50,y-12),(-44,y-9),(-37,y-3)],[(-47,y-16),(-41,y-12),(-35,y-7)],[(-50,y-5),(-44,y-7),(-37,y-14)]):s+=stroke(q,1.1,'#c97d70')
    s+=stroke([(-36,y-2),(-32,y+.6),(-29,y-.8)],1.3,'#e2968a')
    s+=shape(poly([(-26,y-18),(-10,y-18),(-10,y),(-26,y)],4),'#e6f0ea','#c5dcd6',(-2,-2),1.5,1,.2)                 # 玻璃罐
    for x,h in((-22,5),(-15,4.4),(-19,10)):s+=shape(smooth([(x-4,y-h),(x,y-h-2.6),(x+3,y-h),(x+5.4,y-h-2.2),(x+5.4,y-h+2.2),(x+3,y-h),(x,y-h+2.6)]),'#e9b987','#d59f6c',(0,-1),.9,.5,.1)
    s+=shape(poly([(-27,y-22),(-9,y-22),(-9,y-17),(-27,y-17)],2),C['pink'],C['roof2'],(-1,-1),1.4,1,.2)
    for x,h,c,d in((12,0,'#a9d0d2','#8bbabd'),(13,10,'#f3d38f','#e3bb70')):                                        # 罐头
        s+=shape(poly([(x-10,y-h-10),(x+10,y-h-10),(x+10,y-h),(x-10,y-h)],2.4),c,d,(-2,-1),1.4,1,.2)
        s+=shape(cathead(x,y-h-4.6,3),PAPER,w=.8,amp=.1)
    for a,k in((-2.5,1),(-.65,1),(-1.57,1.1)):s+=leaf(41,y-10,a,k,C['leaf'],True)                                    # 小盆花
    s+=stroke([(41,y-10),(41,y-20)],1.4,C['leaf2'])
    for q in range(5):s+=shape(ell(41+3.5*np.cos(q*1.257-1.57),y-22+3.5*np.sin(q*1.257-1.57),2.7,2.7),PAPER,w=1,amp=.1)
    s+=f'<circle cx=41 cy={y-22} r=1.9 fill="#efbf6a"/>'
    return s+shape(poly([(34,y-11),(48,y-11),(46,y),(36,y)],2),'#e8a78c','#d58e74',(-2,-1),1.4,1,.2)
def stall():
    W2,T,B=66,-116,-84;n_=8;s=''
    s+=shape(poly([(-W2+6,B-6),(W2-6,B-6),(W2-6,0),(-W2+6,0)],3),'#c99b74','#ad8059',(0,9),1.6,5,.6)      # 店里面，暗一点
    s+=shape(poly([(-W2+4,-34),(W2-4,-34),(W2-4,0),(-W2+4,0)],3),C['wood'],C['wood2'],(-4,-5),1.7,3,.6)     # 柜台，一块一块的木板
    for y in(-15,):s+=stroke([(-W2+7,y),(0,y+.8),(W2-7,y)],1.4)
    for x,y,c in((-20,-22,26),(28,-23,18),(-46,-8,20),(14,-7,22)):s+=stroke([(x,y),(x+c/2,y+1.2),(x+c,y)],1,GRAIN)
    for a in(-1,1):s+=shape(poly([(a*(W2-3),B-6),(a*(W2-9),B-6),(a*(W2-9),0),(a*(W2-3),0)],2),'#e8c39d',C['wood'],(-2,0),1.6,1.5,.4)
    s+=shape(poly([(-W2+10,-43),(W2-10,-43),(W2-3,-35),(-W2+3,-35)],2),'#f3d9b8','#e8c39d',(0,3),1.5,1.5,.4)     # 台面：看得到上面，才像桌子不像横木
    s+=shape(poly([(-W2+2,-36),(W2-2,-36),(W2-2,-30),(-W2+2,-30)],2),'#e8c39d',C['wood'],(0,-2),1.6,2,.4)+on_table(-38)
    for i in range(n_):                                                              # 一条一条的布，下面是圆边
        a,b=i/n_*2-1,(i+1)/n_*2-1;t=W2-12;e=W2+6;m=(a+b)/2*e;w=(b-a)*e/2
        P=[(a*t,T),(b*t,T),(b*e,B)]+[(m+w*np.cos(q),B+12*np.sin(q)) for q in np.linspace(.12,np.pi-.12,9)]+[(a*e,B)]
        c,d=(('pink','roof2'),('cream','cream2'))[i%2];s+=shape(even(np.array(P+P[:1],float)),C[c],C[d],(-2,-6),1.6,3,.25)
    s+=stroke([(-W2-6,B),(-30,B+1),(0,B+.6),(30,B+1),(W2+6,B)],1.2,'#d8a183')
    s+=shape(poly([(-W2+10,T-5),(W2-10,T-5),(W2-9,T+3),(-W2+9,T+3)],3),'#e8c39d',C['wood'],(-2,-3),1.6,1.5,.4)
    s+=shape(cathead(0,T+5,19),PAPER,C['cream2'],(-3,-3),1.8,2,.2)                    # 招牌：猫头
    s+=''.join(f'<ellipse cx={a} cy={T+5} rx=1.9 ry=2.4 fill="#8a5a3c"/>' for a in(-6.5,6.5))+stroke([(-3,T+10),(-1.4,T+11.6),(0,T+10.2),(1.4,T+11.6),(3,T+10)],1.2,'#8a5a3c')
    for a in(-13,13):s+=f'<ellipse cx={a} cy={T+10} rx=3 ry=1.7 fill="{C["pink"]}" opacity=.8 />'
    return s
EDGE=[(56,-113),(61.5,-104),(67,-95),(72.5,-86)]                                    # 右边那条斜边，从上到下；左边照样翻过去
HEM=[(-63+9*i,-71 if i%2==0 else -78.5) for i in range(15)]                          # 布的下边：圆边最低的地方一颗，两片中间一颗
EDGE=[(56,-113),(61.5,-104),(67,-95),(71.5,-85.5)]                                    # 右边那条斜边，从上到下；左边照样翻过去
HEM=[(-63+9*i,-71 if i%2==0 else -78.5) for i in range(15)]                          # 布的下边：圆边最低的地方一颗，两片中间一颗
RING=[(-x,y) for x,y in EDGE]+HEM+[(x,y) for x,y in EDGE]
def lights(on):
    """沿着棚子左右斜边和布的下边挂的小灯泡（我 12-27 圈的位置）。原点跟 stall 一样；lights = 没开，lights_on = 亮着。改位置要连 yard_sky.gd 的 RING 一起改"""
    s=''
    for x,y in RING:
        s+=shape(ell(x,y,2.3,2.8,10),'#ffd993' if on else '#fbf3df','#f3bd72' if on else '#eadbbd',(-.8,-.8),.9,.6,.1)
        if not on:s+=shape(poly([(x-1.2,y-4.2),(x+1.2,y-4.2),(x+1.2,y-2.4),(x-1.2,y-2.4)],.4),'#c98f68',w=.6,amp=.05)
    return s
LOW=34                                                                               # 棚子前面那段矮栅栏多高（旁边的是 72）
def low_fence():
    """跟 art.fence 同一种木片，只有一半高；原点 = 棚子前第一片左边的缝，地上那条线"""
    y=0;s=shape(poly([(-9,y-26),(133,y-26),(133,y-17),(-9,y-17)],2),C['wood'],C['wood2'],(0,-4),1.4,1.5,.8)      # 横木跟旁边的下面那条接着
    for i in range(4):
        x=5.5+31*i;t=y-LOW+R.uniform(-1.5,1.5);b=y+R.uniform(-1,2);w=20
        s+=shape(poly([(x,t+9),(x+w/2,t-2),(x+w,t+9),(x+w,b),(x,b)],3.5),C['cream'],C['cream2'],(-5,-5),1.6,2.5,.6)
        s+=stroke([(x+6,t+13),(x+7,t+20),(x+6,t+27)],1.05,'#e3c3a0')+f'<circle cx={x+w/2} cy={y-21.6} r=1.4 fill="{C["line"]}"/>'
    return s
def water():
    P=smooth([(-66,-8),(-52,-30),(-18,-39),(24,-38),(56,-27),(67,-4),(52,20),(16,31),(-24,30),(-56,16)])
    e=soft(ell(0,2,44,20),C['water2'],.9,8)
    for x,y in((-40,-20),(30,-26),(2,20)):e+=stroke([(x-8,y+2),(x,y),(x+8,y+2)],1.5,'#f1faf6')
    return shape(P,C['water'],'#a6cccb',(-4,-5),1.8,4,.5,e)
art.S={
 'stall':(stall,None,{}),'low_fence':(low_fence,None,{}),'lights':(lambda:lights(False),None,{}),'lights_on':(lambda:lights(True),None,{}),
 'panel':(lambda:rect(406,580,30,PAPER,y0=-500,lw=2.1),None,{}),
 'card':(lambda:rect(120,176,20,'#fdf0df',C['cream2']),None,{}),
 'card_off':(lambda:rect(120,176,20,'#f6efdf',None,col='#e2cbb0'),None,{}),
 'card_want':(lambda:rect(120,176,20,'#fce0d3','#f6cdbd'),None,{}),
 'big':(lambda:rect(374,264,24,'#e6e9c0',C['lawn2']),None,{}),
 'strip':(lambda:rect(374,66,22,'#fdf0df',C['cream2']),None,{}),
 'round':(lambda:rect(42,42,21,PAPER),None,{}),
 'heart':(lambda:heart(1,'#ee9f90','#dd8172'),None,{}),

 'water':(water,None,{}),
}
art.OUT=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../godot/art/shop')
if __name__=='__main__':sys.argv[1:]=[a for a in sys.argv[1:] if a in art.S] or list(art.S);art.main()
if __name__=='__main__':
    p=f'{art.OUT}/kinds.json';k=json.load(open(p))
    for n in sys.argv[1:]:
        if n not in('stall','low_fence','lights','lights_on','heart','heart_off','water'):k[n]['at'][1]=round(k[n]['at'][1]+(500 if n=='panel' else 300),2)
    json.dump(k,open(p,'w'),ensure_ascii=False,indent=1)
