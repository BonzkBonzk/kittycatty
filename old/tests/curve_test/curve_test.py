import numpy as np,cv2,sys,os
from scipy.spatial import cKDTree
S=os.path.dirname(os.path.abspath(__file__));A=S+'/../../../godot/art/'
cat=cv2.cvtColor(cv2.imread(A+'cat.png',-1),cv2.COLOR_BGRA2RGBA).astype(float)
CREAM=np.array([253,238,219.])
# --- peel the real rope outline into a strip
rows=[];HW=15
for y in range(608,812):
    r=cat[y];dark=((r[:,1]<200)&(r[:,3]>120)).astype(float);dark[:55]=0;dark[125:]=0
    c=(dark*np.arange(len(dark))).sum()/dark.sum()
    xs=c+np.arange(-HW,HW+1);x0=np.floor(xs).astype(int);f=(xs-x0)[:,None]
    rows.append(r[x0]*(1-f)+r[x0+1]*f)
st=np.array(rows)                       # length x width x 4
a=np.clip((228-st[...,1])/45,0,1)*st[...,3]/255
n=24;L=len(st)-n;w=np.linspace(0,1,n)[:,None]
st[:n]=st[:n]*w[...,None]+st[L:L+n]*(1-w[...,None]);a[:n]=a[:n]*w+a[L:L+n]*(1-w);st=st[:L,:,:3];a=a[:L]
def spline(P,step=1.0,closed=False):
    P=np.asarray(P,float);Q=np.vstack([2*P[0]-P[1],P,2*P[-1]-P[-2]]);o=[]
    for i in range(1,len(Q)-2):
        p0,p1,p2,p3=Q[i-1:i+3];t=np.linspace(0,1,40,endpoint=False)[:,None]
        o.append(.5*(2*p1+(p2-p0)*t+(2*p0-5*p1+4*p2-p3)*t*t+(3*p1-p0-3*p2+p3)*t**3))
    o=np.vstack(o+[P[-1:]]);d=np.r_[0,np.cumsum(np.hypot(*np.diff(o,axis=0).T))]
    s=np.arange(0,d[-1],step);return np.c_[np.interp(s,d,o[:,0]),np.interp(s,d,o[:,1])]
def fill(img,poly,col=CREAM):
    m=np.zeros(img.shape[:2],np.uint8);cv2.fillPoly(m,[np.round(poly*16).astype(np.int32)],255,cv2.LINE_AA,4)
    m=(m/255.)[...,None];img[:]=img*(1-m)+col*m
def rope(img,P,width=1.0,taper=(0,0),phase=0,dim=1.0):
    c=spline(P);t=np.gradient(c,axis=0);t/=np.linalg.norm(t,axis=1)[:,None]+1e-9
    x0,y0=np.maximum(np.floor(c.min(0)-18).astype(int),0);x1,y1=np.ceil(c.max(0)+18).astype(int)
    x1=min(x1,img.shape[1]);y1=min(y1,img.shape[0]);yy,xx=np.mgrid[y0:y1,x0:x1];pts=np.c_[xx.ravel(),yy.ravel()].astype(float)
    d,i=cKDTree(c).query(pts,distance_upper_bound=HW);ok=np.isfinite(d);pts,i=pts[ok],i[ok];v=pts-c[i]
    sd=(t[i,0]*v[:,1]-t[i,1]*v[:,0]);al=(t[i]*v).sum(1);k=np.ones(len(i))*width;n=len(c)
    if taper[0]:k*=np.clip(.25+i/taper[0],0,1)
    if taper[1]:k*=np.clip(.25+(n-1-i)/taper[1],0,1)
    good=(np.abs(sd/k)<HW)&(np.abs(al)<2);u=(i+phase)%L;q=np.clip(sd/k+HW,0,2*HW-1e-3)
    q0=q.astype(int);f=(q-q0);aa=(a[u,q0]*(1-f)+a[u,q0+1]*f)*good;col=(st[u,q0]*(1-f)[:,None]+st[u,q0+1]*f[:,None])*dim
    X=pts[:,0].astype(int);Y=pts[:,1].astype(int);img[Y,X]=img[Y,X]*(1-aa[:,None])+col*aa[:,None]
