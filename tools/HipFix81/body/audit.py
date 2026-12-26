"""Analyse the untouched №80 runtime One body from the engine's active mesh and exact post-IK posed skeleton."""
from pathlib import Path
import numpy as np, json,sys
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
from scipy.spatial import cKDTree
np.set_printoptions(precision=4,suppress=True)
root=Path(__file__).parent.parent.parent
src=root/'Kitty/qa/release80/results/fit'
out=Path(__file__).parent
def read(rp):
 global D,R,F,N,J,W,U,I,Q,dr,center,edges,ex,ii
 D=json.loads((rp/'scene.json').read_text());s=D['body']['surfaces'][0];p=str(rp/s['name'])
 R=np.fromfile(p+'.v3','<f4').reshape(-1,3)
 F=np.fromfile(p+'.i32','<i4').reshape(-1,3);N=len(R)
 J=np.fromfile(p+'.bones','<i4').reshape(N,-1);W=np.fromfile(p+'.weights','<f4').reshape(J.shape);U=np.zeros((N,54))
 for j in range(4):np.add.at(U,(np.arange(N),J[:,j]),W[:,j])
 ds=np.stack([np.fromfile(p+'_'+name+'.v3','<f4').reshape(-1,3) for name in s['shapes']]);q=np.array(D['frames'][0]['weights']['body']);ds-=0 if s['relative'] else R[None,:,:]
 Q=R+np.einsum('k,knx->nx',q,ds)
 unique,ex,ii=np.unique(np.rint(R*1e6).astype(int),axis=0,return_index=True,return_inverse=True)
 F2=ii[F];edges=np.sort(np.vstack((F2[:,[0,1]],F2[:,[1,2]],F2[:,[0,2]])),axis=1)
 tri_ok=np.diff(np.sort(F2,axis=1),axis=1).min(axis=1)>0;F2=F2[tri_ok]
 eg=np.sort(np.vstack((F2[:,[0,1]],F2[:,[1,2]],F2[:,[0,2]])),axis=1)
 edges,cnt=np.unique(eg,axis=0,return_counts=True);E=edges;rr=R[ex];uw=U[ex]
 n,comps=connected_components(coo_matrix((np.ones(len(E)),(E[:,0],E[:,1])),shape=(len(rr),len(rr))).tocsr(),directed=False)
 center=rr[E].mean(axis=1);dr=np.linalg.norm(rr[E[:,1]]-rr[E[:,0]],axis=1)
 region=(np.abs(center[:,0])<.24)&(center[:,1]>.62)&(center[:,1]<1.04)
 groin=(np.abs(center[:,0])<.074)&(center[:,1]>.72)&(center[:,1]<.90)
 selected=(np.abs(rr[:,0])<.23)&(rr[:,1]>.61)&(rr[:,1]<1.05);sel=(np.abs(R[:,0])<.23)&(R[:,1]>.61)&(R[:,1]<1.05)
 # Detect actual any disconnected islands, non-manifold and open boundaries in the pelvis region.
 print('topological components', sorted([(int(sum(comps==k)),np.min(rr[comps==k],axis=0),np.max(rr[comps==k],axis=0)) for k in range(n)],key=lambda x:-x[0])[:12])
 topo={}
 for name,reg in [('pelvis',region),('crotch',groin)]:
  labels,nn=np.unique(comps[E[reg].ravel()],return_counts=True)
  topo[name]={'edges':int(reg.sum()),'open_edges':int(((cnt==1)&reg).sum()),'nonmanifold_edges':int(((cnt>2)&reg).sum()),'components':len(nn),'components_edge_end_counts':nn.tolist()}
  for fact,mask in [('open',reg&(cnt==1)),('singular',reg&(cnt>2))]:
   if mask.any():print(name,fact,'bbox',center[mask].min(0),center[mask].max(0),center[mask][:8])
 sums=np.linalg.norm(U-U[ex[ii]],ord=1,axis=1);print('weights split',sums[sel].max(), np.sum(sums[sel]>.015),'bad',R[sel][np.argsort(sums[sel])[-5:]])
 # sparse joint names resolved from shipped original rig
 dup=np.bincount(ii)[ii]>1
 topo['split_position_weights_L1max']=float(np.max(sums[sel&dup])) if (sel&dup).any() else 0
 topo['split_vertex_count']=int(sum(sel&dup));topo['raw_vertex_range_crotch']=[float(Q[sel,1].min()),float(Q[sel,1].max())]
 B=np.array(D['body']['bind']).reshape(-1,4,4);bi=D['body']['bone_ids']; return rr,E,B,bi,region,groin,topo,sel,cnt,comps
def run(profiles):
 report={}
 for profile in profiles:
  rr,E,B,bi,region,groin,topo,sel,cnt,comps=read(src/profile)
  print(profile,topo)
  map_j={k:k for k in (0,1,13,16)};print('map joints',map_j)
  for y in np.arange(.68,1.00,.035):
   v=(abs(rr[:,0])<.13)&(rr[:,1]>y)&(rr[:,1]<y+.035)
   if v.any():
    mids=v&(abs(rr[:,0])<.015)
    print('band',round(y,3),'mids',mids.sum(),'hip/L/R',np.round(np.mean(U[ex][v][:,[map_j[0],map_j[13],map_j[16]]],axis=0),3))
  E=E[region];ctr=center[region];restq=Q[ex];restlen=np.linalg.norm(restq[E[:,0]]-restq[E[:,1]],axis=1); keep=restlen>.001;E=E[keep];ctr=ctr[keep];restlen=restlen[keep]
  rs=restq;w=U[ex];vv=np.unique(E);fj=D['frames'][0]['weights']['body']
  prev=[];maxsep=0;al=0;worstedge=[];mxrate=[];wtim=0.;peak_weld=None
  for fr in D['soles']:
   T=np.array(fr['bones']).reshape(-1,4,4)[bi]@B
   v=np.einsum('nij,nj->ni',np.einsum('nq,nqij->nij',W,T[J][:,:,:3]),np.c_[Q,np.ones(len(Q))])
   dsplit=np.linalg.norm(v-v[ex[ii]],axis=1)
   ss=dsplit[sel].max()
   if ss>maxsep:maxsep=float(ss);peak_weld=fr['tick']
   V=v[ex];l=np.linalg.norm(V[E[:,1]]-V[E[:,0]],axis=1)
   rat=l/restlen;ri=rat.argmax();p=float(rat[ri])
   qr=float(np.percentile(rat,99));p1=float(np.percentile(rat,1));mxrate.append((p,qr,fr['tick'],ri))
   if p>al:al=p;worstedge=[int(fr['tick']),*np.round(ctr[ri],4).tolist(),float(restlen[ri]),float(l[ri]),*np.round(w[E[ri]][:,[map_j[0],map_j[13],map_j[16]]],4).tolist()]
   prev.append({'t':fr['tick'],'s':fr['state'],'edge_stretch_p99':qr,'edge_stretch_max':p,'edge_compression_p01':p1,'weld_gap_max_m':float(ss)})
  print('worst',maxsep,peak_weld,worstedge,'peak99',max(a['edge_stretch_p99'] for a in prev))
  report[profile]={'topology':topo,'peak_same_position_tear_mm':maxsep*1000,'peak_edge_stretch':al,'worst_edge':worstedge,'worst_frame_p99stretch':max(a['edge_stretch_p99'] for a in prev),'times':prev}
 (out/'body-statistics.json').write_text(json.dumps(report,indent=2))
if __name__=='__main__':run(sys.argv[1:] or ['normal','min','max'])
