import numpy as np
from PIL import Image
from scipy.ndimage import map_coordinates,gaussian_filter
rng=np.random.default_rng(11)
W,H=4096,1024   # covers 180 degrees x depth ; tiles in x
def pn(fx,fy,seed):
    r=np.random.default_rng(seed); g=r.random((fy+2,fx))*2*np.pi; X=np.arange(W)*fx/W; Y=np.arange(H)*fy/H
    xi=X.astype(int); yi=Y.astype(int); xf=(X-xi)[None]; yf=(Y-yi)[:,None]; s=lambda t:t*t*t*(t*(t*6-15)+10)
    def d(ix,iy,dx,dy): a=g[np.ix_(yi+iy,(xi+ix)%fx)]; return np.cos(a)*dx+np.sin(a)*dy
    u=s(xf);v=s(yf)
    return (1-v)*((1-u)*d(0,0,xf,yf)+u*d(1,0,xf-1,yf))+v*((1-u)*d(0,1,xf,yf-1)+u*d(1,1,xf-1,yf-1))
def ridged(fx,fy,oct,seed,warp=0.):
    h=np.zeros((H,W));w=1.;a=1.;n=0
    for o in range(oct):
        r=1-abs(pn(fx<<o,fy<<o,seed+o))*1.9; r=np.clip(r,0,1)**2*w; h+=r*a; n+=a; w=np.clip(r*1.9,0,1); a*=.5
    return h/n
def erode(h,it,talus,k=.22):
    for _ in range(it):
        for ax,sh in ((1,1),(1,-1),(0,1),(0,-1)):
            q=np.roll(h,sh,ax); d=h-q
            if ax==0: d[0 if sh==1 else -1]=0
            m=np.where(d>talus,(d-talus)*k,0); h=h-m+np.roll(m,-sh,ax)*(1 if ax==1 else 1)
    return h
def flow(h,n=9):
    """cheap drainage: carve where water collects"""
    lap=sum(gaussian_filter(h,s,mode=('nearest','wrap'))-h for s in (2,5,12)); return h-np.clip(lap,0,None)*.35
def save(name,h,cell):
    gx=(np.roll(h,-1,1)-np.roll(h,1,1))/(2*cell); gy=np.gradient(h,cell,axis=0); n=np.dstack([-gx,-gy,np.ones_like(h)]); n/=np.linalg.norm(n,axis=2,keepdims=True)
    cav=np.clip((gaussian_filter(h,14,mode=('nearest','wrap'))-h)/ (cell*14),-1,1)
    out=np.dstack([n[...,0]*.5+.5,n[...,1]*.5+.5,.5-cav*.5]); Image.fromarray((out*255).clip(0,255).astype(np.uint8)).resize((4096,512),Image.LANCZOS).save(f'out/far_{name}_n.jpg',quality=91)
    q=h[::H//32][:32]; q=np.vstack([q,h[-1:]]); q=q[:,::W//256]; (q*1.).astype('<f4').tofile(f'out/far_{name}.bin'); print(name,h.min().round(),h.max().round(),n[...,2].mean().round(2))
cell=1000*np.pi/W   # about 0.77 m per texel at 1000 m
d=np.linspace(0,1,H)[:,None]
env=np.clip(d*2.1,0,1)**1.5*np.clip((1.12-d)*5,0,1)
big=ridged(7,2,8,3); mid=ridged(16,4,6,40)
a=(big**1.15*.78+mid*.22)*env*560+env*30; a=flow(erode(a,26,cell*.95)); save('alps',a,cell)
b=ridged(11,3,7,80)*.6+ridged(26,7,5,95)*.4; b=(gaussian_filter(b,3,mode=('nearest','wrap')))*env*170+env*12; save('hills',erode(b,14,cell*.6),cell)
m=gaussian_filter(ridged(9,3,3,120),10,mode=('nearest','wrap')); m=(m-m.min())/(m.max()-m.min()); det=ridged(48,12,5,140)
lev=m+det*.10-.03; t=np.zeros_like(m)
for lo,hi,ht in ((.36,.40,60),(.40,.52,14),(.52,.55,55),(.60,.64,45)): x=np.clip((lev-lo)/(hi-lo),0,1); t+=x*x*(3-2*x)*ht
strata=np.sin(t*.55)*1.8; m=(t+strata*(t>4)+det*9)*np.clip(d*2.6,0,1); save('mesa',m,cell)
# tileable water normals from a random wave spectrum
N=512; k=np.fft.fftfreq(N,1/N); kx,ky=np.meshgrid(k,k); K=np.hypot(kx,ky)+1e-9; P=K**-2.1*np.exp(-(3.2/K)**2)*np.exp(-(K/110)**2)*(.25+np.abs(kx*.8+ky*.6)/K)
z=np.real(np.fft.ifft2(P*(rng.normal(size=(N,N))+1j*rng.normal(size=(N,N))))); z/=z.std(); gx=(np.roll(z,-1,1)-np.roll(z,1,1)); gy=(np.roll(z,-1,0)-np.roll(z,1,0)); s=np.std(gx)*3.2
Image.fromarray(np.dstack([gx/s*.5+.5,gy/s*.5+.5,np.clip(z*.17+.5,0,1)]).clip(0,1).__mul__(255).astype(np.uint8)).save('out/water_n.png')
