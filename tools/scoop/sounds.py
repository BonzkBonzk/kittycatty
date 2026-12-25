"""铲屎的声音，全部用程式合成（没有用别人的录音）：python3 tools/scoop/sounds.py -> godot/art/scoop/snd/*.wav"""
import numpy as np,wave,os
SR=32000;O=os.path.join(os.path.dirname(__file__),'../../godot/art/scoop/snd');os.makedirs(O,exist_ok=True);R=np.random.default_rng(3)
def T(s):return np.arange(int(SR*s))/SR
def band(x,lo,hi):
    F=np.fft.rfft(x);f=np.fft.rfftfreq(len(x),1/SR);return np.fft.irfft(F*np.exp(-(np.maximum(0,lo-f)/(lo*.35+1))**2-(np.maximum(0,f-hi)/(hi*.35))**2),len(x))
def out(n,x,peak):
    x=x/abs(x).max()*peak;e=int(SR*.004);x[:e]*=np.linspace(0,1,e);x[-e:]*=np.linspace(1,0,e)
    w=wave.open(f'{O}/{n}.wav','wb');w.setnchannels(1);w.setsampwidth(2);w.setframerate(SR);w.writeframes((x*32767).astype('<i2').tobytes());w.close()
def tone(t,f,d,h=(1,.25,.08)):return sum(a*np.sin(2*np.pi*f*(i+1)*t) for i,a in enumerate(h))*np.exp(-t/d)
def grains(s,k,lo,hi,env):
    x=np.zeros(int(SR*s))
    for i in range(k):
        L=R.integers(20,90);p=int(R.uniform(0,1)*(len(x)-L));x[p:p+L]+=R.normal(size=L)*np.hanning(L)*R.uniform(.3,1)*env(p/len(x))
    return band(x,lo,hi)
arch=lambda u:np.sin(np.pi*u)**.7
for i in range(3):out(f'dig{i}',grains(.24+.04*i,420,1500+300*i,6500,arch)+.35*band(R.normal(size=int(SR*(.24+.04*i))),900,3500)*np.sin(np.pi*np.linspace(0,1,int(SR*(.24+.04*i))))**2*.1,.34)
t=T(.16);out('pop',np.sin(2*np.pi*(260*t+1500*t*t))*np.exp(-t/.045)*np.minimum(1,t/.004),.5)
t=T(.26);n=R.normal(size=len(t));out('whoosh',band(n,500,2200)*np.sin(np.pi*t/.26)**2,.26)
t=T(.3);out('plop',np.sin(2*np.pi*(170*t-150*t*t))*np.exp(-t/.06)+.35*band(R.normal(size=len(t)),200,900)*np.exp(-t/.03)*.6+.3*tone(t,820,.05),.62)
t=T(.42);c=tone(t,1318.5,.1);k=int(.07*SR);c[k:]+=1.1*tone(t[:-k],1975.5,.14);out('coin',c,.3)
t=T(1.1);c=np.zeros(len(t))
for i,f in enumerate((784,988,1175,1568)):k=int(i*.09*SR);c[k:]+=tone(t[:len(t)-k],f,.28)
out('find',c,.34)
t=T(1.5);c=np.zeros(len(t))
for i,f in enumerate((523,659,784,1047,1319)):k=int(i*.1*SR);c[k:]+=tone(t[:len(t)-k],f,.4,(1,.18,.05))
out('done',c,.36)
for i in range(3):
    x=np.zeros(int(SR*.4))
    for j in range(9):
        d=T(.06);f=R.uniform(900,2400);p=int(R.uniform(0,.33)*SR);x[p:p+len(d)]+=np.sin(2*np.pi*(f*d+9000*d*d))*np.exp(-d/.012)*R.uniform(.3,1)
    out(f'water{i}',x+.25*band(R.normal(size=len(x)),1800,6000)*np.hanning(len(x))*.5,.24)
t=T(.07);out('tap',tone(t,620,.02),.3)
out('sprinkle',grains(.9,1700,2500,8000,arch),.26)

# 喵：声带（很多泛音，音高先升再降）+ 嘴巴开合（共鸣从 m 的闷，到 i、a，再收成 o）
def meow(n,s,f0,peak,open_=1.):
    t=T(s);u=t/s;j=1+.006*np.interp(u,np.linspace(0,1,24),R.normal(size=24))+.010*np.sin(2*np.pi*6.5*t)*np.clip(u*2-.6,0,1)
    f=np.interp(u,np.linspace(0,1,len(f0)),f0);f=band(np.r_[np.full(4000,f[0]),f,np.full(4000,f[-1])],0,14)[4000:4000+len(t)]*j
    ph=2*np.pi*np.cumsum(f)/SR;k=(0,.1,.28,.5,.75,1)
    F=[(np.interp(u,k,v),w) for v,w in (((420,560,900*open_,1350*open_,950,620),170),((1300,2500,2700,2150,1500,1050),260),((3400,3700,3800,3600,3300,3000),420))]
    x=np.zeros(len(t))
    for h in range(1,14):
        g=.05
        for (c,w),a in zip(F,(1,.55,.2)):g=g+a*np.exp(-((h*f-c)/w)**2)
        x+=g*np.sin(ph*h+h*.7)/h**.95*(h*f<SR*.45)
    x+=.012*band(R.normal(size=len(t)),1500,4500)*np.interp(u,k,(0,.3,1,1,.8,.4))
    x/=np.sqrt(np.convolve(x*x,np.hanning(1800)/900,"same"))+.05*x.std()          # 先拉平，音量只由下面的开合决定
    out(n,x*np.interp(u,(0,.06,.16,.55,.8,1),(0,.35,1,.9,.45,0)),peak)
meow('meow0',.68,(520,690,800,770,640,500),.42)
meow('meow1',.42,(640,820,930,900,780),.38,.9)
meow('meow2',.60,(560,700,790,740,600),.40)
