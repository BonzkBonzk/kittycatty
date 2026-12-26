#!/usr/bin/env python3
"""小店和故事要用的物品图。跟 art.py 同一套画法（同样的线、颜色、影子），所以摆在一起是一家人。
   python3 tools/yard/items.py            全部重画到 godot/art/items/
   python3 tools/yard/items.py crate ...  只重画这几件
只有图和资料，还没摆进庭院。kinds.json 的写法跟 art/yard/ 一样：原点 = 脚底线正中间，_s = 影子，_b = 后片（猫夹在中间）。
多出来的资料：cat = 猫的脚底放在哪里、适合什么动作；pivot = 转动的中心（都是庭院点）；part = 不单独卖，是哪一件的一部分。"""
import os,sys
import numpy as np
import art
from art import *
C=art.C;SAND='#ecd0a8';SAND2='#d8b184';GOLD='#f9a468';GOLD2='#e8884f'
P_=lambda x,y,q:[(x+a,y+b) for a,b in q]
def paw(x,y,k,c,q=.7):
    s=f'<ellipse cx={x} cy={y+2.4*k*q:.1f} rx={4.6*k:.1f} ry={3.8*k*q:.1f} fill="{c}"/>'
    for a,b in((-5.6,-1.6),(-2.1,-5),(2.1,-5),(5.6,-1.6)):s+=f'<ellipse cx={x+a*k:.1f} cy={y+b*k*q:.1f} rx={1.75*k:.1f} ry={2.2*k*q:.1f} fill="{c}"/>'
    return s

# ---- 水果木箱：空的，前后两层，猫坐在里面露出上半身
CW,CH=54,40
def plank(x0,x1,y0,y1,sk=0,c=None,d=None):
    return shape(poly([(x0,y0),(x1,y0),(x1-sk,y1),(x0+sk,y1)],2.5),c or C['wood'],d or C['wood2'],(-3,-4),1.6,2,.5)
def crate_front():
    s=sh(3,1,CW+5,8)+f'<rect x={-CW+3} y={-CH+3} width={2*CW-6} height={CH-6} fill="#a57853"/>'      # 板缝后面是暗的，不会漏出猫的白毛
    for i in range(3):s+=plank(-CW+i*.7,CW-i*.7,-CH+i*13.6,-CH+i*13.6+11.8,.6)
    for a,b,c in((-38,-34,18),(16,-35,17),(-40,-20,14),(26,-20,12),(-34,-7,20),(12,-6,20)):s+=stroke([(a,b),(a+c/2,b+1.4),(a+c,b)],1,GRAIN)
    for a in(-1,1):
        s+=shape(poly([(a*CW,-CH-3),(a*(CW-9),-CH-3),(a*(CW-10),1),(a*(CW-1.5),1)],2),'#e8c39d',C['wood'],(-2,-3),1.6,1.5,.3)
        for b in(-34,-20,-7):s+=f'<circle cx={a*(CW-5)} cy={b} r=1.4 fill="{C["line"]}"/>'
    s+=shape(poly([(-15,-33),(15,-33),(15,-9),(-15,-9)],4),C['cream'],C['cream2'],(-3,-3),1.4,2,.3)   # 纸标：一颗苹果
    s+=shape(smooth([(0,-25),(4,-27),(8,-24),(7.5,-17),(3.5,-12.5),(0,-13.5),(-3.5,-12.5),(-7.5,-17),(-8,-24),(-4,-27)]),'#eda596','#d98876',(-2,-2),1.3,1.2,.1)
    return s+stroke([(0,-25),(.6,-28),(2,-30)],1.4)+leaf(1,-27.5,.45,.7,C['leaf'],True)
def crate_inside():
    s=shape(poly([(-CW+1,-CH-15),(CW-1,-CH-15),(CW-1,-4),(-CW+1,-4)],3),'#b98a66','#a57853',(0,7),1.5,4,.4)
    for i in range(2):s+=plank(-CW+3,CW-3,-CH-15+i*13,-CH-4+i*13,0,'#cb9f7a','#b78a65')
    for a in(-1,1):s+=shape(poly([(a*(CW-1),-CH-18),(a*(CW-8),-CH-17),(a*(CW-8),-CH),(a*(CW+.5),-CH)],2),'#d9b08a',C['wood2'],(-2,-2),1.5,1.5,.3)
    return s
# ---- 小风车：杆子和风车分开两张，点了只转风车
WY=-78
def wheel():
    s='';r=28
    for i,(c,d) in enumerate((('pink','roof2'),('cream','cream2'),('water','water2'),('leaf','leaf2'))):
        a=np.pi/2*i;m=np.array([[np.cos(a),np.sin(a)],[-np.sin(a),np.cos(a)]])
        A=smooth([(0,0),(-2,-r*.5),(-1.5,-r),(8,-r*1.0),(18,-r*.84),(25,-r*.6),(15,-r*.34)])@m
        B=smooth([(0,0),(-2,-r*.5),(-1.5,-r),(6,-r*.78),(9,-r*.45)])@m
        s+=shape(A,C[c],C[d],(-2,-3),1.5,1.5,.25)+shape(B,C[d],w=1.2,amp=.15)
    return s+shape(ell(0,0,3.6,3.6,8),'#e9b777',w=1.3,amp=.1)
def stick():return sh(2,1,9,3)+shape(poly([(-2,WY),(2,WY),(2.3,1),(-2.3,1)],1.4),C['wood'],C['wood2'],(-1.4,0),1.4,1,.3)+tuft(-6,3,.7)+tuft(6,3,.6)
# ---- 软坐垫：中间凹下去，猫坐的地方
def cushion():
    s=sh(2,-5,62,14)
    low=smooth([(-50,-24),(-57,-13),(-61,-6),(-55,-1),(-30,2),(0,3),(30,2),(55,-1),(61,-6),(57,-13),(50,-24)])
    s+=shape(low,'#a9cdcb','#8ab3b4',(-3,-8),1.8,4,.4)                             # 下面一半，鼓鼓的
    top=smooth([(-51,-50),(-46,-49),(-24,-53),(0,-54),(24,-53),(46,-49),(51,-50),(51,-45),(55,-30),(62,-13),(61,-9),(55,-9),(30,-6),(0,-5),(-30,-6),(-55,-9),(-61,-9),(-62,-13),(-55,-30),(-51,-45)])
    e=soft(ell(0,-28,36,12),'#a3cbca',.85,6)+soft(ell(-16,-46,28,3.6),'#eff9f6',.95,3)+soft(ell(-44,-20,5,9),'#e2f1ee',.8,3)
    s+=shape(top,C['water'],'#a6cccb',(-4,-6),1.6,5,.4,e)
    for q in([(-55,-12),(-47,-16),(-41,-21)],[(55,-12),(47,-16),(41,-21)],[(-47,-47),(-41,-44),(-37,-40)],[(47,-47),(41,-44),(37,-40)],[(-50,-13),(-44,-14),(-38,-16)],[(50,-13),(44,-14),(38,-16)]):s+=stroke(q,1.2,'#86b0b1')
    s+=stroke([(-53,-6.2),(-28,-2.8),(0,-1.8),(28,-2.8),(53,-6.2)],2,C['cream'])      # 滚边
    for a in(-1,1):                                  # 前面两个角的小穗子
        for q in(-2,0,2):s+=stroke([(a*61,-9),(a*64+q*.6,-4),(a*65+q*1.5,2)],1.7,'#e9b777')
        s+=f'<circle cx={a*61.5} cy=-9 r=2.4 fill="#e9b777"/>'
    return s+paw(0,-28,1.8,C['cream'])
