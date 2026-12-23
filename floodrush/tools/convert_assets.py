"""Turns downloaded CC0 Poly Haven sources into mobile textures and two-LOD meshes.
SCAN_WORK=<folder with tx/ and src/> python3 tools/convert_assets.py   then run tools/import_scans.gd on $SCAN_WORK/bin"""
import os,sys,json,numpy as np
from PIL import Image
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from convert_lib import *
R=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','assets')+'/'
IMP=open(R+'tex/asphalt_02_c.jpg.import').read(); IMP=IMP[IMP.index('[params]'):]
def put(im,dst,q):
    im.convert('RGB').save(dst,quality=q,subsampling=0 if '_n' in dst else 2)
    open(dst+'.import','w').write('[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n'+IMP)
def pack(c,n,r,size,name,ao=.6):
    c,n=[np.asarray(i.convert('RGB').resize((size,size),Image.LANCZOS),np.float32) for i in (c,n)]
    r=np.asarray(r.convert('RGB').resize((size,size),Image.LANCZOS),np.float32) if r else np.full_like(c,160)
    put(Image.fromarray((c*(1-ao+ao*r[...,:1]/255)).clip(0,255).astype(np.uint8)),name+'_c.jpg',89)
    put(Image.fromarray(np.dstack([n[...,0],n[...,1],r[...,1]]).astype(np.uint8)),name+'_n.jpg',92)
T=dict(brick='mixed_brick_wall',brick2='medieval_red_brick',slab='large_grey_tiles',slate='roof_slates_03',stone='white_sandstone_blocks_02',plate='blue_metal_plate',tile='long_white_tiles',sewer='mossy_brick',conc='dirty_concrete',conc2='concrete_layers_02',rust='rusty_metal_02',rustp='rusty_painted_metal',corr='worn_corrugated_iron',table='wood_table_001',cobble='cobblestone_floor_08',clay='rust_coarse_01')
for k,a in T.items():
    f=lambda s:Image.open(S+f'tx/{a}_{s}.jpg'); pack(f('c'),f('n'),f('r'),1024 if k in('brick','slab','stone','sewer','brick2') else 512,R+'tex/'+k)
    print(k,np.asarray(Image.open(R+f'tex/{k}_c.jpg')).mean((0,1)).round(),end=' ')
# tileable foam: ridged cellular web, three octaves
from scipy.spatial import cKDTree
rg=np.random.default_rng(4); N=512; g=np.stack(np.meshgrid(np.arange(N),np.arange(N),indexing='ij'),-1).reshape(-1,2)/N; F=np.zeros(N*N)
warp=sum(np.sin(2*np.pi*(g@np.array(k))+p)*a for k,p,a in (((1,2),1.,.012),((3,-1),2.,.01),((-2,5),.4,.007),((7,3),3.,.004)))
for n,w in ((60,.5),(260,.32),(1100,.18)):
    p=rg.random((n,2)); P=np.concatenate([p+[i,j] for i in(-1,0,1) for j in(-1,0,1)]); q=g+warp[:,None]
    d,_=cKDTree(P).query(q,k=2); F+=w*np.exp(-((d[:,1]-d[:,0])*np.sqrt(n)*3.2)**1.3)
F=F.reshape(N,N); F=(F-F.min())/np.ptp(F); G=rg.standard_normal((N,N)); fx=np.fft.fftfreq(N); k=np.hypot(*np.meshgrid(fx,fx)); fb=np.fft.ifft2(np.fft.fft2(G)/(k+.006)**1.5).real; fb=(fb-fb.min())/np.ptp(fb)
put(Image.fromarray((np.dstack([F,fb,F*fb*1.6]).clip(0,1)*255).astype(np.uint8)),R+'tex/foam.jpg',92)
os.makedirs(S+'bin',exist_ok=True); idx={}
def model(key,a,hi,lo,scale=1.,sel=None,sz=512,each=False):
    g,o=load(a); o=[p for p in o if sel is None or sel in p['node']]
    sets=[[p for p in o if p['node']==n] for n in sorted({p['node'] for p in o})] if each else [o]
    for ps in sets:
        A=np.vstack([p['P'] for p in ps]); c=(A.min(0)+A.max(0))/2; c[1]=A[:,1].min(); mats=sorted({p['mi'] for p in ps}); tot=sum(len(p['I']) for p in ps)//3; i=len(idx.setdefault(key,[])); tris=[]
        for l,t in enumerate((hi,lo)):
            sf=[]
            for m in mats:
                q=[p for p in ps if p['mi']==m]; off=0; I=[]
                for p in q: I.append(p['I']+off); off+=len(p['P'])
                P,N,U,I=[np.concatenate([p[k] for p in q]) for k in 'PNU']+[np.concatenate(I)]
                r=simp(((P-c)*scale).astype(np.float32),N,U,I,max(24,int(t*len(I)/3/tot)),.3 if l==0 else .9); sf.append(dict(P=r[0],N=r[1],U=r[2],I=r[3]))
            tris.append(sum(len(s['I'])//3 for s in sf)); write(S+f'bin/{key}_{i}_{l}.bin',sf)
        for m in mats:
            n=f'{a}_{m}'
            if not os.path.exists(R+f'prop/{n}_c.jpg') and tex(a,g,m,'c'): pack(tex(a,g,m,'c'),tex(a,g,m,'n') or Image.new('RGB',(8,8),(128,128,255)),tex(a,g,m,'r'),sz,R+'prop/'+n)
        idx[key].append(dict(t=[f'{a}_{m}' for m in mats],s=[round(float(x*scale),2) for x in np.ptp(A,0)])); print(key,i,tris,idx[key][-1]['s'],len(mats))
model('duck','rubber_duck_toy',900,150); model('can','metal_trash_can',900,140,each=True); model('tote','industrial_pastic_container',900,120); model('wetsign','WetFloorSign_01',400,60)
model('drumred','Barrel_01',700,110); model('drumblue','Barrel_02',700,110); model('crate','wooden_crate_01',700,90); model('basket','plastic_crate_02',1200,160); model('planter','planter_box_01',500,70); model('pot','potted_plant_01',2200,400)
model('stove','electric_stove',900,100); model('ilamp','hanging_industrial_lamp',700,100); model('tyre','old_tyre',700,120); model('bucket','wooden_bucket_01',900,140); model('bag','trashbag',700,120); model('cart','tool_cart',900,140); model('gen','portable_generator',1600,220); model('cabinet','painted_wooden_cabinet',900,120); model('lantern','street_lamp_02',900,140); model('buoy','lifebuoy',700,120); model('stones','namaqualand_stones_01',90,24,each=True)
open(R+'../scripts/prop_index.gd','w').write('class_name PropIndex\n## Generated by tools/convert_assets.py: t = texture per surface, s = size in metres.\nconst P := '+json.dumps(idx,indent='\t')+'\n')
