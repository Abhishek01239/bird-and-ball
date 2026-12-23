import sys,zipfile,io,glob
from mats import *
G=S+'out/ground/'; F=S+'out/fac/'
os.makedirs(G,exist_ok=True); os.makedirs(F,exist_ok=True)
def gr(a):
    c,n,r=[np.asarray(Image.open(S+f'gt/{a}_{k}.jpg').convert('RGB'),np.float32) for k in 'cnr']
    c=c*(.45+.55*r[...,:1]/255); Image.fromarray(c.clip(0,255).astype(np.uint8)).save(G+a+'_c.jpg',quality=90)
    Image.fromarray(np.dstack([n[...,0],n[...,1],r[...,1]]).astype(np.uint8)).save(G+a+'_n.jpg',quality=92); print(a,(c.mean((0,1))).round())
def fa(f):
    z=zipfile.ZipFile(f); m={}
    for n in z.namelist():
        for k in ('Color','NormalGL','Roughness','Emission','AmbientOcclusion'):
            if n.endswith(f'_{k}.jpg') or n.endswith(f'_{k}.png'): m[k]=Image.open(io.BytesIO(z.read(n)))
    a=os.path.basename(f).split('_')[0].split('.')[0]; c=np.asarray(m['Color'].convert('RGB'),np.float32); sz=m['Color'].size
    g=lambda k,d: np.asarray(m[k].convert('RGB').resize(sz),np.float32) if k in m else np.full(c.shape,d,np.float32)
    e=g('Emission',0); al=e.max(2)
    Image.fromarray(np.dstack([np.maximum(c,e*.55),255-al*.8]).clip(0,255).astype(np.uint8)).save(F+a+'_c.webp',quality=90)
    n=g('NormalGL',128); Image.fromarray(np.dstack([n[...,0],n[...,1],g('Roughness',128)[...,0]]).astype(np.uint8)).save(F+a+'_n.jpg',quality=92); print(a,sz,'emis' if al.max()>30 else '',round(g('Roughness',128).min()),end='; ')
for a in sorted({os.path.basename(f)[:-6] for f in glob.glob(S+'gt/*_c.jpg')}): gr(a)
for f in sorted(glob.glob(S+'fac/*.zip')):
    if any(k in f for k in ['Facade001','Facade002','Facade005','Facade006','Facade018A','Facade019A','Facade020B','Facade020A','Facade022','Facade009','Facade012','Facade015']): fa(f)
