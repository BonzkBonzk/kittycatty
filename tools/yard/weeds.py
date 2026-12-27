#!/usr/bin/env python3
"""铲杂草用的图。跟 art.py 同一套画法（同样的线、颜色、影子）。
   python3 tools/yard/weeds.py            全部重画到 godot/art/weeds/
   python3 tools/yard/weeds.py weed1 ...  只重画这几件
weed1–4 = 长在地上的一丛；weed1_up–4_up = 拔起来的，带根和泥；hole = 拔完留下的小土坑；trowel_big = 拿在手上的园艺小铲子；
basket = 装草的篮子（前后两层，草放中间）；fluff = 飘走的蒲公英；frog = 躲在草里的小青蛙；flowers = 铲完送的一丛小花。"""
import os,sys
import numpy as np
import art
from art import *
C=art.C
A1,A2,A3='#b9ca86','#9db56c','#cfdc9f'            # 全部杂草同一种绿，只比草地深一点
SOIL,SOIL2='#d3ab86','#b98a66'
def blade(x,b,h,w,c=A1,d=A2):
    """一片草叶：x 根部，b 尖往旁边弯多少，h 多高，w 多宽"""
    P=smooth([(x-w,0),(x-w*.9+b*.22,-h*.45),(x+b*.62,-h*.84),(x+b,-h),(x+w*.55+b*.7,-h*.78),(x+w+b*.3,-h*.4),(x+w,0)])
    return shape(P,c,d,(-1.6,-1),1.25,1,.15)
def blades(q):return ''.join(blade(x,b,h,w,A3 if i%3==1 else A1) for i,(x,b,h,w) in enumerate(q))
def clover(x,y,h,k=1):
    s=stroke([(x*.4,0),(x*.7,-h*.5),(x,-h)],1.6,A2)
    for a in(-2.6,-.55,-1.57):s+=shape(ell(x+4.6*k*np.cos(a),-h+4.2*k*np.sin(a),4.3*k,3.9*k,8),A3,A1,(-1.5,-2),1.15,1,.1)
    return s
def puff(x,h):
    """蒲公英的白毛球"""
    s=stroke([(x*.3,0),(x*.8,-h*.5),(x,-h)],1.5,A2)+shape(ell(x,-h-6,8,7.6,10),'#fffaf1','#f0e5d2',(-2,-3),1.1,1.5,.5)
    for t in np.linspace(0,6.28,9,endpoint=False):s+=stroke([(x+2*np.cos(t),-h-6+2*np.sin(t)),(x+6*np.cos(t),-h-6+5.7*np.sin(t))],.8,'#dcc6a8')
    return s
W={
 'weed1':lambda:blades([(-4,-9,20,2.4),(4,9,19,2.4),(-6,-13,13,2.4),(6,14,12,2.4),(-2.5,-4,25,2.5),(3,4,23,2.5),(0,0,29,2.6),(-4,-7,10,2.3),(4,6,9,2.3)]),
 'weed2':lambda:blades([(-5,-13,13,2.4),(5,12,15,2.4)])+clover(-9,0,18)+clover(10,0,16,.95)+clover(1,0,25,1.1)+blades([(-3,-6,12,2.3),(2.5,5,13,2.3),(0,-1,9,2.2)]),
 'weed3':lambda:blades([(-6,-13,13,2.4),(6,13,12,2.4),(-4,-7,19,2.4),(4,8,18,2.4)])+puff(1,27)+blades([(-2.5,-4,13,2.3),(2.5,4,12,2.3),(0,1,9,2.2)]),
 'weed4':lambda:blades([(-9,-11,12,2.3),(9,11,13,2.3),(-6,-6,19,2.4),(6,6,20,2.4),(-2.5,-3,14,2.4),(2.5,2,16,2.4),(-7,-9,8,2.2),(7,8,8,2.2),(0,0,10,2.3)]),
}
def roots(w):
    s=''
    for a,b,h in((-w*.6,-5,11),(-w*.15,-2,16),(w*.25,3,14),(w*.65,6,10)):s+=stroke([(a,-1),(a+b*.4,h*.5),(a+b,h)],1.5,'#c79a72')
    return s+shape(smooth([(-w,-3),(-w*.55,-6),(0,-5),(w*.55,-6),(w,-3),(w*.72,4),(w*.2,7),(-w*.3,6.5),(-w*.75,4)]),SOIL,SOIL2,(-2,-3),1.4,1.4,.7)
def hole():
    s=shape(ell(0,0,15,5.6,12),SOIL,SOIL2,(2,3),1.3,1.6,.7)
    for x,y,r in((-19,2,2.2),(17,4,1.7),(21,-1,1.3),(-13,6,1.4)):s+=shape(ell(x,y,r,r*.8,7),SOIL,w=1,amp=.1)
    return s
def trowel_big():
    """尖尖的圆头、木柄、绿色绳圈：跟铲屎的铲子（方方的，有洞）一眼分得出来。原点 = 铲尖"""
    s=shape(smooth([(0,2),(-8,-6),(-12,-19),(-11.5,-33),(-8,-39),(0,-41),(8,-39),(11.5,-33),(12,-19),(8,-6)]),'#d5dbd3','#aab5ad',(-3,-3),1.7,2,.2,soft(ell(-5,-24,2.2,10),'#f3f6f1',.95,1))
    s+=stroke([(0,-9),(0,-22),(0,-35)],1.3,'#9aa69e')
    s+=shape(poly([(-2.6,-54),(2.6,-54),(3.4,-38),(-3.4,-38)],1.5),'#b9c3bb','#94a199',(-1.5,0),1.4,1,.2)
    s+=shape(smooth([(-4.6,-52),(-6.2,-66),(-5,-82),(-3.6,-91),(0,-94),(3.6,-91),(5,-82),(6.2,-66),(4.6,-52),(0,-50.5)]),'#e9b777','#cf9550',(-2.4,-2),1.7,1.6,.2)
    s+=stroke([(-2,-60),(-2.6,-70),(-1.8,-80)],1.1,'#f6d6a4')+shape(poly([(-6,-60),(6,-60),(5.6,-55),(-5.6,-55)],2),A1,A2,(-1.5,-1),1.3,1,.2)
    return f'<g transform="rotate(24)">{s}</g>'
