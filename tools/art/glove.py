# 手套皮肤：python3 tools/art/glove.py <名字> <Canva 图，跟玩家的手原图同构图> [plain]   在仓库根目录跑，要 numpy pillow scipy
# 出 godot/art/glove/<名字>/ 的 hand、thumb、back，大小、位置、轮廓跟 godot/art/hand/ 一样，直接换得上。
# 轮廓线、透明度、毛衣袖都用原来那只手的，只有线里面的颜色换成新图，所以换皮肤手不会变形、不会跳。
# fur=230,220,214：手套的底色换成这个颜色，粉红的肉垫不变（原来画的是米黄色，缩小后像没戴手套的手）
# mirror：用图里的右手（翻过来），一张图可以画两款，左手一款、右手一款
# light=0.35,255,216,210：整只往这个颜色调浅；leaf=168,190,132：手腕那圈叶子换成这个颜色
# deco=1140：手腕有立体装饰（毛边、叶子、吊饰）的，原图这个高度以下连袖子都用新图，轮廓也用新图的
# cut：新图的手比原来的大、姿势有点偏的，先照 glove_cut.json 的 fit 移到对齐，手腕装饰照 cut 的外框剪下来，叠在原来的毛衣袖上
# plain：手背要把掌心的花（肉垫）盖成素色；
# crease：手背把掌心的折线抹掉（花纹淡、线明显的才要）；都不写手背就跟手心一样
# seed：草莓的小籽描清楚，缩到手机大小还看得到
import sys,os
import numpy as np
from PIL import Image,ImageDraw,ImageFilter
from scipy import ndimage as N
name,src=sys.argv[1:3]; plain='plain' in sys.argv[3:]
B='godot/art/hand/'; O=f'godot/art/glove/{name}/'; os.makedirs(O,exist_ok=True)
rd=lambda p:np.asarray(Image.open(p).convert('RGBA')).astype(np.float32)
hand,thumb=rd(B+'hand.png'),rd(B+'thumb.png'); H,W=hand.shape[:2]
new=Image.open(src).convert('RGB').resize((2048,2048),Image.LANCZOS)
if 'mirror' in sys.argv:          # 翻过来，左右移到跟原来的左手对齐
    from PIL import ImageOps
    big=np.asarray(ImageOps.mirror(new).resize((512,512),Image.BOX)).astype(int); sil=big[...,0]-big[...,2]>-8
    al=np.zeros((512,512),bool); t=np.asarray(Image.open(B+'hand.png').resize((235,432),Image.BOX))[...,3]>128; al[78:78+432,30:265]=t
    sh=max(range(-20,21),key=lambda k:(np.roll(sil,k,1)[150:300,:215]==al[150:300,:215]).sum()); print('左右移',sh*4)
    m2=Image.new('RGB',(2048,2048)); m2.paste(ImageOps.mirror(new),(sh*4,0)); new=m2
cut=None
if 'cut' in sys.argv:
    import json; from PIL import ImageOps
    cut=json.load(open('tools/art/glove_cut.json'))[name]; new=ImageOps.mirror(new) if cut.get('mirror') else new
    e=np.asarray(new)[:200,300:1700].reshape(-1,3); new=new.transform((2048,2048),Image.AFFINE,cut['fit'],Image.BICUBIC,fillcolor=tuple(int(v) for v in np.median(e,0)))
full=np.asarray(new).astype(np.float32)
new=new.crop((120,310,1060,2040)).resize((W,H),Image.BOX)
new=np.asarray(new).astype(np.float32)
opt=lambda k:next(([float(v) for v in x[len(k)+1:].split(',')] for x in sys.argv if x.startswith(k+'=')),None)
leaf,light=opt('leaf'),opt('light')
if 'seed' in sys.argv:            # 原图的小籽里挑大颗的、隔开一点，照原位描成清楚的水滴形
    sl=new.sum(2); hot=((sl-N.median_filter(sl,15))>30)&(new[...,0]-new[...,1]>40)&(N.distance_transform_edt(hand[...,3]>128)>13)
    lab,n=N.label(hot); size=N.sum(hot,lab,range(1,n+1)); at=N.center_of_mass(hot,lab,range(1,n+1)); got=[]
    for k in np.argsort(-size):
        if size[k]>=3 and all((at[k][0]-y)**2+(at[k][1]-x)**2>25**2 for y,x in got): got.append(at[k])
    S=6; m=Image.new('L',(W*S,H*S),0); d=ImageDraw.Draw(m); rng=np.random.default_rng(3)
    for y,x in got:
        t=rng.uniform(-.35,.45); r=rng.uniform(.9,1.1); q=[]
        for u in np.linspace(0,2*np.pi,24): px,py=2.7*np.sin(u)*np.sin(u/2)**.8*r,-4.6*np.cos(u)*r; q.append(((x+px*np.cos(t)-py*np.sin(t))*S,(y+px*np.sin(t)+py*np.cos(t))*S))
        d.polygon(q,fill=255)
    m=np.asarray(m.resize((W,H),Image.LANCZOS)).astype(np.float32)/255
    new=new+(np.array([255,240,205])-new)*(m*.95)[...,None]
