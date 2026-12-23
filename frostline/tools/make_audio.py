"""Synthesises every sound in the game (original, no samples)."""
import numpy as np,os,subprocess
from concurrent.futures import ThreadPoolExecutor
SR=44100;OUT=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','assets','audio')
R=np.random.default_rng(7);T=lambda d:np.arange(int(SR*d))/SR
def band(n,lo,hi,loop=True):
    f=np.fft.rfftfreq(n,1/SR);sp=np.fft.rfft(R.standard_normal(n));m=1/(1+(lo/np.maximum(f,1))**4)/(1+(f/hi)**4);x=np.fft.irfft(sp*m,n);return x/np.abs(x).max()
def per(n,k,seed=0): # periodic slow modulation, loops cleanly
    t=np.arange(n)/n;r=np.random.default_rng(seed);return sum(np.sin(2*np.pi*(i+1)*t+r.uniform(0,6.28))/(i+1) for i in range(k))/2
def env(t,a,d): return np.minimum(1,t/a)*np.exp(-np.maximum(0,t-a)/d)
def save(name,x,g=.9,fade=False):
    x=x/np.abs(x).max()*g
    if fade: k=int(.02*SR);x[-k:]*=np.linspace(1,0,k)
    p=subprocess.Popen(['ffmpeg','-y','-loglevel','error','-f','s16le','-ar',str(SR),'-ac','1','-i','-','-c:a','libvorbis','-q:a','3',f'{OUT}/{name}.ogg'],stdin=subprocess.PIPE);p.communicate((x*32767).astype('<i2').tobytes())
n=SR*8
save('amb_wind',band(n,120,700)*(.6+.35*per(n,5,1)))
save('amb_storm',band(n,200,1800)*(.7+.3*per(n,8,2))+.5*band(n,40,160))
def chirps():
    x=.25*band(n,400,3000)*(.6+.3*per(n,4,3));r=np.random.default_rng(3)
    for _ in range(26):
        s=int(r.uniform(0,7.4)*SR);t=T(.16);f=r.uniform(1800,4200);x[s:s+len(t)]+=.35*np.sin(2*np.pi*(f*t+r.uniform(-3000,3000)*t*t))*env(t,.01,.05)
    return x
save('amb_forest',chirps(),.7)
def city():
    x=band(n,50,420)*(.7+.2*per(n,4,4));r=np.random.default_rng(5)
    for f,s,d in((392,1.2,.35),(440,3.6,.2),(349,3.9,.5),(415,6.1,.25)):
        t=T(d);x[int(s*SR):int(s*SR)+len(t)]+=.16*np.sign(np.sin(2*np.pi*f*t))*env(t,.02,d)
    return x
save('amb_city',city(),.8)
save('amb_ocean',band(n,80,1400)*(.55+.45*np.sin(2*np.pi*2*np.arange(n)/n))+.2*band(n,1500,6000)*(.5+.5*np.sin(2*np.pi*2*np.arange(n)/n-.8)))
t=np.arange(n)/SR
save('amb_alien',sum(np.sin(2*np.pi*round(f*8)/8*t+2*np.sin(2*np.pi*k/8*t))/(i+2) for i,(f,k) in enumerate(((55,1),(82.5,2),(110.5,1),(233,3),(349,2))))+.15*band(n,900,4000)*per(n,6,8))
save('amb_ember',band(n,30,220)*(.8+.3*per(n,6,9))+.3*band(n,1500,5000)*(per(n,40,10)>.75))
m=SR*2;t2=np.arange(m)/SR
save('hover',sum(np.sin(2*np.pi*f*t2+.6*np.sin(2*np.pi*6*t2))/(i+1) for i,f in enumerate((70,140,211,282,420)))+.25*band(m,300,1500))
def roar(f0,d,rough,seed):
    t=T(d);r=np.random.default_rng(seed);k=t/d;f=f0*(1+.55*np.sin(np.pi*np.minimum(1,k*1.35)))*(1+.03*np.interp(t,np.linspace(0,d,60),r.standard_normal(60)))
    ph=2*np.pi*np.cumsum(f)/SR;v=sum(np.sin(ph*h+.8*np.sin(ph*.5))*a for h,a in((.5,.8),(1,1),(2,.7),(3,.55),(4,.35),(5,.3),(7,.2)))
    v*=1-rough*.5*(1+np.sin(2*np.pi*31*t+2*np.sin(2*np.pi*7*t)));v+=.9*band(len(t),180,1500)*rough
    v=np.tanh(v*1.6)*np.minimum(1,t/.12)*np.minimum(1,(d-t)/(d*.45))
    e=int(.21*SR);w=np.concatenate([v,np.zeros(e*3)])
    for q in(1,2,3): w[e*q:e*q+len(v)]+=v*.28**q
    return w
save('roar_dragon',roar(78,2.4,.8,1));save('roar_beast',roar(48,2.8,.6,2));save('roar_predator',roar(135,1.2,.9,3));save('roar_worm',roar(38,2.6,1,4))
def whale():
    t=T(3.4);f=np.interp(t,[0,.7,1.5,2.3,3.4],[160,330,210,420,130]);ph=2*np.pi*np.cumsum(f)/SR;x=(np.sin(ph)+.4*np.sin(2*ph)+.2*np.sin(3*ph))*np.sin(np.pi*t/3.4);w=np.concatenate([x,np.zeros(SR)])
    for q in(1,2,3):
        o=int(.3*SR*q);w[o:o+len(x)]+=x*.35**q
    return w
save('song_whale',whale())
def alien():
    t=T(2.2);return sum(np.sin(2*np.pi*f*t+5*np.sin(2*np.pi*(3+i)*t)*np.exp(-t))*np.exp(-t*(1+i*.4)) for i,f in enumerate((311,466,622,933)))