BW=38
def basket():
    P=smooth([(-BW,-26),(-BW+3,-12),(-BW+8,0),(-14,4),(14,4),(BW-8,0),(BW-3,-12),(BW,-26),(14,-20),(-14,-20)])
    s=sh(3,2,BW+3,8)+shape(P,'#e6bf94',C['wood2'],(-5,-6),1.8,3,.4)
    for i,y in enumerate((-15,-7)):s+=stroke([(-BW+4+i*3,y-1),(-14,y+5),(14,y+5),(BW-4-i*3,y-1)],1.2,'#c3946c')
    for x in range(-28,29,8):
        for j in range(3):
            y=-17+j*8+(1 if abs(x)>20 else 4);
            if (x//8+j)%2:s+=stroke([(x-3,y-2),(x,y-.6),(x+3,y-2)],1.1,'#c3946c')
    return s+shape(smooth([(-BW-2,-29),(-14,-22.5),(14,-22.5),(BW+2,-29),(BW+1,-22),(14,-15.5),(-14,-15.5),(-BW-1,-22)]),'#f0cfa6',C['wood'],(-2,-2),1.6,1.5,.3)
def basket_back():
    o=[(-BW+1,-26),(-BW+6,-52),(-16,-68),(0,-71),(16,-68),(BW-6,-52),(BW-1,-26)];i=[(BW-6,-27),(BW-11,-50),(13,-63),(0,-65.5),(-13,-63),(-BW+11,-50),(-BW+6,-27)]
    s=shape(poly(np.vstack([smooth(o,False,6),smooth(i,False,6)]),1),'#e6bf94',C['wood2'],(-1.5,-1.5),1.5,1.2,.3)
    return s+shape(ell(0,-27,BW,8.5),'#b98a66','#9f7453',(0,4),1.6,2,.3)
def fluff():
    s=stroke([(0,0),(1,-6),(0,-12)],1.1,'#c9a985')
    for a in(-1,-.5,0,.5,1):s+=stroke([(0,-12),(a*4,-17),(a*8,-19+abs(a)*3)],1.3,'#fffaf1')
    return f'<g transform="rotate(18)">{s}</g>'+f'<circle cx=0 cy=0 r=1.5 fill="{SOIL2}"/>'
def frog():
    s=sh(1,1,17,4.5)
    for a in(-1,1):s+=shape(smooth([(a*8,-9),(a*16,-9),(a*18,-3),(a*13,1),(a*6,0)]),'#a9c582','#8cab66',(-2,-2),1.4,1.2,.2)
    s+=shape(smooth([(-13,-8),(-12,-18),(-5,-22),(5,-22),(12,-18),(13,-8),(8,0),(-8,0)]),'#b7d08f','#93b26c',(-3,-4),1.6,2,.2,soft(ell(0,-4,7,5),'#f4f0d5',.95,1.2))
    for a in(-1,1):s+=shape(ell(a*7.5,-22.5,5,5,10),'#b7d08f','#93b26c',(-1.5,-2),1.5,1,.1)+f'<circle cx={a*7.3} cy=-22.8 r=2.7 fill="#5d4034"/><circle cx={a*7.3-.9} cy=-23.8 r=.95 fill="#fff"/>'+f'<ellipse cx={a*9.2} cy=-13 rx=2.4 ry=1.5 fill="#f3beb1" opacity=.9 />'
    s+=stroke([(-4.5,-14.5),(0,-12.4),(4.5,-14.5)],1.4,'#7f6a48')
    for a in(-1,1):s+=shape(ell(a*6,-.5,4.2,2.2,8),'#a9c582',w=1.2,amp=.1)
    return s
def flowers():
    s=sh(1,1,31,6)+blades([(-20,-9,12,2.5),(20,9,12,2.5)])
    for x,y,r,c in((-13,-27,5,'cream'),(12,-29,5,'cream'),(0,-35,5.6,'pink'),(-22,-17,4.6,'pink'),(22,-18,4.6,'pink')):s+=stroke([(x*.55,0),(x*.8,y*.5),(x,y)],1.6,GR)+blossom(x,y,r,c,False)
    return s+blades([(-9,-8,13,2.6),(0,1,15,2.8),(9,8,13,2.6)])+blossom(-5,-15,4.3,'cream',False)+blossom(9,-13,4.2,'pink',False)
wd={'weed1':11,'weed2':13,'weed3':11,'weed4':14}
def grown(k):return sh(1,0,wd[k]+5,4)+W[k]()
def up(k):return roots(wd[k]*.8)+at(0,-3,W[k]())
G=dict(layer='ground')
art.S={
 **{k:((lambda k=k:grown(k)),None,{}) for k in W},**{k+'_up':((lambda k=k:up(k)),None,dict(part=k)) for k in W},
 'hole':(hole,None,G),'trowel_big':(trowel_big,None,dict(part='tool')),'basket':(basket,basket_back,{'hide':art.hide(0,0,'')}),
 'fluff':(fluff,None,dict(part='weed3')),'frog':(frog,None,{}),'flowers':(flowers,None,{}),
}
art.OUT=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../godot/art/weeds')
if __name__=='__main__':sys.argv[1:]=[a for a in sys.argv[1:] if a in art.S] or list(art.S);art.main()
