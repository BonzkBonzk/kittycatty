# 手套皮肤：python3 tools/art/glove.py <名字> <Canva 图，跟玩家的手原图同构图> [plain]   在仓库根目录跑，要 numpy pillow scipy
# 出 godot/art/glove/<名字>/ 的 hand、thumb、back，大小、位置、轮廓跟 godot/art/hand/ 一样，直接换得上。
# 轮廓线、透明度、毛衣袖都用原来那只手的，只有线里面的颜色换成新图，所以换皮肤手不会变形、不会跳。
# plain：手背要把掌心的花（肉垫）盖成素色；不写就跟手心一样
import sys,os
import numpy as np
from PIL import Image,ImageDraw,ImageFilter
from scipy import ndimage as N
name,src=sys.argv[1:3]; plain='plain' in sys.argv[3:]
B='godot/art/hand/'; O=f'godot/art/glove/{name}/'; os.makedirs(O,exist_ok=True)
rd=lambda p:np.asarray(Image.open(p).convert('RGBA')).astype(np.float32)
hand,thumb=rd(B+'hand.png'),rd(B+'thumb.png'); H,W=hand.shape[:2]
new=Image.open(src).convert('RGB').resize((2048,2048),Image.LANCZOS).crop((120,310,1060,2040)).resize((W,H),Image.BOX)
new=np.asarray(new).astype(np.float32)
LINE=np.array([204,152,112],np.float32); SKIN=np.array([254,232,214],np.float32)
def linew(rgb): return np.clip(((SKIN-rgb)@(SKIN-LINE))/((SKIN-LINE)@(SKIN-LINE)),0,1)       # 0 = 皮肤，1 = 线

a=hand[...,3]; ins=N.distance_transform_edt(np.pad(a>128,1))[1:-1,1:-1]
# 外圈的线：离边 EDGE 点以内看原来的手有多像线；里面整片用新图，靠边那圈（新图自己的线）用里面的颜色补
EDGE=9; w=linew(hand[...,:3])*np.clip((EDGE+2-ins)/3,0,1)
ys,xs=np.mgrid[:H,:W]
core=ins>EDGE+1
idx=N.distance_transform_edt(~core,return_distances=False,return_indices=True); fill=new[idx[0],idx[1]]
soft=np.clip((ins-EDGE)/3,0,1)[...,None]; paint=new*soft+fill*(1-soft)
glove=paint*(1-w[...,None])+hand[...,:3]*w[...,None]
# 毛衣袖用原来的：袖口那条边往下一小段慢慢换回去
top=np.interp(xs,[(v-120)/2 for v in (560,600,760,915,960)],[(v-310)/2 for v in (1240,1252,1310,1372,1380)])
s=np.clip((ys-top-4)/14,0,1)[...,None]
out=glove*(1-s)+hand[...,:3]*s
save=lambda n,rgb,al:Image.fromarray(np.dstack([rgb,al]).clip(0,255).round().astype(np.uint8)).save(O+n+'.png')
save('hand',out,a)

# 大拇指：同一张，加上原来补的那条内侧线
TH=thumb.shape[0]; ho,hs=out[:TH],hand[:TH]
ta=thumb[...,3]; d=np.clip(linew(thumb[...,:3])-linew(hs[...,:3]),0,1)
ti=N.distance_transform_edt(np.pad(ta>128,((1,1),(1,1))))[1:-1,1:-1]; d=np.where(ti<14,linew(thumb[...,:3]),d)*np.clip((14-ti)/4,0,1); d[388:]*=np.clip((392-ys[388:TH])/4,0,1)
d=np.maximum(d,np.where(ta>0,0,1))
save('thumb',ho*(1-d[...,None])+LINE*d[...,None]*1.0,ta)

# 手背
if plain:
    m=Image.new('L',(W,H),0); ImageDraw.Draw(m).polygon([(190,175),(245,30),(445,30),(445,470),(400,500),(250,455),(170,330)],fill=255)
    m=np.asarray(m).astype(np.float32)/255
    lum=out.sum(2); red=out[...,0]-out[...,1]; ok=(m>0)&core
    base=np.median(out[ok],0); pad=ok&(red>np.median(red[ok])+9)
    pad=N.gaussian_filter(N.binary_dilation(pad,iterations=6).astype(np.float32),2)*m
    keep=ok&(pad<.02); g=lambda x:N.gaussian_filter(x.astype(np.float32),26)
    f=np.dstack([g(out[...,i]*keep)/(g(keep)+1e-4) for i in range(3)])
    save('back',out*(1-pad[...,None])+f*pad[...,None],a)
else: save('back',out,a)          # 布手套手心手背一样花，掌心的线在花纹里几乎看不见
