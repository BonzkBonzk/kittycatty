#!/usr/bin/env python3
"""信和小纸条的图。跟 art.py 同一套画法。
   python3 tools/yard/post_art.py [名字 ...]   画到 godot/art/post/
大小写成庭院点（除以 K 才是画图单位）。原点：小的（信、小纸条、图标、邮戳）= 正中间；大张的纸 = 左上角。"""
import os,sys
import art
from art import *
C=art.C;PAPER='#fffaf0';INK='#cf9d78'
u=lambda *P:np.array(P,float)/K                       # 庭院点 -> 画图单位
TALL=('sheet','pocket','flap','warn_box','note_cream','note_pink','note_mint','label')          # 图纸下半边不够高，往上画 500 点，存好再搬回来
UP=500
def box(w,h,r,fill,shade,y0=0,lw=1.7,extra=''):
    a=w/2;P=poly(u((-a,y0),(a,y0),(a,y0+h),(-a,y0+h)),r/K);s=f'<polygon points="{f(P+[0,2.4])}" fill="#a0784f" opacity=.2 style="filter:blur(2.4px)"/>'
    old=C['line'];C['line']=INK;s+=shape(P,fill,shade,(-3,-4),lw,3,.6,extra);C['line']=old
    return s
def paw(x,y,k,c,o=1):
    s=f'<g opacity={o} fill="{c}">'+f'<polygon points="{f(smooth([(x-5*k,y+4*k),(x-4*k,y-.5*k),(x,y-2.4*k),(x+4*k,y-.5*k),(x+5*k,y+4*k),(x,y+4.6*k)]))}"/>'
    for a,b,r in((-6.4,-2.2,1.9),(-2.5,-6.2,2.1),(2.5,-6.2,2.1),(6.4,-2.2,1.9)):s+=f'<ellipse cx={x+a*k} cy={y+b*k} rx={r*k} ry={r*1.25*k} />'
    return s+'</g>'
def seal(x,y,r):
    """火漆：猫头形状"""
    s=shape(cathead(x,y,r),'#ea9c8c','#d98273',(-1.6,-2),1.4,1.2,.15)
    return s+''.join(f'<ellipse cx={x+a*r*.36} cy={y+r*.05} rx={r*.09} ry={r*.12} fill="#8a5a3c"/>' for a in(-1,1))+f'<path d="M{x-r*.2} {y+r*.32}Q{x-r*.1} {y+r*.46} {x} {y+r*.34}Q{x+r*.1} {y+r*.46} {x+r*.2} {y+r*.32}" fill=none stroke="#8a5a3c" stroke-width={max(.7,r*.08)} stroke-linecap=round />'
def letter():
    """飘着的一封信，44 x 31"""
    s=shape(poly(u((-24,-16),(24,-16),(24,17),(-24,17)),2.4),'#fff8ee',C['cream2'],(-2,-3),1.6,1.6,.25)
    s+=stroke(u((-23,16),(-5,1)),1.1,'#dcb492')+stroke(u((23,16),(5,1)),1.1,'#dcb492')
    s+=shape(poly(u((-23.6,-16),(23.6,-16),(1.5,5),(-1.5,5)),2.4),'#fdeedd','#f0d6ba',(-1,-2),1.4,1.2,.2)
    return s+seal(0,1.2,5.4)
def letter_back():
    """信的背面：贴着一张小邮票，两行地址"""
    s=shape(poly(u((-24,-16),(24,-16),(24,17),(-24,17)),2.4),'#fff8ee',C['cream2'],(-2,-3),1.6,1.6,.25)
    s+=shape(poly(u((10,-11),(19.5,-11),(19.5,0),(10,0)),1.2),'#f6cfc0','#efb9a5',(-1,-1),1,.8,.1)+paw(10.5,-3.4,.42,'#d98273')
    return s+stroke(u((-17,-1),(-2,-.6)),1.2,'#dcb492')+stroke(u((-17,6),(5,6.4)),1.2,'#dcb492')
def sheet():
    """信纸 366 x 452，两道折痕"""
    e=''
    for y in(150,300):e+=soft(poly(u((-190,y-UP),(190,y-UP),(190,y+14-UP),(-190,y+14-UP)),1),'#efdcc2',.55,4)+stroke(u((-181,y-UP),(0,y+.8-UP),(181,y-UP)),1,'#ead3b6')
    return box(366,452,12,PAPER,'#f7ead6',-UP,1.8,e)
def pocket():
    """信封前面那一片 398 x 142：中间低下去，信纸从里面露出来"""
    P=poly(u((-199,-UP),(-6,86-UP),(6,86-UP),(199,-UP),(199,142-UP),(-199,142-UP)),12)
    s=f'<polygon points="{f(P+[0,2.4])}" fill="#a0784f" opacity=.25 style="filter:blur(3px)"/>'+shape(P,'#f8d9cb','#efc3b2',(-4,-5),2,4,.6)
    s+=stroke(u((-190,134-UP),(-60,70-UP)),1.3,'#dda893')+stroke(u((190,134-UP),(60,70-UP)),1.3,'#dda893')
    return s+seal(0,(88-UP)/K,19)
def flap():
    """信封后面那一片 398 x 136"""
    P=poly(u((-199,-UP),(199,-UP),(199,136-UP),(-199,136-UP)),12)
    return shape(P,'#efc3b2','#e3b09d',(-4,-5),2,4,.6)
