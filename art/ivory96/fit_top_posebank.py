"""One95 Ivory top garment action pose bank. Fits sampled actual Godot4.5.1 skin matrices.
Spatial smoothing acts only on welded garment delta vertices; original bind geometry never changes.
The selector uses two closest 12-bone action signatures; ordinary walking uses no bank channels.
Exports raw rest-space float32 delta arrays and pose bank metadata."""
from pathlib import Path
import numpy as np,json
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from collections import defaultdict
A=Path(__file__).resolve().parent
S=A.parents[1];r=S/'video/runtime'
# Reuse tested geometric solver functions with no side effects; earlier script only defines these functions until rawframes.
src=(A/'fit_correctives.py').read_text();exec(src.split('rawframes=json.load')[0])
rawframes=json.load(open(r/'runtime_poses.json'))['frames']
LABELS=['desk','fridge','rest','bed_enter','bed','bed_exit']
binds=[0,1,2,3,5,6,7,8,9,10,11,12]
cases=[];base_stats=[]
for f in rawframes:
 label=f['label']
 if label not in LABELS or not all(f['visible']):continue
 w=f['weights'];pb=body[0]+np.einsum('m,mni->ni',w[0],bd);pt=top[0]+np.einsum('m,mni->ni',w[1],td)
 M=np.asarray(f['pose']).reshape(-1,4,4);c=make(pb,pt,M,1.,label+str(f['k']))
 c['f']=f;c['sig']=M[binds].reshape(len(binds),16)[:,:12].ravel()
 c['group']='bedsequence' if label.startswith('bed') else label
 cases.append(c);base_stats.append(check(c,np.zeros((Nv,3))))
sig=np.array([c['sig'] for c in cases]);scale=np.tile([1,1,1,2]*3,len(binds));dist=np.einsum('nij,nij->ni',(sig[:,None,:]-sig[None,:,:])*np.sqrt(scale),(sig[:,None,:]-sig[None,:,:])*np.sqrt(scale))
manifest=[];bankrows=[];selected={};stats0={};ownstats={};qa=[]
def row(idx):
 c=cases[idx];f=c['f'];label=f['label']
 return dict(label=label,k=int(f['k']),signature=c['sig'].astype(np.float32).tolist())
def write():
 (A/'Top-actions.json').write_text(json.dumps(manifest,indent=2))
 (S/'project'/'data'/'ivory96'/'top_pose_bank.json').write_text(json.dumps({'binds':binds,'rows':bankrows},separators=(',',':')))
def solve_one(i):
 c=cases[i];rr=row(i);label=rr['label'];k=rr['k'];name=f'ivoryTopPose_{label}_{k:03d}'
 d=np.zeros((Nv,3));best=d.copy();score=1e9
 before=check(c,d)
 # True zero references improve the interpolation at neutral transitions.
 if before[0]==0:
  rr['name']='';selected[i]=d;bankrows.append(rr);ownstats[i]=before
  write();return
 # Most points remain fixed; only actual intersecting triangle vertices receive
 # nearest-surface constraints, then differential smoothing propagates them across adjacent rings.
 for it in range(34):
  prop=defaultdict(list);hits,deep=check(c,d,prop)
  obj=hits+4.*deep
  if obj<score:score=obj;best=d.copy()
  if hits==0:break
  for wi,li in prop.items():
   ls=np.asarray(li);p=ls[np.argmax(np.linalg.norm(ls,axis=1))];v=ls.mean(0)*.35+p*.65
   d[wi]+=v*.92
  d=smooth(d,.35 if it<7 else .11 if it<17 else .025)
  norm=np.linalg.norm(d,axis=1);d*=np.minimum(1,.044/np.maximum(norm,1e-10))[:,None]
 d=best;after=check(c,d);maximum=float(np.max(np.linalg.norm(d,axis=1))*1000)
 path=A/(name+'.bin');d[imap].astype('<f4').tofile(path)
 rr['name']=name;rr['file']=path.name
 manifest.append({'name':name,'file':path.name,'label':label,'k':k,'signature':rr['signature'],'before_hits':before[0],'before_depth':before[1],'after_hits':after[0],'after_depth':after[1],'max_delta_mm':maximum})
 bankrows.append({x:rr[x] for x in ('label','k','signature','name')});selected[i]=d;ownstats[i]=after
 print('POSEBANK_ANCHOR',i,name,'before',before,'after',after,'max_delta_mm',round(maximum,2),flush=True)
 write()
def predict(i):
 c=cases[i];cand=[j for j in selected if cases[j]['group']==c['group']]
 if not cand:return np.zeros((Nv,3))
 cc=sorted(cand,key=lambda j:dist[i,j])[:2]
 if len(cc)==1:return selected[cc[0]]
 j,k=cc;w=dist[i,k]/max(1e-9,dist[i,j]+dist[i,k]);w=1 if w>.998 else w
 return selected[j]*w+selected[k]*(1-w)
# Seed 2–5 actual anchor phases per action; greedily add worst residual
# frames. The grouped bed phases share one nearest-neighbour selector just as runtime.
for label in LABELS:
 ids=[i for i,c in enumerate(cases) if c['f']['label']==label]
 if not ids:continue
 if label=='bed':chosen=ids
 elif label.startswith('bed_'):chosen=[ids[j] for j in sorted(set([0,len(ids)//4,len(ids)//2,3*len(ids)//4,len(ids)-1]))]
 else:chosen=[ids[j] for j in sorted(set([0,len(ids)//2,len(ids)-1]))]
 # Include worst real penetration case, not necessarily maximum phase severity.
 iw=max(ids,key=lambda x:base_stats[x][1]);chosen.append(iw)
 for i in dict.fromkeys(chosen):
  if i not in selected:solve_one(i)
budget=35
pred={}
for round_id in range(budget+1):
 for i,c in enumerate(cases):
  q=check(c,predict(i));pred[i]=q
 nmax=max(x[1] for x in pred.values()); total=sum(x[0] for x in pred.values())
 print('POSEBANK_EVAL',len(selected),'shapes',len(manifest),'worst_depth_mm',round(float(nmax),2),'sum_hits',total,flush=True)
 cand=[i for i in pred if i not in selected and (pred[i][1]>1.8 or pred[i][0]>35)]
 if not cand or len(manifest)>=budget:break
 # Prioritize actual deep remaining interpenetration, not many negligible grazing triangles.
 i=max(cand,key=lambda x:pred[x][1]*12+pred[x][0]*.15);solve_one(i)
qa=[]
for i,c in enumerate(cases):
 q=pred[i];qa.append({'label':c['f']['label'],'k':c['f']['k'],'before':base_stats[i],'after':q,'is_anchor':i in selected})
(A/'Top-actions-QA.json').write_text(json.dumps(qa,indent=2))
write()
print('POSEBANK_DONE',len(manifest),'targets',len(bankrows),'selector rows',flush=True)