# ---- 池塘金鱼：两条，大尾巴，比池塘原本的小鱼漂亮
WET='<filter id=wet color-interpolation-filters=sRGB x=-20% y=-20% width=140% height=140%><feFlood flood-color="#bfe0de" flood-opacity=".2" /><feComposite in2=SourceAlpha operator=in result=t /><feMerge><feMergeNode in=SourceGraphic /><feMergeNode in=t /></feMerge></filter><filter id=deep color-interpolation-filters=sRGB x=-40% y=-40% width=180% height=180%><feFlood flood-color="#6ea3a6" /><feComposite in2=SourceAlpha operator=in /><feGaussianBlur stdDeviation=2.4 /></filter>'
def sunk(s,x=0,y=0,k=1):
    """在水里面：底下有影子，身上盖一层水色，背上有水光"""
    w=lambda P,o,t=1.2:f'<path d="{P}" fill=none stroke="#f6fcf9" stroke-width={t} stroke-linecap=round opacity={o} />'
    return at(x,y,WET+f'<g transform="translate(4 9) scale(.94)" opacity=.42><g filter="url(#deep)">{s}</g></g><g opacity=.9 filter="url(#wet)">{s}</g>'
      +w('M-13 1.5Q-7-1.5-1 1',.6)+w('M-27 4Q-20 1-13 4',.65)+w('M-20 12Q-13 9.5-6 12',.45),k)
def gold(c,d,patch,pc):
    s=''
    for q,o in(([(-13,0),(-22,-12),(-35,-17),(-33,-8),(-37,-1),(-26,1)],1),([(-13,1),(-24,3),(-36,5),(-34,12),(-30,18),(-20,11)],1)):
        s+=shape(smooth(q),'#fbdcc6' if patch!='cap' else '#fdeee4',c if patch!='cap' else '#f3cfc0',(3,2),1.7,3,.2)
        x,y=q[0];u,v=q[2] if q[1][1]<0 else q[4];s+=stroke([(x-6,y),((x+u)/2-2,(y+v)/2),(u+5,v-(v>0)*4+(v<0)*4)],1,d)
    s+=shape(smooth([(3,10),(-1,18),(-8,19),(-6,10)]),'#fbdcc6' if patch!='cap' else '#fdeee4',w=1.62,amp=.1)
    s+=shape(smooth([(-9,-10),(-6,-18),(2,-19),(7,-10)]),'#fbdcc6' if patch!='cap' else '#fdeee4',w=1.62,amp=.1)
    e=soft(ell(3,-6,9,3),'#fff3e8',.7,1.5)
    if patch=='cap':e+=soft(smooth([(3,-14),(18,-12),(17,-4),(8,-3)]),pc,1,.6)+soft(ell(-9,4,5,4),pc,.9,.6)
    else:e+=soft(smooth([(-2,-14),(-10,-10),(-8,0),(-1,3),(3,-5)]),pc,1,.6)
    s+=shape(smooth([(19,0),(14,-8),(4,-12),(-7,-9),(-15,-2),(-15,3),(-7,9),(4,12),(14,8)]),c,d,(-3,-4),1.95,2,.15,e)
    s+=stroke([(8,-6),(5,0),(8,6)],1,d)+shape(smooth([(1,2),(-6,5),(-9,10),(-2,9),(3,5)]),'#fbdcc6' if patch!='cap' else '#fdeee4',w=1.50,amp=.1)
    return sunk(at(0,0,s+'<circle cx=13 cy=-2.4 r=2.1 fill="#7a4d33"/><circle cx=13.6 cy=-3 r=.65 fill="#fff"/>'+f'<ellipse cx=11.5 cy=2.6 rx=2 ry=1.2 fill="#f0a48e" opacity=.7 />',.72))      # 只比池塘原本的小鱼大一点
# ---- 猫抓板：瓦楞纸做的扁扁一块，够猫整只趴上去伸懒腰
def scratcher():
    w=66;s=sh(3,-2,w+5,12)
    s+=shape(poly([(-w+5,-37),(w-5,-37),(w,-9),(w,0),(-w,0),(-w,-9)],6),C['roof'],C['roof2'],(-3,-6),1.8,3,.5)
    s+=stroke([(-w+3,-8.5),(0,-8),(w-3,-8.5)],1.4)
    T=lambda u,v:((w-11+3.4*v)*u,-33+20.5*v)
    global_=[T(-1,0),T(1,0),T(1,1),T(-1,1)];e=''
    for i in range(7):                               # 瓦楞：一行一行小波浪
        v=(i+.5)/7;x=np.linspace(-1,1,60);y=np.sin(np.arange(60)*1.57+i)*.02
        e+=line(np.array([T(a,v+b) for a,b in zip(x,y)]),1.1,False,col='#cda376')
    s+=shape(poly(global_,3),SAND,SAND2,(2,4),1.5,3,.3,e)
    for x in(20,27,34):s+=stroke([T((x-3)/55,.18),T(x/55,.5),T((x+1)/55,.84)],2.2,'#b98a66')      # 抓过的痕
    for x in(-34,-28):s+=stroke([T((x+3)/55,.25),T(x/55,.55),T((x-1)/55,.8)],1.9,'#b98a66')
    s+=paw(0,-3.6,.72,C['cream'],.8)
    for x,y in((52,5),(59,2),(45,7)):s+=shape(poly([(x-2.5,y-1),(x+2,y-1.6),(x+2.6,y+1),(x-2,y+1.2)],.8),SAND,w=1,amp=.1)
    return s
# ---- 野餐垫：格子布，够猫躺平
def blanket():
    N=lambda u,v:np.array([(73+9*v)*u+1.6*np.sin(v*7+u)+(-3 if u<0 else 2)*np.sin(v*3.1),-73+70*v+1.5*np.sin(u*5+v*2)+1.1*np.sin(u*11)*(v>.5)])
    ed=[N(u,0) for u in np.linspace(-1,1,16)]+[N(1,v) for v in np.linspace(0,1,10)[1:]]+[N(u,1) for u in np.linspace(1,-1,16)[1:]]+[N(-1,v) for v in np.linspace(1,0,10)[1:-1]]
    s=f'<polygon class=s points="{f(np.array(ed)*[1.02,1]+[2,4])}" fill="#c5cf95" opacity=.8 style="filter:blur(2.5px)"/>'
    e='';nu,nv=9,5
    for i in range(nu):
        for j in range(nv):
            k=(i%2)+(j%2)
            if k==2:continue
            u0,u1,v0,v1=-1+2*i/nu,-1+2*(i+1)/nu,j/nv,(j+1)/nv
            q=[N(a,v0) for a in np.linspace(u0,u1,6)]+[N(u1,b) for b in np.linspace(v0,v1,6)]+[N(a,v1) for a in np.linspace(u1,u0,6)]+[N(u0,b) for b in np.linspace(v1,v0,6)]
            e+=f'<polygon points="{f(q)}" fill="{"#eeab9d" if k==0 else "#f7cdc2"}"/>'
    P=even(np.array(ed+[ed[0]]),1.5);s+=shape(P,'#fff5ea','#e9b3a4',(-3,-4),1.7,4,.3,e+soft(smooth([N(-.7,.62),N(-.3,.7),N(.1,.62),N(-.3,.66)]),'#d98f80',.35,2))
    for u in np.linspace(-.97,.97,27):               # 流苏
        x,y=N(u,1);s+=stroke([(x,y),(x+art.R.uniform(-.8,.8),y+3),(x+art.R.uniform(-1.5,1.5),y+6)],1.7,'#e3a596')
    s+=shape(smooth([N(1,.72),N(.86,.86),N(.76,1),N(.8,.8)]),'#fbe3d8',C['roof2'],(-2,-2),1.5,1.5,.2)      # 一角翻起来
    return s
