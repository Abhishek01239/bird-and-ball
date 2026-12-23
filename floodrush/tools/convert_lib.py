import json,numpy as np,os,meshoptimizer as mo
from PIL import Image
S=os.environ['SCAN_WORK']+'/'
CT={5126:np.float32,5125:np.uint32,5123:np.uint16,5121:np.uint8}; NC={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}
def load(a):
    d=S+f'src/{a}/'; g=json.load(open(d+a+'.gltf')); bufs=[np.memmap(d+b['uri'],dtype=np.uint8,mode='r') for b in g['buffers']]
    def acc(i):
        c=g['accessors'][i]; v=g['bufferViews'][c['bufferView']]; t=CT[c['componentType']]; n=NC[c['type']]
        o=v.get('byteOffset',0)+c.get('byteOffset',0); st=v.get('byteStride',0); sz=np.dtype(t).itemsize*n
        assert st in (0,sz)
        return np.frombuffer(bufs[v['buffer']][o:o+c['count']*sz],dtype=t).reshape(-1,n)
    out=[]
    for n in g['nodes']:
        if 'mesh' not in n: continue
        q=n.get('rotation',[0,0,0,1]); sc=np.array(n.get('scale',[1,1,1]),np.float32); x,y,z,w=q
        R=np.array([[1-2*(y*y+z*z),2*(x*y-z*w),2*(x*z+y*w)],[2*(x*y+z*w),1-2*(x*x+z*z),2*(y*z-x*w)],[2*(x*z-y*w),2*(y*z+x*w),1-2*(x*x+y*y)]],np.float32)
        for p in g['meshes'][n['mesh']]['primitives']:
            A=p['attributes']; P=(acc(A['POSITION'])*sc)@R.T; N=acc(A['NORMAL'])@R.T
            out.append(dict(node=n['name'],mat=g['materials'][p['material']]['name'],mi=p['material'],P=P.astype(np.float32),N=N.astype(np.float32),U=acc(A['TEXCOORD_0']).astype(np.float32) if 'TEXCOORD_0' in A else np.zeros((len(P),2),np.float32),I=acc(p['indices']).ravel().astype(np.uint32)))
    return g,out
def tex(a,g,mi,kind):
    m=g['materials'][mi]; pb=m.get('pbrMetallicRoughness',{})
    t={'c':pb.get('baseColorTexture'),'n':m.get('normalTexture'),'r':pb.get('metallicRoughnessTexture')}[kind]
    if t is None: return None
    return Image.open(S+f'src/{a}/'+g['images'][g['textures'][t['index']]['source']]['uri'])
import ctypes as ct
from meshoptimizer.simplifier import lib as ML
_f=ML.meshopt_simplifyWithAttributes; _f.restype=ct.c_size_t
_p=ct.c_void_p; _z=ct.c_size_t
_f.argtypes=[_p,_p,_z,_p,_z,_z,_p,_z,_p,_z,_p,_z,ct.c_float,ct.c_uint,_p]
def swa(dst,I,V,at,w,target,err,opt):
    return _f(dst.ctypes.data,I.ctypes.data,len(I),V.ctypes.data,len(V),12,at.ctypes.data,at.shape[1]*4,w.ctypes.data,at.shape[1],None,target,err,opt,None)
def compact(P,N,U,I):
    u,inv=np.unique(I,return_inverse=True); return P[u],N[u],U[u],inv.astype(np.uint32)
def weld(P,N,U,I):
    k=np.ascontiguousarray(np.hstack([np.round(P,4),np.round(U,4)]).astype(np.float32)).view(np.dtype((np.void,20))).ravel()
    _,f,inv=np.unique(k,return_index=True,return_inverse=True); inv=inv.ravel(); n=len(f)
    M=np.stack([np.bincount(inv,N[:,i],n) for i in range(3)],1); M/=np.linalg.norm(M,axis=1,keepdims=True)+1e-9
    I=inv[I].astype(np.uint32).reshape(-1,3); I=I[(I[:,0]!=I[:,1])&(I[:,1]!=I[:,2])&(I[:,0]!=I[:,2])]
    return P[f],M.astype(np.float32),U[f],I.ravel()
