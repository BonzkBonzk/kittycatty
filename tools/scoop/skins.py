"""猫砂盆的皮肤：python3 tools/scoop/skins.py [名字…]  -> godot/art/scoop/skins/
每种 3 张：<名字>.png 庭院和铲屎近景共用（跟 box1–4 同一张画布、同一个原点）；<名字>_b、_f 猫上厕所那个动作用（盆的后面、前面，猫夹在中间）。
开口、沙的范围、前缘、脚底线全部跟猫耳盆一样（art.py 的 CX…FRONT；动作那边是 cat_props.gd 的 BOX_Y、BOX_R、BOX_H），皮肤只换颜色、前面的花样、后面立起来的东西。
等级不另外画盆：tag1–4 是挂在前面的小木牌，几个猫掌 = 几级，每种皮肤共用。原点 = 前面墙的中间。"""
import sys,os,json,subprocess,tempfile
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import numpy as np,art,pen
from pen import *
OUT=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../godot/art/scoop/skins')
K=2.5;Z=465/207          # 动作那边的 1 点 = 这里的 1/Z
class View:
    """同一个盆的两个看法：near = 庭院和铲屎近景（斜着往下看），side = 猫上厕所的动作（几乎平看）"""
    def __init__(v,side,n):
        v.side=side;v.cx=215;v.n=n
        if side:v.cy,v.rx,v.ry,v.sand,v.back=300,207,33,46-5/Z,46+96/Z
        else:v.cy,v.rx,v.ry,v.sand,v.back=art.CY,art.RX,art.RY,art.FLOOR,100
        v.rim=v.curve(v.rx,v.ry,v.tall);v.base=v.curve(v.rx*.9,v.ry*(.7 if side else .88),lambda t:0)
        a,b=(26/Z,13/Z) if side else (22,15);v.hole=v.curve(v.rx-a,v.ry-b,lambda t:v.tall(t)-(5/Z if side else 0))
        v.floor=v.curve(v.rx-a,v.ry-b,lambda t:v.sand) if side else v.curve(v.rx*.93-14,v.ry*.9-10,lambda t:v.sand)
        v.top=v.cy-v.ry-v.back                                  # 后面盆边中间的高度
    def curve(v,rx,ry,H,m=240):
        t=np.linspace(0,2*np.pi,m,endpoint=False);c,s=np.cos(t),np.sin(t);p,q=(.72,.88) if v.side else (2/v.n,2/v.n)
        return np.c_[v.cx+rx*np.sign(c)*abs(c)**p,v.cy+ry*np.sign(s)*abs(s)**q-np.array([H(a) for a in t])]
    def tall(v,t):
        if not v.side:return art.tall(t,False)
        return 46+96/Z*art.ease(.05,.6,-np.sin(t))
    def wall(v,u,h):
        """前面那片墙上的一点：u 左 -1 到右 1，h 底 0 到盆边 1"""
        def on(P,x):
            Q=P[:121][::-1];return np.interp(x,Q[:,0],Q[:,1])
        x=v.cx+u*v.rx*(.9+.1*h);xb=v.cx+u*v.rx*.9;xr=v.cx+u*v.rx
        return np.array([x,on(v.base,xb)*(1-h)+on(v.rim,xr)*h])
    def low(v,u,h):
        """同一片墙，但 h 从地面直直往上量（1 = 前缘的高度），横的木板才不会跟着盆边翘起来"""
        p=v.wall(u,0);return p-[0,h*(46 if v.side else art.FRONT)]
    def b(v,x,y):return (v.cx+x,v.top-y)                         # 后面立起来的东西：x 离中间，y 比后面盆边高多少