# ---- 猫耳信箱
def mailbox(letter=False):
    s=sh(2,1,17,4.5)+shape(poly([(-4,-42),(4,-42),(4.4,2),(-4.4,2)],2),C['wood'],C['wood2'],(-2.4,0),1.6,1.5,.4)+stroke([(-1,-32),(-.4,-22),(-1.4,-10)],1,GRAIN)
    for a in(-1,1):s+=shape(poly([(a*23,-72),(a*21,-96),(a*4,-81)],4),C['roof'],C['roof2'],(-3,-3),1.7,2,.3)+shape(poly([(a*19.5,-78),(a*18.4,-89),(a*10,-81)],3),'#fbdcd2',w=1.1,amp=.1)
    s+=shape(smooth([(-27,-44),(-28,-62),(-23,-78),(-10,-85),(10,-85),(23,-78),(28,-62),(27,-44),(20,-39),(-20,-39)]),C['roof'],C['roof2'],(-5,-6),1.8,3,.4,soft(ell(-13,-77,8,3),'#f9dcc8',1,1.5))
    s+=shape(poly([(-15,-71),(15,-71),(15,-64.5),(-15,-64.5)],3),'#b98a66','#8f6245',(0,3),1.5,1,.2)
    if letter:
        s+=shape(poly([(-11,-84),(11,-86),(12,-67),(-10,-66.5)],1.5),'#fff8ee',C['cream2'],(-2,-3),1.5,1.5,.2)+stroke([(-10,-83),(1,-75),(11,-85)],1.3)+'<circle cx=1 cy=-75.5 r=2.6 fill="#ea9c8c"/>'
        s+=shape(poly([(-16,-67.5),(16,-67.5),(16,-63.5),(-16,-63.5)],1.8),C['roof2'],w=1.3,amp=.2)
    s+=f'<ellipse cx=-8.5 cy=-56 rx=1.9 ry=2.4 fill="#7a4d33"/><ellipse cx=8.5 cy=-56 rx=1.9 ry=2.4 fill="#7a4d33"/><circle cx=-7.9 cy=-57 r=.7 fill="#fff"/><circle cx=9.1 cy=-57 r=.7 fill="#fff"/>'
    s+=shape(smooth([(-2,-53.6),(2,-53.6),(0,-51.2)]),'#e58f80',w=.9,amp=.05)+'<path d="M-5-49.2Q-3.4-46 0-48.2Q3.4-46 5-49.2" fill=none stroke="#a8734f" stroke-width=1.1 stroke-linecap=round />'
    for a in(-1,1):
        for b in(-54,-50):s+=stroke([(a*14,b),(a*18,b-.3),(a*22,b+(b+52)*.4)],1)
    return s+tuft(-9,4,.8)+tuft(10,4,.7)
# ---- 日记：合着的一本，压在木箱盖上
def diary():
    s=f'<ellipse class=s cx=1 cy=-1 rx=23 ry=4 fill="#b98a66" opacity=.55 style="filter:blur(1.6px)"/>'
    s+=shape(poly([(-21,-6),(21,-6),(21,0),(-21,0)],1.8),'#cf8173',w=1.4,amp=.2)
    s+=shape(poly([(-19,-7),(22,-7),(22,-1.8),(-19,-1.8)],1),'#fff5e6',C['cream2'],(0,-2),1.1,.8,.1)
    for b in(-5.2,-3.6):s+=stroke([(-17,b),(0,b+.2),(20,b)],.8,'#dcbd9c')
    s+=shape(poly([(-16,-25),(19,-25),(22.5,-6.5),(-21,-6.5)],2.2),'#e79c8d','#d08475',(-2,-3),1.6,2,.2)
    s+=stroke([(-12.6,-24),(-14.5,-16),(-16.4,-7.6)],1.4,'#c87768')
    m=even(cathead(0,0,20)/20*[9,6.6]+[2.4,-15.4],.5);s+=shape(m,C['cream'],w=1.3,amp=.05)
    s+='<circle cx=-1 cy=-15.4 r=.9 fill="#7a4d33"/><circle cx=5.8 cy=-15.4 r=.9 fill="#7a4d33"/><circle cx=2.4 cy=-13.6 r=.7 fill="#e58f80"/>'
    return s+shape(poly([(12,-2),(15.6,-2),(16,6),(13.8,4.3),(11.8,6)],.5),'#a9cdcb',w=1,amp=.05)
# ==== 第二批 ====
# ---- 石板路：一段四块，头尾可以接下一段
def path():
    s=''
    for x,y,a in((-72,-13,23),(-25,-20,21),(23,-11,23),(70,-19,21)):
        s+=art.stone(x,y,a,x in(-72,23),.5)
    for x,y in((-48,-8),(-2,-6),(47,-8),(-50,-29),(46,-29)):s+=tuft(x,y,.65)
    return s+blossom(1,-32,2.6,'cream',False)+blossom(-94,-3,2.4,'pink',False)
# ---- 木栅栏：矮矮一段圆木桩，猫躲后面露出半只
def wood_fence():
    s=sh(3,1,60,7);rail=lambda y:plank(-60,60,y,y+7,0,'#cb9f7a','#b78a65')
    s+=rail(-38)+rail(-16)
    for i,h in enumerate((49,43,47,41,46,42,48)):
        x=-51+i*17;w=6.8;t=np.linspace(np.pi,2*np.pi,9)
        s+=shape(poly([(x-w,0)]+[(x+w*np.cos(a),-h+w*.7*np.sin(a)) for a in t]+[(x+w,0)],1.5),C['wood'],C['wood2'],(-3,-2),1.7,2,.5)
        s+=shape(ell(x,-h-.5,w*.72,3,10),'#ecc9a5',w=1.1,amp=.1)+stroke([(x-1.5,-h+9),(x-.8,-h+17),(x-2,-h+25)],1,GRAIN)
        for y in(-34.5,-12.5):s+=f'<circle cx={x+2} cy={y} r=1.2 fill="{C["line"]}"/>'
    s+=stroke([(-58,-2),(-60,-14),(-52,-24),(-55,-36),(-46,-42)],1.7,GR)      # 一条小藤
    for x,y,a in((-60,-14,3.4),(-52,-24,.3),(-55,-34,3),(-47,-42,.2),(-57,-7,.2)):s+=leaf(x,y,a,.95,C['leaf'],True)
    s+=blossom(-53,-29,2.7,'pink',False)+blossom(-46,-45,2.7,'cream',False)
    for x in(-34,8,44):s+=tuft(x,3,.75)
    return s
