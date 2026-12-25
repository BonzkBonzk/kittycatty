import cv2,json,subprocess,sys,numpy as np
from PIL import Image,ImageDraw,ImageFont
C=json.load(open('cats.json')); BG=np.array([232,245,253],float)
K0=1728/3200; MT=np.array(C['mid']['tips'],float); MD=np.hypot(*(MT[1]-MT[0]))
FACE=np.array([(771+319)/K0,(422+97)/K0]); EYE=FACE+0   # 鼻子原点；两眼中点另算
c,s=np.cos(.09),np.sin(.09); EYE=FACE+np.array([[c,-s],[s,c]])@np.array([0,-38*1.12/K0]); ED=208*1.12/K0
def make(n):
    q=C[n]; raw=cv2.imread(q['raw']); t=np.array(q['tips'],float); d=np.hypot(*(t[1]-t[0])); z=MD/d; W=int(round(1728*z*q['size'])); k=W/3200
    H=round(raw.shape[0]*k); cv2.imwrite('size.png',np.zeros((H,W,4),np.uint8))
    print(n,subprocess.run(['python3','-I','/home/user/kittycatty/tools/curve/prep_pose.py',q['raw'],'size.png',str(W),'0','0',n+'_cut.png'],capture_output=True,text=True).stdout.strip())
    p=cv2.imread(n+'_cut.png',-1).astype(float); a=p[...,3:]/255; im=np.dstack([p[...,:3]*a,a])
    # 相似变换：中猫耳尖 → 这只耳尖
    u=MT[1]-MT[0]; v=t[1]-t[0]; th=np.arctan2(v[1],v[0])-np.arctan2(u[1],u[0]); r=np.array([[np.cos(th),-np.sin(th)],[np.sin(th),np.cos(th)]])*d/MD
    e=(t[0]+r@(EYE-MT[0])+np.array(q.get('face_off',[0,0])))*k; ang=.09+th+q.get('roll',0); sc=ED*d/MD*k*q.get('face',1)/416
    f=cv2.imread('face_old.png' if n=='old' else 'face_cat.png',-1).astype(np.float32);
    M=np.float32([[np.cos(ang)*sc,-np.sin(ang)*sc,0],[np.sin(ang)*sc,np.cos(ang)*sc,0]]); M[:,2]=e-M[:,:2]@[800,800]
    f=cv2.GaussianBlur(f,(0,0),.35/sc); f=cv2.warpAffine(f,M,(W,H),flags=cv2.INTER_LINEAR); fa=f[...,3:]/255
    im=im*(1-fa)+np.dstack([f[...,:3],fa]); ys,xs=np.where(p[...,3]>40); return im,(xs.min(),ys.min(),xs.max(),ys.max())
if __name__=='__main__':
    F=ImageFont.truetype(subprocess.run(['fc-match','-f','%{file}',':lang=zh-cn'],capture_output=True,text=True).stdout,40)
    names=dict(mid='中猫（你看过的）',fat='胖猫',thin='瘦猫',kitten='小猫',old='老猫'); todo=[n for n in ['thin','mid','fat','kitten','old'] if n in C]
    out={}
    for n in todo:
        im,b=make(n); out[n]=(im,b); y=(im[...,:3]+BG*(1-im[...,3:])).clip(0,255).astype(np.uint8); m=70
        y=cv2.copyMakeBorder(y,m,m,m,m,cv2.BORDER_CONSTANT,value=BG.tolist())[b[1]:b[3]+2*m,b[0]:b[2]+2*m]; cv2.imwrite(n+'_done.png',y); print(n,'宽高',b[2]-b[0],b[3]-b[1])
    S={}
    for blind in (0,1):
        rows=[]
        for row in (['thin','mid','fat'],['kitten','old']):
            cs=[]
            for n in row:
                if n not in out: continue
                y=cv2.imread(n+'_done.png'); H=1040; y=cv2.copyMakeBorder(y,H-y.shape[0],0,0,0,cv2.BORDER_CONSTANT,value=BG.tolist())
                l=Image.new('RGB',(y.shape[1],80),tuple(int(v) for v in BG[::-1]))
                if not blind: ImageDraw.Draw(l).text((y.shape[1]//2,5),names[n],font=F,fill=(140,100,70),anchor='ma')
                cs.append(np.vstack([y,np.array(l)[...,::-1]]))
            if cs: rows.append(np.hstack(cs))
        w=max(r.shape[1] for r in rows); rows=[cv2.copyMakeBorder(r,0,0,(w-r.shape[1])//2,w-r.shape[1]-(w-r.shape[1])//2,cv2.BORDER_CONSTANT,value=BG.tolist()) for r in rows]
        cv2.imwrite(['sheet.png','blind.png'][blind],np.vstack(rows))