def warn():
    """警告：红色圆角三角形，里面一个「！」"""
    s=shape(poly([(0,-17),(18,14),(-18,14)],6),'#e8705c','#cf5444',(-2,-3),1.8,2,.4)
    return s+f'<polygon points="{f(smooth([(-2.5,-7),(0,-8.4),(2.5,-7),(1.5,4),(0,4.8),(-1.5,4)]))}" fill="#fffaf0"/><ellipse cx=0 cy=8.6 rx=2.1 ry=2.1 fill="#fffaf0"/>'
def warn_box():
    """警告的牌子 326 x 226，红边"""
    P=poly(u((-163,-UP),(163,-UP),(163,226-UP),(-163,226-UP)),16);old=C['line'];C['line']='#dc6552'
    s=shape(P,'#fffaf0','#fbe0d6',(-3,-4),2.6,4,.6);C['line']=old
    return s
def red():
    """红色按钮 92 x 40，跟 chip_on 一样大"""
    return shape(ell(0,0,33,14.2),'#e8705c','#cf5444',(-2,-3),1.7,2,.6)
def stamp(w,h,fill,shade):
    """齿边的邮票，原点正中间"""
    def side(a,b,m):
        t=np.linspace(0,1,m*8,endpoint=False)[:,None];P=a+(b-a)*t;d=(b-a)/np.hypot(*(b-a));N=np.array([-d[1],d[0]])
        q=(t*m)%1;return P+N*np.clip(np.sin(np.pi*np.clip((q-.22)/.56,0,1)),0,1)*2.6/K
    c=u((-w/2,-h/2),(w/2,-h/2),(w/2,h/2),(-w/2,h/2));m=[round(w/10),round(h/10)]
    P=even(np.vstack([side(c[i],c[(i+1)%4],m[i%2]) for i in range(4)]+[c[:1]]),.8)
    s=f'<polygon points="{f(P+[.3,1.8])}" fill="#a0784f" opacity=.22 style="filter:blur(1.4px)"/>'+shape(P,PAPER,w=1.3,amp=.12)
    return s+shape(poly(u((-w/2+7,-h/2+7),(w/2-7,-h/2+7),(w/2-7,h/2-7),(-w/2+7,h/2-7)),4),fill,shade,(-2,-3),1.1,2,.2)
def mark():
    """邮戳：圆圈里一个猫脚印，右边三条波浪"""
    c='#c4705f';s='<g opacity=.82>'
    for r in(21,16.5):
        P=ell(0,0,r/K,r/K);s+=line(wob(P,.35,20),1.7 if r==21 else 1.1,col=c)
    s+=paw(0,.6,1.12,c)
    return s+'</g>'
NW,NH=382,186
def note(fill,shade):
    """大张的小纸条 382 x 186：右下角卷起来一点"""
    a=NW/2;h=NH-UP
    P=poly(u((-a,-UP),(a,-UP),(a,h-26),(a-30,h),(-a,h)),4)
    s=f'<polygon points="{f(P+[1,4])}" fill="#6d4630" opacity=.42 style="filter:blur(4px)"/>'+shape(P,fill,shade,(-3,-4),1.9,3.4,.8)
    return s+shape(smooth(u((a,h-26),(a-17,h-22),(a-26,h-18),(a-30,h))),'#fffdf6',shade,(-1,-1),1.4,1,.15)
def bark():
    """放大的树干，铺满整个画面：中间干净，纹路和树节只在两边，才不会抢纸条的字"""
    L,T,r_,b_=-224,-396,224,112;s=f'<rect x={L} y={T} width={r_-L} height={b_-T} fill="#cf9f78"/>'
    for x,w,c,o in((-60,70,'#dcb08a',.9),(70,60,'#d8aa83',.8),(-190,46,'#b27f59',.75),(196,50,'#aa7752',.8),(-128,16,'#bd8a64',.45),(134,18,'#bd8a64',.45)):s+=soft(ell(x,(T+b_)/2,w,320),c,o,18)
    for x,k in((-205,1),(-184,.8),(-160,1),(-146,.6),(152,.7),(168,1),(190,.8),(208,1),(-112,.45),(112,.45),(-40,.3),(52,.3)):
        y=T+R.uniform(0,60)
        while y<b_:
            l=R.uniform(70,170)*(1 if k>.5 else .55);d=R.uniform(-4,4)
            s+=stroke([(x+R.uniform(-2,2),y),(x+d,y+l*.35),(x-d*.6,y+l*.7),(x+R.uniform(-2,2),y+l)],1.2+1.5*k,'#a8734f' if k>.5 else '#bf8d66')
            y+=l+R.uniform(24,70)*(1 if k>.5 else 2)
    for x,y in((-172,-330),(174,60)):                       # 树节
        s+=shape(ell(x,y,13,22),'#b27f59','#94623f',(3,4),1.9,3,.5)+stroke([(x-6,y-9),(x+2,y),(x-3,y+11)],1.3,'#8c5a3c')
    return s
def label():return box(300,44,14,PAPER,C['cream2'],-UP)
def peg():
    """木夹子 14 x 34，原点 = 夹住纸的地方"""
    s=''
    for a in(-1,1):s+=shape(poly(u((a*.6,-20),(a*6.4,-21),(a*5.4,12),(a*.8,14)),1.6),'#e8bf95',C['wood'],(-1,-2),1.4,1,.15)
    return s+stroke(u((-6.6,-5),(0,-4),(6.6,-5)),2,'#b98a66')