# ---- 猫草盆：矮矮的盆，草弯弯的，有几根咬过
def cat_grass():
    s=sh(2,1,27,6);g=''
    for j,(m,c,w,lift) in enumerate(((13,'#9db473',3.6,1),(12,'#b2c487',3.8,.86),(9,'#cbdba2',3.4,.66))):   # 三排草，后面深前面浅
        for i in range(m):
            x=-19+38*(i+.5*(j%2))/(m-1+.5*(j%2));h=(27+4.5*np.sin(i*2.3+j))*lift*(.55 if j<2 and .1<x/19<.5 else 1);b=x*.5+3*np.sin(i*1.9+j)
            q=smooth([(x,-19),(x+b*.25,-19-h*.5),(x+b,-19-h)],False);n_=len(q);d=np.gradient(q,axis=0);N=np.c_[-d[:,1],d[:,0]]/(np.hypot(*d.T)[:,None]+1e-6)
            W=(w*.5*np.clip(1.15-np.linspace(0,1,n_)**2.6-.15,0,1))[:,None]
            g+=f'<polygon points="{f(np.vstack([q+N*(W+.75*np.clip(W/.6,0,1)),(q-N*(W+.75*np.clip(W/.6,0,1)))[::-1]]))}" fill="#87a05f"/><polygon points="{f(np.vstack([q+N*W,(q-N*W)[::-1]]))}" fill="{c}"/>'
    s+=shape(ell(0,-20,23.5,6),C['wood2'],w=1.4,amp=.2)+g
    s+=shape(smooth([(-25,-20),(-24,-8),(-19,0),(0,2.5),(19,0),(24,-8),(25,-20),(13,-16.5),(0,-15.5),(-13,-16.5)]),C['cream'],C['cream2'],(-4,-4),1.7,2.5,.3)
    s+='<circle cx=-6 cy=-9 r=1.4 fill="#7a4d33"/><circle cx=6 cy=-9 r=1.4 fill="#7a4d33"/><path d="M-3.2-6.6Q-1.8-4.4 0-6Q1.8-4.4 3.2-6.6" fill=none stroke="#a8734f" stroke-width=1 stroke-linecap=round />'
    return s+''.join(f'<ellipse cx={a*11} cy=-6.3 rx=2.6 ry=1.4 fill="#f3beb1" opacity=.8 />' for a in(-1,1))
# ---- 长椅：座位够高，猫趴得进去；椅背另外一层，猫也可以坐上去
def bench_back():
    s=''
    for a in(-1,1):s+=shape(poly([(a*62,-88),(a*55,-88),(a*55,-6),(a*62,-6)],2),'#cb9f7a','#b78a65',(-2,-2),1.6,1.5,.4)
    s+=soft(ell(0,-3,58,7),'#a9ba7c',.45,3)
    for y in(-86,-72):s+=plank(-66,66,y,y+11,0)
    for a,b,c in((-50,-81,20),(18,-80,22),(-30,-67,24),(28,-66,16)):s+=stroke([(a,b),(a+c/2,b+1.4),(a+c,b)],1,GRAIN)
    return s+shape(cathead(0,-74,8),C['cream'],C['cream2'],(-1.5,-2),1.4,1,.1)+'<circle cx=-2.8 cy=-74 r=1 fill="#7a4d33"/><circle cx=2.8 cy=-74 r=1 fill="#7a4d33"/>'
def bench():
    s=sh(3,1,72,8)
    for a in(-1,1):s+=shape(poly([(a*65,-50),(a*57,-50),(a*57,2),(a*64,2)],2),C['wood'],C['wood2'],(-2,-3),1.7,1.5,.4)
    s+=shape(poly([(-62,-62),(62,-62),(70,-50),(-70,-50)],2.5),'#e8c39d',C['wood'],(-3,-3),1.6,2,.4)
    for v in(.36,.68):s+=stroke([(-62-8*v,-62+12*v),(0,-62+12*v+.4),(62+8*v,-62+12*v)],1.2,C['wood2'])
    s+=plank(-70,70,-50.5,-43,0)
    for a in(-61,61):s+=f'<circle cx={a} cy=-47 r=1.4 fill="{C["line"]}"/>'
    return s
# ---- 庭院小灯：没亮的一张 + 亮的光另外一张（晚上才盖上去）
LY=-76
def lamp():
    s=sh(2,1,13,3.6)+shape(poly([(-3,LY+14),(3,LY+14),(3.4,0),(-3.4,0)],1.5),C['wood'],C['wood2'],(-2,0),1.6,1,.3)+shape(ell(0,0,10,3.6),'#e8decd','#cdbfa9',(-2,-2),1.5,1,.3)
    s+=shape(poly([(-10,LY-12),(10,LY-12),(13,LY+12),(-13,LY+12)],3),'#fdf1d6','#f1d7a4',(-3,-4),1.7,2,.3,soft(ell(-5,LY-2,2.6,7),'#fffdf6',1,1))
    s+=shape(smooth([(0,LY+7),(-3.6,LY+3),(0,LY-5),(3.6,LY+3)]),'#f4c983',w=1.1,amp=.1)
    for a in(-1,1):s+=stroke([(a*4.6,LY-12),(a*6,LY+12)],1.2)
    s+=shape(poly([(-14.5,LY+10.5),(14.5,LY+10.5),(13,LY+16),(-13,LY+16)],2),C['wood'],C['wood2'],(-2,-2),1.5,1,.2)
    for a in(-1,1):s+=shape(poly([(a*14.5,LY-13),(a*14,LY-27),(a*4,LY-19)],2),C['roof'],C['roof2'],(-2,-2),1.5,1,.2)     # 灯顶有猫耳
    return s+shape(poly([(-9,LY-21),(9,LY-21),(17,LY-11),(-17,LY-11)],3),C['roof'],C['roof2'],(-3,-3),1.6,1.5,.3)+tuft(-13,4,.65)+tuft(12,4,.6)
def lamp_glow():
    return soft(ell(0,LY,46,44),'#ffe3a0',.3,14)+soft(ell(0,LY,20,20),'#fff0bf',.5,6)+soft(ell(0,LY+1,6,8),'#fffbe8',.95,2.5)+soft(ell(0,2,52,13),'#ffe3a0',.4,8)
# ---- 多肉小盆栽
def rosette(x,y,r,c,d,tip):
    s=''
    for k,(q,m) in enumerate(((1,7),(.66,5),(.34,3))):
        for i in range(m):
            t=i*2*np.pi/m+k*.45+.3;P=smooth([(0,0),(.3,-.36),(.76,-.33),(1.04,0),(.76,.33),(.3,.36)])*r*q
            P=P@np.array([[np.cos(t),np.sin(t)],[-np.sin(t),np.cos(t)]])*[1,.8]
            s+=shape(P+[x,y],c,d,(-1.4,-1.8),1.2,.9,.08,soft(ell(x+r*q*np.cos(t),y+.8*r*q*np.sin(t),r*.16,r*.14,8),tip,.9,.7))
    return s
def succulent():
    s=sh(2,1,19,5)+shape(poly([(-15,-20),(15,-20),(11.5,0),(-11.5,0)],4),C['roof'],C['roof2'],(-3,-3),1.7,2,.4,soft(ell(-7,-9,2,6),'#f9dcc8',1,1))
    s+=shape(poly([(-18,-25),(18,-25),(18,-17.5),(-18,-17.5)],3),C['roof'],C['roof2'],(-2,-3),1.6,1.5,.3)
    s+=rosette(-13,-28.5,9.5,'#c9dcb6','#a3bf96','#f0b3a6')+rosette(13.5,-28.5,9,'#f3cfc5','#dda698','#e58f80')+rosette(0,-35.5,15.5,'#c2dccb','#97b9a8','#f0b3a6')
    return s
