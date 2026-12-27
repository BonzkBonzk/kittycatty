# 玩家的手：python3 tools/art/hand.py <Canva 原图 2048x2048（MAHe6YiSoe8，浅蓝底两只手）>  在仓库根目录跑，要 numpy pillow scipy
# 只取左手（右手在游戏里翻过来），出三张：hand 整只手连袖子、thumb 大拇指那一块（画在猫前面）、back 手背（掌心的线盖掉）
import sys,tempfile
T=tempfile.mkdtemp()

# ---- 去掉蓝底，沿着中间最深的线把两只手分开 ----
import numpy as np
from PIL import Image
from scipy import ndimage as N
a=np.asarray(Image.open(sys.argv[1]).convert('RGB')).astype(np.float32); print(a.shape)
bg=np.median(a[:200].reshape(-1,3),0); print(bg)
# blue-ness: bg has b-r>0, hand has r-b>0
br=a[...,0]-a[...,2]; b0=bg[0]-bg[2]; print(b0)
outside=br<b0+14
lab,n=N.label(outside); keep=np.unique(lab[0]); s=N.sum(outside,lab,range(n+1)); big=[i for i in range(1,n+1) if s[i]>400]
out=np.isin(lab,big); solid=~out
# erode a little into line, then feather; colour bled outward from the inside line
core=N.binary_erosion(solid,iterations=3)
d,idx=N.distance_transform_edt(~core,return_indices=True)
rgb=a[idx[0],idx[1]]
al=np.clip(N.gaussian_filter(N.binary_erosion(solid,iterations=1).astype(np.float32),1.2),0,1)
H,W=solid.shape
# split: darkest path near centre
g=N.gaussian_filter(a.sum(2),2); mid=W//2; band=slice(mid-45,mid+45)
cost=g[:,band].copy(); cost[out[:,band]]=0
D=cost.copy(); 
for y in range(1,H):
    p=D[y-1]; D[y]+=np.minimum(p,np.minimum(np.r_[1e9,p[:-1]],np.r_[p[1:],1e9]))
x=int(D[-1].argmin()); path=[x]
for y in range(H-2,-1,-1):
    lo=max(0,x-1); x=lo+int(D[y][lo:x+2].argmin()); path.append(x)
path=np.array(path[::-1])+mid-45
X=np.arange(W)[None]
for name,m in (('L',X<path[:,None]+9),):
    m=m.astype(np.float32); m=N.gaussian_filter(m,1.0)
    A=al*m; l,k=N.label(A>.02); s=N.sum(A,l,range(k+1)); A=np.where(l==s.argmax(),A,0)
    Image.fromarray(np.dstack([rgb,A*255]).round().astype(np.uint8)).save(T+f'/hand{name}.png')

# ---- 小指那边原来是两只手共用的线，重新描一条 ----
# left hand with a clean little-finger edge; also mirrored
import numpy as np
from PIL import Image,ImageDraw,ImageFilter
im=Image.open(T+'/handL.png'); W,H=im.size
P=[(985,498),(1003,525),(1011,580),(1013,680),(1015,800),(1017,920),(1016,1040),(1014,1130),(1008,1185),(998,1222),(990,1240)]
# catmull-rom
pts=[]
Q=[P[0]]+P+[P[-1]]
for i in range(1,len(Q)-2):
    p0,p1,p2,p3=map(np.array,(Q[i-1],Q[i],Q[i+1],Q[i+2]))
    for t in np.linspace(0,1,20,endpoint=False):
        pts.append(tuple(.5*(2*p1+(p2-p0)*t+(2*p0-5*p1+4*p2-p3)*t*t+(3*p1-p0-3*p2+p3)*t**3)))
S=2
keep=Image.new('L',(W*S,H*S),0); d=ImageDraw.Draw(keep)
d.polygon([(0,0),(985*S,0)]+[(x*S,y*S) for x,y in pts]+[(990*S,H*S),(0,H*S)],fill=255)
# below the join and above it the original outline is untouched
d.rectangle((0,1240*S,W*S,H*S),fill=255); d.rectangle((0,0,W*S,498*S),fill=255)
keep=keep.resize((W,H),Image.LANCZOS)
a=np.asarray(im).astype(float).copy()
a[478:512,990:,3]=0
# paint skin over old dark line near the edge
skin=np.array([254,232,214]); yy,xx=np.mgrid[:H,:W]
ex=np.interp(yy[:,0],[p[1] for p in pts],[p[0] for p in pts])[:,None]
z=(yy>520)&(yy<1190)&(xx>ex-26)&(xx<ex+4)&(a[...,3]>0)
src=a[np.arange(H),np.clip(ex[:,0]-30,0,W-1).astype(int)][:,None,:3]
a[...,:3]=np.where(z[...,None],src,a[...,:3]); a[...,3]=np.where(z,255,a[...,3])*np.asarray(keep)/255
line=Image.new('L',(W*S,H*S),0); d=ImageDraw.Draw(line)
for x,y in pts: d.ellipse(((x-6)*S-7*S,y*S-7*S,(x-6)*S+7*S,y*S+7*S),fill=255)
line=np.asarray(line.resize((W,H),Image.LANCZOS).filter(ImageFilter.GaussianBlur(1)))/255.
rng=np.random.default_rng(1)
c=np.array([204,152,112])
A=a[...,3]/255; L=line*.92
oA=L+A*(1-L); rgb=(c*L[...,None]+a[...,:3]*(A*(1-L))[...,None])/np.maximum(oA,1e-4)[...,None]
out=Image.fromarray(np.dstack([rgb,oA*255]).clip(0,255).astype(np.uint8)); out.save(T+'/hand.png')

