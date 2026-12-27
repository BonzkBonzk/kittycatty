"""铲屎小游戏的图：python3 tools/scoop/art.py [名字…]  -> godot/art/scoop/<名字>.png（1 点 = 2.5 像素，设计画面 430x932）
每张图的原点（中心点）写在 S 表；godot/art/scoop/kinds.json 记「图的左上角离原点多远」，程式照它摆。要先装 node 的 playwright。"""
import sys,os,json,subprocess,tempfile,re
sys.path.insert(0,os.path.dirname(__file__))
import pen;from pen import *
K=2.5;OUT=os.path.join(os.path.dirname(__file__),'../../godot/art/scoop')
POO,POO2,POOL='#cb9d78','#b58059','#9c6a49'
SAND=[('#f1ebe0','#ddd3c4','#c3b7a6'),('#e9dcc6','#d8c6a9','#bfa683'),('#eef0d3','#d9deb0','#b3bd85'),('#f8dfd6','#ecc3b7','#d99f92'),('#f8fbfb','#d6e6e8','#a9c8cd')]

# ---------- 背景：近看的草坪 ----------
def bg():
    s=f'<rect x=-80 y=-80 width=600 height=1100 fill="{C["lawn"]}"/>'
    for x,y,a,b,c,o in((300,330,150,46,C['lawn2'],.75),(60,470,120,42,C['lawn2'],.7),(330,850,130,50,C['lawn2'],.75),(210,600,130,40,'#eff0cf',.9),(90,860,110,30,'#eff0cf',.9),(110,300,90,24,'#eff0cf',.8),(380,680,80,40,C['lawn2'],.6)):s+=soft(wob(ell(x,y,a,b),6,160),c,o,9)
    for x,y,r in((-52,30,90),(480,46,92),(10,44,92),(150,18,104),(292,40,96),(424,20,100)):
        s+=leafy(dome(x,y+18,r,r*1.05),x,y,r,r*.8,[(-.25,-.02,.4),(.42,.3,.28)],C['leaf2'],'#a0b476','#c3d195')
    s+=at(-74,212,fence3(0,420,0,66,31),1.42)
    for p in((24,262),(150,248),(262,262),(398,250),(20,430),(408,440),(414,600),(16,640),(60,846),(300,836),(388,800),(180,870),(120,408),(250,436)):s+=tuft(*p,R.uniform(1.1,1.6))
    s+=grass(214,226,5,60)+grass(40,224,4,40)+grass(384,226,5,56)
    for x,y,c in((36,838,'pink'),(56,856,'cream'),(396,846,'cream'),(414,470,'pink')):s+=flower3(x,y,5,c,20)
    for x,y,a in((352,892,30),(300,914,22),(404,908,24)):s+=stone3(x,y,a,a>23,.6)
    return s+fallen(236,880,.4,'#ecd9a0')+fallen(24,540,2.2,C['leaf'])+fallen(404,740,-.4,'#ecd9a0')
def bald():
    """开局草坪上几块刨过、发黄的地方，不然空空的；清理时慢慢变回绿色"""
    s=''
    for x,y,a,b in((118,500,70,24),(300,560,84,28),(150,690,92,30),(330,740,50,17)):
        s+=soft(wob(ell(x,y,a,b),4,60),'#e4d3a8',.62,6)
        for i in range(5):s+=f'<ellipse cx={x+R.uniform(-.7,.7)*a:.0f} cy={y+R.uniform(-.5,.5)*b:.0f} rx=2.2 ry=1.4 fill="#cdb183"/>'
    return s
def spots():
    s=''
    for p in((60,560),(214,486),(250,640),(80,760),(238,760),(366,650),(372,500),(40,700)):s+=tuft(*p,R.uniform(1.1,1.6))
    return s+flower3(214,560,5,'cream',20)+flower3(64,610,4.6,'pink',18)+stone3(384,560,15,True)

# ---------- 猫耳盆（我 12-27 选的 B）----------
# 真的照立体算：地上一圈、盆边一圈（每个方向可以不同高），再投到画面，所以前后左右的边一定对得上。
# 以后换皮肤（南瓜、小木屋……）外形可以不同，但这几个数字要一样，便便的位置、点的范围、猫进出的前缘才不用改：
#   CX,CY 盆中间的地面；RX,RY 盆边一圈；FLOOR 沙多高；FRONT 前缘中间多高
CX,CY,RX,RY,FLOOR,FRONT=215,689,207,140,44,70
LOOKS={1:('#ecca9f','#d6a679','#f3dab7','#b98a62',5),2:(C['roof'],C['roof2'],'#fbe0cd','#cf967a',3.2),3:(C['wood'],C['wood2'],'#eccba8','#a87a52',5),4:('#fdf3e6','#86b4b1',C['water'],'#9cc4c2',3.2)}      # 外墙、外墙暗、盆边、里面、多方（大 = 方）
IN=[(-90,430),(520,430),(520,770),(-90,770)]          # 沙先画大一点，再照盆底剪
def curve(rx,ry,n,H,m=240):
    t=np.linspace(0,2*np.pi,m,endpoint=False);c,s=np.cos(t),np.sin(t)
    return np.c_[CX+rx*np.sign(c)*abs(c)**(2/n),CY+ry*np.sign(s)*abs(s)**(2/n)-np.array([H(a) for a in t])]
