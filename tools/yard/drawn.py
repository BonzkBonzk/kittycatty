#!/usr/bin/env python3
"""OpenAI 画的图放进游戏（2027-01-02 起）。原图和提示词在仓库的 art-auto 分支（out/、prompts/）。
   python3 tools/yard/drawn.py <art-auto 的资料夹> [名字…]
SWAP：换掉旧图，画布大小、位置跟旧图一样。POT：小店的盆栽，照高度缩，原点 = 脚底线正中间，影子借多肉的。
挡路只算盆底中间一小块：小店全买、到处乱搬的时候，猫才绕得过去（check_yard 的 YARD_MOVED）。"""
import json,os,sys
import numpy as np
from PIL import Image
ROOT=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../godot/art/');PX=2.5
## 旧图 → [新图, 怎么放]；fill = 拉到一样大（差不到两成才可以），foot = 照高度缩，脚底对齐
SWAP={'traces/puddle.png':['fix-1/puddle','fill'],'traces/kibble.png':['fix-1/kibble','fill','gather'],
 'yard/reeds.png':['fix-1/reeds','foot'],'statue/wing.webp':['fix-1/wing','fill'],'statue/bug.webp':['fix-1/bug','fit']}
POT={'violet':['matte/violet',165], 'bamboo':['matte/bamboo',250], 'gerbera':['matte/gerbera-v2',225], 'fern':['matte/fern',175],
 'crab_cactus':['matte/crab_cactus',150], 'spider_plant':['matte/spider_plant',150], 'air_plant':['matte/air_plant',185], 'fittonia':['matte/fittonia',165],
 'calathea':['matte/calathea',205], 'peperomia':['matte/peperomia',175], 'cornflower':['matte/cornflower',225], 'strawberry':['matte/strawberry',205],
 'snapdragon':['matte/snapdragon',225], 'zinnia':['matte/zinnia',195], 'moth_orchid':['matte/moth_orchid',235], 'camellia':['matte/camellia',195],
 'hibiscus':['matte/hibiscus',215], 'areca':['matte/areca',370], 'banana':['matte/banana',370], 'coconut':['matte/coconut',350]}  # 名字（跟 grow_table.gd 一样）→ [新图, 多高（像素）]
GREY={'cornflower':.66,'air_plant':.6,'moth_orchid':.735,'banana':.785}  # 灰绿色的盆 → 盆从图的多高开始
TINT={'fern':(1.06,1.04,.82)}  # 颜色调一点：蕨类太蓝
def clean(p):
    """透明的地方有一层很淡的雾，先清掉再裁边"""
    a=np.array(Image.open(p).convert('RGBA'));al=np.clip((a[...,3].astype(float)-24)/(245-24),0,1)*255;a[...,3]=al.round();a[a[...,3]==0]=0
    i=Image.fromarray(a);return i.crop(i.getchannel('A').point(lambda v:255 if v>40 else 0).getbbox())
def size(i,w,h):return i.resize((max(1,round(w)),max(1,round(h))),Image.LANCZOS)
def gather(i):
    """三颗猫粮靠近一点，每一颗才够大"""
    a=np.array(i)[...,3]>40;c=np.flatnonzero(np.diff(np.r_[0,a.any(0),0]));p=[i.crop((x,0,y,i.height)) for x,y in zip(c[::2],c[1::2]) if y-x>20];p=[q.crop(q.getbbox()) for q in p]
    assert len(p)==3;l,m,r=p;w=l.width;n=Image.new('RGBA',(int(w*3.05),int(w*1.6)))
    for q,x,y in((l,0,.55),(m,(n.width-m.width)//2,0),(r,n.width-r.width,.9)):n.alpha_composite(q,(int(x),int(w*y)))
    return n.crop(n.getbbox())
def swap(old,src,how,*then):
    o=Image.open(ROOT+old).convert('RGBA');b=o.getchannel('A').point(lambda v:255 if v>20 else 0).getbbox();w,h=b[2]-b[0],b[3]-b[1];i=clean(src)
    for t in then:i=globals()[t](i)
    if how=='fill':
        q=(w/h)/(i.width/i.height);assert .7<q<1.43,(old,q);i=size(i,w,h);at=b[:2]
    else:
        k=h/i.height if how=='foot' else min(w/i.width,h/i.height);i=size(i,i.width*k,i.height*k);at=(round((b[0]+b[2]-i.width)/2),b[3]-i.height if how=='foot' else round((b[1]+b[3]-i.height)/2))
    n=Image.new('RGBA',o.size);n.alpha_composite(i,(max(0,at[0]),max(0,at[1])),(max(0,-at[0]),max(0,-at[1])))
    n.save(ROOT+old,**({'quality':92,'method':6} if old.endswith('webp') else {}));print(old,o.size,how)
def foot(i):
    """盆底：最下面一小段从哪里到哪里"""
    a=np.array(i)[...,3]>128;x=np.flatnonzero(a[int(i.height*.93):int(i.height*.985)].any(0));return x[0],x[-1]
def pot(name,src,high):
    kf=ROOT+'items/kinds.json';kinds=json.load(open(kf));old=kinds['succulent'];i=clean(src)
    if name in TINT:
        a=np.array(i).astype(float);q=a[...,2]>a[...,0]*.97;a[q,:3]=np.clip(a[q,:3]*TINT[name],0,255);i=Image.fromarray(a.round().astype('uint8'))   # 只动叶子
    if name in GREY:                                 # 灰绿色的盆在庭院里有点暗：调亮、调暖，只动盆
        a=np.array(i).astype(float);q=np.clip((a[...,1]-a[...,0]+8)/10,0,1)*.38;q[:int(i.height*GREY[name])]=0;q=q[...,None]   # 线是棕色（红多），不会动到
        a[...,:3]=a[...,:3]*(1-q)+np.array([222,222,196])*q;i=Image.fromarray(a.round().astype('uint8'))
    i=size(i,i.width*high/i.height,high);c,d=foot(i);mid=(c+d)/2;n=Image.new('RGBA',(i.width+4,i.height+4));n.alpha_composite(i,(2,2));n.save(ROOT+f'items/{name}.png')
    a,b=foot(clean(ROOT+'items/succulent.png'));r=min(1.5,max(.8,(d-c)/(b-a)));sh=Image.open(ROOT+'items/succulent_s.png');size(sh,sh.width*r,sh.height*(r+1)/2).save(ROOT+f'items/{name}_s.png')
    bottom=old['at'][1]+Image.open(ROOT+'items/succulent.png').height/PX
    kinds[name]={'layer':'stand','block':[14,6],'at':[round(float(-(mid+2)/PX),2),round(bottom-n.height/PX,2)],'at_s':[round(old['at_s'][0]*r,2),round(old['at_s'][1]*(r+1)/2,2)]}
    json.dump(kinds,open(kf,'w'),ensure_ascii=False,indent=1);print(name,n.size,'foot',d-c,round(r,2))
if __name__=='__main__':
    src,*only=sys.argv[1:]
    for o,(p,*how) in SWAP.items():
        if not only or os.path.basename(o)[:-4] in only or os.path.basename(o)[:-5] in only:swap(o,f'{src}/out/{p}.png',*how)
    for n,(p,w) in POT.items():
        if not only or n in only:pot(n,f'{src}/out/{p}.png',w)