# ---- 大拇指：沿着拇指内侧切下来，补上线 ----
import numpy as np
from PIL import Image,ImageDraw,ImageFilter
im=Image.open(T+'/hand.png'); W,H=im.size
E=[(604,690),(612,720),(610,780),(614,830),(640,888),(690,925),(735,955),(780,1005),(812,1060),(828,1110)]   # 拇指内侧到掌心
Q=[E[0]]+E+[E[-1]]; pts=[]
for i in range(1,len(Q)-2):
    p0,p1,p2,p3=map(np.array,Q[i-1:i+3])
    for t in np.linspace(0,1,30,endpoint=False): pts.append(.5*(2*p1+(p2-p0)*t+(2*p0-5*p1+4*p2-p3)*t*t+(3*p1-p0-3*p2+p3)*t**3))
m=Image.new('L',(W,H),0)
ImageDraw.Draw(m).polygon([(0,500),(560,560)]+[tuple(p) for p in pts]+[(860,1233),(0,1233)],fill=255); m=np.asarray(m.filter(ImageFilter.GaussianBlur(1.5)))/255.
L=Image.new('L',(W,H),0); d=ImageDraw.Draw(L); n=len(pts)
for i,(x,y) in enumerate(pts):
    u=i/n; r=8*(1 if u<.75 else 1-.6*(u-.75)/.25); d.ellipse((x-r,y-r,x+r,y+r),fill=int(235*(1 if u<.85 else 1-(u-.85)/.15)))
L=np.asarray(L.filter(ImageFilter.GaussianBlur(1.3)))/255.
a=np.asarray(im).astype(float); A=a[...,3]/255*m; o=L+A*(1-L)
rgb=(np.array([200,146,106])*L[...,None]+a[...,:3]*(A*(1-L))[...,None])/np.maximum(o,1e-4)[...,None]
Image.fromarray(np.dstack([rgb,o*255]).clip(0,255).astype(np.uint8)).save(T+'/thumb.png')

# ---- 手背 ----
import numpy as np
from PIL import Image,ImageDraw,ImageFilter
im=Image.open(T+'/hand.png'); a=np.asarray(im).astype(float); rgb=a[...,:3]
# 手掌上的线盖掉：先抹成周围的肤色（取大范围里亮的那些平均）
m=Image.new('L',im.size,0); d=ImageDraw.Draw(m)
d.line([(612,790),(616,835),(645,893),(728,944),(800,1010),(850,1100)],fill=255,width=70)
d.line([(630,765),(720,745),(850,765),(985,830)],fill=255,width=44)
d.ellipse((740,950,900,1130),fill=255)
m=m.filter(ImageFilter.GaussianBlur(9))
lum=rgb.sum(2); skin=(lum>670)&(a[...,3]>250)
w=skin.astype(np.float32)
from scipy.ndimage import uniform_filter as U
def bl(x): return U(U(x.astype(np.float32),90),60)
W=bl(w)+1e-3; f=np.dstack([bl(rgb[...,i]*w)/W for i in range(3)])
k=(np.asarray(m)/255.)[...,None]; k[:,1000:]=0
rgb=rgb*(1-k)+f*k
Image.fromarray(np.dstack([rgb,a[...,3]]).clip(0,255).astype(np.uint8)).save(T+'/back.png')

# ---- 缩成一半，切掉空白 ----
for n in ('hand','thumb','back'):
    im=Image.open(T+f'/{n}.png'); arr=np.asarray(im).astype(np.float32); p=arr.copy(); p[...,:3]*=p[...,3:]/255   # 缩小前先乘透明度，边才不会发白
    im=Image.fromarray(p.round().astype(np.uint8)).crop((120,310,1060,2040 if n!='thumb' else 1250)); im=im.resize((im.width//2,im.height//2),Image.BOX); q=np.asarray(im).astype(np.float32); q=q.copy(); q[...,:3]=np.where(q[...,3:]>0,q[...,:3]*255/np.maximum(q[...,3:],1),[204,152,112])
    Image.fromarray(q.clip(0,255).astype(np.uint8)).save(f'godot/art/hand/{n}.png'); print(im.size)
h=np.asarray(Image.open('godot/art/hand/hand.png')); t=np.asarray(Image.open('godot/art/hand/thumb.png')).copy()
y0=(1090-310)//2; t[y0:,:,:3]=h[y0:470,:,:3]; Image.fromarray(t).save('godot/art/hand/thumb.png')