def ease(a,b,x):x=min(max((x-a)/(b-a),0),1);return x*x*(3-2*x)
def tall(t,ears=True):
    """盆边往这个方向多高：sin = 1 正前面、-1 正后面。后面两边尖起来 = 耳朵"""
    a,b=np.sin(t),abs(np.cos(t));ear=max(0,1-abs(b-.62)/.2)**.85*(a<0)*ears
    return 100-(100-FRONT)*ease(.2,1,a)*(1-ease(.35,.85,b))+34*ear
def floor(n):return curve(RX*.93-14,RY*.9-10,n,lambda t:FLOOR)
def sandpoly():return poly(IN,34)
def grains(k):
    a,b,c=SAND[k];s=''
    e=soft(poly([(30,430),(400,430),(388,474),(42,474)],20),b,.95,8)
    for i in range(7):
        x,y=R.uniform(80,350),R.uniform(490,730);e+=soft(wob(ell(x,y,R.uniform(40,70),R.uniform(10,16)),3,60),b if i%2 else '#fffdf8',.55,6)
    if k==0:      # 旧报纸碎条
        for i in range(120):
            x,y=R.uniform(44,386),R.uniform(462,744);t=R.uniform(0,3.14);l=R.uniform(15,30)
            P=poly([(-l/2,-3.4),(l/2,-3.4),(l/2,3.4),(-l/2,3.4)],1);P=wob(P,1.2,14)@np.array([[np.cos(t),np.sin(t)*.62],[-np.sin(t),np.cos(t)*.62]])+[x,y]
            e+=soft(P+[1.5,2.4],'#c9bca9',.7,1)+f'<polygon points="{f(P)}" fill="{("#fbf7ee","#f4ecdd","#f7e6da")[i%3]}" stroke="#cbb79c" stroke-width=.8 />'
            if i%3==0:
                d=np.array([np.cos(t),np.sin(t)*.62]);u=np.array([x,y]);p,q=u-d*l*.32,u+d*l*.32;e+=f'<path d="M{p[0]:.1f} {p[1]:.1f}L{q[0]:.1f} {q[1]:.1f}" stroke="#bcae9b" stroke-width=1.3 stroke-dasharray="3 1.6" />'
    elif k==4:    # 云朵砂：一团团软软的
        Y=sorted((R.uniform(470,750),R.uniform(50,384)) for i in range(64))
        for y,x in Y:
            r=R.uniform(16,34);e+=soft(ell(x+3,y+r*.34,r*1.05,r*.42),b,.8,3)+soft(cloud(x,y,r,r*.5,6,.13,0,R.uniform(0,6)),('#ffffff','#f4f9fa')[int(R.integers(2))],.95,1.2)
            if r>27:e+=stroke([(x-r*.55,y+r*.1),(x-r*.2,y+r*.36),(x+r*.25,y+r*.36),(x+r*.6,y+r*.08)],1.2,c)
    else:
        for i in range(520):
            x,y=R.uniform(36,396),R.uniform(456,750);t=R.uniform(0,180);q=R.uniform(.75,1.2)
            if k==2:e+=f'<rect x={-4.2*q:.1f} y={-1.7*q:.1f} width={8.4*q:.1f} height={3.4*q:.1f} rx=1.7 transform="translate({x:.1f} {y:.1f}) scale(1 .75) rotate({t:.0f})" fill="{("#f8f9e6",b,c)[i%5%3]}" opacity=.95 />'
            else:e+=f'<ellipse cx={x:.1f} cy={y:.1f} rx={2.3*q:.1f} ry={1.6*q:.1f} fill="{("#fffaf0",b,c)[i%5%3]}" opacity=.9 />'
        if k==3:
            for i in range(17):e+=blossom(R.uniform(60,374),R.uniform(478,736),2.6,('cream','pink')[i%2],False)
    P=sandpoly();return shape(P,a,None,w=1.2,amp=0,extra=e).replace(f'fill="{C["line"]}"',f'fill="{c}"',0)
def sand(k):
    """沙：每个等级的盆底方圆不同，画方的那种，圆盆多出来的角被 box 盖住"""
    pen.n+=1;q=pen.n;P=floor(5);g=re.sub(r'<path[^>]*class="?l"?[^>]*/>','',grains(k))
    return f'<clipPath id=q{q}><polygon points="{f(P)}"/></clipPath><g clip-path="url(#q{q})"><rect x=-20 y=400 width=470 height=460 fill="{SAND[k][0]}"/><g transform="translate(0 {P[:,1].min():.1f}) scale(1 .84) translate(0 -446)">{g}</g></g>'
