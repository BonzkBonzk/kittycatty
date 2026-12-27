"""猫砂盆的新形状（试画，等选）：python3 tools/scoop/box_try.py 输出资料夹
真的照立体算：地上一圈、盆边一圈（每个方向可以不同高），再投到画面，所以前后左右的边一定对得上。"""
import sys,os
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import art,pen
from art import *
CX,CY=215,737
art.IN[:]=[(-90,430),(520,430),(520,770),(-90,770)]          # 沙画大一点，再照新的盆底剪
LOOKS={1:('#ecca9f','#d6a679','#f3dab7','#b98a62'),2:(C['roof'],C['roof2'],'#fbe0cd','#cf967a'),3:(C['wood'],C['wood2'],'#eccba8','#a87a52'),4:('#fdf3e6',C['cream2'],C['water'],'#9cc4c2')}      # 外墙、外墙暗、盆边、里面
def curve(rx,ry,n,H,m=240):
    t=np.linspace(0,2*np.pi,m,endpoint=False);c,s=np.cos(t),np.sin(t)
    return np.c_[CX+rx*np.sign(c)*abs(c)**(2/n),CY+ry*np.sign(s)*abs(s)**(2/n)-np.array([H(a) for a in t])]
def ease(a,b,x):x=min(max((x-a)/(b-a),0),1);return x*x*(3-2*x)
def tall(kind,ears=True):
    def H(t):
        front=np.sin(t)                                  # 1 = 正前面，-1 = 正后面
        side=abs(np.cos(t))
        if kind=='A':return 104-36*ease(.35,1,front)*(1-ease(.35,.8,side))        # 浅盆：前面中间低一点
        back=max(0,-front);x=np.cos(t);ear=max(0,1-abs(abs(x)-.62)/.2)**.85*(back>0)*ears
        return 128-58*ease(.2,1,front)*(1-ease(.35,.85,side))+34*ear          # 猫耳盆：后面两边尖起来
    return H
def tray(kind,lv,litter=0,front=False):
    H=tall(kind);H0=tall(kind,False);wall,wall2,lip,inside=LOOKS[lv];n=5 if lv in(1,3) else 3.2
    rx,ry=207,122
    rim=curve(rx,ry,n,H);hole=curve(rx-22,ry-15,n,H0);base=curve(rx*.9,ry*.88,n,lambda t:0);floor=curve(rx*.93-14,ry*.9-10,n,lambda t:44)
    lo=lambda P:P[:121]                                    # 右 → 前 → 左
    s=''
    body=np.vstack([lo(rim),lo(base)[::-1]])
    s+=shape(body,wall,wall2,(-7,-9),2.1,6,.6)
    pen.n+=1;k=pen.n
    s+=f'<clipPath id=h{k}><polygon points="{f(hole)}"/></clipPath><g clip-path="url(#h{k})"><polygon points="{f(hole)}" fill="{inside}"/>'
    s+=soft(curve(rx-30,ry-20,n,lambda t:H(t)-26),wall2,.55,9)
    pen.seed(77+litter);S0=sand(litter);Q=floor
    s+=f'<clipPath id=q{k}><polygon points="{f(Q)}"/></clipPath><g clip-path="url(#q{k})">'
    s+=f'<g transform="translate(0 {CY-44-ry*.9}) scale(1 .74) translate(0 -446)">'+f'<rect x=-20 y=400 width=470 height=460 fill="{SAND[litter][0]}"/>'+S0+'</g>'
    s+=f'<path fill-rule=evenodd d="M-90-90H900V1900H-90Z M{f(Q+np.array([3,15]))}Z" fill="{inside}" opacity=.6 style="filter:blur(6px)"/></g>'
    s+=line(np.vstack([Q[118:],Q[:3]]),1.3)+'</g>'
    pen.n+=1;m=pen.n;d=f'M{f(rim)}Z M{f(hole[::-1])}Z'
    s+=f'<clipPath id=r{m}><path clip-rule=evenodd d="{d}"/></clipPath><path fill-rule=evenodd d="{d}" fill="{lip}"/><g clip-path="url(#r{m})"><path fill-rule=evenodd d="M-900-900H1900V1900H-900Z M{f(rim+np.array([-5,-6]))}Z" fill="{wall}" style="filter:blur(3px)"/></g>'
    s+=''.join(line(np.vstack([P,P[:3]]),w) for P,w in((rim,2.2),(hole,1.6)))
    if lv==1:s+=soft(poly([(186,792),(244,792),(243,826),(187,826)],2),'#f8e6c8',.95,.6)+stroke([(186,792),(187,825),(203,823),(222,826),(243,824),(244,792)],1.1,'#d8b48c')+stroke([(66,812),(92,816),(116,815)],1.2,wall2)+at(322,806,paw(),1.05)
    if lv==2:s+=at(215,818,paw('#fdf0df',.95),1.15)
    if lv==3:s+=stroke([(40,800),(130,815),(300,815),(390,800)],1.4)+at(215,816,paw('#b98458',.9),1)
    if lv==4:s+=at(215,818,paw(C['roof2'],1),1.05)+blossom(110,812,4.6,'pink',False)+blossom(320,812,4.6,'pink',False)
    if kind=='B':
        top=curve(rx-11,ry-7,n,H0)
        for e in(-1,1):                                    # 耳朵里面粉粉的
            i=int(np.argmin(rim[:,1]+np.where((rim[:,0]-CX)*e>0,0,1e4)));x,y=rim[i];s+=shape(poly([(x-e*1.5,y+10),(x-e*15,y+31),(x+e*6,y+31)],3),C['pink'],None,w=1,amp=.2)
    s+=grass(52,838,4,40)+grass(376,838,4,40)
    if front:                                              # 猫站在里面时，盖在猫前面的那一半
        s=f'<clipPath id=fr><polygon points="{f(np.vstack([hole[14:107],[[-9,hole[106][1]-30],[-9,940],[440,940],[440,hole[14][1]-30]]]))}"/></clipPath><g clip-path="url(#fr)">{s}</g>'
    return s
def shade2():return soft(ell(218,806,204,44),'#c5cf95',.95,7)
if __name__=='__main__':
    art.OUT=out=os.path.abspath(sys.argv[1]);os.makedirs(out,exist_ok=True)
    import tempfile
    d=tempfile.mkdtemp();jobs=[]
    for n,fn in {**{f'{k}{l}':(lambda k=k,l=l:tray(k,l,(0,1,2,4)[l-1])) for k in 'AB' for l in(1,2,3,4)},'shade':shade2,**{f'{k}1f':(lambda k=k:tray(k,1,0,True)) for k in 'AB'}}.items():
        pen.seed(5);open(f'{d}/{n}.html','w').write(f'<!doctype html><meta charset=utf8><style>body{{margin:0;background:transparent}}svg{{display:block}}.l{{filter:url(#b)}}</style><svg width=430 height=600 viewBox="0 332 430 600">{FILT}{fn()}</svg>');jobs.append(n)
    js=f"const {{chromium}}=require('playwright');(async()=>{{const b=await chromium.launch();for(const n of {json.dumps(jobs)}){{const p=await b.newPage({{viewport:{{width:430,height:600}},deviceScaleFactor:2.5}});await p.goto('file://{d}/'+n+'.html');await p.screenshot({{path:'{out}/'+n+'.png',omitBackground:true}});await p.close()}}await b.close()}})()"
    subprocess.run(['node','-e',js],check=True)