save('call_alien',alien(),.7,True)
t=T(.5);save('wing',band(len(t),50,500)*np.sin(np.pi*t/.5)**2)
t=T(1.6);save('fire',(band(len(t),120,2600)+.6*band(len(t),40,200))*np.minimum(1,t/.1)*np.minimum(1,(1.6-t)/.5))
t=T(2.6);save('collapse',(band(len(t),30,300)+.6*band(len(t),300,2500)*(np.interp(t,np.linspace(0,2.6,90),R.uniform(0,1,90))**2))*env(t,.05,.9))
t=T(1.3);save('explosion',np.tanh(3*(band(len(t),25,600)*np.exp(-t*3)+np.sin(2*np.pi*(60*t-14*t*t))*np.exp(-t*4))))
t=T(1.8);save('splash',band(len(t),300,5000)*env(t,.06,.45)+.5*band(len(t),50,300)*env(t,.03,.3))
t=T(.9);save('crash',np.tanh(3*band(len(t),80,3500)*np.exp(-t*6))+np.sin(2*np.pi*(180*t-80*t*t))*np.exp(-t*5))
t=T(.3);save('hit',band(len(t),80,1200)*np.exp(-t*14)+np.sin(2*np.pi*110*t)*np.exp(-t*16))
t=T(.35);save('jump',np.sin(2*np.pi*(240*t+700*t*t))*np.exp(-t*7)+.5*band(len(t),500,3000)*np.exp(-t*10),.6)
t=T(.25);save('land',band(len(t),60,700)*np.exp(-t*18),.7)
t=T(.7);save('boost',(band(len(t),300,4000)*np.minimum(1,t/.15)+.6*np.sin(2*np.pi*(120*t+260*t*t)))*np.exp(-t*3))
t=T(.28);save('shard',(np.sin(2*np.pi*1318*t)+.6*np.sin(2*np.pi*1976*t)+.3*np.sin(2*np.pi*2637*t))*np.exp(-t*16),.5)
t=T(1.);save('grind',(band(SR,1800,7000)+.4*np.sin(2*np.pi*880*np.arange(SR)/SR)*per(SR,12,5)),.5)
t=T(.08);save('click',np.sin(2*np.pi*900*t)*np.exp(-t*60),.5)
t=T(.9);x=np.zeros(len(t))
for i,f in enumerate((523,659,784,1047)):
    o=int(i*.09*SR);u=t[:len(t)-o];x[o:]+=(np.sin(2*np.pi*f*u)+.3*np.sin(4*np.pi*f*u))*np.exp(-u*6)
save('unlock',x,.6);t=T(1.);save('warn',np.sign(np.sin(2*np.pi*330*t))*(np.sin(2*np.pi*4*t)>0)*.4*np.exp(-t)+np.sin(2*np.pi*165*t)*np.exp(-t*2),.5)
t=T(3);save('train',np.tanh(band(len(t),50,900)*(1+.6*np.sign(np.sin(2*np.pi*5*t))))*np.sin(np.pi*t/3)+.3*sum(np.sin(2*np.pi*f*t) for f in(311,370,466))*np.exp(-((t-.6)/.4)**2))
# music: two sample-locked 16 s layers (120 bpm, D minor), cross-faded by gameplay intensity
N=SR*16;chords=[(146.8,174.6,220),(116.5,146.8,174.6),(174.6,220,261.6),(130.8,164.8,196)]
calm=np.zeros(N);hot=np.zeros(N)
def add(b,s,x):
    i=(int(s*SR)+np.arange(len(x)))%N;np.add.at(b,i,x)
saw=lambda f,t,k:sum(np.sin(2*np.pi*f*h*t)/h for h in range(1,k))
for c,ch in enumerate(chords):
    t=T(4.6);e=np.minimum(1,t/.9)*np.minimum(1,(4.6-t)/.9)
    for f in ch:
        for d in(.997,1.003): add(calm,c*4,saw(f*d,t,6)*e*.09)
    t=T(3.9);add(calm,c*4,np.sin(2*np.pi*ch[0]/2*t)*np.minimum(1,t/.05)*np.exp(-t*.5)*.35)
    for i in range(16):
        t=T(.5);f=ch[[0,1,2,1][i%4]]*(4 if i%8>3 else 2);add(calm,c*4+i*.25,np.sin(2*np.pi*f*t+1.2*np.sin(4*np.pi*f*t)*np.exp(-t*9))*np.exp(-t*7)*.12)
    for i in range(32):
        t=T(.13);add(hot,c*4+i*.125,np.tanh(2*saw(ch[0]/2*(1 if i%8<6 else 1.5),t,14))*np.exp(-t*13)*.42)
    for i in range(8):
        t=T(.35);add(hot,c*4+i*.5,np.sin(2*np.pi*(46*t-22*np.exp(-t*28)/6))*np.exp(-t*9)*1.1)
        t=T(.07);add(hot,c*4+i*.5+.25,band(len(t),5000,14000)*np.exp(-t*50)*.3)
        if i%2: t=T(.25);add(hot,c*4+i*.5,(band(len(t),700,6000)*.6+.5*np.sin(2*np.pi*190*t))*np.exp(-t*17)*.7)
    for i,q in enumerate((2,1,0,2)):
        t=T(1.1);add(hot,c*4+i,saw(ch[q]*2,t,9)*np.minimum(1,t/.03)*np.exp(-t*2.2)*.2)
save('music_calm',np.tanh(calm),.8);save('music_hot',np.tanh(hot*.9),.85)