def bit(fill,shade,turn):
    """树上那张小的 26 x 32，夹着夹子；原点 = 夹住的地方"""
    P=poly(u((-13,-3),(13,-3),(13,23),(7,29),(-13,29)),1.6);t=np.radians(turn);M=np.array([[np.cos(t),np.sin(t)],[-np.sin(t),np.cos(t)]])
    s=f'<polygon points="{f(P@M+[1.4,1.8])}" fill="#7a4d33" opacity=.32 style="filter:blur(1.6px)"/>'+shape(P@M,fill,shade,(-2,-2),1.5,1.4,.2)
    for y,b in((9,8),(14.5,7),(20,3)):s+=stroke(u((-8,y),(0,y+.6),(b,y))@M,1.2,'#d2a884')
    for a in(-1,1):s+=shape(poly(u((a*.3,-9),(a*3.8,-9.6),(a*3.2,5),(a*.4,6)),1)@M,'#efcba3',C['wood2'],(-.6,-1),1.1,.6,.1)
    return s
def drop(x,y,a,k,c,d):                                 # 一片落叶
    P=smooth([(-9*k,0),(-3*k,-5*k),(4*k,-4.4*k),(10*k,0),(4*k,4.4*k),(-3*k,5*k)]);t=np.radians(a);M=np.array([[np.cos(t),np.sin(t)],[-np.sin(t),np.cos(t)]])
    return shape(P@M+[x,y],c,d,(-1,-1.4),1.3,.8,.12)+stroke(np.array([(-13*k,1*k),(-4*k,0),(7*k,0)],float)@M+[x,y],1,'#b9805a')
LEAF3=(('#f1c98f','#e0ae6e'),('#eeb09a','#dc9079'),('#c9d59c','#aebf80'))
def i_leaves():
    s=soft(ell(0,16,25,5),'#c9a981',.5,2)
    for x,y,a,k,c in((-13,11,20,1,0),(12,12,160,1.05,1),(0,12,-10,1,2),(-7,3,-30,.95,1),(8,3,35,1,0),(0,-6,-70,.9,2),(17,-14,40,.7,0),(-17,-11,-40,.65,1)):s+=drop(x,y,a,k,*LEAF3[c])
    return s
def i_twigs():
    s=''
    for a,x,y in((-14,0,7),(10,0,1),(-4,0,-5)):
        t=np.radians(a);M=np.array([[np.cos(t),np.sin(t)],[-np.sin(t),np.cos(t)]])
        s+=shape(poly([(8,-1),(15,-11),(18,-9.6),(13,1)],1)@M+[x,y],'#cb9a74',w=1.2,amp=.1)
        s+=shape(poly([(-25,-2.6),(24,-2),(25,2),(-25,2.8)],1.6)@M+[x,y],'#dcb08a','#c08d66',(-1,-1.6),1.5,1,.3)
    s+=leaf(17,-10,.9,1,C['leaf'],True)
    return s+shape(poly([(-5,-10),(3,-10),(4,12),(-4,12)],2),'#ea9c8c','#d98273',(-1,-1),1.3,1,.2)
def i_yarn():
    s=stroke([(8,15),(18,19),(24,14),(29,18)],2.2,'#e2968a')+shape(ell(-2,0,18,17.4),'#f2b3a8','#e2968a',(-3,-4),1.7,2,.3)
    for q in([(-17,-6),(-4,1),(10,12)],[(-12,-13),(2,-6),(14,5)],[(-3,-17),(8,-11),(15,-4)],[(-18,5),(-4,-2),(6,-15)],[(-13,12),(2,5),(13,-9)]):s+=stroke(q,1.3,'#c97d70')
    return s
def i_pond():
    s=shape(ell(0,8,27,12),C['water'],C['water2'],(-2,-3),1.6,2,.3)+stroke([(-14,8),(-8,6),(-2,8)],1.4,'#f4fbf8')
    for x,y,a in((-22,11,8),(-8,18,8.6),(9,18,8),(23,10,7.6)):s+=shape(ell(x,y,a,a*.68),'#f0e6d8','#d9c9b6',(-1.6,-2),1.4,1.2,.3)
    s+=shape(smooth([(-3,-3),(4,-13),(17,-14),(24,-5),(21,6),(12,3),(4,8)]),'#fbdcd2','#f0bfb0',(-2,-2),1.5,1.4,.3)+stroke([(5,-7),(11,-3),(17,-7)],1.1,'#dda08f')
    for x,y,r in((-14,-9,3.4),(-7,-15,2.2),(-20,-3,2)):s+=f'<circle cx={x} cy={y} r={r} fill="#fffdf8" stroke="#bcd6d3" stroke-width=1 />'
    return s
def i_fence():
    s=shape(poly([(-27,-4),(27,-4),(27,3),(-27,3)],1.6),C['wood'],C['wood2'],(0,-2),1.4,1,.3)
    for x,a in((-19,0),(19,0),(1,17)):
        t=np.radians(-a);M=np.array([[np.cos(t),np.sin(t)],[-np.sin(t),np.cos(t)]])
        s+=shape(poly([(-6.6,-13),(0,-21),(6.6,-13),(6.6,19),(-6.6,19)],2)@M+[x,0],PAPER,C['cream2'],(-2,-3),1.6,1.4,.3)
    return s+''.join(f'<circle cx={x} cy=-1 r=1.4 fill="{C["line"]}"/>' for x in(-19,19))
