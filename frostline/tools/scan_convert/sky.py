import sys,json,subprocess,numpy as np
from PIL import Image
UA=['-H','User-Agent: asset-fetch/1.0']
def rd(f):
    b=open(f,'rb').read(); i=b.index(b'\n\n')+2; j=b.index(b'\n',i); d=b[i:j].split(); H,W=int(d[1]),int(d[3]); p=j+1; o=np.zeros((H,4,W),np.uint8); a=np.frombuffer(b,np.uint8)
    for y in range(H//2+8):
        assert a[p]==2 and a[p+1]==2; p+=4
        for c in range(4):
            x=0; row=o[y,c]
            while x<W:
                n=b[p]
                if n>128: row[x:x+n-128]=b[p+1]; x+=n-128; p+=2
                else: row[x:x+n]=a[p+1:p+1+n]; x+=n; p+=1+n
    e=o[:,3].astype(np.int32); s=np.where(e>0,np.ldexp(1.,e-136),0).astype(np.float32); return o[:,:3].transpose(0,2,1)*s[...,None]
def go(n,short):
    import os
    if not os.path.exists(f"sky/{short}.ok"): u=json.loads(subprocess.run(['curl','-sf','-m','30',*UA,'https://api.polyhaven.com/files/'+n],capture_output=True).stdout)['hdri']['4k']['hdr']['url']
    if not os.path.exists(f"sky/{short}.ok"): subprocess.run(["curl","-sf","-m","90",*UA,"-o",f"sky/{short}.hdr",u],check=True); open(f"sky/{short}.ok","w")
    m=rd(f'sky/{short}.hdr'); H,W=m.shape[:2]; m=m[:H//2]; L=m@np.array([.2126,.7152,.0722],np.float32)
    # brightest spot = sun
    from scipy.ndimage import uniform_filter
    q=uniform_filter(L[::4,::4],9); y,x=np.unravel_index(q.argmax(),q.shape); el=90-(y*4+.5)/H*180; az=(x*4+.5)/W*360
    els=90-(np.arange(H//2)+.5)/H*180; w=np.cos(np.radians(els))[:,None]
    Lc=np.minimum(L,np.quantile(L,.995)); avg=(Lc*w).sum()/(w.sum()*W); m=m/avg*.45
    hb=m[(els>.5)&(els<5)].mean(0).reshape(32,-1,3); hor=np.minimum(hb,3).mean(1)
    zen=np.minimum(m[els>50],3).mean((0,1))
    N=640; v=(np.arange(N)+.5)/N; e=90*(1-v)**1.7; yy=np.clip((90-e)/180*H-.5,0,H//2-1); y0=yy.astype(int); f=(yy-y0)[:,None,None]; y1=np.minimum(y0+1,H//2-1)
    im=m[y0]*(1-f)+m[y1]*f
    # area average where rows are skipped near the zenith
    im=np.clip(im/3.,0,1)**(1/2.2)*255; im=np.clip(im+np.random.default_rng(1).random(im.shape)-.5,0,255)
    Image.fromarray(im.astype(np.uint8)).save(f'out/sky_{short}.webp',quality=93,method=4)
    json.dump(dict(az=round(float(az),1),el=round(float(el),1),hor=[[round(float(c),3) for c in r] for r in hor],zen=[round(float(c),3) for c in zen]),open(f'out/sky_{short}.json','w')); print(short,round(az),round(el,1),zen.round(2),flush=True)
SK=dict(clouds='kloofendal_48d_partly_cloudy_puresky',mist='kloofendal_misty_morning_puresky',overcast='kloofendal_overcast_puresky',morning='kloppenheim_06_puresky',belfast='belfast_sunset_puresky',industrial='industrial_sunset_02_puresky',sunset='qwantani_sunset_puresky',night='qwantani_night_puresky',moon='qwantani_moonrise_puresky',table1='table_mountain_1_puresky',table2='table_mountain_2_puresky',waste='wasteland_clouds_puresky',evening='evening_road_01_puresky',dusk='qwantani_dusk_2_puresky',white='mud_road_puresky')
if __name__=='__main__':
    if len(sys.argv)<2: print('\n'.join(SK))
    else: go(SK[sys.argv[1]],sys.argv[1])