def body(v,wall,wall2,lip,inside,deco,layer='all',inside2=None):
    """盆本体，跟 art.box() 同一个画法"""
    rim,hole,base,Q=v.rim,v.hole,v.base,v.floor;s='';a=''
    if layer!='b':
        P=np.vstack([rim[:121],base[:121][::-1]]);pen.n+=1;w=pen.n
        s=shape(P,wall,wall2,(-7,-9),2.1,6,.6,f'<g>{deco}</g>')
        pen.n+=1;u=pen.n;front=np.vstack([hole[:121],[[-90,v.cy-90],[-90,1000],[520,1000],[520,v.cy-90]]])
        s=f'<clipPath id=o{u}><polygon points="{f(front)}"/></clipPath><g clip-path="url(#o{u})">{s}</g>'
    if layer!='f':
        pen.n+=1;k=pen.n
        a=f'<clipPath id=h{k}><polygon points="{f(hole)}"/></clipPath><mask id=m{k}><rect x=-90 y=0 width=700 height=1000 fill="#fff"/><polygon points="{f(Q)}" fill="#000"/></mask>'
        a+=f'<g clip-path="url(#h{k})"><g mask="url(#m{k})"><polygon points="{f(hole)}" fill="{inside}"/>{soft(hole+np.array([0,26 if not v.side else 14]),inside2 or wall2,.45,9)}</g>'
        a+=f'<clipPath id=q{k}><polygon points="{f(Q)}"/></clipPath><g clip-path="url(#q{k})"><path fill-rule=evenodd d="M-90-90H900V1900H-90Z M{f(Q+np.array([3,15 if not v.side else 5]))}Z" fill="{inside}" opacity=.6 style="filter:blur({6 if not v.side else 3}px)"/></g>{line(np.vstack([Q[118:],Q[:3]]),1.3)}</g>'
    pen.n+=1;m=pen.n;d=f'M{f(rim)}Z M{f(hole[::-1])}Z'
    r=f'<clipPath id=r{m}><path clip-rule=evenodd d="{d}"/></clipPath><path fill-rule=evenodd d="{d}" fill="{lip}"/><g clip-path="url(#r{m})"><path fill-rule=evenodd d="M-900-900H1900V1900H-900Z M{f(rim+np.array([-5,-6]))}Z" fill="{wall}" style="filter:blur(3px)"/></g>'
    r+=''.join(line(np.vstack([P,P[:3]]),w) for P,w in((rim,2.2),(hole,1.6)))
    if layer!='all':       # 盆边从左右两端切开：后半圈在猫后面，前半圈在猫前面
        y=v.cy-46;pen.n+=1;r=f'<clipPath id=y{pen.n}><rect x=-90 y={-200 if layer=="b" else y} width=700 height={y+200.6 if layer=="b" else 600} /></clipPath><g clip-path="url(#y{pen.n})">{r}</g>'
    return s,a+r
def lines(v,U,h0=0,h1=1,w=1.4,col=None):return ''.join(stroke([v.wall(u,h) for h in np.linspace(h0,h1,4)],w,col) for u in U)
def across(v,h,a=-1,b=1,w=1.4,col=None):return stroke([v.low(u,h) for u in np.linspace(a,b,13)],w,col)
def rot(P,a):c,s=np.cos(a),np.sin(a);return np.array(P,float)@np.array([[c,s],[-s,c]])

# ---------- 六种：回传（颜色, 前面的花样, 后面立起来的东西, 里面靠沙那一段的颜色，空的 = 外墙暗的那个）----------
def pumpkin(v):
    d='';U=(-.86,-.62,-.32,0,.32,.62,.86)
    for i,u in enumerate((-.74,-.47,-.16,.16,.47,.74)):d+=soft(np.array([v.wall(u-.05,.1),v.wall(u-.07,.55),v.wall(u-.05,.95),v.wall(u+.01,.95),v.wall(u,.55),v.wall(u+.01,.1)]),'#fbd3a2',.75,3)
    d+=lines(v,U,0,1,1.7,'#cf8a50')
    b=''
    for x,rx,h in((-128,46,15),(128,46,15),(-68,50,23),(68,50,23),(0,52,28)):b+=shape(ell(*v.b(x,-12),rx,h+12),'#f2b277','#e39a5b',(-5,-6),2,4,.5)
    x,y=v.b(0,14);b+=shape(smooth([(x-13,y+6),(x-9,y-14),(x-15,y-32),(x-2,y-40),(x+9,y-34),(x+8,y-14),(x+14,y+6)]),'#b9c486','#98a968',(-3,-4),2,2,.4)+stroke([(x-1,y+2),(x-1,y-14),(x-4,y-30)],1.3,'#8fa062')
    b+=shape(smooth([(x+12,y+2),(x+26,y-16),(x+44,y-20),(x+50,y-8),(x+64,y-4),(x+52,y+8),(x+32,y+10)]),C['leaf'],C['leaf2'],(-3,-4),1.8,2,.4)+stroke([(x+16,y+1),(x+34,y-5),(x+52,y-5)],1.2,'#a0b476')
    b+=stroke([(x-11,y-2),(x-24,y-12),(x-38,y-8),(x-50,y-20),(x-62,y-16)],2.1,'#98a968')
    return ('#f0ad70','#e0935a','#f8cd9d','#cf8654'),d,b,''