# ---- 向日葵：比猫高，三朵，猫坐在下面
def sunhead(x,y,r,tilt=0):
    s=''
    for k,(q,m,c) in enumerate(((1,14,'#eebb62'),(.88,13,'#f8d27f'))):
        for i in range(m):
            t=i*2*np.pi/m+k*.24+tilt;P=smooth([(.3,-.1),(.66,-.17),(1.02,0),(.66,.17),(.3,.1)])*r*q
            P=P@np.array([[np.cos(t),np.sin(t)],[-np.sin(t),np.cos(t)]])*[1,.95];s+=shape(P+[x,y],c,'#dd9f4b' if k==0 else '#eebb62',(-1.5,-2),1.2,1,.1)
    s+=shape(ell(x,y,r*.47,r*.45,12),'#b98258','#99653f',(-2,-3),1.5,1.5,.2)
    for i in range(16):
        a=i*2.4;d=r*.36*np.sqrt((i+.5)/16);s+=f'<circle cx={x+d*np.cos(a):.1f} cy={y+d*.95*np.sin(a):.1f} r=.95 fill="#7f5233" opacity=.75 />'
    return s
def bigleaf(x,y,a,k):
    P=smooth([(0,0),(7,-7),(17,-7),(28,0),(17,6),(7,5)])*k;m=np.array([[np.cos(a),np.sin(a)],[-np.sin(a),np.cos(a)]]);V=np.array([(2,0),(13,-.6),(24,0)])*k
    return shape(P@m+[x,y],C['leaf'],C['leaf2'],(-2,-3),1.5,1.5,.2)+stroke(V@m+[x,y],1.1,GR)
def sunflower():
    s=sh(3,1,36,7);T=((-23,-84,17,-.1),(25,-72,14.5,.2),(2,-118,21,0))
    for x,y,r,_ in T:s+=line(smooth([(x*.22,0),(x*.35,y*.4),(x*.85,y*.75),(x,y)],False),4.6,False,col='#93a968')+line(smooth([(x*.22,0),(x*.35,y*.4),(x*.85,y*.75),(x,y)],False),2.6,False,col='#b5c787')
    for x,y,a,k in((-6,-34,3.5,.95),(6,-30,-.35,1),(-12,-54,3.75,.75),(13,-48,-.55,.7),(2,-74,3.6,.75),(3,-82,-.5,.75)):s+=bigleaf(x,y,a,k)
    for q in T:s+=sunhead(*q)
    s+=shape(smooth([(-27,-1),(-17,-8),(0,-10),(18,-8),(28,-1),(14,4),(-13,4)]),'#d9b48f',C['wood2'],(-3,-3),1.6,2,.4)
    return s+tuft(-22,5,.8)+tuft(6,6,.7)+tuft(24,4,.8)
# ==== 第三批 ====
def holed(P,H,fill,shade,w=1.9,extra='',blur=4):
    """中间挖一个洞的形状：洞后面看得到后片和猫"""
    P=wob(P,.6);H=wob(H,.4);art.n+=1;i=art.n;d=f'M{f(P)}Z M{f(H)}Z'
    s=f'<clipPath id=h{i}><path clip-rule=evenodd d="{d}"/></clipPath><g clip-path="url(#h{i})"><path d="{d}" fill="{fill}" fill-rule=evenodd />'
    s+=f'<path fill-rule=evenodd fill="{shade}" style="filter:blur({blur}px)" d="M-900-900H1900V1900H-900Z M{f(P+np.array((-6,-6)))}Z"/>{extra}</g>'
    return s+line(P,w,taper=True)+line(H,w*.9,taper=True)
def star(x,y,r,c='#f9d98e',d='#e9b45f',w=1.4):
    a=np.arange(10)*np.pi/5-np.pi/2;q=np.where(np.arange(10)%2,r*.52,r)
    return shape(poly(np.c_[x+q*np.cos(a),y+q*np.sin(a)],r*.32),c,d,(-1.2,-1.6),w,.9,.1)
def ball(x,y,r,c,d):return shape(ell(x,y,r,r),c,d,(-1.6,-2),1.4,1.2,.15,soft(ell(x-r*.35,y-r*.4,r*.3,r*.22),'#fff',.8,.7))
def rod(P,w,c,d,lw=1.5):
    """粗细一样的棍子"""
    P=np.array(P,float);P=smooth(P,False) if len(P)>2 else even(np.array(P),1.5);g=np.gradient(P,axis=0);N=np.c_[-g[:,1],g[:,0]]/(np.hypot(*g.T)[:,None]+1e-6)
    return shape(even(np.vstack([P+N*w/2,(P-N*w/2)[::-1],(P+N*w/2)[:1]])),c,d,(-w*.25,-w*.2),lw,.8,.15)
# ---- 小雨伞：撑开插在地上，猫坐在下面
def umbrella():
    s=sh(4,2,48,9)+rod([(6,2),(0,-130)],4.6,'#e8c39d',C['wood'])
    top=(0,-140);X=np.array([-68,-43,-15,15,43,68.]);Y=-90+np.array([0,5,8,8,5,0])
    for k in(-1,1):s+=shape(smooth([(k*47,-116),(k*45,-146),(k*39,-147),(k*18,-133)]),'#f7d58f','#e9b768',(-3,-3),1.6,2,.2)+shape(poly([(k*41,-126),(k*41,-139),(k*30,-132)],2.5),'#f7c3b5',w=1,amp=.1)      # 猫耳
    for i in range(5):
        t=np.linspace(0,1,14)
        L=lambda x,y:np.c_[x*np.sin(t*np.pi/2)**.92,top[1]+(y-top[1])*(1-np.cos(t*np.pi/2))**.95]
        a=L(X[i],Y[i]);b=L(X[i+1],Y[i+1]);u=np.linspace(0,1,12)[1:-1];e=np.c_[X[i]+(X[i+1]-X[i])*u,Y[i]+(Y[i+1]-Y[i])*u-7*np.sin(np.pi*u)]
        P=even(np.vstack([a,e,b[::-1]]),1.2)
        s+=shape(P,'#fae3b0' if i%2 else '#f7d58f','#eec583' if i%2 else '#e9b768',(-4,-6),1.5,4,.3)
    for x,y in zip(X,Y):s+=ball(x,y+1.5,2,'#e9b777','#cf9550')
    return s+shape(poly([(-2.4,-149),(2.4,-149),(3,-138),(-3,-138)],1.5),C['wood'],w=1.3,amp=.1)+tuft(-3,4,.7)+tuft(15,4,.7)
# ---- 小帐篷：前后两层，猫钻进去只露出头
def tent_in():
    s=shape(poly([(0,-112),(64,-2),(-64,-2)],4),'#b08a72','#8d6a55',(0,14),1.5,9,.4)
    return s+soft(ell(0,-6,44,9),'#cfae93',.8,4)
def tent():
    s=sh(4,1,78,9)
    for a in(-1,1):s+=shape(poly([(a*2,-112),(a*7,-126),(a*10,-125),(a*5,-110)],1),C['wood'],w=1.3,amp=.1)
    e=''
    for a in(-1,1):
        for k in range(4):e+=soft(np.array([(a*(30+k*13),2),(a*(36+k*13),2),(a*1.5,-116),(a*.5,-116)]),'#f3beb1',.75,.4)
    s+=holed(poly([(0,-118),(74,0),(-74,0)],5),smooth([(0,-84),(10,-58),(24,-26),(33,-1),(0,2),(-33,-1),(-24,-26),(-10,-58)]),'#fff1e2','#ecd0b6',1.9,e,5)
    for a in(-1,1):                                  # 往两边卷起来的门帘
        s+=shape(smooth([(a*2,-86),(a*14,-60),(a*27,-34),(a*32,-22),(a*24,-20),(a*17,-34),(a*7,-60)]),C['pink'],C['roof2'],(-2,-3),1.5,2,.2)
        s+=shape(poly([(a*20,-27),(a*33,-31),(a*34,-26),(a*21,-22)],1.5),'#e9b777',w=1.2,amp=.1)
    s+=rod([(0,-117),(0,-148)],2.8,C['wood'],C['wood2'],1.3)+shape(smooth([(1.5,-148),(11,-149),(22,-143),(12,-139),(1.5,-137)]),'#a9cdcb',w=1.3,amp=.1)
    return s+tuft(-70,4,.8)+tuft(68,4,.8)+tuft(-44,5,.6)
