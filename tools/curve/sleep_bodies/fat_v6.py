# 胖猫 v6：重画的 v5，大腿和脸中间那段空的收短，背最高处压低一点（小位移，头、腿、尾巴不动）
import cv2,numpy as np
a=cv2.imread('soft_fat_sleep_v5.png'); H,W=a.shape[:2]; X=np.arange(W,dtype=np.float32); Y=np.repeat(np.arange(H,dtype=np.float32)[:,None],W,1)
# 压背
s=np.interp(X,[0,620,850,1150,1450,1650,1800,W],[0,0,35,62,58,30,0,0]).astype(np.float32); s=cv2.GaussianBlur(s[None],(0,0),60)[0]
k=np.clip((1050-Y)/550,0,1); k=k*k*(3-2*k); sy=Y-s[None]*k
# 收中段：1430–1690 每一列少取一点
g=np.interp(X,[1500,1550,1630,1680],[0,1,1,0]); inv=1+1.0*g
sx=X.copy(); R=1760; sx[:R]=R-np.cumsum(inv[:R][::-1])[::-1]
print('短了',-sx[0])
r=cv2.remap(a,np.repeat(np.maximum(sx,0)[None].astype(np.float32),H,0),sy.astype(np.float32),cv2.INTER_CUBIC,borderMode=cv2.BORDER_REPLICATE)
cv2.imwrite('soft_fat_sleep_v6.png',r)
