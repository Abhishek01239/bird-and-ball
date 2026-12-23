import sys
from mats import *
L={}
def item(key,a,sel=None,hi=1400,lo=220,sz=1024,scale=1.,alpha=False,mat=None,sway=0.,gain=1.,rot=None,sink=0.,center=True):
    L.setdefault(a,[]).append(dict(key=key,sel=sel,hi=hi,lo=lo,sz=sz,scale=scale,alpha=alpha,mat=mat,sway=sway,gain=gain,center=center))
item('boulder','boulder_01',scale=1.7); item('boulder','namaqualand_boulder_04',scale=1.3,sz=512); item('nboulder','namaqualand_boulder_02',scale=1.6,sz=512); item('nboulder','namaqualand_boulder_05',scale=2.4,sz=512); item('nboulder','namaqualand_boulder_04',scale=1.3,sz=512)
item('mossrock','rock_moss_set_01',sel='*',hi=700,lo=130,scale=1.0); item('mossrock','rock_moss_set_02',sel='*',hi=700,lo=130,scale=1.0)
item('cliff','rock_face_01',hi=2200,lo=900,scale=1.9); item('cliff','rock_face_02',hi=2200,lo=900,scale=2.0)
item('ncliff','namaqualand_cliff_01',hi=2400,lo=900,scale=2.0); item('ncliff','namaqualand_cliff_02',hi=3200,lo=1100,scale=1.7)
item('mount','mountainside',hi=3600,lo=1300,scale=2.6)
item('ccliff','coastal_cliff_01',hi=4200,lo=1300,scale=1.0); item('ccliff','coastal_cliff_02',hi=3800,lo=1200,scale=1.3)
item('crocks','coast_rocks_03',hi=3000,lo=500,scale=.9)
item('moonrock','moon_rock_01',sel='_LOD0',hi=700,lo=130,sz=512,scale=14.); item('moonrock','moon_rock_03',hi=700,lo=130,sz=512,scale=18.)
item('log','dead_tree_trunk_02',hi=900,lo=160,sz=1024); item('log','dead_tree_trunk',hi=900,lo=160,sz=512,scale=1.5)
item('stump','tree_stump_01',hi=900,lo=150,sz=512,scale=1.3); item('roots','root_cluster_01',hi=1500,lo=220,sz=512,scale=1.4)
item('snag','dead_quiver_trunk',hi=700,lo=120,sz=512,scale=2.6)
item('twigs','dry_branches_medium_01',sel='*',hi=500,lo=80,sz=512,scale=1.6)
for a,k,h,lo,sc,g in (('fern_02','fern',520,130,1.9,1.),('nettle_plant','herb',260,70,3.0,1.),('shrub_03','shrub',340,90,2.6,1.),('weed_plant_02','weed',200,60,2.6,1.),('grass_medium_02','grass',170,48,2.4,1.),('grass_medium_01','tallgrass',260,60,2.0,1.),('wild_rooibos_bush','rooibos',600,130,1.8,1.)): item(k,a,sel='*',hi=h,lo=lo,sz=512,scale=sc,alpha=True,sway=1.,gain=g)
item('shrub4','shrub_04',hi=700,lo=180,sz=512,scale=3.2,alpha=True,sway=1.)
item('quiver2','quiver_tree_02',hi=1700,lo=260,sz=1024,scale=2.2)
item('slamp','street_lamp_01',hi=900,lo=120,sz=512); item('barrier','concrete_road_barrier',hi=700,lo=120,sz=512); item('barrier','concrete_road_barrier_02',hi=700,lo=120,sz=512)
item('ccar','covered_car',hi=1600,lo=260,sz=512); item('ubox','utility_box_01',hi=500,lo=90,sz=512,scale=1.4); item('aircon','exterior_aircon_unit',sel='~first',hi=600,lo=80,sz=512,mat='_01')
def run(a):
    g,o=load(a); done=set()
    for it in L[a]:
        ps=[p for p in o if (it['mat'] is None or p['mat'].endswith(it['mat']))]
        if it['sel']=='*': nodes=sorted({p['node'] for p in ps}); 
        elif it['sel']=='~first': nodes=[sorted({p['node'] for p in ps})[0]]
        elif it['sel']: nodes=[n for n in sorted({p['node'] for p in ps}) if it['sel'] in n]
        else: nodes=[None]
        if a=='grass_medium_01': nodes=[n for n in nodes if 'large' in n or 'mid' in n or 'tall' in n]
        al=None
        if it['alpha']: al=Image.open(S+f'src/{a}/alpha_Alpha.png')
        mi=ps[0]['mi']
        if a not in done: pack(a,tex(a,g,mi,'c'),tex(a,g,mi,'n'),tex(a,g,mi,'r'),it['sz'],al,gain=it['gain']); done.add(a)
        for j,n in enumerate(nodes):
            q=[p for p in ps if n is None or p['node']==n]
            off=0;P=[];N=[];U=[];I=[]
            for p in q: P.append(p['P']);N.append(p['N']);U.append(p['U']);I.append(p['I']+off);off+=len(p['P'])
            P,N,U,I=np.vstack(P),np.vstack(N),np.vstack(U),np.concatenate(I)
            c=(P.min(0)+P.max(0))/2; c[1]=P[:,1].min() if not it['alpha'] else 0
            P=(P-c)*it['scale']; P=P.astype(np.float32); T=[]; ht=P[:,1].max()
            for l,t in enumerate((it['hi'],it['lo'])):
                r=simp(P,N,U,I,t,.4 if l==0 else .9) if not it['alpha'] else simp(P,N,U,I,t,.9)
                C=np.ones((len(r[0]),4),np.float32); C[:,3]=np.clip(r[0][:,1]/max(ht,.01),0,1)*it['sway'] if it['sway'] else 0
                if it['alpha']: C[:,:3]=(.5+.5*np.clip(r[0][:,1]/max(ht,.01)*1.6,0,1))[:,None]
                T.append(len(r[3])//3); write(S+f"out/mesh/{it['key']}__{a}_{j}_{l}.bin",[dict(P=r[0],N=r[1],U=r[2],C=C,I=r[3])])
            t=('L:' if it['alpha'] else '')+a
            json.dump(dict(key=it['key'],h=float(ht),size=[float(x) for x in np.ptp(P,0)],lods=[[t],[t]],tris=T),open(S+f"out/mesh/{it['key']}__{a}_{j}.json",'w'))
            print(it['key'],a,j,T,'size',np.ptp(P,0).round(1),flush=True)
if __name__=='__main__':
    if sys.argv[1]=='list': print('\n'.join(L))
    else: run(sys.argv[1])