def shade():return soft(ell(218,772,206,48),'#7c8a47',.4,7)      # 深色半透明：草地、木板上都是变暗，不会变亮
def box(lv):
    wall,wall2,lip,inside,n=LOOKS[lv];low=lambda t:tall(t,False)
    rim=curve(RX,RY,n,tall);hole=curve(RX-22,RY-15,n,low);base=curve(RX*.9,RY*.88,n,lambda t:0);Q=floor(n)
    s=shape(np.vstack([rim[:121],base[:121][::-1]]),wall,C['cream2'] if lv==4 else wall2,(-7,-9),2.1,6,.6)
    pen.n+=1;k=pen.n                                       # 里面的墙：开口减去看得到的沙
    a=f'<clipPath id=h{k}><polygon points="{f(hole)}"/></clipPath><mask id=m{k}><rect x=-90 y=300 width=700 height=700 fill="#fff"/><polygon points="{f(Q)}" fill="#000"/></mask>'
    a+=f'<g clip-path="url(#h{k})"><g mask="url(#m{k})"><polygon points="{f(hole)}" fill="{inside}"/>{soft(curve(RX-30,RY-20,n,lambda t:low(t)-26),wall2,.55,9)}</g>'
    a+=f'<clipPath id=q{k}><polygon points="{f(Q)}"/></clipPath><g clip-path="url(#q{k})"><path fill-rule=evenodd d="M-90-90H900V1900H-90Z M{f(Q+np.array([3,15]))}Z" fill="{inside}" opacity=.6 style="filter:blur(6px)"/></g>{line(np.vstack([Q[118:],Q[:3]]),1.3)}</g>'
    pen.n+=1;m=pen.n;d=f'M{f(rim)}Z M{f(hole[::-1])}Z'
    a+=f'<clipPath id=r{m}><path clip-rule=evenodd d="{d}"/></clipPath><path fill-rule=evenodd d="{d}" fill="{lip}"/><g clip-path="url(#r{m})"><path fill-rule=evenodd d="M-900-900H1900V1900H-900Z M{f(rim+np.array([-5,-6]))}Z" fill="{wall}" style="filter:blur(3px)"/></g>'
    a+=''.join(line(np.vstack([P,P[:3]]),w) for P,w in((rim,2.2),(hole,1.6)))
    pen.n+=1;u=pen.n;front=np.vstack([hole[:121],[[-90,CY-90],[-90,1000],[520,1000],[520,CY-90]]])          # 外墙只在前半圈，开口里面不能有
    s=f'<clipPath id=o{u}><polygon points="{f(front)}"/></clipPath><g clip-path="url(#o{u})">{s}</g>'+a
    y=CY+RY*.88-26
    if lv==1:s+=soft(poly([(186,y-24),(244,y-24),(243,y+8),(187,y+8)],2),'#f8e6c8',.95,.6)+stroke([(186,y-24),(187,y+7),(203,y+5),(222,y+8),(243,y+6),(244,y-24)],1.1,'#d8b48c')+stroke([(66,y-6),(92,y-2),(116,y-3)],1.2,wall2)+at(322,y-10,paw(),1.05)
    if lv==2:s+=at(CX,y,paw('#fdf0df',.95),1.15)
    if lv==3:s+=stroke([(40,y-18),(130,y-3),(300,y-3),(390,y-18)],1.4)+at(CX,y-2,paw('#b98458',.9),1)
    if lv==4:s+=at(CX,y,paw(C['roof2'],1),1.05)+blossom(110,y-6,4.6,'pink',False)+blossom(320,y-6,4.6,'pink',False)
    for e in(-1,1):                                        # 耳朵里面粉粉的
        x,z=rim[int(np.argmin(np.where((rim[:,0]-CX)*e>0,rim[:,1],1e4)))];s+=shape(poly([(x-e*1.5,z+10),(x-e*15,z+31),(x+e*6,z+31)],3),C['pink'],None,w=1,amp=.2)
    return s+grass(52,CY+RY*.88-7,4,40)+grass(376,CY+RY*.88-7,4,40)
