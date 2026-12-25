"""低头吃的身体层：拿掉头和盆，头底下补成身体。cat 的坐标：x=(px-1390)*K+243, y=(py-1872)*K+863"""
import cv2,numpy as np,sys
K=.475
im=cv2.imread(sys.argv[1],-1);H,W=im.shape[:2];g=im[...,:3].astype(np.float32);A=im[...,3].astype(np.float32)/255
P=lambda x,y:((x-243)/K+1390,(y-863)/K+1872)
def sm(p,n=300,closed=False):
    p=np.array(p,float);q=np.vstack([2*p[0]-p[1],p,2*p[-1]-p[-2]]);o=[]
    for i in range(1,len(q)-2):
        for t in np.linspace(0,1,n//(len(p)-1),False):o.append(.5*(2*q[i]+(q[i+1]-q[i-1])*t+(2*q[i-1]-5*q[i]+4*q[i+1]-q[i+2])*t*t+(3*q[i]-q[i-1]-3*q[i+1]+q[i+2])*t**3))
    return np.array(o+[p[-1]])
# 头盖住的范围（比头大一圈），连同盆
head=np.array([(1668,690),(1650,800),(1625,900),(1545,945),(1500,1030),(1520,1080),(1440,1160),(1450,1280),(1485,1400),(1540,1470),(1600,1520),(1640,1580),(1720,1630),(1775,1640),(1800,1760),(1735,1900),(1750,2100),(3000,2100),(3000,500),(1760,560)])
hm=np.zeros((H,W),np.uint8);cv2.fillPoly(hm,[head],255)
# 新身体轮廓：背线接到脖子后面，胸线往下到盆后面
edge=sm([(1560,662),(1640,700),(1720,752),(1800,820),(1880,910),(1940,1030),(1965,1160),(1950,1300),(1900,1430),(1840,1560),(1790,1700),(1760,1850)])
poly=np.vstack([edge,[(1700,1860),(1400,1700),(1300,1200),(1400,800)]])
bm=np.zeros((H,W),np.uint8);cv2.fillPoly(bm,[np.int32(poly)],255)
bmf=cv2.GaussianBlur(bm,(0,0),1.2).astype(np.float32)/255;hmf=cv2.GaussianBlur(hm,(0,0),4).astype(np.float32)/255
# 毛色：旁边干净的毛往里抹
ok=((hm==0)&(A>.99)&(g.min(2)>200)).astype(np.float32);ok=cv2.erode(ok,np.ones((9,9)))
s=8;so=cv2.resize(ok,(W//s,H//s),interpolation=cv2.INTER_AREA);sg=cv2.resize(g*ok[...,None],(W//s,H//s),interpolation=cv2.INTER_AREA)
n=cv2.GaussianBlur(sg,(0,0),28);d=cv2.GaussianBlur(so,(0,0),28)[...,None];fur=cv2.resize(n/np.maximum(d,1e-5),(W,H))
fur+=np.random.default_rng(1).normal(0,1.2,(H,W,1)).astype(np.float32)
# 胸前一点阴影
yy,xx=np.mgrid[0:H,0:W].astype(np.float32)
dist=cv2.distanceTransform(bm,cv2.DIST_L2,5);sh=np.clip(1-dist/150,0,1)**1.6*np.clip((yy-1050)/400,0,1)*.5
fur=fur*(1-sh[...,None])+np.array([176,205,235],np.float32)*sh[...,None]
o=g*(1-hmf[...,None])+fur*hmf[...,None];a=A*(1-hmf)+bmf*hmf
# 轮廓线：像彩铅，粗细有一点变化
r=np.random.default_rng(4);L=np.zeros((H,W),np.uint8);e=edge.copy()
for i in range(len(e)-1):
    w=19+4*np.sin(i*.21)+2*np.sin(i*.67);q=e[i]+r.normal(0,1.3,2);cv2.line(L,tuple(np.int32(q)),tuple(np.int32(e[i+1])),255,int(w),cv2.LINE_AA)
lf=cv2.GaussianBlur(L,(0,0),2.2).astype(np.float32)/255*np.clip((xx-1575)/60,0,1)
o=o*(1-lf[...,None]*.92)+np.array([106,154,206],np.float32)*lf[...,None]*.92;a=np.maximum(a,lf)
# 毛色对到游戏里的猫
m=(a>.99)&(xx>800)&(xx<1300)&(yy>850)&(yy<1200);f=np.median(o[m],0);print('毛',f[::-1]);o+=(np.array([224,240,253])-f)*np.clip((o.min(2,keepdims=True)-150)/60,0,1)
a[:, 2000:]=0
out=np.dstack([np.clip(o,0,255),a*255]).astype(np.uint8)
x0,y0,x1,y1=140,600,2020,1920;c=out[y0:y1,x0:x1]
# 先乘透明度再缩小，边缘才不会有杂色
p=c.astype(np.float32);p[...,:3]*=p[...,3:]/255;S=.62;p=cv2.resize(p,None,fx=S,fy=S,interpolation=cv2.INTER_AREA);p[...,:3]/=np.maximum(p[...,3:],1)/255
cv2.imwrite('eat_body.png',np.clip(p,0,255).astype(np.uint8));print('Rect2',(x0-1390)*K+243,(y0-1872)*K+863,(x1-x0)*K,(y1-y0)*K,p.shape)
bg=np.full((H,W,3),(230,245,253),np.float32);v=bg*(1-a[...,None])+out[...,:3]*a[...,None];cv2.imwrite('v.png',cv2.resize(v[500:2000,100:2200],None,fx=.6,fy=.6,interpolation=3))

# 原图里盆边和远侧脚的残块（右下角，前脚旁边）清掉，胸线直接收到前脚后面
from PIL import Image,ImageDraw,ImageFilter
q=Image.open('eat_body.png').convert('RGBA');S=4;big=q.resize((q.width*S,q.height*S),3)
def mask(P,blur=S):
    m=Image.new('L',big.size,0);ImageDraw.Draw(m).polygon([(x*S,y*S) for x,y in P],fill=255);return m.filter(ImageFilter.GaussianBlur(blur))
big.paste((252,238,221,255),(0,0),mask([(915,585),(1052,575),(1022,648),(996,700),(985,696),(968,676),(955,650),(945,622)]))
al=big.getchannel('A');al.paste(0,(0,0),mask([(1070,575),(1046,618),(1020,664),(1001,704),(998,738),(981,776),(978,818),(1100,818),(1166,575)],2));big.putalpha(al)
L=ImageDraw.Draw(big);c=sm([(1062,570),(1042,612),(1018,656),(994,702)],160)
for i,(x,y) in enumerate(c):
    w=(6.6-1.6*i/len(c)+.5*np.sin(i*.31))*S;L.ellipse([x*S-w,y*S-w,x*S+w,y*S+w],fill=(207,158,112,255))
big.resize(q.size,Image.LANCZOS).save('eat_body.png')
