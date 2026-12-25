# 小猫蜷着睡 v2：原本尾巴像兔子的圆球，改成照坐姿的细短尾巴，平放在地上
import cv2,numpy as np
a=cv2.imread('soft_kitten_sleep_v1.png').astype(np.float32); H,W=a.shape[:2]
bg=np.median(a[300:600,200:800].reshape(-1,3),0); line=np.array([113,157,214],np.float32)
def spl(p,n=60):
    p=np.array(p,float); p=np.vstack([2*p[0]-p[1],p,2*p[-1]-p[-2]]); o=[]
    for i in range(1,len(p)-2):
        t=np.linspace(0,1,n,endpoint=False)[:,None]; A,B,C,D=p[i-1:i+3]; o.append(.5*(2*B+(C-A)*t+(2*A-5*B+4*C-D)*t**2+(3*B-A-3*C+D)*t**3))
    return np.vstack(o+[p[-2][None]])
# 屁股的外框（照原图描出来）
m=((a[...,2]-a[...,0])>55)
pts=[]
for y in range(1640,2175,6):
    xs=np.where(m[y,300:900])[0]+300
    want=np.interp(y,[1640,1800,1900,2000,2080,2140,2175],[540,540,556,600,655,715,790])
    c=xs[abs(xs-want)<45]; pts.append((c.min() if len(c) else want-14,y))
e=np.array(pts,float); e[:,0]=np.minimum(e[:,0],1e9); k=np.ones(9)/9; e[4:-4,0]=np.convolve(e[:,0],k,'valid')
body=np.ones((H,W),np.uint8); poly=np.vstack([[0,1640],e-[3,0],[[e[-1,0],2230],[0,2230]]]).astype(np.int32); cv2.fillPoly(body,[poly],0)
body=cv2.GaussianBlur(body.astype(np.float32),(0,0),3)[...,None]
# 尾巴：中心线、粗细
c=spl([(820,2040),(650,2065),(500,2070),(385,2020),(325,1920),(330,1815)]); n=len(c); T=np.gradient(c,axis=0); T/=np.linalg.norm(T,axis=1)[:,None]; N=np.c_[-T[:,1],T[:,0]]
r=np.interp(np.linspace(0,1,n),[0,.5,.85,1],[125,98,80,70])[:,None]
rng=np.random.default_rng(4); j=lambda s,q:cv2.GaussianBlur(rng.normal(0,1,(n,1)).astype(np.float32),(0,0),s)*q
a0=np.arctan2(*(-N[-1])[::-1]); cap=[c[-1]+r[-1]*np.array([np.cos(t),np.sin(t)]) for t in np.linspace(0,np.pi,30)]
L=c+N*(r+j(4,9)); R=c-N*(r+j(4,9)); tip=np.arctan2(N[-1][1],N[-1][0]); sg=-1
cap=np.array([c[-1]+r[-1]*np.array([np.cos(tip+sg*t),np.sin(tip+sg*t)]) for t in np.linspace(0,np.pi,40)])
O=np.vstack([L,cap,R[::-1]]).astype(np.float32); O[:,0]=cv2.GaussianBlur(O[:,:1],(1,0),0,sigmaX=.1,sigmaY=4)[:,0] if 0 else O[:,0]
f=np.zeros((H,W),np.uint8); cv2.fillPoly(f,[O.astype(np.int32)],255); f=cv2.GaussianBlur(f,(0,0),3).astype(np.float32)/255
fur=np.median(a[1500:1800,700:1100].reshape(-1,3),0)
im=np.repeat(np.repeat(bg[None,None],H,0),W,1).astype(np.float32); im=im*(1-f[...,None])+fur*f[...,None]
# 下缘淡淡阴影
sh=np.zeros((H,W),np.uint8); cv2.polylines(sh,[L.astype(np.int32)],False,255,60); cv2.polylines(sh,[np.vstack([L[:1],e[-30:]]).astype(np.int32)],False,255,50)
sh=cv2.GaussianBlur(sh,(0,0),28).astype(np.float32)/255*f*.4; im=im*(1-sh[...,None])+np.array([196,218,243])*sh[...,None]
l=np.zeros((H,W),np.uint8); w=26+cv2.GaussianBlur(rng.normal(0,1,(len(O),1)).astype(np.float32),(0,0),6)[:,0]*16
for i in range(len(O)-1): cv2.line(l,tuple(int(v) for v in O[i]),tuple(int(v) for v in O[i+1]),255,int(max(20,w[i])),cv2.LINE_AA)
l=cv2.GaussianBlur(l,(0,0),4).astype(np.float32)[...,None]/255*.92; im=im*(1-l)+line*l
out=a*body+im*(1-body)
# 脚底之间的淡色杂影清掉（线比较深，不会被清到）
z=out[2180:2320,1150:2500]; t=(np.abs(z-bg).max(2)<32)
g=np.zeros_like(t); 
for x in range(t.shape[1]):
    y=t.shape[0]-1
    while y>=0 and t[y,x]: g[y,x]=1; y-=1
z[g]=bg
cv2.imwrite('soft_kitten_sleep_v2.png',out.clip(0,255).astype(np.uint8))
