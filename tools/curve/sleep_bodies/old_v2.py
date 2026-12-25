# 老猫蜷着睡 v2：大腿和脸中间收短一点，不要看起来是长（头、脸不动）
import cv2,numpy as np
a=cv2.imread('soft_old_sleep_v1.png'); H,W=a.shape[:2]; X=np.arange(W,dtype=np.float32)
g=np.interp(X,[1440,1520,1660,1720],[0,1,1,0]); inv=1+.75*g; R=1740; sx=X.copy(); sx[:R]=R-np.cumsum(inv[:R][::-1])[::-1]; print('短了',-sx[0])
cv2.imwrite('soft_old_sleep_v2.png',cv2.remap(a,np.repeat(np.maximum(sx,0)[None].astype(np.float32),H,0),np.repeat(np.arange(H,dtype=np.float32)[:,None],W,1),cv2.INTER_CUBIC))