T=lambda P:np.array(P,float)*1.12+[-280,8]
F=lambda P:np.array(P,float)
AS=F([(480,318),(420,300),(350,295),(280,310),(200,345),(130,410),(95,480),(85,560),(92,640),(83,720),(78,800),(88,848),(130,868),(172,858),(187,825),(180,785),(180,750),(225,715),(270,675),(298,640)])
AT=T([(318,368),(285,380),(250,398),(215,430),(185,468),(160,515),(145,570),(138,630),(148,680),(175,722),(225,748),(290,760),(360,770),(405,765),(418,740),(405,712),(398,690),(398,630),(375,580),(305,558)])
BS=F([(262,700),(320,715),(400,728),(480,718),(560,718),(640,728),(700,712),(770,680),(830,648)])
BT=T([(395,712),(410,712),(430,705),(450,690),(480,670),(510,650),(540,630),(560,612),(578,600)])
CS=F([(830,648),(870,590),(900,550),(903,505),(890,475)]);CT=T([(578,600),(605,560),(625,530),(632,490),(620,455)])
NS=F([(468,672),(478,720),(490,770),(498,830),(515,868),(560,885),(605,875),(625,850),(610,815),(612,780),(635,735),(658,672)])
NT=T([(405,640),(408,670),(412,700),(418,735),(432,758),(470,770),(512,765),(530,740),(518,708),(510,685),(512,640),(518,605)])
FS=F([(688,640),(692,730),(702,780),(712,830),(735,862),(770,870),(810,862),(830,838),(818,805),(812,770),(815,710),(828,620)])
FT=T([(495,600),(498,640),(502,680),(508,715),(522,745),(555,758),(585,752),(597,725),(588,705),(572,690),(578,650),(592,590)])
HS=F([(265,660),(265,740),(266,790),(272,830),(290,852),(325,858),(365,850),(382,825),(370,795),(366,765),(370,740),(378,680)])
HT=HS+[-185,6]
W=np.array([0,.2,.6,.95,1,1,1,1,.95,.75,.35,0])[:,None]
TAIL=F([(225,350),(175,325),(165,300),(182,260),(170,215),(115,195),(60,215),(30,275),(35,335),(70,380),(130,420)])
hm=np.zeros(cat.shape[:2],np.uint8)
cv2.fillPoly(hm,[np.int32([(505,0),(1010,0),(1010,470),(912,468),(845,506),(800,522),(700,532),(640,514),(560,498),(505,470),(465,420),(448,352),(470,333),(462,285),(465,230),(505,212)])],255)
hm=cv2.GaussianBlur(hm,(0,0),1.5)/255*cat[...,3]/255
ss=lambda x:(lambda t:t*t*(3-2*t))(np.clip(x,0,1))
lerp=lambda a,b,p:a+(b-a)*p
def steps(t,x0,x1,ts,lift):
    x=x0;y=0;n=len(ts)
    for k,(s,e) in enumerate(ts):
        u=np.clip((t-s)/(e-s),0,1);x+=(x1-x0)/n*ss(u);y-=lift*np.sin(np.pi*u)
    return np.array([x,y])
def tufts(img,P,fr,side,ln=30,out=13):
    c=spline(P);n=len(c)
    for f in fr:
        i=int(f*n);j=min(i+ln,n-1);d=c[j]-c[i];d/=np.linalg.norm(d)+1e-9;nn=np.array([d[1],-d[0]])*side
        rope(img,[c[i],(c[i]+c[j])/2+nn*out*.35,c[j]+nn*out],.85,taper=(0,14),phase=int(37*f*100)%L)
BGC=np.array([246,238,226.])
def leg(img,a,b,p,foot,ph,far=False):
    P=lerp(a,b,p);P=P+W*(foot-P[5]);fill(img,spline(P),CREAM*(.965 if far else 1))
    rope(img,P,taper=(0,0) if far else (45,45),phase=ph)
    for dx in(-6,31):rope(img,[P[5]+[dx,-30],P[5]+[dx+7,-20],P[5]+[dx+5,-5]],.6,phase=90)
