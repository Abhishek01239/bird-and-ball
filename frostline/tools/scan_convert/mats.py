from lib import *
import glob
OUT=S+'out/tex/'
def pack(name,c,n,r,size,alpha=None,ao=True,gain=1.):
    """_c = colour (occlusion multiplied in, alpha optional), _n = normal xy + roughness"""
    c=np.asarray(c.convert('RGB').resize((size,size),Image.LANCZOS),np.float32)
    if r is not None:
        r=np.asarray(r.convert('RGB').resize((size,size),Image.LANCZOS),np.float32)
        if ao: c=c*(.35+.65*r[...,:1]/255)
        ro=r[...,1]
    else: ro=np.full((size,size),200.,np.float32)
    c=np.clip(c*gain,0,255)
    n=np.asarray(n.convert('RGB').resize((size,size),Image.LANCZOS),np.float32)
    Image.fromarray(np.dstack([n[...,0],n[...,1],ro]).clip(0,255).astype(np.uint8)).save(OUT+name+'_n.png')
    if alpha is not None:
        a=np.asarray(alpha.convert('L').resize((size,size),Image.LANCZOS),np.float32)
        m=a>100; 
        from scipy.ndimage import distance_transform_edt as edt
        _,ix=edt(~m,return_indices=True); c=c[ix[0],ix[1]]
        Image.fromarray(np.dstack([c,a]).astype(np.uint8)).save(OUT+name+'_c.png')
    else: Image.fromarray(c.astype(np.uint8)).save(OUT+name+'_c.png')
