import sys
from mats import *
from scipy.ndimage import distance_transform_edt as edt
rng=np.random.default_rng(3)
def bake_tree(a,var,leafk,trunkk,branchk,name,cards=300,lo=70,res=512,scale=1.,wood=(1100,900),gain=1.,tint=(1,1,1)):
    g,o=load(a); nodes=sorted({p['node'] for p in o}); o=[p for p in o if p['node']==nodes[var]]
    get=lambda ks:[p for p in o if any(k in p['mat'] for k in ks)]
    leaf=[p for p in o if p['mat'].endswith(leafk)]; tr=[p for p in o if p['mat'].endswith(trunkk)]; br=[p for p in o if branchk and p['mat'].endswith(branchk)]
    def tri(ps):
        P=[];N=[];C=[]
        for p in ps:
            i=p['I'].reshape(-1,3); P.append(p['P'][i]); N.append(p['N'][i]); C.append(p['U'][i])
        return P,N,C
    base=np.vstack([p['P'] for p in tr]); axis=base[base[:,1]<base[:,1].max()*.9]
    LP,LN,LU=tri(leaf); T=LP[0]; ce=T.mean(1); ar=np.linalg.norm(np.cross(T[:,1]-T[:,0],T[:,2]-T[:,0]),axis=1)/2
    lo_,hi_=ce.min(0),ce.max(0); hgt=hi_[1]
    # trunk centre line by height
    hb=np.linspace(0,hgt,24); ax=np.array([base[np.argsort(abs(base[:,1]-h))[:200]].mean(0) for h in hb])
    cen=lambda y: np.stack([np.interp(y,hb,ax[:,0]),np.interp(y,hb,ax[:,2])],1)
    def cells(c):
        k=np.floor((ce-lo_)/c).astype(np.int64); h=k[:,0]*1000003+k[:,1]*1009+k[:,2]
        u,inv=np.unique(h,return_inverse=True); A=np.bincount(inv,ar); 
        m=np.stack([np.bincount(inv,ar*ce[:,i])/A for i in range(3)],1)
        cov=np.zeros((len(u),3,3)); d=ce-m[inv]
        for i in range(3):
            for j in range(3): cov[:,i,j]=np.bincount(inv,ar*d[:,i]*d[:,j])/A
        keep=A>np.median(A)*.25
        return m[keep],cov[keep],A[keep]
    def fit(target):
        c=(hi_-lo_).max()/6
        for _ in range(30):
            m,cov,A=cells(c)
            if len(m)>=target: return c,m,cov,A
            c*=.9
        return c,m,cov,A
    def frames(m,cov):
        w,v=np.linalg.eigh(cov+np.eye(3)*1e-9); U=v[:,:,2]; N=v[:,:,0]
        out=m-np.column_stack([cen(m[:,1])[:,0],m[:,1],cen(m[:,1])[:,1]]); out[:,1]+=.15*np.linalg.norm(out,axis=1); out/=np.linalg.norm(out,axis=1,keepdims=True)+1e-9
        U=U*np.sign((U*out).sum(1,keepdims=True)+1e-9); U=U*.55+out*.75; U/=np.linalg.norm(U,axis=1,keepdims=True)
        up=np.array([0,1.,0])+out*.35; N=N*np.sign((N*up).sum(1,keepdims=True)+1e-9); N=N*.6+up*.6; N-=U*(N*U).sum(1,keepdims=True); N/=np.linalg.norm(N,axis=1,keepdims=True)
        return U,N,np.cross(N,U),out
    c,m,cov,A=fit(cards); U,N,V,out=frames(m,cov); h=c*.86
    # representative clusters, dense and spread over the height of the crown
    q=np.quantile(m[:,1],[0,.35,.6,.8,1.]); reps=[]
    for i in range(4):
        s=np.where((m[:,1]>=q[i])&(m[:,1]<=q[i+1]))[0]; reps.append(s[np.argsort(A[s])[int(len(s)*.85)]])
    BP,BN,BU=tri(br) if br else ([],[],[])
    R=res*2; at=np.zeros((res*2,res*2,4),np.float32); an=np.zeros((res*2,res*2,3),np.float32)
    src=[(LP[0],LN[0],LU[0],leaf[0]['mi'])]+[(BP[i],BN[i],BU[i],br[i]['mi']) for i in range(len(BP))]
    alf=glob.glob(S+f'src/{a}/alpha_*lpha.png'); L_al=np.asarray(Image.open(alf[0]).convert('L').resize((1024,1024))) if alf else None
    for ti,r in enumerate(reps):
        buf=dict(z=[],p=[],c=[],n=[])
        for si,(P,Nn,Uv,mi) in enumerate(src):
            cc=P.mean(1)-m[r]; u,v,n=cc@U[r],cc@V[r],cc@N[r]; th=np.arctan2(v,u); rad=np.hypot(u,v)
            lim=h*(.80+.10*np.sin(th*5+ti)+.07*np.sin(th*11+ti*2)); s=(rad<lim)&(abs(n)<h*.75)
            P,Nn,Uv=P[s]-m[r],Nn[s],Uv[s]; aa=np.linalg.norm(np.cross(P[:,1]-P[:,0],P[:,2]-P[:,0]),axis=1)/2*(R/(2*h))**2
            k=np.minimum((aa*2.2).astype(int)+2,4000); idx=np.repeat(np.arange(len(P)),k)
            if len(idx)>14e6: idx=rng.choice(idx,14000000,replace=False)
            b=rng.random((len(idx),2)); f=b.sum(1)>1; b[f]=1-b[f]; b=np.column_stack([1-b.sum(1),b]).astype(np.float32)
            X=(P[idx]*b[...,None]).sum(1); NN=(Nn[idx]*b[...,None]).sum(1); UU=(Uv[idx]*b[...,None]).sum(1)%1
            im=np.asarray(tex(a,g,mi,'c').convert('RGB'),np.float32); H,W=im.shape[:2]; yy,xx=(UU[:,1]*(H-1)).astype(int),(UU[:,0]*(W-1)).astype(int); col=im[yy,xx]
            ok=np.ones(len(X),bool)
            if si==0 and L_al is not None: ok=L_al[(UU[:,1]*1023).astype(int),(UU[:,0]*1023).astype(int)]>110
            u,v,n=X@U[r],X@V[r],X@N[r]; nl=np.column_stack([NN@U[r],NN@V[r],NN@N[r]]); nl*=np.where(nl[:,2:]<0,-1,1)
            px=((u/h*.5+.5)*R).astype(int); py=((.5-v/h*.5)*R).astype(int); ok&=(px>=2)&(py>=2)&(px<R-2)&(py<R-2)
            buf['z'].append(n[ok]);buf['p'].append((py*R+px)[ok]);buf['c'].append(col[ok]);buf['n'].append(nl[ok])
        z=np.concatenate(buf['z']);p=np.concatenate(buf['p']);C=np.vstack(buf['c']);NL=np.vstack(buf['n'])
        od=np.argsort(z); I=np.full(R*R,-1); I[p[od]]=od; hit=I>=0; im=np.zeros((R*R,8),np.float32); zz=z[I[hit]]
        sh=.5+.5*np.clip((zz-np.quantile(zz,.03))/(np.quantile(zz,.9)-np.quantile(zz,.03)+1e-6),0,1)
        im[hit,:3]=C[I[hit]]*sh[:,None]; im[hit,3]=1; im[hit,4:7]=NL[I[hit]]
        im=im.reshape(res,2,res,2,8).mean((1,3)); y,x=ti//2*res,ti%2*res; w=np.maximum(im[...,3:4],1e-4)
        al=im[...,3]; m0=al>.2; _,ix=edt(~m0,return_indices=True); cc=(im[...,:3]/w)[ix[0],ix[1]]; nn=(im[...,4:7]/w)[ix[0],ix[1]]
        nn/=np.linalg.norm(nn,axis=2,keepdims=True)+1e-6
        at[y:y+res,x:x+res,:3]=cc; at[y:y+res,x:x+res,3]=al*255; an[y:y+res,x:x+res]=nn*127.5+127.5
        print(name,'tile',ti,'cover %.2f'%al.mean(),flush=True)
    an[...,2]=185
    at[...,:3]=np.clip(at[...,:3]*gain*np.array(tint),0,255)
    Image.fromarray(at.clip(0,255).astype(np.uint8)).save(OUT+name+'_leaf_c.png'); Image.fromarray(an.clip(0,255).astype(np.uint8)).save(OUT+name+'_leaf_n.png')
    rad=np.hypot(*(m[:,[0,2]]-cen(m[:,1])).T); 
    def rmax(y,r):
        b=np.clip((y/hgt*10).astype(int),0,10); mx=np.array([r[b==i].max() if (b==i).any() else 1 for i in range(11)]); return mx[b]
    def cardmesh(m,U,N,V,out,h,fold):
        n=len(m); r=np.hypot(*(m[:,[0,2]]-cen(m[:,1])).T); ao=(.42+.58*np.clip(r/rmax(m[:,1],r),0,1)**1.2)*(.75+.25*m[:,1]/hgt)
        t=rng.integers(0,4,n); fl=rng.random(n)<.5; hh=h*rng.uniform(.88,1.15,n)
        us=[-1,1]; vs=[-1,0,1] if fold else [-1,1]; P=[];Nn=[];Uv=[];C=[];I=[]
        nv=len(us)*len(vs)
        for vi in vs:
            for ui in us:
                drop=(.28*abs(vi)*hh if fold else 0*hh)
                P.append(m+U*(ui*hh)[:,None]+V*(vi*hh)[:,None]-N*drop[:,None]-np.array([0,1.,0])*((ui>0)*hh*.12)[:,None])
                q=N*.55+out*.55+V*vi*.35+U*ui*.2; Nn.append(q/np.linalg.norm(q,axis=1,keepdims=True))
                uu=np.where(fl,-1,1)*vi; Uv.append(np.column_stack([(t%2+ui*.5*.996+.5)/2,(t//2+.5-uu*.5*.996)/2]))
                C.append(np.column_stack([ao,ao,ao,np.clip(m[:,1]/hgt,0,1)*(.6+.4*(ui>0))]))
        P,Nn,Uv,C=[np.stack(x,1).reshape(-1,x[0].shape[1]) for x in (P,Nn,Uv,C)]
        f=[]
        for i in range(len(vs)-1): q=i*2; f+=[q,q+1,q+2,q+1,q+3,q+2]
        I=(np.arange(n)[:,None]*nv+np.array(f)[None]).ravel()
        return dict(P=(P*scale).astype(np.float32),N=Nn,U=Uv,C=C,I=I)
    W=[];Wl=[]
    for j,ps in enumerate((tr,br)):
        if not ps: continue
        p=ps[0]; q=(simp if j==0 else bigparts)(p['P'],p['N'],p['U'],p['I'],wood[j],.6)
        C=np.ones((len(q[0]),4),np.float32); C[:,:3]=np.clip(.45+.55*(1-q[0][:,1:2]/hgt)+.0,0,1); C[:,3]=np.clip(q[0][:,1]/hgt,0,1)*.6
        W.append(dict(P=q[0]*scale,N=q[1],U=q[2],C=C,I=q[3],tex=f'{name}_{"trunk" if j==0 else "branch"}'))
        pack(W[-1]['tex'],tex(a,g,p['mi'],'c'),tex(a,g,p['mi'],'n'),tex(a,g,p['mi'],'r'),512)
        if j==0:
            q=bigparts(p['P'],p['N'],p['U'],p['I'],150,.9); C=np.ones((len(q[0]),4),np.float32); C[:,:3]=.7; C[:,3]=0
            Wl.append(dict(P=q[0]*scale,N=q[1],U=q[2],C=C,I=q[3],tex=W[0]['tex']))
    hi=cardmesh(m,U,N,V,out,h,True); hi['tex']='L:'+name+'_leaf'
    c2,m2,cov2,A2=fit(lo); fr=frames(m2,cov2); lw=cardmesh(m2,*fr,c2*.92,False); lw['tex']='L:'+name+'_leaf'
    write(S+f'out/mesh/{name}_0.bin',W+[hi]); write(S+f'out/mesh/{name}_1.bin',Wl+[lw])
    json.dump(dict(key=name,h=float(hgt*scale),lods=[[s['tex'] for s in W+[hi]],[s['tex'] for s in Wl+[lw]]],tris=[sum(len(s['I'])//3 for s in W+[hi]),sum(len(s['I'])//3 for s in Wl+[lw])]),open(S+f'out/mesh/{name}.json','w'))
    print(name,'h',round(hgt*scale,1),'cell',round(c,2),'cards',len(m),len(m2),'tris',[len(s['I'])//3 for s in W+[hi]],[len(s['I'])//3 for s in Wl+[lw]],flush=True)
J={
'fir_a':lambda:bake_tree('fir_tree_01',0,'_twig','_trunk_a','_bark','fir_a',300,80),
'fir_b':lambda:bake_tree('fir_tree_01',1,'_twig','_trunk_b','_bark','fir_b',240,64),
'pine_a':lambda:bake_tree('pine_tree_01',0,'_twig','_trunk_a','_bark','pine_a',280,76),
'firsap':lambda:bake_tree('fir_sapling_medium',0,'_twigs','_branches',None,'firsap',170,44,wood=(700,0)),
'jaca':lambda:bake_tree('jacaranda_tree',0,'_leaves','_trunk','_branches','jaca',340,90,wood=(1500,700)),
'small':lambda:bake_tree('tree_small_02',0,'_leaves','_trunk','_branches','small',240,64,scale=2.6),
'isl_a':lambda:bake_tree('island_tree_01',0,'_leaves','island_tree_01','_branches','isl_a',300,64,scale=2.4,wood=(1500,500)),
'isl_b':lambda:bake_tree('island_tree_02',0,'_leaves','island_tree_02','_branches','isl_b',220,60,scale=2.4,wood=(1500,500)),
'searsia':lambda:bake_tree('searsia_lucida',0,'_leaves','searsia_lucida','_twigs','searsia',110,30,scale=1.6,wood=(500,250)),
}
for k in sys.argv[1:]: J[k]()