def broom():
    """小扫把，原点 = 扫把毛的下边中间"""
    s=shape(poly(u((-4,-150),(4,-150),(4.4,-44),(-4.4,-44)),1.8),C['wood'],C['wood2'],(-1.6,0),1.6,1,.3)
    s+=shape(smooth(u((-11,-48),(11,-48),(22,-22),(27,0),(13,4),(0,1),(-13,4),(-27,0),(-22,-22))),'#f3d59d','#e0b877',(-3,-3),1.8,2.4,.4)
    for x in(-15,-7,1,9,16):s+=stroke(u((x*.5,-36),(x*.8,-20),(x*1.1,-5)),1.1,'#cb9a5e')
    return s+shape(poly(u((-13,-50),(13,-50),(15,-39),(-15,-39)),2),'#ea9c8c','#d98273',(-1,-2),1.5,1,.2)

# ---- 小纸条那五件事用的东西
def rot(P,a,x=0,y=0):
    t=np.radians(a);return np.array(P,float)@np.array([[np.cos(t),np.sin(t)],[-np.sin(t),np.cos(t)]])+[x,y]
def twig(k):
    """草地上的一根小树枝，原点正中间"""
    s=''
    for q in([(4,-1),(11,-9),(13.6,-7.4),(9,1)],[(-9,1),(-14,8),(-16,6.4),(-13,0)])[:k]:s+=shape(poly(q,1),'#cb9a74',w=1.2,amp=.1)
    s+=shape(smooth([(-22,-1.6),(-6,-2.8),(9,-1.8),(22,-2.4),(22.6,1.4),(8,2.2),(-8,1.6),(-22,2.4)]),'#dcb08a','#c08d66',(-1,-1.6),1.5,1,.3)
    return s+(leaf(13,-8,.6,.85,C['leaf'],True) if k==2 else stroke([(-12,0),(-3,-.6)],1,'#b98a66'))
def ball():
    """毛线球，原点 = 正中间"""
    s=shape(ell(0,0,18,17.4),'#f2b3a8','#e2968a',(-3,-4),1.7,2,.3)
    for q in([(-15,-6),(-2,1),(12,12)],[(-10,-13),(4,-6),(16,5)],[(-1,-17),(10,-11),(17,-4)],[(-16,5),(-2,-2),(8,-15)],[(-11,12),(4,5),(15,-9)]):s+=stroke([(x*.94,y*.94) for x,y in q],1.3,'#c97d70')
    return s
def cloth():
    """叠起来的方抹布，粉红格子，原点 = 下面擦到东西的地方"""
    s=shape(poly(rot([(-19,-24),(17,-22),(19,4),(-20,3)],-5),3),'#f3dcc3','#e3c3a0',(-2,-3),1.6,2,.3)
    P=poly(rot([(-21,-15),(18,-14),(20,9),(-22,8)],-5),3.4);e=''
    for x in(-13,1,15):e+=f'<polygon points="{f(rot([(x-2.4,-30),(x+2.4,-30),(x+2.4,30),(x-2.4,30)],-5))}" fill="#ee9f90" opacity=.55 />'
    for y in(-8,4):e+=f'<polygon points="{f(rot([(-40,y-2),(40,y-2),(40,y+2),(-40,y+2)],-5))}" fill="#ee9f90" opacity=.55 />'
    return s+shape(P,'#fffaf0','#efd2b6',(-2,-3),1.7,2,.4,e)
def mud(k):
    """石头上溅到的泥：扁扁一片，边上几滴，没有黑边"""
    r=np.random.default_rng(30+k);n=11;t=np.linspace(0,2*np.pi,n,endpoint=False)+r.uniform(0,.5)
    q=np.where(np.arange(n)%2,r.uniform(.55,.72,n),r.uniform(.95,1.25,n));P=smooth(np.c_[13*q*np.cos(t),7.4*q*np.sin(t)])
    s=f'<polygon points="{f(P)}" fill="#b08d6c" stroke="#99765a" stroke-width=1 opacity=.92 />'
    s+=soft(ell(-3,-1.6,5,2),'#c8a888',.8,1)
    for i in range(4):
        u=r.uniform(0,2*np.pi);s+=f'<ellipse cx={18*np.cos(u):.1f} cy={10*np.sin(u):.1f} rx={r.uniform(1.2,2.4):.1f} ry={r.uniform(.9,1.6):.1f} fill="#b08d6c"/>'
    return s
def hammer():
    """小木槌，原点 = 敲下去碰到的那一点（左边），柄往右下"""
    s=shape(poly(rot([(-2.6,0),(2.6,0),(2.8,44),(-2.8,44)],-52,13,3),1.8),C['wood'],C['wood2'],(-1.4,0),1.6,1,.3)
    return s+shape(poly(rot([(-9,-13),(9,-13),(10,13),(-10,13)],38,11,2),3),'#ea9c8c','#d98273',(-2,-3),1.7,1.6,.3)
def nail():
    return shape(poly([(-1,0),(1,0),(.6,7),(-.6,7)],.4),'#c9b9a6',w=1,amp=.05)+shape(ell(0,0,3.6,2.8),'#b98a66','#8a5a3f',(-.6,-1),1.2,.6,.05)
