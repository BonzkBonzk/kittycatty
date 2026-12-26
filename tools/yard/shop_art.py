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
def stall():
    W2,T,B=66,-116,-84;n_=8;s=''
    s+=shape(poly([(-W2+6,B-6),(W2-6,B-6),(W2-6,0),(-W2+6,0)],3),'#c99b74','#ad8059',(0,9),1.6,5,.6)      # 店里面，暗一点
    s+=shape(poly([(-W2+2,-40),(W2-2,-40),(W2-4,0),(-W2+4,0)],3),C['wood'],C['wood2'],(-4,-5),1.7,3,.6)     # 柜台
    for a in(-1,1):s+=shape(poly([(a*(W2-3),B-6),(a*(W2-9),B-6),(a*(W2-9),0),(a*(W2-3),0)],2),'#e8c39d',C['wood'],(-2,0),1.6,1.5,.4)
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
def water():
    P=smooth([(-66,-8),(-52,-30),(-18,-39),(24,-38),(56,-27),(67,-4),(52,20),(16,31),(-24,30),(-56,16)])
    e=soft(ell(0,2,44,20),C['water2'],.9,8)
    for x,y in((-40,-20),(30,-26),(2,20)):e+=stroke([(x-8,y+2),(x,y),(x+8,y+2)],1.5,'#f1faf6')
    return shape(P,C['water'],'#a6cccb',(-4,-5),1.8,4,.5,e)
art.S={
 'stall':(stall,None,{}),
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
        if n not in('stall','heart','heart_off','water'):k[n]['at'][1]=round(k[n]['at'][1]+(500 if n=='panel' else 300),2)
    json.dump(k,open(p,'w'),ensure_ascii=False,indent=1)
