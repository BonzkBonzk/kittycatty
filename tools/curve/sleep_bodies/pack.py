import cv2,json,numpy as np
from build import *
R='/home/user/kittycatty/'; out={}
for n in ('thin','fat','kitten','old'):
    q=C[n]; p=cv2.imread(n+'_cut.png',-1); H,W=p.shape[:2]; k=W/3200
    t=np.array(q['tips'],float); d=np.hypot(*(t[1]-t[0])); u=MT[1]-MT[0]; v=t[1]-t[0]; th=np.arctan2(v[1],v[0])-np.arctan2(u[1],u[0]); r=np.array([[np.cos(th),-np.sin(th)],[np.sin(th),np.cos(th)]])*d/MD
    e=(t[0]+r@(EYE-MT[0])+np.array(q.get('face_off',[0,0])))*k; ang=.09+th+q.get('roll',0); sc=ED*d/MD*k*q.get('face',1)/416
    nose=e+np.array([[np.cos(ang),-np.sin(ang)],[np.sin(ang),np.cos(ang)]])@np.array([0,76*sc]); fs=2*sc
    y,x=np.where(p[...,3]>40); x0,y0,x1,y1=x.min()-15,y.min()-15,x.max()+16,y.max()+16
    P=cv2.copyMakeBorder(p,30,30,30,30,cv2.BORDER_CONSTANT)[y0+30:y1+30,x0+30:x1+30]; f=f'soft_{n}_sleep.png'
    cv2.imwrite(R+'godot/art/curve/src/'+f,P,[cv2.IMWRITE_PNG_COMPRESSION,9])
    out['curl_'+n]=dict(file=f,size=[P.shape[1],P.shape[0]],face=[round(float(nose[0]-x0),1),round(float(nose[1]-y0),1)],face_rot=round(float(ang),3),face_scale=round(float(fs),3),ground=int(y.max()-y0)-1)
# 中猫用同一条算式当核对，要等于 build_sleep.gd 的 (771,422)、.09、1.12
q=C['mid'];k=K0;sc=ED*k/416;nose=EYE*k+np.array([[np.cos(.09),-np.sin(.09)],[np.sin(.09),np.cos(.09)]])@np.array([0,76*sc]);print('核对 mid',nose-[319,97],2*sc)
json.dump(out,open(R+'tools/curve/sleep_bodies/pose.json','w'),ensure_ascii=False,indent=1); print(json.dumps(out))
# 用 pose.json 重新放脸，跟给用户看的图比
bg=np.array([232,245,253.])
for n in ('thin','fat','kitten','old'):
    o=out['curl_'+n]; p=cv2.imread(R+'godot/art/curve/src/'+o['file'],-1).astype(float); a=p[...,3:]/255; im=p[...,:3]*a+bg*(1-a)
    f=cv2.imread('face_old.png' if n=='old' else 'face_cat.png',-1).astype(np.float32); s=o['face_scale']/2; A=o['face_rot']; M=np.float32([[np.cos(A)*s,-np.sin(A)*s,0],[np.sin(A)*s,np.cos(A)*s,0]]); M[:,2]=np.array(o['face'])-M[:,:2]@[800,876]
    f=cv2.warpAffine(cv2.GaussianBlur(f,(0,0),.35/s),M,(im.shape[1],im.shape[0])); fa=f[...,3:]/255; im=im*(1-fa)+f[...,:3]
    d=cv2.imread(n+'_done.png').astype(float); h=min(im.shape[0],d.shape[0]-110); w=im.shape[1]; print(n,'跟给他看的图最大差',np.abs(im-d[55:55+im.shape[0],55:55+w]).max())
    cv2.imwrite('pk_'+n+'.png',im)
