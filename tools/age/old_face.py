"""老猫第 7 版：Canva 原图 old_raw.png → old.png（改脸、收尾巴、线色和毛色对齐成年）。
python3 -I tools/age/old_face.py [输出.png]   坐标都是照 old_raw.png（宽 3200）量的，换原图要重量。
"""
import os,sys,re,cv2,numpy as np,math
from PIL import Image
from scipy import ndimage as nd
HERE=os.path.dirname(os.path.abspath(__file__))+'/'
LID=.15; SH=1.0
EY=((2046,1067,58,60),(2456,1034,55,58))
LC=[-3,-14,-9]
im=cv2.imread(HERE+'old_raw.png').astype(np.float32); h,w=im.shape[:2]
# 头右边收窄约 1%，耳朵和脸边的位置回到成年的范围（平滑、只有 38 像素）
X,Y=np.meshgrid(np.arange(w,dtype=np.float32),np.arange(h,dtype=np.float32)); S=lambda a,b,v:(lambda t:t*t*(3-2*t))(np.clip((v-a)/(b-a),0,1))
im=cv2.remap(im,X+(38*S(2440,2660,X)*(1-S(1350,2000,Y))+60*S(2330,2560,X)*(1-S(760,960,Y))),Y,cv2.INTER_CUBIC,borderMode=cv2.BORDER_REPLICATE)
n,lb,s,c=cv2.connectedComponentsWithStats((im.sum(2)<330).astype(np.uint8)); o=1+np.argsort(s[1:,4])[-2:]; eyes=sorted([(c[i],s[i]) for i in o],key=lambda t:t[0][0]); print([(e[0].round().tolist(),e[1].tolist()) for e in eyes])
BG=(253,245,232)
def load(p,crop=None):
    im=Image.open(p).convert('RGB')
    if crop: im=im.crop(crop)
    a=np.asarray(im).astype(np.float32); bg=np.median(a[:40].reshape(-1,3),0)
    a=np.clip(a*(np.array(BG)/bg),0,255).astype(np.uint8)
    g=a.astype(int)
    ln=(g[...,2]<205); ln=nd.binary_closing(ln,iterations=max(3,a.shape[1]//400))
    f=nd.binary_fill_holes(ln); l,n=nd.label(f); s=nd.sum(f,l,range(1,n+1)); m=l==(np.argmax(s)+1)
    dk=(g.sum(2)<270)&m; l,n=nd.label(dk); s=nd.sum(dk,l,range(1,n+1)); o=np.argsort(s)[-2:]+1
    e=sorted([nd.center_of_mass(nd.binary_fill_holes(l==i))[::-1] for i in o])
    es=[int(s[i-1]) for i in o]
    ys,xs=np.where(m); return Image.fromarray(a),m,e,es,(xs.min(),ys.min(),xs.max(),ys.max())
EY=((2046,1067,58,60),(2456,1034,55,58))
IM=lambda a:a.clip(0,255).astype(np.uint8)
cream=np.array([224,238,251],np.float32)
def ell(l,s): 
    z=np.zeros((h,w),np.float32)
    for c_,r_,t_ in l: cv2.ellipse(z,c_,r_,t_,0,360,1,-1)
    return cv2.GaussianBlur(z,(0,0),s)[...,None]
eye0=im.copy()
# 1 眼睛、眉毛、额头线、下巴锯齿整个盖掉
z=ell([((2040,1070),(112,92),0),((2462,1036),(92,88),0),((2230,690),(250,125),0),((2215,880),(350,110),-3),((1935,930),(110,70),0),((2560,900),(80,90),0),((1880,875),(140,95),-10),((2500,820),(110,80),0)],9)
bz=ell([((2270,1430),(230,80),0)],14)
out=cv2.GaussianBlur(cv2.dilate(im,np.ones((41,41),np.uint8)),(0,0),16)
sat=((im[...,2]-im[...,0])>62)&(im.sum(2)>330); edge=cv2.GaussianBlur(cv2.dilate((sat).astype(np.uint8),np.ones((9,9),np.uint8)).astype(np.float32),(0,0),4)[...,None]
pro=np.ones((h,w,1),np.float32); pro-=ell([((2040,1070),(112,92),0),((2462,1036),(92,88),0)],3)   # 轮廓和耳朵不碰，只有眼睛整个盖掉
e2=np.clip(edge*pro,0,1); im=im+(cream-im)*z*(1-e2); im=im+(np.maximum(im,out*.985)-im)*bz
# 2 嘴边、胸口的灰整块换回底毛色（胡须、鼻、嘴的线留着）
cl=cv2.GaussianBlur(cv2.dilate(im,np.ones((25,25),np.uint8)),(0,0),10)
gr=np.clip((34-(cl[...,2]-cl[...,0]))/9,0,1)[...,None]; zone=ell([((2262,1290),(455,480),0)],16)
hold=1-ell([((2262,1115),(75,50),0)],8)*0
ratio=np.clip(im/np.maximum(cl,1),0,1); bg=np.abs(im-im[:60].reshape(-1,3).mean(0)).max(2)<4
g=gr*zone; g[bg]=0; im=im+(cream*ratio-im)*g
c2=ell([((2275,1545),(230,190),0)],30)*(1-edge); im=im+(cv2.GaussianBlur(np.maximum(im,cream-3),(0,0),12)-im)*c2*.85
df=cv2.GaussianBlur(np.abs(im-cream).max(2),(0,0),2); w_=np.clip((30-df)/14,0,1)*np.clip((36-(im[...,2]-im[...,0]))/6,0,1); w_[bg]=0; w_=cv2.GaussianBlur(w_.astype(np.float32),(0,0),2)[...,None]*ell([((2230,1200),(560,560),0)],20)*(1-edge)*(1-ell([((1900,1435),(135,62),18)],24)); im=im+(cream-im)*w_
bl=ell([((1968,1140),(52,26),-5),((2508,1102),(34,22),-8)],15); im=im*(1-bl*np.array([.065,.068,.0],np.float32)*np.clip(1-edge,0,1))   # 腮红，跟成年一样淡
# 3 眼睛：原本完整的圆眼，去掉眼角的小尖，上眼皮温柔盖一点点
yy,xx=np.mgrid[0:h,0:w].astype(np.float32)
for cx,cy,rx,ry in EY:
    y0,y1,x0,x1=int(cy-100),int(cy+100),int(cx-110),int(cx+110); u=xx[y0:y1,x0:x1]; v=yy[y0:y1,x0:x1]
    r_=np.sqrt(((u-cx)/rx)**2+((v-cy)/ry)**2); m_=1/(1+np.exp((r_-1)*rx/1.7))
    src_=eye0[y0:y1,x0:x1]; dark=src_.sum(2)<400; rim=np.array([44,70,106],np.float32)
    e_=np.where((dark|(src_.min(2)>200)&(r_<.7))[...,None],src_,rim); e_=cv2.GaussianBlur(e_,(0,0),1.2)
    lid=cy-ry+2*ry*LID+(u-cx)**2/(rx*2.3)+np.maximum(0,(u-cx)*(1 if cx>2250 else -1))*.12; m_*=1/(1+np.exp((lid-v)/1.8))
    im[y0:y1,x0:x1]=im[y0:y1,x0:x1]*(1-m_[...,None])+e_*m_[...,None]
# 胡须：同样的位置和长度，换成成年猫胡须那种暖色、粗一点的笔触（比成年浅）；下巴下面剩的灰痕拿掉
def curve(p,t): return ((1-t)**2)[:,None]*p[0]+(2*t*(1-t))[:,None]*p[1]+(t*t)[:,None]*p[2]
WK=[((560,1216),(300,1270),(102,1432)),((597,1248),(345,1342),(163,1532)),((612,1275),(415,1395),(255,1582)),((580,1325),(460,1420),(383,1535)),
    ((1050,1180),(1245,1215),(1385,1352)),((1070,1222),(1225,1310),(1332,1480)),((1015,1240),(1130,1320),(1230,1475)),((1060,1308),(1108,1385),(1145,1495))]
wk=np.zeros((h,w),np.float32); near=wk.copy()
for ps in WK:
    p0,p1,p2=[np.array([1450.+q[0],q[1]-50.]) for q in ps]
    l1=np.linalg.norm(p1-p0); tm=l1/(l1+np.linalg.norm(p2-p1)); c_=(p1-(1-tm)**2*p0-tm**2*p2)/(2*tm*(1-tm)); t_=np.linspace(0,1,60); P_=curve([p0,c_,p2],t_)
    T_=np.gradient(P_,axis=0); T_/=np.linalg.norm(T_,axis=1)[:,None]; N_=np.stack([-T_[:,1],T_[:,0]],1)
    wd_=(3.5+7.5*np.sin(np.pi*np.clip(t_*.8+.12,0,1)))/2; po=np.concatenate([P_+N_*wd_[:,None],(P_-N_*wd_[:,None])[::-1]]); cv2.fillPoly(wk,[(po*8).astype(np.int32)],1.,cv2.LINE_8,3)
    cv2.polylines(near,[P_.astype(np.int32)],False,1.,34)
lc=cv2.GaussianBlur(cv2.dilate(im,np.ones((25,25),np.uint8)),(0,0),5); gm=((lc-im)[...,2]>3)&((im[...,2]-im[...,0])<40)&(im.sum(2)>420)&(near>0)   # 先把旧的灰胡须擦掉
gm=cv2.GaussianBlur(cv2.dilate(gm.astype(np.float32),np.ones((7,7),np.uint8)),(0,0),2)[...,None]*(1-np.clip(edge*1.0,0,1)); im=im+(lc-im)*gm
wk=cv2.GaussianBlur(wk,(0,0),1.4)[...,None]
gs=ell([((1945,1450),(75,55),0)],14)*(1-edge)*np.clip((34-(cv2.GaussianBlur(im,(0,0),4)[...,2]-cv2.GaussianBlur(im,(0,0),4)[...,0]))/8,0,1)[...,None]
im=im+(cream-im)*gs; im=im+(np.array([158,186,212],np.float32)-im)*wk*.93
# 4 细短的白毛：只在嘴边和下巴，比底毛浅一点；下缘一条很淡的影子让它看得见
rng=np.random.default_rng(7); wt=np.zeros((h,w),np.float32); sh=wt.copy()
def hair(x,y,ang,L,c,wd,v=1.):          # 一根毛：根细、中间宽、尖端收细
    t=np.linspace(0,1,16); a_=ang+c*t; px=x+np.cumsum(np.cos(a_))*L/16; py=y+np.cumsum(np.sin(a_))*L/16; ww_=1.0*wd*np.sin(np.pi*np.clip(t*.86+.10,0,1))**.8/2
    nx,ny=-np.sin(a_),np.cos(a_); po=np.concatenate([np.stack([px+nx*ww_,py+ny*ww_],1),np.stack([px-nx*ww_,py-ny*ww_],1)[::-1]])
    for d_,o_ in ((sh,4),(wt,0)): cv2.fillPoly(d_,[((po+[o_*.5,o_])*8).astype(np.int32)],float(v),cv2.LINE_8,3)
for row,(n_,ry_,L_) in enumerate(((14,98,78),(12,68,70),(8,40,56))):       # 下巴的短毛，一排叠一排，往下长
    for k_ in range(n_):
        f_=(k_+.5+rng.uniform(-.22,.22))/n_*2-1; x=2266+f_*(168-row*22); y=1222+ry_*(1-.42*f_*f_)-14*f_
        hair(x,y,np.pi/2-f_*.75+rng.uniform(-.1,.1),L_*rng.uniform(.8,1.15),-f_*.35+rng.uniform(-.2,.2),12,rng.uniform(.65,1))
for x,y,a_,c_ in [(2008,935,-2.15,-.45),(2036,922,-1.9,-.4),(2430,905,-1.45,.4),(2460,908,-1.15,.45)]: hair(x,y,a_,62,c_,8,.9)
wt=cv2.GaussianBlur(wt,(0,0),2.0)[...,None]; sh=cv2.GaussianBlur(sh,(0,0),2.2)[...,None]
im=im*(1-sh*np.array([.15,.09,.035])*SH); im=im+(np.array([244,250,254])-im)*wt*.9
im=im.astype(np.float32)
# 尾巴收细、线色跟成年一样
fg=(im.sum(2)<600).astype(np.uint8); dx=np.zeros((h,w),np.float32)
for yy in range(1300,2100):
    xs=np.where(fg[yy,300:1100])[0]
    if len(xs)<4: continue
    x0=xs[0]+300; g_=np.where(np.diff(xs)>40)[0]
    if not len(g_): continue
    x1=xs[g_[0]+1]+300
    if x1-x0>420: x1=x0+420
    dx[yy]=np.clip((x1+0-X[0])/(x1-x0),0,1)*.17*(x1-x0)
last=max(yy for yy in range(1300,2100) if dx[yy].any()); lo_=last-90; dx[lo_:2250]=dx[lo_]
dx=cv2.GaussianBlur(dx,(1,61),0,sigmaY=26); dx*=S(1300,1560,Y)
im=cv2.remap(im,X-dx,Y,cv2.INTER_CUBIC,borderMode=cv2.BORDER_REPLICATE)
ln=np.clip((im[...,2]-im[...,0]-55)/45,0,1)*(im[...,2]>150)*(np.abs(im[...,1]-im[...,0])>14); im+=ln[...,None]*np.array(LC,np.float32)

# 毛色照成年猫身体侧面对齐
A=load(HERE+'adult_ref.png')
import tempfile
tmp=os.path.join(tempfile.mkdtemp(),'t.png'); cv2.imwrite(tmp,IM(im)); P=load(tmp)
def flank(c):
    a=np.asarray(c[0]).astype(int); b=c[4]; x=int(b[0]+(b[2]-b[0])*.36); y=int(b[1]+(b[3]-b[1])*.42); r=int((b[2]-b[0])*.04); return np.median(a[y-r:y+r,x-r:x+r].reshape(-1,3),0)
k=flank(A)/flank(P); a=np.asarray(P[0]).astype(np.float32); m=nd.gaussian_filter(P[1].astype(np.float32),2)[...,None]
Image.fromarray(np.clip(a*(1+(k-1)*m),0,255).astype(np.uint8)).save(sys.argv[1] if len(sys.argv)>1 else HERE+'old.png')
