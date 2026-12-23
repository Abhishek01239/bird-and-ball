# Tileable creature skin maps (normal xy, cavity in b) and a soft spray sprite, all computed here.
import numpy as np
from PIL import Image
N=1024
def nrm(h,k):
    gx=(np.roll(h,-1,1)-np.roll(h,1,1))*k; gy=(np.roll(h,-1,0)-np.roll(h,1,0))*k
    l=np.sqrt(gx*gx+gy*gy+1); return -gx/l,-gy/l
def fb(seed,octs,base):
    r=np.random.default_rng(seed); o=np.zeros((N,N)); a=1; t=0
    f=np.fft.fftfreq(N)*N; d=np.hypot(*np.meshgrid(f,f))
    for i in range(octs):
        c=base*2**i; w=np.exp(-((d-c)/(c*.5))**2); q=np.fft.ifft2(np.fft.fft2(r.standard_normal((N,N)))*w).real; o+=a*q/q.std(); t+=a; a*=.55
    return o/t
def scales(G=12,seed=1):
    r=np.random.default_rng(seed); y,x=np.mgrid[0:N,0:N]/N*G
    best=np.full((N,N),9.); second=best.copy(); idh=np.zeros((N,N)); jx=r.uniform(-.13,.13,(G,G)); jy=r.uniform(-.13,.13,(G,G)); t=r.uniform(0,1,(G,G))
    for j in range(-1,G+1):
        for i in range(-1,G+1):
            a,b=j%G,i%G; cx=i+.5+(.5 if a%2 else 0)+jx[a,b]; cy=j+.5+jy[a,b]
            dx=(x-cx+G/2)%G-G/2; dy=(y-cy+G/2)%G-G/2; d=np.hypot(dx,dy*1.12)
            m=d<best; second=np.where(m,best,np.minimum(second,d)); idh=np.where(m,t[a,b]*.22+dy*-.45,idh); best=np.where(m,d,best)
    e=second-best; dome=np.clip(e/.42,0,1)**.55
    h=dome*(.75+idh)+fb(3,4,40)*.025
    return h,np.clip(.28+.72*dome,0,1)*(.86+.28*(idh-idh.min())/np.ptp(idh))
h,c=scales(); nx,ny=nrm(h,16.)
save=lambda n,nx,ny,c:Image.fromarray((np.clip(np.stack([nx*.5+.5,ny*.5+.5,c],-1),0,1)*255).astype('u1')).save(n,quality=93)
save('assets/tex/scales_n.jpg',nx,ny,c)
# fur: long streaks combed along v with clumps
r=np.random.default_rng(5); w=r.standard_normal((N,N)); f=np.fft.fftfreq(N)*N; fx,fy=np.meshgrid(f,f)
s=np.fft.ifft2(np.fft.fft2(w)*np.exp(-(fy/14)**2)*np.exp(-((np.abs(fx)-90)/70)**2)).real; s/=s.std()
k=np.fft.ifft2(np.fft.fft2(r.standard_normal((N,N)))*np.exp(-(fy/7)**2)*np.exp(-((np.abs(fx)-22)/16)**2)).real; k/=k.std()
h=s*.45+k*.7; nx,ny=nrm(h,1.6); save('assets/tex/fur_n.jpg',nx,ny,np.clip(.62+h*.17,0,1))
# spray: 2x2 atlas of torn droplets clusters
S=256; o=np.zeros((S*2,S*2)); r=np.random.default_rng(8); yy,xx=np.mgrid[0:S,0:S]/S-.5
for q in range(4):
    a=np.zeros((S,S))
    for i in range(70):
        an=r.uniform(0,6.28); d=abs(r.normal(0,.15)); cx,cy=np.cos(an)*d,np.sin(an)*d; R=r.uniform(.010,.045)*(1-d*1.6); 
        if R<.004: continue
        st=r.uniform(.6,1.7); a+=np.exp(-(((xx-cx)/R)**2+((yy-cy)/(R*st))**2)**1.3)*r.uniform(.35,1)
    a+=.22*np.exp(-(xx**2+yy**2)/.022); a*=np.clip((.48-np.hypot(xx,yy))/.12,0,1)
    o[(q//2)*S:(q//2+1)*S,(q%2)*S:(q%2+1)*S]=np.clip(a,0,1)
im=np.full((S*2,S*2,4),255,'u1'); im[...,3]=(o*255).astype('u1'); Image.fromarray(im,'RGBA').save('assets/tex/spray.png')