lw=np.clip((new[...,1]-new[...,0]+34)/16,0,1)*np.clip((225-new[...,0])/20,0,1); lw=N.gaussian_filter(lw,.7)[...,None] if leaf else 0
new0=new.copy(); flat=new+(np.array(light[1:])-new)*light[0] if light else new
new=flat*(1-lw)+(np.array(leaf)*(1+(new.mean(2,keepdims=True)/165-1)*1.0) if leaf else 0)*lw
fur=next((x[4:] for x in sys.argv if x.startswith('fur=')),None)
if fur:
    gb=N.gaussian_filter(new[...,1]-new[...,2],1); padw=np.clip((33-gb)/12,0,1)[...,None]
    if cut: padw=np.clip((N.gaussian_filter(new[...,0]-new[...,1],1)-28)/12,0,1)[...,None]      # 这张的毛本来就偏灰，改看红不红
    mid=np.median(new[330:460,330:400][padw[330:460,330:400,0]<.1],0); r=new.mean(2,keepdims=True)/mid.mean()
    new=(new+(np.array([250,205,200])-new)*.35)*padw+np.array([float(v) for v in fur.split(',')])*(1+(r-1)*1.15)*(1-padw)
LINE=np.array([204,152,112],np.float32); SKIN=np.array([254,232,214],np.float32)
def linew(rgb): return np.clip(((SKIN-rgb)@(SKIN-LINE))/((SKIN-LINE)@(SKIN-LINE)),0,1)       # 0 = 皮肤，1 = 线

a=hand[...,3]; ins=N.distance_transform_edt(np.pad(a>128,1))[1:-1,1:-1]
# 外圈的线：离边 EDGE 点以内看原来的手有多像线；里面整片用新图，靠边那圈（新图自己的线）用里面的颜色补
EDGE=9; w=linew(hand[...,:3])*np.clip((EDGE+2-ins)/3,0,1)
ys,xs=np.mgrid[:H,:W]
core=ins>EDGE+1
if cut:                            # 对齐后还是盖不到的边（新图是蓝底的地方），用旁边的颜色补
    bg=np.median(full[:200,300:1700].reshape(-1,3),0); far=np.abs(full-bg).sum(2); br=full[...,0]-full[...,2]
    lab,n=N.label((far<46)&(br<bg[0]-bg[2]+18)); sz=N.sum(np.ones_like(lab),lab,range(n+1)); sz[0]=0; solid=~(sz>20000)[lab]
    # 右边不够宽的，每一行从掌心往外拉宽一点，拉到原来那只手的边
    top0=min(q[1] for q in cut['cut'][0])//2-155+80; sv=solid[310:2040:2,120:1060:2].copy(); cx=230; e0,e1=[np.array([cx+max(1,int((~r[cx:]).argmax()) if (~r[cx:]).any() else W-cx-1) for r in m]) for m in (sv,a>128)]
    rows=(np.arange(H)>12)&(np.arange(H)<top0+20)&(e0>cx+20)&(e1>cx+20); k=np.interp(np.arange(H),np.where(rows)[0],((e0-cx)/(e1-cx))[rows]); k=np.minimum(N.gaussian_filter1d(k,7),1)[:,None]
    u=np.where(xs>cx,cx+(xs-cx)*k,xs); new=np.dstack([N.map_coordinates(new[...,i],[ys,u],order=1) for i in range(3)])
    fit=N.map_coordinates(N.binary_erosion(sv,iterations=11).astype(np.float32),[ys,u],order=1)>.5
    pm=Image.new('L',(2048,2048),0); ImageDraw.Draw(pm).polygon([tuple(q) for q in cut['cut'][0]],fill=255); pm=N.binary_dilation((np.asarray(pm)>0)[310:2040:2,120:1060:2],iterations=3)
    fit&=N.map_coordinates(pm.astype(np.float32),[ys,u],order=1)<.1; core&=fit      # 毛边也不要拉进手套里
