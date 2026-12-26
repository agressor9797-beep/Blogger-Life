"""Reproject Godot's re-imported skin for old/new glTF onto the exact same 176 post-IK runtime poses, all 3 shapes."""
from pathlib import Path
import numpy as np,json
from scipy.spatial import cKDTree
import audit as a
p=Path(__file__).parent
def readnative(p):
 R=np.fromfile(p/'pos.bin','<f4').reshape(-1,3)
 J=np.fromfile(p/'joints.bin','<i4').reshape(-1,4);W=np.fromfile(p/'weights.bin','<f4').reshape(-1,4)
 I=json.loads((p/'info.json').read_text());return R,J,W,I
native={k:readnative(p/('native-'+k)) for k in ('original','candidate')};bundle={}
for profile in ('min','normal','max'):
 rr,E,B,bi,region,groin,topo,sel,cnt,comps=a.read(a.src/profile)
 Q=a.Q[a.ex];J=a.J[a.ex];W=a.W[a.ex];Eall=E.copy()
 E=E[region];v,ar=np.unique(E,return_inverse=True);e=ar.reshape(-1,2);r=rr[v];q=Q[v]
 L0=np.linalg.norm(q[e[:,1]]-q[e[:,0]],axis=1);ok=L0>.001;e=e[ok];L0=L0[ok];xyz=np.c_[q,np.ones(len(q))].astype('f4')
 # body cuts for deep/shallow region so a healed centre cannot just shift the problematic edge outward
 center=rr[v][e].mean(1);central=(abs(center[:,0])<.074)&(center[:,1]>.72)&(center[:,1]<.90)
 positions={};ratios={};reports={}
 for key,(rn,jn,wn,info) in native.items():
  dd,ii=cKDTree(rn).query(r);assert dd.max()<2e-6
  uj=np.zeros((len(r),54));uc=np.zeros(uj.shape);rows=np.arange(len(r));j=jn[ii];w=wn[ii]
  for k in range(4):np.add.at(uj,(rows,j[:,k]),w[:,k]);np.add.at(uc,(rows,J[v,k]),W[v,k])
  if key=='original':assert np.max(np.abs(uj-uc))<3.2e-5, np.max(np.abs(uj-uc))
  assert len(info['bones'])==54 and info['bones'][0]=='Hips' and info['bones'][13]=='Thigh.L' and info['bones'][16]=='Thigh.R'
  pos=[]
  for frame in a.D['soles']:
   T=np.asarray(frame['bones'],'f4').reshape(-1,4,4)[bi]@B
   m=np.einsum('nk,nkij->nij',w,T[j][:,:,:3]);pos.append(np.einsum('nij,nj->ni',m,xyz))
  pos=np.stack(pos);dr=np.linalg.norm(pos[:,e[:,1]]-pos[:,e[:,0]],axis=-1);rat=dr/L0
  idx=np.unravel_index(rat.argmax(),rat.shape)
  reports[key]={'native_sha256':info['sha256'],'peak_ratio':float(rat.max()),'worst_frame_p99':float(np.quantile(rat,.99,axis=1).max()),'worst_frame_p01':float(np.quantile(rat,.01,axis=1).min()),'p99_central':float(np.quantile(rat[:,central],.99,axis=1).max()),'max_central':float(rat[:,central].max()),'index_extreme':[int(idx[0]),int(idx[1])]}
  positions[key]=pos;ratios[key]=rat
 i,k=reports['original']['index_extreme'];drs={key:float(rr_[i,k]*L0[k]*1000) for key,rr_ in ratios.items()}
 reports['worst_historic_edge']={'tick':i,'rest_midpoint_m':center[k].tolist(),'rest_mm':float(L0[k]*1000),'pose_old_mm':drs['original'],'pose_new_mm':drs['candidate']}
 # make close-range technical view sampled at confirmed maximal stretching tick, using source triangles not a picture generator.
 if profile=='normal':
  Funiq=a.ii[a.F];mask0=(np.abs(rr[:,0])<.220)&(rr[:,1]>.625)&(rr[:,1]<1.035)
  use=mask0[Funiq].all(1)&np.isin(Funiq,v).all(1);FF=np.searchsorted(v,Funiq[use])
  np.savez_compressed(p/'technical-pose-reference.npz',F=FF,R=q,old=positions['original'][i],new=positions['candidate'][i],edge=e[k],tick=i)
 bundle[profile]={'physics_ticks':len(a.D['soles']),'edges_measured':len(e),'topology':topo,'computed':reports}
 print('NATIVE_RESULT',profile, reports,flush=True)
(p/'verified-native.json').write_text(json.dumps(bundle,indent=2)+'\n')