def spark():
    """擦亮了"""
    return shape(smooth([(0,-9),(1.8,-1.8),(9,0),(1.8,1.8),(0,9),(-1.8,1.8),(-9,0),(-1.8,-1.8)]),'#fffaf0',w=1,amp=.05)

# ---- 信箱的三种新样子（选好一种就换掉 items.py 的 mailbox）。原点 = 脚底线正中间
SLOT=lambda y,w=13:shape(poly([(-w,y-2.6),(w,y-2.6),(w,y+2.6),(-w,y+2.6)],2.6),'#a87458','#8a5a3f',(0,2),1.3,1,.1)
def post_(h,c=None,d=None):return sh(2,1,15,4)+shape(poly([(-3.6,-h),(3.6,-h),(4,2),(-4,2)],2),c or C['wood'],d or C['wood2'],(-2,0),1.6,1.5,.35)
def mail(y,k=1):                                            # 从投信口露出来的信
    s=shape(poly([(-9*k,y-15*k),(9*k,y-16*k),(9.6*k,y+1),(-9*k,y+1)],1.5),'#fffdf6',C['cream2'],(-1.6,-2),1.4,1.2,.15)
    return s+stroke([(-8*k,y-14*k),(.6*k,y-7*k),(8.4*k,y-15*k)],1.1,'#dcb492')+f'<circle cx={.6*k} cy={y-7*k} r={2.4*k} fill="#ea9c8c"/>'
def face(y,k=1):
    s=''.join(f'<ellipse cx={a*8.6*k} cy={y} rx={2*k} ry={2.6*k} fill="#6b4431"/><circle cx={a*8.6*k+.7*k} cy={y-1*k} r={.8*k} fill="#fff"/><ellipse cx={a*14*k} cy={y+5*k} rx={3.4*k} ry={2*k} fill="#f3b3a5" opacity=.75 />' for a in(-1,1))
    s+=f'<polygon points="{f(smooth([(-1.7*k,y+3*k),(1.7*k,y+3*k),(0,y+5*k)]))}" fill="#e58f80"/>'
    return s+f'<path d="M{-3.8*k} {y+6.4*k}Q{-2*k} {y+8.8*k} 0 {y+6.6*k}Q{2*k} {y+8.8*k} {3.8*k} {y+6.4*k}" fill=none stroke="#8a5a3c" stroke-width={1.1*k} stroke-linecap=round />'
def ears(P,Q,c,d):
    s=''
    for a in(-1,1):s+=shape(smooth([(a*x,y) for x,y in P]),c,d,(-2,-2),1.7,1.6,.2)+shape(smooth([(a*x,y) for x,y in Q]),'#f6bfb2',w=.9,amp=.05)
    return s
def mail_a(letter=False):
    """A 花花小猫头：圆圆胖胖，信从头顶的缝插进去"""
    s=post_(42)
    s+=ears([(25,-58),(24,-76),(20,-84),(12,-78),(5,-70)],[(21,-66),(20.4,-75),(18.6,-78),(13,-73)],'#f0b98f','#dd9f76')
    s+=shape(smooth([(0,-75),(13,-73.4),(24,-65),(28,-53),(24,-41.5),(12,-36.6),(0,-36),(-12,-36.6),(-24,-41.5),(-28,-53),(-24,-65),(-13,-73.4)]),'#fff3e2','#f3dcc3',(-5,-6),1.9,3.4,.4,soft(smooth([(3,-80),(34,-80),(34,-52),(23,-55),(13,-62)]),'#f0b98f',1,1)+soft(smooth([(-34,-78),(-14,-78),(-18,-66),(-34,-60)]),'#d9a07c',1,1))
    if letter:s+=mail(-66)
    s+=SLOT(-65.4,11.5)+face(-54)
    s+=shape(poly([(-13,-39.4),(13,-39.4),(13,-34),(-13,-34)],2.6),'#ea9c8c','#d98273',(-1,-1.6),1.4,1,.15)+shape(ell(0,-32.6,3.6,3.6),'#f3d38f','#e3bb70',(-1,-1),1.2,.8,.1)     # 项圈和铃铛
    return s+tuft(-9,4,.8)+tuft(10,4,.7)
def mail_b(letter=False):
    """B 粉红圆顶信箱：没有脸，顶上两只小耳朵，旁边一面脚印小旗"""
    s=post_(40)
    s+=shape(poly([(25,-68),(28,-68),(28,-50),(25,-50)],1),'#f3d38f','#e3bb70',(-1,0),1.2,.8,.1)+shape(poly([(27,-69),(42,-69),(42,-58),(27,-58)],2),'#fff3e2','#f3dcc3',(-1,-2),1.4,1,.2)+paw(34.6,-63,.56,'#e08a78')
    s+=ears([(23,-70),(22,-84),(18.6,-88),(11,-81),(6,-76)],[(19.4,-76),(19,-82),(17.4,-84),(12.4,-79.4)],'#f7c9bc','#ecab9b')
    P=[(-26,-39),(-26,-62)]+[(26*np.cos(t),-62-20*np.sin(t)) for t in np.linspace(np.pi,0,11)[1:-1]]+[(26,-62),(26,-39)]
    s+=shape(poly(P,5),'#f7c9bc','#ecab9b',(-4,-6),1.9,3.2,.35,soft(ell(-11,-74,8,3.4),'#fde6dc',1,2))
    s+=shape(poly([(-20,-60),(20,-60),(20,-45),(-20,-45)],4),'#fbdcd2','#f3bfb1',(-1.6,-2),1.3,1.4,.2)+paw(0,-51.6,.74,'#e08a78')
    if letter:s+=mail(-68)
    return s+SLOT(-67.4,12.5)+tuft(-9,4,.8)+tuft(10,4,.7)