def simp(P,N,U,I,target,err=.2,sloppy=False):
    """simplify to about `target` triangles keeping uv and normals"""
    P,N,U,I=weld(*compact(P,N,U,I))
    if len(I)//3<=target: return P,N,U,I
    V=np.ascontiguousarray(P,np.float32); at=np.ascontiguousarray(np.hstack([N,U]),np.float32)
    dst=np.zeros(len(I),np.uint32)
    if sloppy:
        n=mo.simplify_sloppy(dst,I,V,target_index_count=target*3,target_error=1.)
    else:
        n=swa(dst,I,V,at,np.array([.3,.3,.3,.4,.4],np.float32),target*3,err,SOPT)
    I=dst[:n].copy()
    if len(I)//3>target*1.5 and not sloppy:
        P,N,U,I=compact(P,N,U,I); V=np.ascontiguousarray(P,np.float32); dst=np.zeros(len(I),np.uint32)
        n=mo.simplify_sloppy(dst,I,V,target_index_count=target*3,target_error=1.); I=dst[:n].copy()
    if len(I)//3>target*1.5: return cluster(P,N,U,I,target)
    return compact(P,N,U,I)
def cluster(P,N,U,I,target):
    """last resort: snap vertices to a grid, sized by bisection to hit the triangle target"""
    P,N,U,I=compact(P,N,U,I); ext=np.ptp(P,axis=0).max(); lo,hi=4,2000; best=None
    for _ in range(12):
        g=(lo+hi)//2; q=np.floor((P-P.min(0))/ext*g).astype(np.int64); key=q[:,0]*10**8+q[:,1]*10**4+q[:,2]
        _,first,inv=np.unique(key,return_index=True,return_inverse=True); f=inv.ravel()[I].reshape(-1,3)
        f=f[(f[:,0]!=f[:,1])&(f[:,1]!=f[:,2])&(f[:,0]!=f[:,2])]; f=f[np.unique(np.sort(f,1),axis=0,return_index=True)[1]]
        if len(f)<=target: best=(first,f); lo=g
        else: hi=g
        if hi-lo<2: break
    first,f=best; return compact(P[first],N[first],U[first],first[:0].astype(np.uint32) if len(f)==0 else f.ravel().astype(np.uint32))
SOPT=32
def renorm(P,I):
    f=np.cross(P[I[1::3]]-P[I[0::3]],P[I[2::3]]-P[I[0::3]]); N=np.zeros_like(P)
    for k in range(3): np.add.at(N,I[k::3],f)
    return N/np.maximum(np.linalg.norm(N,axis=1,keepdims=True),1e-9)
def write(path,surfs):
    """surfs: list of dict(P,N,U,C,I). simple binary for the godot importer"""
    with open(path,'wb') as f:
        f.write(np.array([len(surfs)],np.int32).tobytes())
        for s in surfs:
            n=len(s['P']); C=s.get('C'); C=np.ones((n,4),np.float32) if C is None else C
            f.write(np.array([n,len(s['I'])],np.int32).tobytes())
            for a,t in ((s['P'],np.float32),(s['N'],np.float32),(s['U'],np.float32),(C,np.float32)): f.write(np.ascontiguousarray(a,t).tobytes())
            I=s['I'].reshape(-1,3)[:,::-1]; f.write(np.ascontiguousarray(I,np.int32).tobytes())

def bigparts(P,N,U,I,target,err):
    """thin branch sets: keep the thickest connected parts so the budget is spent on what is visible"""
    from scipy.sparse import coo_matrix
    from scipy.sparse.csgraph import connected_components
    P,N,U,I=compact(P,N,U,I); _,w=np.unique(np.round(P,4),axis=0,return_inverse=True); w=w.ravel(); f=w[I.reshape(-1,3)]
    n=w.max()+1; _,lab=connected_components(coo_matrix((np.ones(len(f)*2),(np.r_[f[:,0],f[:,1]],np.r_[f[:,1],f[:,2]])),(n,n)),directed=False)
    t=I.reshape(-1,3); tl=lab[f[:,0]]; ar=np.linalg.norm(np.cross(P[t[:,1]]-P[t[:,0]],P[t[:,2]]-P[t[:,0]]),axis=1); A=np.bincount(tl,ar)
    od=np.argsort(-A)
    for k in (400,120,60,30,14,6):
        s=np.isin(tl,od[:k]); q=simp(P,N,U,t[s].ravel(),target,err)
        if len(q[3])//3<=target*1.15: return q
    return q
