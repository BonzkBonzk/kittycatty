#!/usr/bin/env python3
"""信和小纸条的图。跟 art.py 同一套画法。
   python3 tools/yard/post_art.py [名字 ...]   画到 godot/art/post/
大小写成庭院点（除以 K 才是画图单位）。原点：小的（信、小纸条、图标、邮戳）= 正中间；大张的纸 = 左上角。"""
import os,sys
import art
from art import *
C=art.C;PAPER='#fffaf0';INK='#cf9d78'
u=lambda *P:np.array(P,float)/K                       # 庭院点 -> 画图单位
TALL=('sheet','pocket','flap','note_cream','note_pink','note_mint','label')          # 图纸下半边不够高，往上画 500 点，存好再搬回来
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
def note(fill,shade):
    """大张的小纸条 346 x 118：右下角卷起来一点"""
    a=173;h=118-UP
    P=poly(u((-a,-UP),(a,-UP),(a,h-20),(a-24,h),(-a,h)),4)
    s=f'<polygon points="{f(P+[0,2.6])}" fill="#7d6a45" opacity=.28 style="filter:blur(2.6px)"/>'+shape(P,fill,shade,(-3,-4),1.8,3,.7)
    return s+shape(smooth(u((a,h-20),(a-14,h-17),(a-21,h-14),(a-24,h))),'#fffdf6',shade,(-1,-1),1.4,1,.15)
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
art.S={
 'letter':(letter,None,{}),'sheet':(sheet,None,{}),'pocket':(pocket,None,{}),'flap':(flap,None,{}),
 'stamp':(lambda:stamp(76,86,'#f6efdf','#eee2cb'),None,{}),'stamp_on':(lambda:stamp(76,86,'#fce3d6','#f5cdbb'),None,{}),
 'stamp_big':(lambda:stamp(158,86,'#e6efd0','#d3e0b4'),None,{}),'mark':(mark,None,{}),
 'note_cream':(lambda:note('#fff6e2','#f6e2bf'),None,{}),'note_pink':(lambda:note('#fde6dc','#f6cdbd'),None,{}),'note_mint':(lambda:note('#eaf1dc','#d3e0b8'),None,{}),
 'label':(label,None,{}),'peg':(peg,None,{}),
 'bit1':(lambda:bit('#fff6e2','#f3dcb5',-7),None,{}),'bit2':(lambda:bit('#fbd9cb','#efb9a5',4),None,{}),'bit3':(lambda:bit('#e3edcf','#c6d8a4',9),None,{}),
 'i_leaves':(i_leaves,None,{}),'i_twigs':(i_twigs,None,{}),'i_lost_yarn':(i_yarn,None,{}),'i_pond':(i_pond,None,{}),'i_fence':(i_fence,None,{}),
 'leaf_a':(lambda:drop(0,0,0,1,*LEAF3[0]),None,{}),'leaf_b':(lambda:drop(0,0,0,1,*LEAF3[1]),None,{}),'leaf_c':(lambda:drop(0,0,0,1,*LEAF3[2]),None,{}),
 'broom':(broom,None,{}),
}
art.OUT=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../godot/art/post')
if __name__=='__main__':
    names=sys.argv[1:]=[a for a in sys.argv[1:] if a in art.S] or list(art.S);art.main()
    p=f'{art.OUT}/kinds.json';k=json.load(open(p))
    for n in names:
        k[n]={'at':[k[n]['at'][0],round(k[n]['at'][1]+(UP if n in TALL else 0),2)]}
    json.dump(k,open(p,'w'),ensure_ascii=False,indent=1)
