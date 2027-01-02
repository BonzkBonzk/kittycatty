# 瘦猫蜷着睡 v2：背压低、屁股收进来、中段收短、尾巴改细（小位移；头和前脚不动）
import cv2,numpy as np
a=cv2.imread('soft_thin_sleep_v1.png'); H,W=a.shape[:2]; X=np.arange(W,dtype=np.float32); Y=np.repeat(np.arange(H,dtype=np.float32)[:,None],W,1); XX=np.repeat(X[None],H,0)
rm=lambda im,sx,sy:cv2.remap(im,sx.astype(np.float32),sy.astype(np.float32),cv2.INTER_CUBIC,borderMode=cv2.BORDER_REPLICATE)
# 1 尾巴：上边线 y≈1980 往下、下边线往上，合起来细约四分之一；尾尖附近渐弱
w=np.interp(X,[0,200,480,1250,1500,1620],[.0,.45,1,1,.55,0]); w=cv2.GaussianBlur(w[None].astype(np.float32),(0,0),45)[0]
d=np.interp(Y[:,0],[1450,2055,2115,2250,2300,2420],[0,-95,-95,100,100,100]); d=cv2.GaussianBlur(d[:,None].astype(np.float32),(0,0),8)
arm=np.interp(X,[1500,1680,2280,2380],[0,1,1,0])*48; arm=arm[None]*np.clip((Y-2060)/150,0,1)
b=rm(a,XX,Y+d*w[None]+arm)
# 2 背压低
s=np.interp(X,[0,250,600,1000,1350,1560,1700],[50,85,150,175,145,60,0]); s=cv2.GaussianBlur(s[None].astype(np.float32),(0,0),60)[0]
s=s*np.interp(X,[1500,1680],[1,0]); k=np.clip((1900-Y)/1000,0,1); k=k*k*(3-2*k)
b=rm(b,XX,Y-s[None]*k)
# 3 中段收短
g=np.interp(X,[700,850,1250,1380],[0,1,1,0]); inv=1+.18*g; R=1420; sx=X.copy(); sx[:R]=R-np.cumsum(inv[:R][::-1])[::-1]; print('短了',-sx[0])
b=rm(b,np.repeat(sx[None],H,0),Y); cv2.imwrite('soft_thin_sleep_v2.png',b)
# 4 原本尾巴上只有一小截竖线，补成完整的大腿弧线（像胖猫、老猫），前端渐细渐淡
P=np.array([(1246,2045),(1250,1960),(1262,1860),(1240,1750),(1175,1655),(1080,1595),(990,1575)],float); t=np.linspace(0,6,500)
q=np.c_[[np.polyval(np.polyfit(range(7),P[:,i],4),t) for i in (0,1)]].T; l=np.zeros((H,W),np.float32)
for i in range(499):
    u=i/499; m=np.zeros((H,W),np.uint8) if i%25==0 else m; cv2.line(m,tuple(int(v) for v in q[i]),tuple(int(v) for v in q[i+1]),int(235*(1-u**2.2)),max(5,int(23*(1-.75*u))),cv2.LINE_AA)
    if i%25==24 or i==498: l=np.maximum(l,m)
l=cv2.GaussianBlur(l,(0,0),4)[...,None]/255; b=b*(1-l)+np.array([113,157,214])*l; cv2.imwrite('soft_thin_sleep_v2.png',b.clip(0,255).astype(np.uint8))
