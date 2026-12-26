from pathlib import Path
import numpy as np,json,sys
D=Path(sys.argv[1]);scene=json.loads((D/'scene.json').read_text())
out={}
for kind in ['body','Contour','Jeans','RehearsalLeggings','Shorts','Riviera']:
 if kind not in scene:continue
 K=scene[kind];T=np.array(K['bind']).reshape(-1,4,4);frames=scene['frames']
 entries=[]
 for si,e in enumerate(K['surfaces']):
  pre=str(D/e['name'])
  r=np.fromfile(pre+'.v3','<f').reshape(-1,3)
  ix=np.fromfile(pre+'.i32','<i4').reshape(-1,3)
  ds=np.stack([np.fromfile(pre+'_'+k+'.v3','<f').reshape(-1,3) for k in e['shapes']])-r[None] if e['shapes'] else []
  js=np.fromfile(pre+'.bones','<i4').reshape(-1,4);wt=np.fromfile(pre+'.weights','<f').reshape(-1,4)
  ia=np.unique(np.sort(ix[:,[0,1,1,2,2,0]].reshape(-1,2),1),axis=0)
  rr=r[ia].mean(1);ss=np.linalg.norm(r[ia[:,0]]-r[ia[:,1]],axis=1);sel=(abs(rr[:,0])<.060)&(rr[:,1]>.78)&(rr[:,1]<.938)&(ss>.001)
  if sel.sum()==0:continue
  ed=ia[sel];rest=ss[sel];rr=rr[sel];stats=[]
  for f in frames:
   M=np.array(f['bones']).reshape(-1,4,4)[K['bone_ids']]@T
   mw=np.einsum('nq,nqij->nij',wt,M[js][:,:,:3])
   v=r+np.einsum('m,mnc->nc',np.array(f['weights'][kind]),ds) if len(ds) else r
   posed=np.einsum('nij,nj->ni',mw[:,:,:3],v)+mw[:,:,3]
   orig=np.linalg.norm(v[ed[:,0]]-v[ed[:,1]],axis=1)
   curr=np.linalg.norm(posed[ed[:,0]]-posed[ed[:,1]],axis=1)
   strain=curr/np.maximum(orig,.0001);idx=int(np.argmax(strain));h=ed[idx]
   x={'tick':f['tick'],'rest_ratio_max':round(float(strain[idx]),2),'orig_mm':round(orig[idx]*1000,1),'posed_mm':round(curr[idx]*1000,1),'x_y_z':rr[idx].round(5).tolist(),'n_gt_3':int(np.sum(strain>3)),'edge':h.tolist(),'p95':round(float(np.percentile(strain,95)),2)}
   stats.append(x)
  worst=max(stats,key=lambda x:x['rest_ratio_max']); print(kind,si,worst)
  entries.append({'surface':si,'edges':len(ed),'worst':worst,'by_frame':stats})
 out[kind]=entries
(D/'strains.json').write_text(json.dumps(out,indent=2))