def paw(c='#c08d66',o=.75):return f'<g fill="{c}" opacity={o}><ellipse cx=0 cy=5 rx=7.4 ry=6 />'+''.join(f'<ellipse cx={a} cy={b} rx=2.7 ry=3.3 />' for a,b in((-8.6,-2.4),(-3.2,-7),(3.2,-7),(8.6,-2.4)))+'</g>'
DOOR=smooth([(-68,2),(-70,-52),(-46,-100),(0,-114),(46,-100),(70,-52),(68,2)],False)
def roof_b():return sh(3,2,98,14)+shape(even(np.vstack([DOOR,DOOR[:1]])),'#b8977a','#d2b294',(0,16),1.5,9,.4)
def roof_f():
    """猫厕所的盖子，拿下来放在旁边：猫耳朵、圆门洞（中间挖空，猫坐在里面）。原点 = 底边中点"""
    s='';w=C['water'];d=C['water2']
    for q in(-1,1):s+=shape(smooth([(q*94,-104),(q*92,-146),(q*85,-172),(q*60,-158),(q*30,-136),(q*40,-110)]),w,d,(-4,-6),2.2,3,.6)+shape(smooth([(q*83,-124),(q*82,-148),(q*77,-157),(q*62,-147),(q*50,-137)]),C['pink'],None,w=1.2,amp=.3)
    o=smooth([(-104,0),(-108,-62),(-88,-122),(-30,-150),(30,-150),(88,-122),(108,-62),(104,0)],False);o=wob(even(np.vstack([o,DOOR[::-1],o[:1]])),.7);pen.n+=1;n=pen.n
    s+=f'<clipPath id=c{n}><polygon points="{f(o)}"/></clipPath><polygon points="{f(o)}" fill="{w}"/><g clip-path="url(#c{n})">'+soft(ell(104,-50,20,90),d,.9,7)+soft(ell(0,-120,70,12),d,.8,5)+soft(ell(-72,-108,9,18),'#eef8f5',.9,3)+soft(ell(82,-10,30,8),d,.8,4)+'</g>'+line(o,2.2,taper=True)
    s+=stroke([(-101,-14),(-86,-12),(-73,-13)],2.6,C['cream'])+stroke([(73,-13),(86,-12),(101,-14)],2.6,C['cream'])+blossom(-88,-40,5,'cream',False)+blossom(90,-46,5,'cream',False)
    return s+grass(-88,4,4,34)+grass(92,5,4,30)

# ---------- 清理：脏印和工具 ----------
def crumbs(k,a=30,b=10):
    return ''.join(ink(shape(ell(R.uniform(-a,a),R.uniform(-b,b),R.uniform(2.2,3.8),R.uniform(1.8,2.8),7),POO,POO2,(-1,-1),1,.6,.2)) for _ in range(k))
def stain(k):
    """便便拿走以后留下的脏印：草坪是压黄的草，猫砂是一个坑"""
    if k<0:
        s=soft(wob(ell(0,1,42,17),3,30),'#dcd3a0',.8,4)+shape(wob(ell(0,0,30,11),2.6,22),'#d9c797','#c6ae78',(-3,-4),1.1,3,.6).replace(C['line'],'#bda26a')
        for x,y,l in((-20,-3,-5),(-9,3,-4),(4,-4,5),(15,2,5),(-2,5,4)):s+=stroke([(x,y),(x+l,y-3),(x+l*2.1,y-3.5)],1.5,'#a99a5f')
        return s+crumbs(5,20,6)
    a,b,c=SAND[k];return soft(ell(0,2,38,16),b,1,3)+soft(ell(0,-2,28,10),c,.85,4)+soft(ell(3,9,30,5),'#fffdf8',.7,2.5)+soft(ell(0,0,14,5),'#a98a6c',.6,4)+crumbs(6,26,8)
def can():
    """花洒，倾斜着浇。原点 = 水落下的地方往上 96 点的喷头"""
    s=shape(poly([(10,-2),(30,-19),(34,-15),(13,8)],2),C['water'],C['water2'],(-2,-3),1.5,1,.2)+shape(poly([(26,-22),(32,-26),(41,-15),(35,-12)],2),C['water'],w=1.5,amp=.2)
    s+=stroke([(-12,-8),(-28,-7),(-27,8),(-15,9)],3)+shape(poly([(-14,-12),(12,-12),(15,14),(-17,14)],4),C['water'],C['water2'],(-4,-3),1.7,2,.3,soft(ell(-7,0,2.4,8),'#f2faf7',1,1))+shape(ell(-1,-12,13,3.6),C['water2'],w=1.4,amp=.2)
    return '<g transform="scale(-1 1) rotate(34) translate(-82 40) scale(2.1)">'+s+'</g>'
def rake():
    """抹沙的小木耙。原点 = 耙头中间"""
    s=shape(poly([(-6,0),(6,0),(7.5,128),(-7.5,128)],6),C['wood'],C['wood2'],(-3,-2),2,2,.4,soft(ell(-2.6,70,1.6,34),'#edcba9',.9,1))+f'<ellipse cx=0 cy=117 rx=2.8 ry=3.4 fill="{C["cream"]}" stroke="{C["line"]}" stroke-width=1.4 />'
    for x in(-32,-16,0,16,32):s+=shape(poly([(x-3.6,4),(x+3.6,4),(x+2.8,18),(x-2.8,18)],2.6),'#ecc9a6',C['wood'],(-1.5,-1),1.5,1,.2)
    return s+shape(poly([(-43,-9),(43,-9),(43,9),(-43,9)],8),'#ecc9a6',C['wood'],(-3,-4),2.1,2,.4)
