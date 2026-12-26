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
C=art.C;SAND='#ecd0a8';SAND2='#d8b184';GOLD='#f2b184';GOLD2='#e39a6c'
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
    return at(0,0,s+'<circle cx=13 cy=-2.4 r=2.1 fill="#7a4d33"/><circle cx=13.6 cy=-3 r=.65 fill="#fff"/>'+f'<ellipse cx=11.5 cy=2.6 rx=2 ry=1.2 fill="#f0a48e" opacity=.7 />',.72)      # 只比池塘原本的小鱼大一点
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
art.S={
 'crate':(crate_front,crate_inside,dict(block=[76,26],hide=art.hide(0,-14,'half'),cat=dict(x=-8,y=-12,act=['sit','doze']))),
 'pinwheel':(stick,None,dict(block=[8,6],pivot=[0,round(WY*art.K,1)])),
 'pinwheel_wheel':(wheel,None,dict(part='pinwheel',pivot=[0,0])),
 'cushion':(cushion,None,dict(layer='ground',cat=dict(x=0,y=-24,act=['doze','sleep_curl','sit']))),
 'goldfish1':(lambda:gold(GOLD,GOLD2,'side','#fff6ec'),None,dict(part='goldfish',layer='ground')),
 'goldfish2':(lambda:gold('#fff6ec','#ecd0bd','cap','#ee9a80'),None,dict(part='goldfish',layer='ground')),
 'scratcher':(scratcher,None,dict(layer='ground',cat=dict(x=0,y=-20,act=['stretch','sit']))),
 'blanket':(blanket,None,dict(layer='ground',cat=dict(x=0,y=-36,act=['sleep_side','sleep_flat','sleep_paws','sleep_belly','sleep_curl']))),
 'mailbox':(mailbox,None,dict(block=[14,8])),
 'mailbox_letter':(lambda:mailbox(True),None,dict(block=[14,8],part='mailbox')),
 'diary':(diary,None,dict(on='chest')),
}
art.OUT=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../godot/art/items')
if __name__=='__main__':sys.argv[1:]=[a for a in sys.argv[1:] if a in art.S] or list(art.S);art.main()
