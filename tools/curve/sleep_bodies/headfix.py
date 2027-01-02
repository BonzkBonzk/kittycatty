# 头身比例：以下巴为定点把头缩小（四周渐变，不动身体和脚）；画大腿线
import cv2,numpy as np
def arc(b,P,w0=23,op=235):
    P=np.array(P,float); H,W=b.shape[:2]; n=len(P); t=np.linspace(0,n-1,400); q=np.c_[[np.polyval(np.polyfit(range(n),P[:,i],min(4,n-1)),t) for i in (0,1)]].T; l=np.zeros((H,W),np.uint8)
    for i in range(398,-1,-1):
        u=i/399; cv2.line(l,tuple(int(v) for v in q[i]),tuple(int(v) for v in q[i+1]),int(op*(1-u**2.2)),max(5,int(w0*(1-.7*u))),cv2.LINE_AA)
    l=cv2.GaussianBlur(l,(0,0),4).astype(np.float32)[...,None]/255; return (b*(1-l)+np.array([113,157,214])*l).clip(0,255).astype(np.uint8)
def head(b,c,rx,up,dn,s):
    H,W=b.shape[:2]; y,x=np.mgrid[:H,:W].astype(np.float32); dx=x-c[0]; dy=y-c[1]
    r=np.sqrt((dx/rx)**2+(dy/np.where(dy<0,up,dn))**2); k=np.clip((r-1)/.6,0,1); k=k*k*(3-2*k); f=(1/s)*(1-k)+k
    return cv2.remap(b,(c[0]+dx*f).astype(np.float32),(c[1]+dy*f).astype(np.float32),cv2.INTER_CUBIC,borderMode=cv2.BORDER_REPLICATE)
if __name__=='__main__':
    import json; C=json.load(open('cats.json'))
    def tip(p,c,s): return [[round(c[0]+(x-c[0])*s),round(c[1]+(y-c[1])*s)] for x,y in p]
    c=(2140,1930); s=.93; cv2.imwrite('soft_thin_sleep_v3.png',head(cv2.imread('soft_thin_sleep_v2.png'),c,740,1380,330,s))
    C['thin'].update(raw='soft_thin_sleep_v3.png',tips=tip([[1823,584],[2682,652]],c,s),size=round(.925*s,4))
    c=(2200,1960); s=.95; b=arc(cv2.imread('soft_kitten_sleep_v3.png'),[(1540,1925),(1494,1770),(1392,1643),(1252,1570),(1106,1551)])
    cv2.imwrite('soft_kitten_sleep_v4.png',head(b,c,740,1330,300,s)); C['kitten'].update(raw='soft_kitten_sleep_v4.png',tips=tip([[1497,860],[2616,643]],c,s),size=round(.96*s,4),face_off=[-60,-285])
    json.dump(C,open('cats.json','w'))