def mail_c(letter=False):
    """C 小木屋信箱：奶油色墙、粉红屋顶，屋顶两角翘成猫耳"""
    s=post_(40)
    s+=shape(poly([(-22,-66),(22,-66),(22,-33),(-22,-33)],3),'#fff3e2','#f3dcc3',(-3,-4),1.8,2.6,.35)
    s+=SLOT(-54.4,11)+paw(0,-41.4,.72,'#e8a78c')
    s+=shape(smooth([(-32,-60),(-29,-74),(-25,-90),(-15,-81),(0,-79),(15,-81),(25,-90),(29,-74),(32,-60),(16,-63.6),(0,-64.6),(-16,-63.6)]),'#f0a897','#de8b7a',(-4,-5),1.9,2.6,.3)
    for a in(-1,1):s+=shape(smooth([(a*25,-76),(a*24,-84),(a*17.6,-78)]),'#fbdcd2',w=.9,amp=.05)
    for x,y in((-14,-71),(0,-72.4),(14,-71)):s+=stroke([(x-6,y),(x,y+3),(x+6,y)],1.1,'#d07c6b')
    if letter:s+=mail(-54.6,.85)+line(poly([(-11,-56),(11,-56),(11,-53),(-11,-53)],1.5),1.2)
    return s+tuft(-9,4,.8)+tuft(10,4,.7)

def crown():
    """小皇冠 34 x 26，戴在第 7 格的角上；原点 = 底边中间"""
    G,H='#f6d077','#e2ad4e'
    s=shape(poly([(-12,0),(-14.4,-13),(-6.6,-7),(0,-17),(6.6,-7),(14.4,-13),(12,0)],1.6),G,H,(-1.6,-2),1.5,1.4,.15)
    s+=shape(poly([(-12.4,-3.4),(12.4,-3.4),(12,2),(-12,2)],1.6),'#fbe2a0',H,(-1,-1.4),1.3,1,.1)
    for x,y,r in((-14.4,-14,2.1),(0,-18.4,2.4),(14.4,-14,2.1)):s+=shape(ell(x,y,r,r,8),'#ea9c8c','#d98273',(-.5,-.5),1,.5,.05)
    return s+paw(0,-1,.34,'#c98a3c')
def mail_plain(letter=False):
    """一开始就有的：最普通的小木箱，斜屋顶，没有脸没有耳朵"""
    s=post_(40)
    s+=shape(poly([(-21,-68),(21,-68),(21,-37),(-21,-37)],2.6),'#ecc9a2','#d9ab7e',(-3,-4),1.8,2.6,.35)
    for y in(-47.4,):s+=stroke([(-19,y),(0,y+.7),(19,y)],1.2,GRAIN)
    for x,y in((-12,-42),(9,-43)):s+=stroke([(x-4,y),(x+4,y+.5)],.9,GRAIN)
    s+=SLOT(-56.4,11.5)+shape(poly([(-27,-66),(-21,-77),(21,-77),(27,-66)],2.4),'#c98f68','#b47a55',(-2,-3),1.8,1.8,.3)
    if letter:s+=mail(-57,.72)+shape(poly([(-11.5,-58),(11.5,-58),(11.5,-54.6),(-11.5,-54.6)],1.6),'#b07c55',w=1.2,amp=.1)
    return s+tuft(-9,4,.8)+tuft(10,4,.7)
# ---- 信箱皮肤：每一种的信从不同地方出来
def skin_toast(letter=True):
    """吐司机：信像吐司一样弹出来"""
    s=post_(42)
    if letter:s+=f'<g transform="translate(0 3)">{mail(-70,1.15)}</g>'
    s+=shape(poly([(-29,-70),(29,-70),(31,-38),(-31,-38)],10),'#bfe0d8','#98c6bd',(-4,-5),1.9,3,.35,soft(ell(-14,-65,10,3),'#e6f5f0',1,2))
    s+=shape(poly([(-19,-72.4),(19,-72.4),(19,-68),(-19,-68)],2),'#8b6a58','#6f5244',(0,1.5),1.4,1,.1)
    s+=face(-55,.95)
    s+=shape(poly([(30,-60),(37,-60),(37,-55),(30,-55)],2),'#ea9c8c','#d98273',(-1,-1),1.3,.8,.1)
    for x in(-22,22):s+=shape(poly([(x-5,-39),(x+5,-39),(x+4,-35),(x-4,-35)],1.4),C['wood'],C['wood2'],w=1.2,amp=.1)
    return s+tuft(-9,4,.8)+tuft(10,4,.7)