def bag():
    """补沙的小袋子，斜着倒。原点 = 袋口"""
    s=shape(poly([(-30,-6),(30,-8),(38,84),(-36,86)],13),C['cream'],C['cream2'],(-7,-6),2.1,5,.8)+shape(poly([(-31,-10),(31,-12),(32,4),(-32,6)],4),C['roof'],C['roof2'],(-3,-4),1.8,2,.5)+at(1,46,paw(C['roof2'],1),1.7)
    return '<g transform="rotate(146)">'+s+'</g>'
def bloom():return flower3(0,-18,5.4,'cream',18)+tuft(-7,1,1)+tuft(8,1,.9)
def drop():return shape(smooth([(0,-7),(3.4,0),(2.4,4),(0,5.4),(-2.4,4),(-3.4,0)]),'#d9f0ee','#a9d6d6',(-1,-1),1,.6,.1).replace(C['line'],'#8dbcbc')

# ---------- 牌子和按钮（字由程式写） ----------
def say():
    """猫叫的泡泡，原点 = 尾巴尖（靠近嘴）"""
    t=np.linspace(0,2*np.pi,60,endpoint=False);P=[(62+54*np.sign(np.cos(a))*abs(np.cos(a))**.8,-46+27*np.sign(np.sin(a))*abs(np.sin(a))**.8) for a in t if not 2.05<a<2.62]
    k=sum(1 for a in t if a<=2.05);P[k:k]=[(24,-13),(10,-5),(0,0),(6,-14)]
    return shape(smooth(P),'#fffaf0','#f6e6d2',(-4,-5),2.1,2,.5)
def pill(w,h,r=None,fill='#fff8ec',tail=False,edge='#cf9f78'):
    r=r or h/2;P=wob(poly([(0,0),(w,0),(w,h),(0,h)],r*1.72),.9,26);d=soft(P+[0,3.5],'#a07850',.2,3.5)
    s=f'<polygon points="{f(P)}" fill="{fill}"/>'+line(P,2.9,col=edge)
    if tail:T=smooth([(w/2-13,h-2.5),(w/2-6,h+4),(w/2,h+13),(w/2+6,h+4),(w/2+13,h-2.5)],False);s+=f'<polygon points="{f(T)}" fill="{fill}"/>'+line(T,2.9,False,col=edge)
    return d+s
def star():return hint()
# ---------- 便便 ----------
def ink(s,c=POOL):return s.replace(C['line'],c)
def poop(v):
    q=lambda x,y,a,b,e='':shape(ell(x,y,a,b,16),POO,POO2,(-4,-5),1.9,3,.5,soft(ell(x-a*.42,y-b*.38,a*.24,b*.2),'#e6c3a2',.95,1.3)+e)
    if v==0:s=q(0,-9,27,12)+q(1,-22,20,10.5)+q(-1,-34,13,9)+shape(smooth([(-7,-39),(-6,-47),(1,-54),(8,-55),(6,-49),(8,-41),(1,-37)]),POO,POO2,(-2,-3),1.9,1.5,.2)
    if v==1:s=q(-2,-10,29,12.5)+q(3,-23,18,10)+shape(smooth([(-9,-28),(-9,-37),(0,-44),(-1,-49),(8,-43),(13,-34),(10,-27),(0,-24)]),POO,POO2,(-3,-4),1.9,2,.3,soft(ell(-3,-35,2.6,3),'#e6c3a2',.9,1))
    if v==2:s=q(15,-8,14,9.5)+q(-10,-11,19,13)+q(4,-22,13,9.5)+shape(smooth([(-2,-26),(0,-34),(7,-38),(6,-32),(10,-26),(4,-23)]),POO,POO2,(-2,-2),1.8,1.5,.2)
    if v==3:      # 特别的一坨：比较大、戴小花、在睡觉
        s=q(0,-12,35,15)+q(1,-29,27,14)+q(-1,-46,17,11)+shape(smooth([(-9,-52),(-8,-62),(1,-71),(11,-72),(8,-65),(10,-55),(1,-49)]),POO,POO2,(-2,-3),1.9,1.5,.2)
        s=ink(s)+stroke([(-13,-29),(-9.5,-26.6),(-6,-29)],2.2,'#7a4d33')+stroke([(6,-29),(9.5,-26.6),(13,-29)],2.2,'#7a4d33')+stroke([(-2,-22.5),(0,-21),(2,-22.5)],1.7,'#7a4d33')
        s+=soft(ell(-16.5,-22,4,2.4),C['pink'],.95,.8)+soft(ell(16.5,-22,4,2.4),C['pink'],.95,.8);return s+blossom(13,-52,5.2,'cream',False)
    return ink(s)