def cabin(v):
    d=''.join(across(v,h,-.88,.88,1.6,'#b98458') for h in(.34,.68))
    for i,(h0,h1) in enumerate(((0,.34),(.34,.68))):d+=''.join(stroke([v.low(u,h) for h in np.linspace(h0,h1,4)],1.2,'#b98458') for u in((-.7,.52),(-.36,.62))[i])
    for u,h in((-.8,.16),(.72,.5),(-.55,.52),(.8,.16)):x,y=v.low(u,h);d+=stroke([(x-9,y),(x,y+1.4),(x+9,y)],1.1,'#c49468')
    b='';W=132;H=62;wall=[v.b(-W+14,-14),v.b(-W+14,2),v.b(0,H-8),v.b(W-14,2),v.b(W-14,-14)]
    b+=shape(poly(wall,4),'#e9c49c','#d6a679',(-5,-6),2,4,.5)
    for h in(16,32):q=(H-8-h)/(H-10)*(W-14);b+=stroke([v.b(-q,h),v.b(0,h-1),v.b(q,h)],1.2,'#c49468')
    x,y=v.b(0,19);b+=shape(ell(x,y,14,13),'#fbe3a9','#f0cd86',(-2,-3),1.9,2,.2)+stroke([(x,y-12),(x,y+12)],1.5)+stroke([(x-13,y),(x+13,y)],1.5)
    for e in(-1,1):                                                # 两片屋檐
        b+=shape(poly([v.b(0,H+11),v.b(e*(W+8),0),v.b(e*(W+2),-13),v.b(0,H-8)],5),'#e39c86','#cf8170',(-3,-4),2.1,2,.5)
        for k in(.2,.4,.6,.8):p=np.array(v.b(e*(W+5)*k,(H+11)*(1-k)-1));b+=stroke([p+[0,2],p+[e*1,9],p+[-e*1,15]],1.2,'#c0705f')
    return (C['wood'],C['wood2'],'#eccba8','#a87a52'),d,b,''
def fish(v):
    d='';r=.115
    for j,h in enumerate((.2,.56,.92)):                             # 鳞片
        for i in range(12):
            u=-.36+i*.135+(j%2)*.067
            if u<1.0:x,y=v.wall(min(u,.99),h);d+=stroke([(x-13,y-9),(x-7,y+1),(x,y+4),(x+7,y+1),(x+13,y-9)],1.4,'#7fb0b2')
    F=np.array([v.wall(u,0) for u in np.linspace(-1,-.47,20)]+[v.wall(-.415,.5)]+[v.wall(u,1) for u in np.linspace(-.47,-1,20)])
    d+=f'<polygon points="{f(F)}" fill="#dcefec"/>'
    d+=stroke([v.wall(-.47,1),v.wall(-.415,.55),v.wall(-.48,.04)],1.9)
    x,y=v.low(-.66,.58 if v.side else .55);d+=f'<ellipse cx={x} cy={y} rx=7.4 ry=8 fill="#7a4d33"/><circle cx={x-2.4} cy={y-3} r=2.5 fill="#fff"/>'
    x,y=v.low(-.55,.26);d+=soft(ell(x,y,9,5),C['pink'],.95,1.4)
    x,y=v.low(-.76,.2 if v.side else .16);d+=stroke([(x-8,y-3),(x-1,y+4),(x+9,y+1)],2)
    b='';x,y=v.b(-22,-8);F='#f3beb1';G='#e4a090'
    b+=shape(smooth([(x-84,y+4),(x-50,y-20),(x-10,y-48),(x+24,y-60),(x+30,y-52),(x+22,y-30),(x+44,y+4)]),F,G,(-4,-6),2.1,4,.5)
    for P in([(x-46,y+2),(x-30,y-12),(x-10,y-32)],[(x-16,y+2),(x-6,y-16),(x+8,y-42)],[(x+12,y+2),(x+12,y-14),(x+17,y-32)]):b+=stroke(P,1.4,'#d18d7d')
    x,y=v.b(146,-22)
    b+=shape(smooth([(x-20,y+8),(x-15,y-16),(x-30,y-38),(x-50,y-62),(x-48,y-74),(x-20,y-70),(x+4,y-50),(x+22,y-62),(x+48,y-60),(x+52,y-50),(x+40,y-28),(x+18,y-8),(x+18,y+8)]),F,G,(-4,-6),2.1,4,.5)
    for P in([(x-5,y-10),(x-16,y-34),(x-32,y-56)],[(x+4,y-10),(x+20,y-32),(x+38,y-46)]):b+=stroke(P,1.4,'#d18d7d')
    return ('#a9d3d2','#8bbcbd','#cfe8e4','#78a9ab'),d,b,''