# ---- 猫爬架：上面的台子够猫坐，中间一层可以踩
def plate(x,y,rx,ry,h,c,d,edge,ed):
    t=np.linspace(0,np.pi,30);P=np.vstack([np.c_[x+rx*np.cos(t),y+h+ry*np.sin(t)],np.c_[x-rx*np.cos(t),y-ry*np.sin(t)*0]])
    side=even(np.vstack([np.c_[x+rx*np.cos(t),y+h+ry*np.sin(t)],[(x-rx,y),(x+rx,y),(x+rx,y+h)]]))
    return shape(side,edge,ed,(-4,-3),1.7,2.5,.3)+shape(ell(x,y,rx,ry,18),c,d,(-3,-4),1.6,3,.3)
def rope_post(x,y0,y1,w):
    s=shape(poly([(x-w,y1),(x+w,y1),(x+w,y0),(x-w,y0)],1.5),SAND,SAND2,(-3,0),1.6,2,.3)
    for y in np.arange(y1+4,y0-1,4.2):s+=stroke([(x-w,y),(x,y+1.6),(x+w,y+.4)],1.15,'#c79c70')
    return s
def cat_tree():
    s=sh(4,2,56,14)+plate(0,-9,52,14,7,'#fbe3d8','#eec2b3',C['pink'],C['roof2'])
    s+=rope_post(24,-8,-100,6.5)+rope_post(-26,-8,-44,6.5)
    s+=plate(-24,-52,32,9,6.5,'#fbe3d8','#eec2b3',C['pink'],C['roof2'])
    s+=line(smooth([(-32,-98),(-33,-84),(-32,-72)],False),1.4,False)+ball(-32,-67,6,'#a9cdcb','#86b0b1')
    return s+plate(4,-106,50,14,8,'#fbe3d8','#eec2b3',C['pink'],C['roof2'])
# ---- 新款逗猫棒：尾端一条布做的小鱼
def toy_fish(x=0,y=0,a=0):
    s=shape(smooth([(-13,0),(-24,-9),(-22,0),(-24,9)]),'#f9c98a','#e5a55f',(-2,-2),1.5,1,.1)
    s+=shape(smooth([(15,0),(10,-8),(0,-10.5),(-10,-6),(-15,0),(-10,6),(0,10.5),(10,8)]),'#a9d0d2','#83b1b4',(-2,-3),1.7,1.8,.2,soft(poly([(4,-14),(20,-14),(20,14),(4,14),(7,0)],2),'#fff1e2',1,.4))
    for k in(-6,-1):s+=stroke([(k,-5),(k+2.6,0),(k,5)],1.1,'#6f9fa3')
    s+='<circle cx=9.5 cy=-2 r=1.7 fill="#7a4d33"/><circle cx=10 cy=-2.6 r=.6 fill="#fff"/>'
    return f'<g transform="translate({x} {y}) rotate({a})">{s}</g>'
def wand(full=True):
    s=rod([(-34,-17),(-10,-45),(22,-86)],4,'#e8c39d',C['wood'])+rod([(-50,3),(-41,-8),(-31,-20)],8,C['pink'],C['roof2'],1.6)
    for x,y in((-46.5,-1),(-40.5,-8.5),(-34.5,-16)):s+=stroke([(x-3,y-2.6),(x,y-.4),(x+3,y+2.4)],1.3,'#fff1e2')
    s+=ball(-51,4.5,3.2,'#e9b777','#cf9550')
    s+=ball(22,-86,2.6,'#e9b777','#cf9550')
    if full:
        s+=line(smooth([(22,-86),(40,-84),(50,-66),(48,-48),(50,-41)],False),1.3,False,col='#d99c86')+toy_fish(50,-26,78)
        s+=ball(50,-41,2.6,'#f3beb1','#e4ac8c')
    return s
# ---- 风铃：挂在小木架上。铃另外一张，点了会晃
BELL=(20,-104)
def chime_stand():
    s=sh(-14,2,15,4)
    P=smooth([(-18,0),(-18,-60),(-16,-100),(-4,-116),(12,-115),(20,-106)],False);s+=rod([(-17,-82),(-11,-97),(-2,-113)],2.8,C['wood'],C['wood2'],1.2)+rod([(-18,0),(-18,-60),(-16,-98),(-4,-115),(11,-114),(20,-105)],4.8,C['wood'],C['wood2'])+shape(ell(-18,1,10,3.6),'#e8decd','#cdbfa9',(-2,-2),1.5,1,.3)
    s+=stroke([(-21,-4),(-23,-22),(-16,-34),(-21,-48)],1.6,GR)
    for x,y,a in((-23,-16,3.3),(-17,-32,.2),(-20,-46,3)):s+=leaf(x,y,a,.9,C['leaf'],True)
    return s+tuft(-30,4,.7)+tuft(-6,4,.7)
def bell():
    s=stroke([(0,0),(0,8)],1.6)+line(np.c_[np.zeros(30),np.linspace(26,46,30)],1.2,False,col='#d99c86')
    s+=shape(poly([(-6,46),(6,46),(6,76),(-6,76)],1.2),'#fff1e2','#efd5bd',(-2,-3),1.5,1.5,.3)+shape(cathead(0,56,3.8),'#ea9c8c',w=.9,amp=.05)+stroke([(0,63),(.4,68),(0,72)],1.1,'#d99c86')
    t=np.linspace(-.72,np.pi+.72,50);P=even(np.vstack([np.c_[17*np.cos(t),21-15.5*np.sin(t)],[(17*np.cos(-.72),21-15.5*np.sin(-.72))]]))
    s+=shape(P,'#e2f0f0','#a9d0d2',(-3,-4),1.7,2.5,.2,soft(ell(-7,13,4,3),'#ffffff',.95,1)+soft(ell(0,31,13,2.4),'#a9d0d2',.7,1.2))
    s+=at(1,21,shape(smooth([(8,0),(3,-4),(-4,-2),(-10,-5),(-8,0),(-10,5),(-4,2),(3,4)]),'#f2a58c',w=1.1,amp=.05)+'<circle cx=4 cy=-.8 r=.8 fill="#7a4d33"/>',.85)
    return s+ball(0,33,2.6,'#e9b777','#cf9550')
# ---- 吊床：布分前后两边，猫陷在中间
def ham(y0,y1,n=40):t=np.linspace(-1,1,n);return np.c_[t*72,y1+(y0-y1)*np.abs(t)**2.1]
def hammock_back():
    s=''
    for a in(-1,1):
        s+=shape(poly([(a*88,-84),(a*96,-84),(a*98,2),(a*89,2)],2.5),C['wood'],C['wood2'],(-3,-1),1.8,2,.5)+shape(ell(a*92,-84,4.6,2.4,10),'#ecc9a5',w=1.2,amp=.1)
    P=even(np.vstack([ham(-66,-36),ham(-60,-15)[::-1]]));s+=shape(P,'#a9cdcb','#86b0b1',(0,7),1.6,4,.3)
    for a in(-1,1):
        for b in(-66,-60,-55):s+=line(smooth([(a*89,-72),(a*80,(b-72)/2-.5),(a*71,b)],False),1.7,False)
    return s