idx=N.distance_transform_edt(~core,return_distances=False,return_indices=True); fill=new[idx[0],idx[1]]
soft=(np.clip((ins-EDGE)/3,0,1)*(N.gaussian_filter(fit.astype(np.float32),1.5) if cut else 1))[...,None]; paint=new*soft+fill*(1-soft)
glove=paint*(1-w[...,None])+hand[...,:3]*w[...,None]
# 毛衣袖用原来的：袖口那条边往下一小段慢慢换回去
top=np.interp(xs,[(v-120)/2 for v in (560,600,760,915,960)],[(v-310)/2 for v in (1240,1252,1310,1372,1380)])
s=np.clip((ys-top-4)/14,0,1)[...,None]
out=glove*(1-s)+hand[...,:3]*s
deco=next((int(x[5:]) for x in sys.argv if x.startswith('deco=')),None)
if deco:                           # 去蓝底（跟 hand.py 一样），只留左手这边
    bg=np.median(full[:200,300:1700].reshape(-1,3),0); far=np.abs(full-bg).sum(2); br=full[...,0]-full[...,2]
    lab,n=N.label((far<46)&(br<bg[0]-bg[2]+18)); sz=N.sum(np.ones_like(lab),lab,range(n+1)); outw=(sz>300)&(np.arange(n+1)>0); solid=~outw[lab]
    solid[:,1024:]=False; solid[:1195,1006:]=False        # 右边是另一只手，不要带到它的线
    lab,n=N.label(solid[1100:]); sz=N.sum(np.ones_like(lab),lab,range(n+1)); sz[0]=0; solid[1100:]=lab==sz.argmax()
    ix=N.distance_transform_edt(~N.binary_erosion(solid,iterations=3),return_distances=False,return_indices=True)
    al=np.clip(N.gaussian_filter(N.binary_erosion(solid,iterations=1).astype(np.float32),1.2),0,1)
    q=np.dstack([full[ix[0],ix[1]]*al[...,None],al*255])[310:2040,120:1060]; q=q.reshape(H,2,W,2,4).mean((1,3)); dc=q[...,:3]*255/np.maximum(q[...,3:],1)
    y0=(deco-310)/2; t=np.clip((ys-y0-np.clip((xs-290)/50,0,1)*28)/6,0,1); T=t[...,None]
    if light:                      # 手套露在装饰上面那一小截，也要调浅，不然会有一条色差
        r0=int(y0)-4; c=np.median(new0[r0:r0+4,280:400],axis=(0,1)); near=np.abs(dc-c).sum(2)<130; near[:r0]=False
        lab,n=N.label(near); hit=np.unique(lab[r0:r0+3,250:430]); g=np.isin(lab,hit[hit>0]); g=N.binary_closing(g,iterations=4)
        g=N.gaussian_filter(g.astype(np.float32),.8)[...,None]*light[0]; dc=dc+(np.array(light[1:])-dc)*g
    out=np.where(q[...,3:]>0,(glove*(1-T)+dc*T),glove); a=a*(1-t)+q[...,3]*t; ins=N.distance_transform_edt(np.pad(a>128,1))[1:-1,1:-1]
if cut:
    m=Image.new('L',(2048,2048),0); d=ImageDraw.Draw(m); d.polygon([tuple(q) for q in cut['cut'][0]],fill=255)
    for h in cut['cut'][1:]: d.polygon([tuple(q) for q in h],fill=0)
    k=N.binary_erosion(solid,iterations=2)&(np.asarray(m)>0); ix=N.distance_transform_edt(~N.binary_erosion(solid,iterations=4),return_distances=False,return_indices=True)
    al=np.clip(N.gaussian_filter(k.astype(np.float32),1.2),0,1)
    q=np.dstack([full[ix[0],ix[1]]*al[...,None],al*255])[310:2040,120:1060].reshape(H,2,W,2,4).mean((1,3)); q=np.roll(q,cut.get('dx',0),1); dc=q[...,:3]*255/np.maximum(q[...,3:],1); t=q[...,3:]/255
    sh=N.gaussian_filter(np.roll(t[...,0],5,0),4)[...,None]*.22*(1-t)*(ys>ys.min()+(1240-310)/2)[...,None]      # 装饰下面一点点影子，才不像贴上去的
    out=out*(1-sh)+np.array([200,150,115])*sh
    a2=np.maximum(a,q[...,3]); out=np.where(a[...,None]>0,out,dc)*(1-t)+dc*t; a=a2; ins=N.distance_transform_edt(np.pad(a>128,1))[1:-1,1:-1]