def berry(v):
    d=''
    for j,h in enumerate((.24,.56,.86)):
        for i in range(9):
            u=-.88+i*.22+(j%2)*.11
            if abs(u)<.95 and not(abs(u)<.34 and h<.4 or abs(u)<.1 and h<.6):x,y=v.wall(u,h);d+=f'<ellipse cx={x:.1f} cy={y:.1f} rx=2.6 ry=4.1 fill="#fbe6b4" stroke="#c96f66" stroke-width=1 />'
    b='';x,y=v.b(0,-6)
    b+=shape(smooth([(x-5,y),(x-7,y-28),(x-1,y-50),(x+9,y-52),(x+7,y-28),(x+9,y)]),'#b9c486','#98a968',(-2,-3),2,2,.3)
    for a,l,w in((-1.32,118,20),(1.32,118,20),(-.98,84,20),(.98,84,20),(-.42,50,18),(.42,50,18)):
        P=[(-w*.55,0),(-w,-l*.42),(-w*.35,-l*.82),(0,-l),(w*.4,-l*.8),(w,-l*.4),(w*.55,0)]
        P=rot(P,a)*[1,.62]+[x,y+2];b+=shape(smooth(P),C['leaf'],C['leaf2'],(-3,-5),1.9,2.5,.4)
        q=rot([(0,-l*.12),(0,-l*.45),(0,-l*.78)],a)*[1,.62]+[x,y+2];b+=stroke(q,1.2,'#a0b476')
    return ('#eb9a90','#d87f78','#f7bfb4','#c26f69'),d,b,''
def boat(v):
    d='';P=np.array([v.wall(u,.66) for u in np.linspace(-1,1,40)]+[v.wall(u,1.02) for u in np.linspace(1,-1,40)])
    d+=f'<polygon points="{f(P)}" fill="#9fc0d0"/>'+stroke([v.wall(u,.66) for u in np.linspace(-1,1,13)],1.7)+across(v,.32,-1,1,1.3,'#d8b99a')
    d+=''.join(stroke([v.low(u,h) for h in(a,(a+b)/2,b)],1.1,'#d8b99a') for u,a,b in((-.5,.32,.66),(.5,.32,.66),(-.26,0,.32),(.3,0,.32)))
    x,y=v.wall(.72,.47)                                              # 救生圈
    d+=f'<circle cx={x} cy={y} r=14.5 fill="none" stroke="{C["line"]}" stroke-width=12.4 /><circle cx={x} cy={y} r=14.5 fill="none" stroke="#fffaf0" stroke-width=9 /><circle cx={x} cy={y} r=14.5 fill="none" stroke="#e39c86" stroke-width=9 stroke-dasharray="11.4 11.4" />'
    b='';x,y=v.b(-6,-10)
    b+=shape(poly([(x-3.6,y+4),(x+3.6,y+4),(x+3,y-84),(x-3,y-84)],2),C['wood'],C['wood2'],(-2,-2),1.8,1.5,.3)
    b+=shape(smooth([(x+7,y-76),(x+34,y-50),(x+66,y-13),(x+36,y-9),(x+7,y-12),(x+11,y-44)]),'#fffaf0','#f0dfc8',(-4,-5),2,3,.4)+stroke([(x+11,y-33),(x+28,y-31),(x+47,y-32)],2.6,'#e39c86')
    b+=shape(smooth([(x-7,y-66),(x-26,y-42),(x-46,y-13),(x-26,y-9),(x-7,y-12),(x-10,y-40)]),'#fffaf0','#f0dfc8',(-4,-5),2,3,.4)
    b+=shape(poly([(x-3,y-86),(x-30,y-78),(x-3,y-70)],2),'#e39c86','#cf8170',(-2,-2),1.7,1.5,.3)
    return ('#fbeedb','#ecd4b8','#cfe2ea','#86a9ba'),d,b,'#a5c3d0'
def shroom(v):
    d=lines(v,(-.8,-.5,-.18,.18,.5,.8),.55,1,1.2,'#dfc4a4')
    b='';P=[v.b(x,y) for x,y in((-176,-34),(-168,6),(-128,36),(-66,53),(0,58),(66,53),(128,36),(168,6),(176,-34))]
    e=''
    for x,y,r in((-112,14,14),(-58,36,11),(-6,30,17),(56,38,10),(108,16,15),(-150,-6,8),(150,-4,8)):cx,cy=v.b(x,y);e+=soft(ell(cx,cy,r,r*.74),'#fff6ea',1,.5)
    b+=shape(smooth(P),'#e39c86','#cf8170',(-6,-9),2.2,6,.6,e)
    return ('#fbeedb','#ecd4b8','#f3c3b2','#c98f78'),d,b,'#dba792'
