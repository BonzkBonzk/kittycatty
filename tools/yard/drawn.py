#!/usr/bin/env python3
"""OpenAI 画的图放进游戏（2027-01-02 起）。原图和提示词在仓库的 art-auto 分支（out/、prompts/）。
   python3 tools/yard/drawn.py <art-auto 的资料夹> [名字…]
SWAP：换掉旧图，画布大小、位置跟旧图一样。POT：小店的盆栽，花盆跟多肉那盆一样宽，原点 = 脚底线正中间，影子借多肉的。
挡路只算盆底中间一小块：小店全买、到处乱搬的时候，猫才绕得过去（check_yard 的 YARD_MOVED）。"""
import json,os,sys
import numpy as np
from PIL import Image
ROOT=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../godot/art/');PX=2.5
## 旧图 → [新图, 怎么放]；fill = 拉到一样大（差不到两成才可以），foot = 照高度缩，脚底对齐
SWAP={'traces/puddle.png':['fix-1/puddle','fill'],'traces/kibble.png':['fix-1/kibble','fill','gather'],
 'yard/reeds.png':['fix-1/reeds','foot'],'statue/wing.webp':['fix-1/wing','fill'],'statue/bug.webp':['fix-1/bug','fit']}
LOW={'coconut':110}  # 雾比较浓的，从多少开始才算
POT={'fern':['plants-1/fern',1.0],'crab_cactus':['plants-1/crab_cactus',1.0],'spider_plant':['plants-1/spider_plant',1.25],'bamboo':['plants-1/bamboo',1.0],'violet':['plants-1/violet',1.0],'gerbera':['plants-1/gerbera',1.0],'air_plant':['plants-1/air_plant',1.0],'fittonia':['plants-1/fittonia',1.0],'calathea':['plants-1/calathea',1.0],'peperomia':['plants-1/peperomia',1.0],'cornflower':['plants-1/cornflower',1.0],'strawberry':['plants-1/strawberry',1.0],
 'snapdragon':['plants-2/snapdragon',1.0],'zinnia':['plants-2/zinnia',1.0],'moth_orchid':['plants-2/moth_orchid',1.0],'camellia':['plants-2/camellia',1.0],'hibiscus':['plants-2/hibiscus',1.0],'areca':['plants-2/areca',1.15],'banana':['plants-2/banana',1.15],'coconut':['plants-2/coconut',1.15]}  # 名字（跟 grow_table.gd 一样）→ [新图, 盆多宽]
def clean(p):
    """透明的地方有一层很淡的雾，先清掉再裁边"""
    a=np.array(Image.open(p).convert('RGBA'));al=np.clip((a[...,3].astype(float)-LOW.get(os.path.basename(p)[:-4],24))/(245-LOW.get(os.path.basename(p)[:-4],24)),0,1)*255;a[...,3]=al.round();a[a[...,3]==0]=0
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
    """盆底：最下面那几行有多宽、中间在哪里"""
    a=np.array(i)[...,3]>128;y=int(i.height*.975)-1;x=np.flatnonzero(a[y]);return x[0],x[-1]
def pot(name,src,wide=1.0):
    kf=ROOT+'items/kinds.json';kinds=json.load(open(kf));s=clean(ROOT+'items/succulent.png');a,b=foot(s);i=clean(src);c,d=foot(i);k=(b-a)/(d-c)*wide
    i=size(i,i.width*k,i.height*k);mid=(c+d)/2*k;n=Image.new('RGBA',(i.width+4,i.height+4));n.alpha_composite(i,(2,2));n.save(ROOT+f'items/{name}.png')
    sh=Image.open(ROOT+'items/succulent_s.png');sh.save(ROOT+f'items/{name}_s.png');old=kinds['succulent']
    bottom=old['at'][1]+Image.open(ROOT+'items/succulent.png').height/PX
    kinds[name]={'layer':'stand','block':[14,6],'at':[round(-(mid+2)/PX,2),round(bottom-n.height/PX,2)],'at_s':old['at_s']}
    json.dump(kinds,open(kf,'w'),ensure_ascii=False,indent=1);print(name,n.size,kinds[name]['at'])
if __name__=='__main__':
    src,*only=sys.argv[1:]
    for o,(p,*how) in SWAP.items():
        if not only or os.path.basename(o)[:-4] in only or os.path.basename(o)[:-5] in only:swap(o,f'{src}/out/{p}.png',*how)
    for n,(p,w) in POT.items():
        if not only or n in only:pot(n,f'{src}/out/{p}.png',w)