def frame(t,OX=330,OY=60,size=(1380,1000)):
    img=np.zeros((size[1],size[0],3))+BGC;img[885+OY-8:]=[232,219,201]
    o=np.array([OX,OY])
    px=ss((t-.25)/2.05);py=ss((t-.5)/1.5)          # forward / rump up
    P=np.array([px,py])
    G=lambda a,b:lerp(a,b,P)+o
    dip=np.array([0,16*np.sin(np.pi*np.clip((t-.0)/.6,0,1))])   # small gather before moving
    n0=lerp(NT,NS,0)[5];f0=FT[5];h0=HT[5]
    nf=steps(t,n0[0],NS[5][0],[(.80,1.15),(1.75,2.10)],34);ff=steps(t,f0[0],FS[5][0],[(.40,.75),(1.28,1.65)],30);hf=steps(t,h0[0],HS[5][0],[(1.18,1.55)],22)
    nf[1]+=lerp(NT[5][1],NS[5][1],px);ff[1]+=lerp(FT[5][1],FS[5][1],px);hf[1]+=lerp(HT[5][1],HS[5][1],px)
    A_=G(AT,AS);A_[:8]+=dip*np.linspace(1,.2,8)[:,None];B=G(BT,BS);C=G(CT,CS)+dip
    # tail rides on the rump
    base=(A_[4]+A_[5])/2;an=lerp(-.75,0,py)+.10*np.sin(t*3.2);R=np.array([[np.cos(an),-np.sin(an)],[np.sin(an),np.cos(an)]])
    TL=(TAIL-[170,380])@R.T+base;fill(img,spline(TL));rope(img,TL)
    leg(img,HT+o,HS+o,P,hf+o,10,True);leg(img,FT+o,FS+o,P,ff+o,70,True)
    fill(img,np.vstack([spline(A_[:10]),spline(B),spline(C)]));rope(img,B,phase=30);rope(img,C,phase=120);tufts(img,C[::-1],(.22,.48,.74),-1,24,11)
    fill(img,spline(A_));rope(img,A_,taper=(0,60));tufts(img,A_[:10],(.10,.24,.52,.66,.80),-1)
    a12=A_[12];
    for s,q in((-6,0),(31,0)):
        c=a12+lerp(np.array([25,0]),np.array([0,0]),px)+[s,0];rope(img,[c+[0,-30],c+[7,-20],c+[5,-5]],.6,phase=90)
    leg(img,NT+o,NS+o,P,nf+o,50)
    # head: always the SAME approved picture, moved rigidly
    h=lerp(np.array([-410,7.]),np.zeros(2),P)+o+dip*1.2;ang=5*np.sin(np.pi*np.clip((t-.2)/1.7,0,1))
    M=cv2.getRotationMatrix2D((680,480),-ang,1);M[:,2]+=h
    hi=cv2.warpAffine(cat[...,:3],M,size,flags=cv2.INTER_LINEAR);ha=cv2.warpAffine(hm,M,size)[...,None];img=img*(1-ha)+hi*ha
    lid=np.clip((t-.0)/.35,0,1) if t<2.5 else 1
    pt=lambda x,y:tuple(np.int32(M@[x,y,1]))
    big=img.astype(np.uint8).copy();br=(84,52,38)
    for ex in(690,868):
        cv2.ellipse(big,pt(ex,325),(19,max(3,int(27*lid))),ang,0,360,br,-1,cv2.LINE_AA)
        if lid>.6:cv2.circle(big,pt(ex+6,313),7,(255,255,255),-1,cv2.LINE_AA)
    cv2.ellipse(big,pt(785,362),(10,7),ang,0,360,(232,140,150),-1,cv2.LINE_AA)
    for s in(-1,1):cv2.ellipse(big,pt(785+s*11,374),(11,8),ang,0,180,br,3,cv2.LINE_AA)
    return big
if __name__=='__main__':
    fs=[]
    if sys.argv[1]=='sheet':
        for t in np.linspace(.3,2.5,16):fs.append(cv2.resize(frame(t),(480,348),interpolation=cv2.INTER_AREA))
        o=np.vstack([np.hstack(fs[i:i+4]) for i in(0,4,8,12)]);cv2.imwrite(S+'/sheet.png',o[...,::-1])
        cv2.imwrite(S+'/last.png',frame(2.5)[...,::-1])
    else:
        from multiprocessing import Pool
        def g(k):os.makedirs(S+'/f',exist_ok=True);cv2.imwrite(S+f'/f/{k:03d}.png',cv2.resize(frame(min(max(0,k/30-.6),2.6)),(828,600),interpolation=cv2.INTER_AREA)[...,::-1])
        with Pool() as p:p.map(g,range(120))