def skin_fish(letter=True):
    """贪吃鱼：嘴巴咬着信"""
    s=post_(40)
    s+=shape(smooth([(20,-58),(31,-73),(41,-76),(38,-62),(42,-47),(31,-49)]),'#f7b98c','#e79d6c',(-2,-3),1.7,2,.25)
    s+=shape(smooth([(-6,-74),(4,-88),(18,-86),(16,-72)]),'#f7b98c','#e79d6c',(-2,-2),1.6,1.6,.2)
    s+=shape(smooth([(-33,-58),(-25,-73),(-5,-80),(14,-74),(26,-59),(14,-44),(-5,-38),(-25,-44)]),'#fbd0a6','#efb27f',(-4,-6),1.9,3.4,.35,soft(ell(-4,-42,22,7),'#fff0dc',1,3))
    for x,y in((4,-65),(12,-60),(5,-54),(14,-52)):s+=stroke([(x-3,y-4),(x+1.6,y),(x-3,y+4)],1.2,'#dd9660')
    s+=shape(smooth([(2,-50),(12,-44),(8,-39),(-1,-43)]),'#f7b98c','#e79d6c',(-1,-1),1.3,1,.15)
    s+=shape(ell(-14,-66,5.4,5.8),'#fffaf2',w=1.3,amp=.05)+'<circle cx=-15.4 cy=-65.4 r=3.2 fill="#6b4431"/><circle cx=-14.4 cy=-67 r=1.1 fill="#fff"/><ellipse cx=-8 cy=-56 rx=4 ry=2.4 fill="#f2a08c" opacity=.7 />'
    s+=shape(ell(-28,-54,5.4,7),'#a87458','#8a5a3f',(0,2),1.5,1,.1)
    if letter:s+=f'<g transform="translate(-36 -49) rotate(-14)">{mail(5,.95)}</g>'
    return s+stroke([(-26,-61),(-23.6,-54),(-26,-47)],2,'#e79d6c')+tuft(-9,4,.8)+tuft(10,4,.7)
def skin_mushroom(letter=True):
    """蘑菇小屋：晚上窗户会亮"""
    s=sh(2,1,24,6)
    s+=shape(smooth([(-15,-46),(15,-46),(17,-20),(21,-3),(14,2),(-14,2),(-21,-3),(-17,-20)]),'#fff3e2','#f0d9bd',(-4,-3),1.8,3,.35)
    s+=shape(poly([(-7,2),(-7,-12),(-4,-18),(4,-18),(7,-12),(7,2)],3),'#dcb08a','#c08d66',(-1.4,-1.6),1.4,1,.2)+'<circle cx=4 cy=-7 r=1.2 fill="#8a5a3c"/>'
    if letter:s+=mail(-28,.85)
    s+=SLOT(-27.4,10)
    e=''.join(soft(ell(x,y,a,b),'#fff6ea',1,.5) for x,y,a,b in((-20,-62,6.6,5.4),(3,-73,8,6),(24,-60,5.6,5),(-3,-53,4.6,3.2),(-32,-50,4,3),(14,-50,3,2.2)))
    return s+shape(smooth([(-38,-46),(-34,-64),(-19,-80),(0,-85),(19,-80),(34,-64),(38,-46),(20,-41),(0,-40),(-20,-41)]),'#ee9f90','#d97f70',(-5,-7),1.9,3.6,.35,e)+tuft(-23,4,.8)+tuft(23,4,.7)
def skin_moon(letter=True):
    """月亮：信夹在弯弯里，下面吊一颗星；晚上发光"""
    s=post_(38,'#b9a7cf','#9d8ab8')
    t=np.radians(np.linspace(-48,228,26));O=np.c_[31*np.cos(t),-62+31*np.sin(t)]
    q=np.radians(np.linspace(222,-42,22));I=np.c_[2+24*np.cos(q),-71+24*np.sin(q)]
    M=poly(np.vstack([O,I]),2)
    if letter:s+=f'<g transform="translate(1 -47) rotate(6)">{mail(0,1.15)}</g>'
    s+=shape(M,'#fbe6ad','#eccb7c',(-3,-5),1.9,3,.3)
    for a in(-1,1):s+=f'<path d="M{a*7-3} -41.4Q{a*7} -38.6 {a*7+3} -41.4" fill=none stroke="#8a5a3c" stroke-width=1.4 stroke-linecap=round /><ellipse cx={a*13.4} cy=-38.6 rx=3 ry=1.8 fill="#f3b3a5" opacity=.8 />'
    s+='<path d="M-3 -37.4Q-1.5 -35.4 0 -37.2Q1.5 -35.4 3 -37.4" fill=none stroke="#8a5a3c" stroke-width=1.1 stroke-linecap=round />'
    def star(x,y,r):
        k=np.arange(10)*np.pi/5-np.pi/2;z=np.where(np.arange(10)%2==0,r,r*.52);return shape(poly(np.c_[x+z*np.cos(k),y+z*np.sin(k)],r*.3),'#fff3cf','#f0cf85',(-1,-1),1.3,.8,.08)
    return s+star(12,-86,5.4)+star(-9,-91,3.8)+tuft(-9,4,.8)+tuft(10,4,.7)
def skin_milk(letter=True):
    """牛奶盒：盒口打开，信插在里面"""
    s=post_(34)
    s+=shape(poly([(-21,-58),(-20,-68),(-13,-84),(13,-84),(20,-68),(21,-58)],2),'#e8d6c2','#cfb79f',(0,3),1.6,1.4,.2)
    if letter:s+=mail(-66,1.15)
    s+=shape(poly([(-21,-67),(0,-61),(21,-67),(21,-32),(-21,-32)],3),'#fffaf0','#efe0cb',(-4,-4),1.9,3,.3,f'<polygon points="{f(poly([(-24,-42),(-10,-44.6),(4,-41),(24,-44),(24,-28),(-24,-28)],3))}" fill="#a9cfe0"/>')
    for a in(-1,1):s+=shape(poly([(a*21,-67),(a*33,-77),(a*29,-59),(a*21,-55)],2),'#fffaf0','#efe0cb',(-1,-2),1.6,1.2,.2)
    return s+face(-53,.85)+tuft(-9,4,.8)+tuft(10,4,.7)
