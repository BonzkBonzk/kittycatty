# 小猫 v3：身体补长补圆（头不动，之后整只缩小，头就比较小）
import cv2,numpy as np
a=cv2.imread('soft_kitten_sleep_v2.png'); H,W=a.shape[:2]; X=np.arange(W,dtype=np.float32); Y=np.repeat(np.arange(H,dtype=np.float32)[:,None],W,1)
S=290 # 整张右移，左边让位
g=np.interp(X-S,[330,480,1080,1200],[0,1,1,0]); inv=1-.415*g   # 取样变慢 = 拉长
R=1500+S; sx=X-S; sx[:R]=(R-S)-np.cumsum(inv[:R][::-1])[::-1]; print('左边取样到',sx[0])
s=np.interp(sx,[450,650,950,1140,1260,1400],[0,55,105,95,35,0]); s=cv2.GaussianBlur(s[None].astype(np.float32),(0,0),40)
k=np.clip((1950-Y)/650,0,1); k=k*k*(3-2*k)
b=cv2.remap(a,np.repeat(sx[None].astype(np.float32),H,0),(Y+s*k).astype(np.float32),cv2.INTER_CUBIC,borderMode=cv2.BORDER_REPLICATE)
cv2.imwrite('soft_kitten_sleep_v3.png',b)