def mound(k):
    """盖住便便下半截的沙堆；草坪上是一小丛草。原点 = 便便脚底"""
    if k<0:
        s=''       # 每根草的高矮、方向、颜色都不同，脚底排成弧形
        B=[(x*31+R.uniform(-2.5,2.5),) for x in np.linspace(-1,1,12)];R.shuffle(B)
        for (x,) in B:
            y=9-abs(x/31)**2*9+R.uniform(-1.5,1.5);h=R.uniform(13,27)*(1-.25*abs(x/31));l=x*.34+R.uniform(-5,5);w=R.uniform(1.9,2.9)
            q=smooth([(x-w,y),(x-w*.7+l*.35,y-h*.55),(x+l,y-h),(x+w*.8+l*.35,y-h*.5),(x+w,y)])
            s+=shape(q,(C['leaf'],'#bccd8e',C['leaf2'])[R.integers(3)],None,w=1.0,amp=.25).replace(C['line'],'#a3b47a')
        return s
    a,b,c=SAND[k];P=smooth([(-41,8),(-31,-13),(-14,-24),(4,-20),(20,-25),(34,-12),(42,8),(20,15),(-20,15)]);e=''
    if k==4:return ''.join(shape(cloud(x,y,r,r*.68,6,.13),a,b,(-3,-5),1.3,3,.4).replace(C['line'],c) for x,y,r in((-16,-12,17),(14,-13,18),(-26,1,17),(26,1,17),(0,3,20)))
    if k==0:
        for i in range(26):
            t=R.uniform(0,3.14);l=R.uniform(15,24);x,y=R.uniform(-28,28),0;y=R.uniform(-15+abs(x)*.35,9);Q=wob(poly([(-l/2,-3.2),(l/2,-3.2),(l/2,3.2),(-l/2,3.2)],1),1,14)@np.array([[np.cos(t),np.sin(t)*.6],[-np.sin(t),np.cos(t)*.6]])+[x,y]
            e+=soft(Q+[1,2],'#c9bca9',.7,1)+f'<polygon points="{f(Q)}" fill="{("#fbf7ee","#f4ecdd","#f7e6da")[i%3]}" stroke="#cbb79c" stroke-width=.8 />'
        return e
    for i in range(64):
        x,y=R.uniform(-40,40),R.uniform(-26,14);e+=(f'<rect x=-4 y=-1.6 width=8 height=3.2 rx=1.6 transform="translate({x:.1f} {y:.1f}) rotate({R.uniform(0,180):.0f})" fill="{("#f8f9e6",b,c)[i%5%3]}"/>' if k==2 else f'<ellipse cx={x:.1f} cy={y:.1f} rx=2.2 ry=1.5 fill="{("#fffaf0",b,c)[i%5%3]}"/>')
    return shape(P,b,c,(-5,-7),1.0,5,.9,e).replace(C['line'],c)

def clump(k):
    """结块的尿团：砂湿了黏成一团，圆圆的、颜色比砂深一点。原点 = 底下中间"""
    a,b,c=SAND[k];wet=('#dccfa6','#cfb27c','#c3c983','#e2ab8c','#c3d8c9')[k];dark=('#c4b382','#b29259','#a3ad5f','#c98a69','#9dbdaa')[k];e=''
    for i in range(30):
        x,y=R.uniform(-24,24),R.uniform(-34,2);e+=f'<ellipse cx={x:.1f} cy={y:.1f} rx={R.uniform(1.6,2.6):.1f} ry={R.uniform(1.2,1.8):.1f} fill="{(b,dark,a)[i%3]}" opacity=.85 />'
    s=shape(cloud(0,-15,25,16.5,7,.10,flat=13),wet,dark,(-4,-5),1.9,3,.6,soft(ell(-9,-23,7,3.4),a,.8,2)+e)
    for x,y,r in((-27,-3,4.6),(26,-2,5.4),(19,2,3.6)):s+=shape(ell(x,y,r,r*.75),wet,dark,(-1,-1.5),1.4,1,.2)
    return ink(s,dark)

