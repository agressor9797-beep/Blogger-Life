"""Refine problematic fitted anchors using posed skin correspondence and actual intersected triangle interiors.
Bounded localized action-only deltas, no modifications to rest/walk."""
from pathlib import Path
import numpy as np,json
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from collections import defaultdict
A=Path(__file__).resolve().parent
S=A.parents[1];r=S/'video/runtime'
src=(A/'fit_correctives.py').read_text();exec(src.split('rawframes=json.load')[0])
rawframes=json.load(open(r/'runtime_poses.json'))['frames']
poses={(x['label'],x['k']):x for x in rawframes}
mfile=A/'Top-actions.json';manifest=json.loads(mfile.read_text())
# Exact original nearest-body triangles and barycentric correspondence from production mesh authoring.
triID=raw[:,22:25].astype(np.int32);bary=raw[:,25:28];bary/=np.maximum(bary.sum(1),.00001)[:,None]
def add_constraint(c,d,updates):
 C=c['C'];xs=c['xyz']+np.einsum('nij,nj->ni',C,d[imap])
 tr=BVHTree.FromPolygons(xs.tolist(),T.tolist(),all_triangles=True);ht=sorted({i for i,j in tr.overlap(c['tree'])})
 if not ht:return 0,0.
 ix=np.unique(T[ht].ravel());worst=0.
 if updates is None:
  for i in ix:
   x=Vector(xs[i]);pt,nn,_,_=c['tree'].find_nearest(x)
   worst=min(worst,(x-pt).dot(nn))
 else:
  for i in ix:
   x=Vector(xs[i]);pt,nn,_,_=c['tree'].find_nearest(x);sd=(x-pt).dot(nn);worst=min(worst,sd)
   req=min(.014,.0025-sd)
   if req>0:
    g=C[i].T@np.array(nn);updates[imap[i]].append(g*req/max(1e-8,np.dot(g,g)))
  # Correct triangle interiors where existing vertex distances are all positive
  # due the armpit and elbow's concave body surface. Same skin gradient distributed.
  for ids in T[ht]:
   for w in ((1/3,1/3,1/3),(.50,.50,0.),(0.,.50,.50),(.50,0.,.50)):
    w=np.array(w);x=Vector(w@xs[ids]);pt,nn,_,_=c['tree'].find_nearest(x);sd=(x-pt).dot(nn);worst=min(worst,sd)
    req=min(.009,.0018-sd)
    if req<=0:continue
    for i,wi in zip(ids,w):
     if wi<.1:continue
     g=C[i].T@np.array(nn);updates[imap[i]].append(g*req/max(1e-8,np.dot(g,g))*.9)
 return len(ht),max(0.,-worst*1000)
def objective(st):return .25*st[0]+2.5*st[1]**2
def compose(c,pb,pt,M):
 # Transfer the true local cloth-to-surface rest offset with the local skin linear map.
 # This preserves the loose sleeve thickness while recovering from large pose skin collapse.
 Ab=affine(M,body[2],body[3]);qrest=np.einsum('nki,nk->ni',pb[triID],bary)
 posed=pose(pb,Ab);qpose=np.einsum('nki,nk->ni',posed[triID],bary)
 Aref=np.einsum('nkij,nk->nij',Ab[triID,:,:],bary)
 desired=qpose+np.einsum('nij,nj->ni',Aref[:,:3,:3],pt-qrest)
 move=desired-c['xyz'];g=np.linalg.pinv(c['C'])
 d0=np.einsum('nij,nj->ni',g,move)
 # Seed only vertices that genuinely intersect in the uncorrected pose.
 tr=BVHTree.FromPolygons(c['xyz'].tolist(),T.tolist(),all_triangles=True);ht=sorted({i for i,j in tr.overlap(c['tree'])})
 ix=np.unique(T[ht].ravel());D=np.zeros_like(d0);D[ix]=d0[ix]
 S=np.zeros((Nv,3));np.add.at(S,imap,D);S/=np.bincount(imap)[:,None]
 S=smooth(smooth(S,.4),.33);return S
def clamp(D,max=.055):
 norm=np.linalg.norm(D,axis=1);return D*np.minimum(1,max/np.maximum(norm,1e-10))[:,None]
for row in manifest:
 if row['after_depth']<=.8 and row['after_hits']<40:continue
 label,k=row['label'],row['k'];f=poses.get((label,k))
 if f is None:continue
 w=f['weights'];pb=body[0]+np.einsum('m,mni->ni',w[0],bd);pt=top[0]+np.einsum('m,mni->ni',w[1],td)
 M=np.asarray(f['pose']).reshape(-1,4,4);c=make(pb,pt,M,1.,label+str(k))
 d=np.fromfile(A/row['file'],dtype=np.float32).reshape(-1,3)
 D=np.zeros((Nv,3));np.add.at(D,imap,d);D/=np.bincount(imap)[:,None]
 old=add_constraint(c,D,None);best=D.copy();val=objective(old)
 # Two seeds: current individual fit and exact anatomy-correspondence retarget.
 alt=clamp(compose(c,pb,pt,M))
 sa=add_constraint(c,alt,None)
 if objective(sa)<val:D=alt;best=alt.copy();val=objective(sa)
 for it in range(13):
  prop=defaultdict(list);hits,deep=add_constraint(c,D,prop);score=objective((hits,deep))
  if score<val:val=score;best=D.copy()
  if not hits:break
  for wi,li in prop.items():
   ls=np.asarray(li);p=ls[np.argmax(np.linalg.norm(ls,axis=1))];v=ls.mean(0)*.38+p*.62
   D[wi]+=v*.9
  D=smooth(D,.22 if it<5 else .045);D=clamp(D)
 D=best;st=add_constraint(c,D,None)
 # Keep only meaningful verified improvement. Never sacrifice severe depth to triangle count.
 if objective(st)<objective(old):
  D[imap].astype('<f4').tofile(A/row['file']);row['after_hits']=st[0];row['after_depth']=st[1]
  row['max_delta_mm']=float(np.max(np.linalg.norm(D,axis=1))*1000)
 print('REFINED',row['name'],'before',old,'after',st,'max',row['max_delta_mm'],flush=True)
mfile.write_text(json.dumps(manifest,indent=2))