def sprouts(v):
    """蘑菇盆脚边两朵小蘑菇"""
    s=''
    for u,k in((-.93,1),(.95,.8)):
        x,y=v.wall(u,0);y+=4
        s+=at(x,y,shape(smooth([(-5,0),(-4,-12),(4,-12),(6,0)]),'#fbeedb','#ecd4b8',(-2,-2),1.6,1,.2)+shape(smooth([(-14,-11),(-9,-22),(0,-26),(9,-22),(14,-11),(0,-8)]),'#e39c86','#cf8170',(-3,-3),1.7,2,.2,soft(ell(-4,-18,3.2,2.4),'#fff6ea',1,.3)+soft(ell(5,-15,2.4,1.8),'#fff6ea',1,.3)),k)
    return s
SKINS=dict(pumpkin=(pumpkin,3.0),cabin=(cabin,5),fish=(fish,3.2),berry=(berry,3.2),boat=(boat,3.6),shroom=(shroom,3.0))
def draw(k,layer='all'):
    fn,n=SKINS[k];v=View(layer!='all',n);(w,w2,l,i),deco,back,ld=fn(v);s,a=body(v,w,w2,l,i,deco,layer,ld)
    o=(back if layer!='f' else '')+s+a
    if layer!='b':
        if k=='shroom':o+=sprouts(v)
        o+=(grass(*v.wall(-.87,-.02),4,40) if k!='fish' else '')+grass(*v.wall(.87,-.02),4,40) if layer=='all' else ''
    return o
def tag(lv):
    """等级的小木牌：几个猫掌 = 几级"""
    w=15+18.5*lv;s=soft(poly([(-w/2,-9),(w/2,-9),(w/2,14),(-w/2,14)],6),'#8a5a3c',.28,2)
    s+=shape(poly([(-w/2,-12),(w/2,-12),(w/2,11),(-w/2,11)],7),'#fdf0df','#f0d9bc',(-3,-4),1.9,2,.3)
    return s+''.join(at((i-(lv-1)/2)*18.5,-.6,art.paw('#c08d66',1),.66) for i in range(lv))
S={}
for k in SKINS:S[k]=(lambda k=k:draw(k),(0,0,430,932));S[k+'_b']=(lambda k=k:draw(k,'b'),(0,-60,430,400));S[k+'_f']=(lambda k=k:draw(k,'f'),(0,-60,430,400))
for i in range(1,5):S[f'tag{i}']=(lambda i=i:tag(i),(50,18,50,20))
if __name__=='__main__':
    names=sys.argv[1:] or list(S);d=tempfile.mkdtemp();jobs=[];os.makedirs(OUT,exist_ok=True);kp=os.path.join(OUT,'kinds.json')
    kinds=json.load(open(kp)) if os.path.exists(kp) else {}
    for k in names:
        pen.seed(sum(map(ord,k.split('_')[0])));fn,(l,t,r,b)=S[k];w,h=l+r,t+b
        open(f'{d}/{k}.html','w').write(f'<!doctype html><meta charset=utf8><style>body{{margin:0;background:transparent}}svg{{display:block}}.l{{filter:url(#b)}}</style><svg width={w} height={h} viewBox="{-l} {-t} {w} {h}">{art.FILT}{fn()}</svg>')
        jobs.append([k,w,h]);kinds[k]=[-l,-t] if '_' not in k else [round(-215*Z,1),round((-t-300+46)*Z,1),round(Z,4)]       # _b、_f：离盆口中间多远（猫的单位）、放大几倍
    json.dump(kinds,open(kp,'w'),indent=0)
    js=f"const {{chromium}}=require('playwright');(async()=>{{const b=await chromium.launch();await Promise.all({json.dumps(jobs)}.map(async([n,w,h])=>{{const p=await b.newPage({{viewport:{{width:w,height:h}},deviceScaleFactor:{K}}});await p.goto('file://{d}/'+n+'.html');await p.screenshot({{path:'{os.path.abspath(OUT)}/'+n+'.png',omitBackground:true}});await p.close()}}));await b.close()}})()"
    subprocess.run(['node','-e',js],check=True);print('画好',len(names),'张')