# ---------- 铲子和桶 ----------
def scoop():
    """原点 = 铲面中间。柄往右下，手在画面下方"""
    s=shape(poly([(-6.5,30),(6.5,30),(8,112),(-8,112)],6),C['wood'],C['wood2'],(-3,-2),2,2,.4,soft(ell(-3,66,1.6,28),'#edcba9',.9,1))+f'<ellipse cx=0 cy=101 rx=2.8 ry=3.4 fill="{C["cream"]}" stroke="{C["line"]}" stroke-width=1.4 />'
    s+=shape(smooth([(-33,-20),(-20,-27),(0,-29),(20,-27),(33,-20),(35,2),(31,23),(16,33),(0,35),(-16,33),(-31,23),(-35,2)]),C['water'],C['water2'],(-4,-5),2.2,3,.5)
    s+=shape(smooth([(-26,-16),(0,-21),(26,-16),(27,4),(23,19),(0,26),(-23,19),(-27,4)]),'#dceeea',C['water'],(4,5),1.4,3,.3)
    for a in(-16,-5.4,5.4,16):
        for b,h in((-11,13),(6,12)):s+=f'<rect x={a-2.4} y={b+(1.6 if abs(a)<9 else 0)} width=4.8 height={h} rx=2.4 fill="#7fa6a1" stroke="{C["line"]}" stroke-width=1 />'
    return s
def pail_b():
    s=sh(5,2,50,10)+stroke([(-41,-74),(-34,-112),(0,-126),(34,-112),(41,-74)],3.4)
    return s+shape(ell(0,-72,43,14),'#8a6a58','#b08e78',(0,9),2,3,.4)
def pail_f():
    a=np.linspace(0,np.pi,30);rim=np.c_[-43*np.cos(a),-72+14*np.sin(a)];b=np.c_[33*np.cos(a),-4+9*np.sin(a)]
    s=shape(even(np.vstack([rim,b,rim[:1]])),C['roof'],C['roof2'],(-7,-4),2.2,5,.5,soft(ell(-24,-38,4,20),'#fbe3d3',.95,2))
    s+=line(np.vstack([rim+[0,3.4]]),4.2,False)+line(even(np.vstack([rim+[0,3.2]])),2.4,False,col='#fbe3d3')
    return s+at(4,-26,paw('#fdf0df',.95),1.5)
def pail_lid():
    """桶口的后缘，画在桶前面图层之前"""
    return stroke([(-43,-72),(-30,-83),(0,-86),(30,-83),(43,-72)],2)

# ---------- 惊喜和小东西 ----------
def coin():return shape(ell(0,0,14,14),'#f2cf8a','#e6b96f',(-2.4,-2.4),1.8,1.4,.3)+at(0,.5,paw('#fdf0df',1),.82)
def find_sock():return at(0,-14,shape(smooth([(-10,-20),(8,-20),(9,2),(22,9),(23,18),(10,21),(-6,17),(-11,5)]),C['pink'],C['roof2'],(-3,-4),1.9,2,.4)+shape(poly([(-12,-22),(10,-22),(10,-13),(-12,-13)],3),C['cream'],C['cream2'],(-2,-3),1.6,1,.2)+stroke([(12,6),(10,12),(12,19)],1.3,'#dc9b8a'))
def find_yarn():return yarn(0,-14,14)
def find_fish():
    s=shape(smooth([(-20,-12),(-10,-21),(6,-21),(15,-13),(26,-21),(24,-12),(27,-3),(15,-10),(6,-3),(-10,-3)]),'#f0d3a4','#dfb47c',(-3,-4),1.9,2,.3)
    return s+f'<circle cx=-11 cy=-13.5 r=1.9 fill="#8a5a3c"/>'+stroke([(-3,-18),(0,-12),(-3,-6)],1.3,'#cf9f6a')+stroke([(4,-18),(7,-12),(4,-6)],1.3,'#cf9f6a')