def hammock():
    s=sh(2,2,78,9);A=ham(-60,-22);B=ham(-55,-6);P=even(np.vstack([A,B[::-1]]));e=''
    for k in range(-5,6,2):
        q=[(a*72*(k+j)/6.2,0) for a in(1,) for j in(-.45,.45)];x0,x1=q[0][0],q[1][0]
        e+=f'<polygon points="{x0:.1f},-70 {x1:.1f},-70 {x1*1.02:.1f},4 {x0*1.02:.1f},4" fill="#fff1e2" opacity=.9 />'
    s+=shape(P,C['water'],C['water2'],(-3,-6),1.8,5,.4,e+soft(ell(8,-7,50,6),'#8fb8b8',.4,4))
    for i in range(3,len(B)-2,3):x,y=B[i];s+=stroke([(x,y),(x,y+2.6),(x+.5,y+5)],1.4,'#e9b777')
    return s+tuft(-100,4,.8)+tuft(98,4,.8)
# ---- 小拱桥：桥面和后栏一层，前栏一层，猫从中间走过去
def arc(y,h,w=98,n=60):t=np.linspace(-1,1,n);return np.c_[t*w,y-h*(1-t*t)]
def rail(y,h,w=90):
    s='';
    for t in np.linspace(-.92,.92,6):
        x=t*w*1.03;b=y-h*(1-t*t);s+=shape(poly([(x-3,b-27),(x+3,b-27),(x+3,b+2),(x-3,b+2)],1.8),C['cream'],C['cream2'],(-2,-2),1.5,1.2,.2)+ball(x,b-29,3.1,'#f0c3a6','#e4ac8c')
    for k in(-20,-9):
        a=arc(y+k-2.2,h,w);c=arc(y+k+2.2,h,w);s+=shape(even(np.vstack([a,c[::-1]])),C['cream'],C['cream2'],(-1,-2),1.4,1,.2)
    return s
def bridge_back():
    s=rail(-20,30,88);A=arc(-20,30,96);B=arc(-1,28,104);s+=shape(even(np.vstack([A,B[::-1]])),'#e8c39d',C['wood'],(0,-7),1.8,4,.4)
    for t in np.linspace(-.9,.9,17):s+=stroke([(t*96,-20-30*(1-t*t)),(t*100,-10.5-29*(1-t*t)),(t*104,-1-28*(1-t*t))],1.2,C['wood2'])
    return s
def bridge():      # 影子只在两边桥脚，中间留空，架在水上才不会有一条草色
    s=(soft(ell(-90,4,26,5),'#c5cf95',.8,2)+soft(ell(94,4,26,5),'#c5cf95',.8,2)).replace('<polygon','<polygon class=s')
    A=arc(-1,28,104);B=arc(3,20,70);P=even(np.vstack([A,[(104,5),(74,5)],B[::-1],[(-74,5),(-104,5)]]))
    s+=shape(P,C['wood'],C['wood2'],(-3,-5),1.8,3,.4)+rail(0,28,97)
    return s+tuft(-108,6,.9)+tuft(107,6,.9)+tuft(-80,8,.6)+tuft(84,8,.6)
# ---- 小木屋：前面有门洞，猫在里面睡
def cabin_in():
    s=shape(poly([(-52,-66),(52,-66),(52,-2),(-52,-2)],2),'#a37c63','#85624d',(0,12),1.5,8,.3)
    return s+shape(ell(0,-7,42,8.5),'#f3beb1','#dd9d8d',(0,-3),1.4,2,.3)
def cabin():
    s=sh(5,1,76,10);e=''
    for y in(-16,-30,-44,-58,-72):e+=line(wob(np.c_[np.linspace(-62,62,90),np.full(90,y)],.7,40,False),1.4,False,col=C['wood2'])
    t=np.linspace(0,np.pi,26);H=even(np.vstack([np.c_[35*np.cos(t),-30-32*np.sin(t)],[(-35,-2),(35,-2),(35,-30)]]))
    s+=holed(poly([(-60,-70),(0,-112),(60,-70),(60,1),(-60,1)],2.5),H,'#e3ba93',C['wood2'],1.9,e,5)
    a=np.vstack([np.c_[39.5*np.cos(t),-30-36.5*np.sin(t)],np.c_[-35*np.cos(t),-30-32*np.sin(t)]]);F=even(np.vstack([[(39.5,0)],a[:26],[(-39.5,0),(-34.5,0)],a[26:],[(34.5,0)],[(39.5,0)]]))
    s+=shape(F,C['cream'],C['cream2'],(-2,-2),1.5,1.5,.2)
    for k in(-1,1):                                  # 屋顶：两片，三排瓦
        R_=[(0,-132),(k*80,-74),(k*74,-60),(0,-114)];s+=shape(poly(R_,3),C['roof'],C['roof2'],(-3,-5),1.8,3,.4)
        for v in(.36,.7):s+=stroke([(k*2,-132+18*v+1),(k*40,-103+16*v),(k*77,-74+14*v)],1.2,'#d99c7c')
        for i in range(1,9):
            u=i/9;x=k*80*u;y=-132+58*u
            for j,v in enumerate((.02,.38,.72)):
                if (i+j)%2:s+=stroke([(x,y+17*v),(x-k*.5,y+17*v+5)],1.1,'#d99c7c')
    s+=shape(cathead(0,-88,10),C['cream'],C['cream2'],(-2,-2),1.5,1.2,.1)+'<circle cx=-3.6 cy=-88 r=1.2 fill="#7a4d33"/><circle cx=3.6 cy=-88 r=1.2 fill="#7a4d33"/><circle cx=0 cy=-85.6 r=.9 fill="#e58f80"/>'
    return s+tuft(-64,4,.9)+tuft(62,4,.9)+blossom(-71,-2,3,'pink',False)+blossom(72,-1,3,'cream',False)