save=lambda n,rgb,al:Image.fromarray(np.dstack([rgb,al]).clip(0,255).round().astype(np.uint8)).save(O+n+'.png')
save('hand',out,a)

# 手背
if plain:
    m=Image.new('L',(W,H),0); ImageDraw.Draw(m).polygon([(190,175),(245,30),(445,30),(445,470),(400,500),(250,455),(170,330)],fill=255)
    m=np.asarray(m).astype(np.float32)/255
    red=out[...,0]-out[...,1]; ok=(m>0)&core
    pad=ok&(red>np.median(red[ok])+9)
    pad=N.gaussian_filter(N.binary_dilation(pad,iterations=6).astype(np.float32),2)*m
    keep=ok&(pad<.02); g=lambda x:N.gaussian_filter(x.astype(np.float32),26)
    f=np.dstack([g(out[...,i]*keep)/(g(keep)+1e-4) for i in range(3)])
    # 毛的质感：拿手腕上面一块没有肉垫的，来回翻着铺满
    fine=(out-np.dstack([N.gaussian_filter(out[...,i],5) for i in range(3)]))[420:450,290:390]
    f=f+np.pad(fine,((0,H-30),(0,W-100),(0,0)),mode='symmetric')
    bk=out*(1-pad[...,None])+f*pad[...,None]
    # 手指之间的线照原来的手补回来
    l=(N.gaussian_filter(linew(hand[...,:3]),.6)*(ys<236)*(ins>EDGE)*np.clip((xs-285)/8,0,1))[...,None]*.8
    save('back',bk*(1-l)+(np.median(out[keep],0)*[.86,.83,.81])*l,a)
    # 大拇指根那块不留掌心肉垫，不然被拇指的线切成两半；指头上的小肉垫留着
    q=np.clip((ys-290)/6,0,1)[...,None]; mound=out*(1-q)+bk*q
elif 'crease' in sys.argv:
    m=Image.new('L',(W,H),0); d=ImageDraw.Draw(m); at=lambda q:[((x-120)/2,(y-310)/2) for x,y in q]
    d.line(at([(600,640),(606,730),(612,790),(616,835),(645,893),(728,944),(800,1010),(850,1100),(870,1160)]),fill=255,width=34); d.line(at([(630,765),(720,745),(850,765),(1000,835)]),fill=255,width=20)
    b=np.asarray(m)>0; lum=out.sum(2); mid=N.median_filter(lum,41)
    dark=np.clip(N.gaussian_filter((b&core&(lum<mid-9)).astype(np.float32),1.2)*2.2,0,1)
    keep=core&(dark<.05)&(np.abs(lum-mid)<45); g=lambda x:N.gaussian_filter(x.astype(np.float32),9)
    f=np.dstack([g(out[...,i]*keep)/(g(keep)+1e-4) for i in range(3)])
    f=f+np.random.default_rng(1).normal(0,3,(H,W,1))
    save('back',out*(1-dark[...,None])+f*dark[...,None],a); mound=out
else:
    save('back',out,a)          # 布手套手心手背一样花，掌心的线在花纹里几乎看不见
    mound=out

# 大拇指：同一张，加上原来补的那条内侧线
TH=thumb.shape[0]; ho,hs=mound[:TH],hand[:TH]
ta=np.minimum(thumb[...,3],a[:TH]) if deco or cut else thumb[...,3]; d=np.clip(linew(thumb[...,:3])-linew(hs[...,:3]),0,1)
ti=N.distance_transform_edt(np.pad(ta>128,((1,1),(1,1))))[1:-1,1:-1]; d=np.where(ti<14,linew(thumb[...,:3]),d)*np.clip((14-ti)/4,0,1); d[388:]*=np.clip((392-ys[388:TH])/4,0,1)
d=np.maximum(d,np.where(ta>0,0,1))
save('thumb',ho*(1-d[...,None])+LINE*d[...,None]*1.0,ta)

