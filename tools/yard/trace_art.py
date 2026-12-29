#!/usr/bin/env python3
"""「你不在的时候」猫留下的痕迹。跟 art.py 同一套画法，全部贴在地上。
   python3 tools/yard/trace_art.py   画到 godot/art/traces/（原点 = 正中间）
paw 踩过草地的脚印（趾头朝上），dent 睡过、压过的草，dent_soft 压过的垫子，fur 一小撮毛，puddle 小水洼，kibble 掉出来的猫粮"""
import os,re
import art
from art import *
C=art.C;G='#a3b574';G2='#8fa363'
def paw():
    """没有线：草被踩低，颜色深一点"""
    s=''
    for x,y,a,b in((0,3.4,4.5,3.5),(-5.6,-1.2,1.9,2.2),(-2.1,-4.2,1.9,2.3),(2.1,-4.2,1.9,2.3),(5.6,-1.2,1.9,2.2)):s+=f'<polygon points="{f(ell(x,y,a,b,8))}" fill="{G}"/>'+soft(ell(x-.4,y-.7,a*.7,b*.5,8),G2,.5,.6)
    return s
def ring(rx,ry,seed_,c,h):
    """往外倒的短草"""
    r=np.random.default_rng(seed_);s=''
    for t in np.arange(0,2*np.pi,.33):
        t+=r.uniform(-.1,.1);x,y=rx*np.cos(t),ry*np.sin(t);q=h*r.uniform(.7,1.15)
        s+=stroke([(x,y),(x+q*.5*np.cos(t),y+q*.4*np.sin(t)-q*.3),(x+q*np.cos(t),y+q*.55*np.sin(t)-q*.35)],1.5,c)
    return s
def dent():
    s=soft(ell(0,0,40,15),'#bccb8d',.95,2.4)+soft(ell(-3,-4,33,9),'#a9bb78',.75,2.6)+soft(ell(5,5,25,5),'#d5deaa',.8,2)
    for a,b,q in((-20,-1,.55),(-4,3,.7),(13,-2,.6),(24,3,.45)):s+=stroke([(a-7*q,b),(a,b-2.4*q),(a+8*q,b-.4)],1.1,'#a3b574')
    return s+ring(39,14,5,G,7)
def dent_soft():
    """垫子、野餐垫上圆圆的印子：画成白的，颜色由 yard_traces.gd 照垫子染"""
    s=soft(ell(0,0,27,10.5),'#ffffff',.5,2.4)+soft(ell(-2,-3.4,21,5),'#ffffff',.4,1.8)
    for q in([(-27,-1),(-22,-7),(-9,-11),(6,-11.4)],[(27,0),(23,6),(12,10)],[(-19,7),(-10,10.4),(-1,11)]):s+=stroke(q,1.4,'#ffffff')
    return s
def fur():
    """一小撮掉下来的毛：软软一团，边上几根翘起来"""
    s=soft(ell(0,5,10,2.4),'#9fb070',.5,1.4)
    for q in([(-7,-2),(-11,-5),(-15,-5)],[(6,-3),(10,-7),(14,-7.6)],[(-1,-5),(1,-9),(5,-11)],[(8,2),(13,2.6),(16,.4)]):s+=line(smooth(q,False),2.4,False,True,'#cf9f78')
    s+=shape(tufted(ell(0,0,10.5,6),2.6,8,.95),'#fffaf0','#f0dac0',(-1.4,-2),1.2,1.2,.1)
    return s+stroke([(-6,1),(-3.6,-2),(0,-2),(1.4,.4),(-1,1.6)],.9,'#dcb492')+stroke([(3,2.4),(6,.6),(6.4,-2)],.9,'#dcb492')
def puddle():
    P=smooth([(-17,1),(-13,-4.6),(-3,-5.4),(6,-7),(16,-3.4),(18,2),(9,5.6),(-2,5),(-11,6.6)])
    s=soft(P*1.08,'#b4c488',.8,1.6)+shape(P,C['water'],C['water2'],(-2,-2.4),1.1,1.4,.2)
    return s+soft(ell(-5,-1.6,5,1.3),'#ffffff',.85,.5)+shape(ell(23,5,3,1.8,8),C['water'],C['water2'],(-.6,-.6),.9,.5,.05)
def kibble():
    s=''
    for x,y,r in((-9,1,3.4),(1,-2.4,3.2),(8,3,3.5)):s+=soft(ell(x+.6,y+2.4,r*1.1,1.6),'#9fb070',.6,.8)+shape(ell(x,y,r,r*.8,8),'#c98f5f','#a9744a',(-.8,-.9),1.1,.7,.08)+f'<circle cx={x-1} cy={y-1} r=.8 fill="#eac39a"/>'
    return s
art.S={k:(globals()[k],None,{'layer':'ground'}) for k in('paw','dent','dent_soft','fur','puddle','kibble')}
art.OUT=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../godot/art/traces')
class Draw:
    """代替 shot.js：不用浏览器，用 resvg 画（python3 -m pip install resvg-py）"""
    @staticmethod
    def run(cmd,**_):
        import resvg_py
        for id,w,h,k in json.load(open(cmd[2]+'/jobs.json')):
            t=open(f'{cmd[2]}/{id}.html').read();css=re.search('<style>(.*?)</style>',t)[1].replace('body{margin:0}','');flt=re.search('<filter.*?</filter>',t)[0];b=t[t.index('viewBox')-60:];b=b[b.index('<svg'):]
            b=re.sub(r'<[^>]+>',lambda m:re.sub(r'''([\w-]+)=("[^"]*"|[^\s">]+)''',lambda q:q[1]+'='+(q[2] if q[2][0]=='"' else '"'+q[2].rstrip('/')+'"'+('/' if q[2].endswith('/') else '')),m[0]),b+' '+flt)
            q=b.index('>')+1;end=b.rindex('</svg>');b='<svg xmlns="http://www.w3.org/2000/svg" '+b[4:q]+'<style>'+css+'</style><defs>'+b[end+6:]+'</defs>'+b[q:end]+'</svg>'
            open(f'{cmd[2]}/{id}.png','wb').write(bytes(resvg_py.svg_to_bytes(svg_string=b,zoom=1,width=int(w*k),height=int(h*k))))
if __name__=='__main__':
    sys.argv[1:]=sys.argv[1:] or list(art.S);art.subprocess=Draw;art.main()