def skin_balloon(letter=True):
    """热气球：飘在木桩上，信坐在篮子里"""
    s=post_(16)+shape(ell(0,-16.6,6,2.4),'#e8c39d',C['wood'],w=1.3,amp=.1)+stroke([(0,-17),(2.4,-22),(0,-28)],1.4,'#b98a66')
    for a in(-1,1):s+=stroke([(a*15,-58),(a*11.4,-43)],1.2,'#b98a66')
    if letter:s+=mail(-41,.92)
    s+=shape(poly([(-12.4,-43.6),(12.4,-43.6),(10,-28),(-10,-28)],3),'#dcb08a','#c08d66',(-2,-2),1.7,1.6,.25)
    for y in(-38.4,-33.4):s+=stroke([(-10.6,y),(0,y+1),(10.6,y)],1,'#b07c55')
    P=smooth([(-15,-58),(-27,-72),(-30,-88),(-19,-104),(0,-109),(19,-104),(30,-88),(27,-72),(15,-58),(0,-55.6)]);e=''
    for a,b in((-30,-17),(-6,6),(17,30)):e+=f'<polygon points="{f(smooth([(a*.35,-110),(b*.35,-110),(b,-86),(b*.55,-54),(a*.55,-54),(a,-86)]))}" fill="#ee9f90" opacity=.95 />'
    return s+shape(P,'#fff3e2','#efd2b6',(-5,-6),1.9,3.4,.3,e+soft(ell(20,-72,9,20),'#c97b66',.22,4))+tuft(-9,4,.8)+tuft(10,4,.7)
art.S={
 'crown':(crown,None,{}),
 **{'mail_'+q+'_in':(g,None,{}) for q,g in(('toast',skin_toast),('fish',skin_fish),('mushroom',skin_mushroom),('moon',skin_moon),('milk',skin_milk),('balloon',skin_balloon))},
 'letter':(letter,None,{}),'letter_back':(letter_back,None,{}),'sheet':(sheet,None,{}),'pocket':(pocket,None,{}),'flap':(flap,None,{}),
 'stamp':(lambda:stamp(76,86,'#f6efdf','#eee2cb'),None,{}),'stamp_on':(lambda:stamp(76,86,'#fce3d6','#f5cdbb'),None,{}),
 'stamp_big':(lambda:stamp(158,86,'#f6efdf','#eee2cb'),None,{}),'mark':(mark,None,{}),
 'note_cream':(lambda:note('#fff6e2','#f6e2bf'),None,{}),'note_pink':(lambda:note('#fde6dc','#f6cdbd'),None,{}),'note_mint':(lambda:note('#eaf1dc','#d3e0b8'),None,{}),
 'warn':(warn,None,{}),'warn_box':(warn_box,None,{}),'red':(red,None,{}),'bark':(bark,None,{}),'label':(label,None,{}),'peg':(peg,None,{}),
 'bit1':(lambda:bit('#fff6e2','#f3dcb5',-7),None,{}),'bit2':(lambda:bit('#fbd9cb','#efb9a5',4),None,{}),'bit3':(lambda:bit('#e3edcf','#c6d8a4',9),None,{}),
 'i_leaves':(i_leaves,None,{}),'i_twigs':(i_twigs,None,{}),'i_lost_yarn':(i_yarn,None,{}),'i_pond':(i_pond,None,{}),'i_fence':(i_fence,None,{}),
 'leaf_a':(lambda:drop(0,0,0,1,*LEAF3[0]),None,{}),'leaf_b':(lambda:drop(0,0,0,1,*LEAF3[1]),None,{}),'leaf_c':(lambda:drop(0,0,0,1,*LEAF3[2]),None,{}),
 **{f'mail_{q}{x}':((lambda g=g,b=b:g(b)),None,{}) for q,g in(('plain',mail_plain),('a',mail_a),('b',mail_b),('c',mail_c)) for x,b in(('',False),('_in',True))},
 'broom':(broom,None,{}),
 'twig1':(lambda:twig(1),None,{}),'twig2':(lambda:twig(2),None,{}),'ball':(ball,None,{}),'cloth':(cloth,None,{}),'hammer':(hammer,None,{}),'nail':(nail,None,{}),'spark':(spark,None,{}),
 'mud1':(lambda:mud(0),None,{}),'mud2':(lambda:mud(1),None,{}),'mud3':(lambda:mud(2),None,{}),
}
art.OUT=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../godot/art/post')
if __name__=='__main__':
    names=sys.argv[1:]=[a for a in sys.argv[1:] if a in art.S] or list(art.S);art.main()
    p=f'{art.OUT}/kinds.json';k=json.load(open(p))
    for n in names:
        k[n]={'at':[k[n]['at'][0],round(k[n]['at'][1]+(UP if n in TALL else 0),2)]}
    json.dump(k,open(p,'w'),ensure_ascii=False,indent=1)
