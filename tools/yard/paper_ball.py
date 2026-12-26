#!/usr/bin/env python3
"""纸球：Canva 画的（MAHe2WIANz8），这里去掉绿底、缩小、补上跟其他物品一样粗的线和影子。
   python3 tools/yard/paper_ball.py   → godot/art/items/paper_ball.png、paper_ball_s.png、kinds.json 那一格"""
import json,os
import numpy as np
from PIL import Image,ImageDraw,ImageFilter
D=os.path.dirname(os.path.abspath(__file__));O=D+'/../../godot/art/items/';PX=2.5
W=34*PX                                   # 宽 34 庭院点，约一只猫头的一半
im=Image.open(D+'/src/paper_ball.png').convert('RGB');a=np.asarray(im,float);bg=a[:40,:40].reshape(-1,3).mean(0)
# 绿底：蓝色比红色少很多；纸和线的红都比绿高
far=(np.abs(a-bg).sum(2)>26).astype(np.uint8)*255
m=Image.fromarray(far).filter(ImageFilter.MedianFilter(7));f=m.copy()
ImageDraw.floodfill(f,(0,0),128);m=f.point(lambda v:0 if v==128 else 255).filter(ImageFilter.MinFilter(5)).filter(ImageFilter.GaussianBlur(1.5))
b=m.point(lambda v:255 if v>60 else 0).getbbox();k=W/(b[2]-b[0]);S=4;P=12*S
sz=(round((b[2]-b[0])*k*S),round((b[3]-b[1])*k*S));c=np.asarray(im.crop(b).resize(sz,Image.LANCZOS),float);mk=m.crop(b).resize(sz,Image.LANCZOS)
c=np.clip(255-(255-c)*np.array([1.25,1.2,1.12]),0,255)         # 缩小后折痕会变淡，压深一点
c=np.clip((c-np.array([250,238,224]))*1.25+np.array([255,249,240]),0,255).astype(np.uint8)
full=(sz[0]+2*P,sz[1]+2*P);M=Image.new('L',full);M.paste(mk,(P,P));hard=M.point(lambda v:255 if v>127 else 0)
ink=Image.new('RGBA',full,'#c8936a');ink.putalpha(hard.filter(ImageFilter.MaxFilter(9)).filter(ImageFilter.GaussianBlur(1.5)))
col=Image.new('RGB',full,'#c8936a');col.paste(Image.fromarray(c),(P,P));top=col.convert('RGBA');top.putalpha(hard.filter(ImageFilter.MinFilter(7)).filter(ImageFilter.GaussianBlur(1.5)))
o=Image.alpha_composite(ink,top).resize((full[0]//S,full[1]//S),Image.LANCZOS);o.save(O+'paper_ball.png')
s=Image.new('L',(round(W*1.5),44));ImageDraw.Draw(s).ellipse((14,12,s.width-14,32),fill=190);s=s.filter(ImageFilter.GaussianBlur(5));g=Image.new('RGBA',s.size,'#c5cf95');g.putalpha(s);g.save(O+'paper_ball_s.png')
K=json.load(open(O+'kinds.json'));K['paper_ball']={'layer':'stand','block':[16,8],'at':[round(-o.width/2/PX,2),round((12-o.height+3)/PX,2)],'at_s':[round(-g.width/2/PX+1,2),round(-22/PX,2)]}
json.dump(K,open(O+'kinds.json','w'),ensure_ascii=False,indent=1);print(o.size)