# ---- 小喷泉
def fountain():
    s=sh(5,2,72,14);st,sd='#eee3d3','#cfc0aa'
    s+=shape(even(np.vstack([np.c_[(65-7*np.linspace(0,1,12)**1.6),np.linspace(-26,-8,12)],np.c_[58*np.cos(np.linspace(0,np.pi,40)),-8+19*np.sin(np.linspace(0,np.pi,40))],np.c_[-(65-7*np.linspace(1,0,12)**1.6),np.linspace(-8,-26,12)],[(65,-26)]])),st,sd,(-5,-6),1.8,4,.5)+shape(ell(0,-26,65,17,18),'#f7efe3',sd,(-3,-3),1.7,2,.4)
    s+=shape(ell(0,-25,56,12.5,16),C['water'],C['water2'],(4,5),1.4,4,.3)
    for x,w_ in((-50,8),(-30,9),(-8,9),(16,9),(38,9)):s+=stroke([(x,-1+6*(1-abs(x+4)/60)),(x+w_*.5,1+6*(1-abs(x+4)/60)),(x+w_,-1+6*(1-abs(x+4)/60))],1.1,'#c3ae95')
    s+=shape(poly([(-9,-62),(9,-62),(12,-24),(-12,-24)],3),st,sd,(-3,0),1.6,2,.3)
    s+=shape(smooth([(-31,-68),(-24,-58),(-8,-52),(8,-52),(24,-58),(31,-68)]),st,sd,(-4,-4),1.7,2.5,.3)+shape(ell(0,-68,31.5,8,14),'#f7efe3',sd,(-2,-2),1.6,1.5,.3)+shape(ell(0,-67.5,26,5.6,14),C['water'],C['water2'],(2,3),1.2,2,.2)
    wa=lambda Q,w=3,o=.95:f'<g opacity={o}>'+line(smooth(Q,False),w+1.6,False,col='#9cc6c4')+line(smooth(Q,False),w,False,col='#e6f5f2')+'</g>'
    for a in(-1,1):
        s+=wa([(a*27,-66),(a*36,-60),(a*40,-44),(a*41,-27)],4.4)+wa([(a*15,-62.5),(a*18.5,-50),(a*19.5,-22)],3.8)
        s+=wa([(0,-90),(a*8,-94),(a*14,-84),(a*16,-69)],2.6)
    s+=wa([(0,-68),(.4,-80),(0,-93)],3.6)
    for x,y,r in((41,-26,9),(-41,-26,9),(20,-20,8),(-20,-20,8)):s+=stroke([(x+r*np.cos(t),y+r*.36*np.sin(t)) for t in np.linspace(.2,2.9,9)],1.4,'#f6fcf9')
    for x,y in((-7,-99),(8,-100),(1,-104),(-19,-88),(20,-87)):s+=shape(ell(x,y,1.7,2.1,8),'#e6f5f2',w=1,amp=.05)
    return s+tuft(-66,5,.8)+tuft(64,5,.8)
# ---- 星星灯串：没亮一张，光另外一张
SW=np.array([(-94,-104),(-50,-86),(0,-79),(50,-86),(94,-104)],float)
STARS=[(.12,'#f9d98e','#e9b45f'),(.31,'#f7c3b5','#e59c8a'),(.5,'#f9d98e','#e9b45f'),(.69,'#bfe0de','#8fbfbe'),(.88,'#f9d98e','#e9b45f')]
def star_lights():
    s=sh(-94,2,12,4)+sh(96,2,12,4);L=smooth(SW,False)
    for a in(-1,1):
        s+=shape(poly([(a*94-3.6,-108),(a*94+3.6,-108),(a*94+4,1),(a*94-4,1)],2),C['wood'],C['wood2'],(-2.4,0),1.7,1.5,.4)+ball(a*94,-111,4.4,C['roof'],C['roof2'])+tuft(a*94-9,4,.7)+tuft(a*94+9,4,.7)
    s+=line(L,2,False,col='#b98a66')
    for t,c,d in STARS:
        x,y=L[int(t*(len(L)-1))];s+=stroke([(x,y),(x,y+5)],1.5,'#b98a66')+shape(poly([(x-2.4,y+3),(x+2.4,y+3),(x+2.4,y+7),(x-2.4,y+7)],1),'#e8c39d',w=1.1,amp=.05)+star(x,y+16,10.5,c,d,1.6)
    return s
def star_glow():
    s='';L=smooth(SW,False)
    for t,c,d in STARS:x,y=L[int(t*(len(L)-1))];s+=soft(ell(x,y+16,26,26),'#ffe3a0',.42,8)+soft(ell(x,y+16,11,11),'#fff3c9',.75,3)
    return s+soft(ell(0,4,96,12),'#ffe3a0',.3,9)
art.S={
 'umbrella':(umbrella,None,dict(block=[14,10],cat=dict(x=0,y=8,act=['sit','doze']))),
 'tent':(tent,tent_in,dict(block=[104,22],hide=art.hide(0,-10,'half'),cat=dict(x=-30,y=-4,act=['sleep_paws','sleep_curl']))),
 'cat_tree':(cat_tree,None,dict(block=[72,22],cat=dict(x=6,y=-144,act=['sit','doze','sleep_curl']))),
 'wand':(wand,None,dict(part='toy')),
 'wand_stick':(lambda:wand(False),None,dict(part='wand',pivot=[31,-120])),
 'wand_fish':(toy_fish,None,dict(part='wand')),
 'chime':(chime_stand,None,dict(block=[14,8],pivot=[round(BELL[0]*art.K,1),round(BELL[1]*art.K,1)])),
 'chime_bell':(bell,None,dict(part='chime',pivot=[0,0])),
 'hammock':(hammock,hammock_back,dict(block=[136,14],hide=art.hide(0,-27,'half'),cat=dict(x=0,y=-26,act=['sleep_curl','sleep_side','sleep_flat']))),
 'bridge':(bridge,bridge_back,dict(block=[146,20],hide=art.hide(0,-62,'half'),cat=dict(x=0,y=-61,act=['walk','sit']),walk=dict(half=138,ends=-14,top=-61))),
 'cabin':(cabin,cabin_in,dict(block=[88,26],hide=art.hide(0,-12,'half'),cat=dict(x=-14,y=-7,act=['sleep_curl','sleep_paws']))),
 'fountain':(fountain,None,dict(block=[92,26])),
 'star_lights':(star_lights,None,dict(block=[136,8])),
 'star_lights_glow':(star_glow,None,dict(part='star_lights')),
 'path':(path,None,dict(layer='ground')),
 'wood_fence':(wood_fence,None,dict(block=[86,10],hide=art.hide(0,-14,'half'),cat=dict(x=0,y=-10,act=['sit']))),
 'cat_grass':(cat_grass,None,dict(block=[34,12])),
 'bench':(bench,bench_back,dict(block=[98,22],hide=art.hide(0,-10,'half'),cat=dict(x=0,y=-3,act=['sleep_flat','sleep_paws']),seat=dict(x=0,y=-76,act=['sit','doze']))),
 'lamp':(lamp,None,dict(block=[14,8])),
 'lamp_glow':(lamp_glow,None,dict(part='lamp')),
 'succulent':(succulent,None,dict(block=[24,10])),
 'sunflower':(sunflower,None,dict(block=[36,12],cat=dict(x=0,y=12,act=['sit']))),
 'crate':(crate_front,crate_inside,dict(block=[76,26],hide=art.hide(0,-14,'half'),cat=dict(x=-8,y=-12,act=['sit','doze']))),
 'pinwheel':(stick,None,dict(block=[8,6],pivot=[0,round(WY*art.K,1)])),
 'pinwheel_wheel':(wheel,None,dict(part='pinwheel',pivot=[0,0])),
 'cushion':(cushion,None,dict(layer='ground',cat=dict(x=0,y=-24,act=['doze','sleep_curl','sit']))),
 'goldfish1':(lambda:gold(GOLD,GOLD2,'side','#fff6ec'),None,dict(part='goldfish',layer='ground')),
 'goldfish2':(lambda:gold('#fff6ec','#ecd0bd','cap','#f08a6a'),None,dict(part='goldfish',layer='ground')),
 'scratcher':(scratcher,None,dict(layer='ground',cat=dict(x=0,y=-20,act=['stretch','sit']))),
 'blanket':(blanket,None,dict(layer='ground',cat=dict(x=0,y=-36,act=['sleep_side','sleep_flat','sleep_paws','sleep_belly','sleep_curl']))),
 'mailbox':(mailbox,None,dict(block=[14,8])),
 'mailbox_letter':(lambda:mailbox(True),None,dict(block=[14,8],part='mailbox')),
 'diary':(diary,None,dict(on='chest')),
}
art.OUT=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../godot/art/items')
if __name__=='__main__':sys.argv[1:]=[a for a in sys.argv[1:] if a in art.S] or list(art.S);art.main()