def find_bell():return shape(ell(0,-13,12.5,12.5),'#f2cf8a','#e6b96f',(-3,-3),1.9,2,.3,soft(ell(-5,-18,3,2),'#fdf0df',1,1))+stroke([(-12,-13),(0,-11),(12,-13)],1.6)+f'<circle cx=0 cy=-8 r=2.3 fill="#8a5a3c"/><rect x=-.9 y=-7 width=1.8 height=6 fill="#8a5a3c"/>'+shape(smooth([(-1,-25),(-11,-32),(-12,-23)]),C['pink'],w=1.5,amp=.2)+shape(smooth([(1,-25),(11,-32),(12,-23)]),C['pink'],w=1.5,amp=.2)
def hint():return ''.join(f'<path d="M{x} {y-r}Q{x} {y} {x+r} {y}Q{x} {y} {x} {y+r}Q{x} {y} {x-r} {y}Q{x} {y} {x} {y-r}Z" fill="#fffdf2" stroke="#e2b96f" stroke-width=1.1 />' for x,y,r in((0,0,10),(13,-10,5.5)))
# 名字：(画法, 原点以左、以上、以右、以下各留多少)
FULL=(0,0,430,932);WIDE=(60,40,490,972)
S=dict(bg=(bg,WIDE),shade=(shade,WIDE),lawn=(spots,FULL),bald=(bald,FULL),box1=(lambda:box(1),FULL),box2=(lambda:box(2),FULL),box3=(lambda:box(3),FULL),box4=(lambda:box(4),FULL),roof_b=(roof_b,(112,120,112,24)),roof_f=(roof_f,(128,186,128,24)),stain_g=(lambda:stain(-1),(50,26,50,26)),can=(can,(20,130,170,70)),rake=(rake,(52,18,52,138)),bag=(bag,(90,130,60,50)),bloom=(bloom,(16,30,18,8)),drop=(drop,(6,10,6,8)),
 say=(lambda:say(),(10,86,136,96)),card=(lambda:pill(236,112,26,tail=True),(8,8,244,134)),go=(lambda:pill(206,44,fill='#f0c3a6',edge='#c8936a'),(8,8,214,58)),note=(lambda:pill(214,40,tail=True),(8,8,222,62)),coins=(lambda:pill(112,44),(8,8,120,58)),hintbar=(lambda:pill(210,38),(8,8,218,52)),chip=(lambda:pill(92,40),(8,8,100,54)),chip_on=(lambda:pill(92,40,fill='#f0c3a6',edge='#c8936a'),(8,8,100,54)),sheet=(lambda:pill(390,440,30),(8,8,398,456)),row=(lambda:pill(354,132,22,fill='#fdf0df'),(8,8,362,146)),
 poop0=(lambda:poop(0),(34,62,34,8)),poop1=(lambda:poop(1),(36,56,36,8)),poop2=(lambda:poop(2),(36,46,36,8)),poop3=(lambda:poop(3),(42,80,42,8)),
 grassy=(lambda:mound(-1),(50,38,50,16)),grassy2=(lambda:mound(-2),(50,38,50,16)),grassy3=(lambda:mound(-3),(50,38,50,16)),scoop=(scoop,(42,36,42,120)),pail_b=(lambda:pail_b()+pail_lid(),(56,136,62,16)),pail_f=(pail_f,(50,80,50,12)),
 coin=(coin,(17,17,17,17)),find_sock=(find_sock,(17,42,30,12)),find_yarn=(find_yarn,(20,34,50,8)),find_fish=(find_fish,(26,28,32,6)),find_bell=(find_bell,(18,38,18,6)),hint=(hint,(12,18,22,12)))
for i in range(5):S[f'sand{i}']=(lambda i=i:sand(i),FULL);S[f'clump{i}']=(lambda i=i:clump(i),(38,40,38,10));S[f'stain{i}']=(lambda i=i:stain(i),(50,26,50,26));S[f'mound{i}']=(lambda i=i:mound(i),(50,40,52,22))
FILT='<filter id=b x=-5% y=-5% width=110% height=110%><feTurbulence type=fractalNoise baseFrequency=.28 numOctaves=2 seed=9 /><feDisplacementMap in=SourceGraphic scale=1.05 /></filter>'
if __name__=='__main__':
    names=sys.argv[1:] or list(S);d=tempfile.mkdtemp();jobs=[];kp=os.path.join(OUT,'kinds.json')
    kinds=json.load(open(kp)) if os.path.exists(kp) else {}
    for i,k in enumerate(names):
        pen.seed(sum(map(ord,k)));fn,(l,t,r,b)=S[k];w,h=l+r,t+b
        open(f'{d}/{k}.html','w').write(f'<!doctype html><meta charset=utf8><style>body{{margin:0;background:transparent}}svg{{display:block}}.l{{filter:url(#b)}}</style><svg width={w} height={h} viewBox="{-l} {-t} {w} {h}">{FILT}{fn()}</svg>')
        jobs.append([k,w,h]);kinds[k]=[-l,-t]
    json.dump(kinds,open(kp,'w'),indent=0)
    js=f"const {{chromium}}=require('playwright');(async()=>{{const b=await chromium.launch();for(const [n,w,h] of {json.dumps(jobs)}){{const p=await b.newPage({{viewport:{{width:w,height:h}},deviceScaleFactor:{K}}});await p.goto('file://{d}/'+n+'.html');await p.screenshot({{path:'{os.path.abspath(OUT)}/'+n+'.png',omitBackground:true}});await p.close()}}await b.close()}})()"
    subprocess.run(['node','-e',js],check=True)
    if 'bg' in names:      # 近景的边缘淡出，镜头拉近时才不会看到一个方框
        from PIL import Image
        q=os.path.join(OUT,'bg.png');im=Image.open(q).convert('RGBA');w,h=im.size;m=int(48*K)
        ax=np.clip(np.minimum(np.arange(w),w-1-np.arange(w))/m,0,1);ay=np.clip(np.minimum(np.arange(h),h-1-np.arange(h))/(34*K),0,1);u=np.outer(ay,ax);u=u*u*(3-2*u)
        im.putalpha(Image.fromarray((u*255).astype('uint8')));im.save(q);print('画好',len(names),'张')
