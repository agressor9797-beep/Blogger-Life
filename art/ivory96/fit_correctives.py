"""Garment-only corrective shapes for actual One poses. Inputs are exact packed Godot data.
Local normal constraints are solved in original bind space, without changing body or animation.
Positive figure-specific and idle channels are deliberately zero in the approved neutral walk.
"""
from pathlib import Path
import numpy as np,json
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from collections import defaultdict
A=Path(__file__).resolve().parent
S=A.parents[1];r=S/'video/runtime';q=S/'qa/runtime_mesh'
def a(f,t):return np.frombuffer(f.read(int.from_bytes(f.read(4),'little')),dtype=t)
def data(p,with_header=False):
 with open(p,'rb') as f:
  if with_header:f.read(8)
  P=a(f,'f').reshape(-1,3);T=a(f,'i').reshape(-1,3)[:,::-1];B=a(f,'i').reshape(len(P),4);W=a(f,'f').reshape(len(P),4)
 return P,T,B,W
def targets(p,P):
 n,k=np.fromfile(p,'u4',2);return np.fromfile(p,'f',offset=8).reshape(k,n,3)-P[None,:,:]
body=data(r/'0.bin',True);top=data(r/'1.bin',True)
bd=targets(r/'body-targets.bin',body[0]);td=targets(A/'IvoryTop-targets.bin',top[0])
raw=np.fromfile(A/'IvoryTop.bin','f',offset=8,count=29*len(top[0])).reshape(-1,29)
# Weld UV splits to exactly shared correction vectors; do not alter original fitted weights.
ids=np.round(top[0]*1e6).astype(int);uk,imap=np.unique(ids,axis=0,return_inverse=True)
Nv=len(uk);T=top[1]
a0=imap[T[:,[0,1,1,2,2,0]].ravel()[::2]]
a1=imap[T[:,[0,1,1,2,2,0]].ravel()[1::2]]
pairs=np.unique(np.vstack([np.c_[a0,a1],np.c_[a1,a0]]),axis=0)
pairs=pairs[pairs[:,0]!=pairs[:,1]]
ea,eb=pairs.T;degree=np.maximum(1,np.bincount(ea,minlength=Nv))
centers=np.zeros((Nv,3));np.add.at(centers,imap,top[0]);centers/=np.bincount(imap)[:,None]
def affine(M,B,W):
 return np.einsum('nkij,nk->nij',M[B],W,optimize=True)
def pose(P,C):return np.einsum('nij,nj->ni',C[:,:3,:3],P)+C[:,:3,3]
def make(Pbody,Ptop,M,alpha,label):
 b=pose(Pbody,affine(M,body[2],body[3]));tr=BVHTree.FromPolygons(b.tolist(),body[1].tolist(),all_triangles=True)
 g=affine(M,top[2],top[3]);C=g[:,:3,:3];return {'tree':tr,'xyz':pose(Ptop,g),'C':C,'a':alpha,'label':label}
def check(case,D,updates=None):
 C=case['C'];xs=case['xyz']+case['a']*np.einsum('nij,nj->ni',C,D[imap]);tr=BVHTree.FromPolygons(xs.tolist(),T.tolist(),all_triangles=True)
 hits=sorted({i for i,j in tr.overlap(case['tree'])})
 if not hits:return 0,0.
 ix=np.unique(T[hits].ravel());worst=0.
 if updates is not None:
  proposals=defaultdict(list)
  for i in ix:
   x=Vector(xs[i]);pt,nn,_,_=case['tree'].find_nearest(x)
   sd=(x-pt).dot(nn);worst=min(worst,sd)
   # A tiny safety gap covers near-contact triangle interiors. Recover bind-space normal.
   required=min(.014,.0021-sd)
   if required<=0:continue
   n=np.array(nn);g=case['a']*(C[i].T@n)
   d=g*(required/max(np.dot(g,g),1e-10))
   proposals[imap[i]].append(d)
  for wi,ls in proposals.items():
   ls=np.asarray(ls)
   # Multiple UV corner records represent one physical vertex.
   updates[wi].append(ls.mean(0))
 else:
  for i in ix:
   x=Vector(xs[i]);p,n,_,_=case['tree'].find_nearest(x);worst=min(worst,(x-p).dot(n))
 return len(hits),-worst*1000
def smooth(D,p):
 av=np.zeros_like(D);np.add.at(av,ea,D[eb]);av/=degree[:,None]
 return D*(1-p)+av*p
def solve(name,cases,maxmm=.032):
 # Intersect local half-space constraints with repeated closest-surface checks,
 # smooth only the correction field over adjacent cloth vertices.
 D=np.zeros((Nv,3));best=D.copy();bestval=1e9
 for k in range(24):
  stats=[];allp=defaultdict(list)
  # sequential projection across poses; small edits, retain best tested result
  for c in cases:
   stat=check(c,D,allp);stats.append(stat)
  score=sum(x[0] for x in stats)+sum(x[1] for x in stats)*1.5
  if score<bestval:
   bestval=score;best=D.copy()
  print(name,k,'hits',sum(x[0] for x in stats),'max',max(x[1] for x in stats),'maxdelta',np.linalg.norm(D,axis=1).max()*1000,flush=True)
  if not score:break
  for wi,li in allp.items():
   li=np.asarray(li);p=li[np.argmax(np.linalg.norm(li,axis=1))];v=li.mean(0)*.35+p*.65
   D[wi]+=v*.83
  # Gentle propagation to adjacent rings, prevent isolated spikes at the overlap boundary.
  D=smooth(D,.32 if k<9 else .10)
  norm=np.linalg.norm(D,axis=1);D*=np.minimum(1,maxmm/np.maximum(norm,1e-10))[:,None]
 D=best
 final=[check(c,D) for c in cases]
 out=A/(name+'.bin');D[imap].astype('<f4').tofile(out)
 print('FINAL',name,final,'maxmm',np.max(np.linalg.norm(D,axis=1))*1000,flush=True)
 return {'name':name,'file':out.name,'samples':len(cases),'hits':sum(i[0] for i in final),'max_penetration_mm':max(i[1] for i in final)}
rawframes=json.load(open(r/'runtime_poses.json'))['frames']
cases=[]
# Actual idle and stopping at default body parameters; no static rest changes.
for f in rawframes:
 if f['label'] not in ['idle','stop']:continue
 w=f['weights'];pb=body[0]+np.einsum('m,mni->ni',w[0],bd);pt=top[0]+np.einsum('m,mni->ni',w[1],td)
 c=make(pb,pt,np.asarray(f['pose']).reshape(-1,4,4),1.,f['label']+str(f['k']))
 if check(c,np.zeros((Nv,3)))[0]:cases.append(c)
print('idle pose cases',len(cases),flush=True)
rows=[solve('IvoryPoseIdle',cases,maxmm=.036)]
# Supported athletic/full body controls, tested with existing captured Walk02.
j=json.load(open(S/'rig.json'));bn=[a[0] for a in j['bones']]
inv=np.linalg.inv(np.asarray([b[2] for b in j['bones']]).reshape(-1,4,4))
with open(S/'body.bin','rb') as f:
 for t in ('f','i','i','f'):a(f,t)
 names=f.read().decode().splitlines()
mapping=[bn.index(n) for n in names]
for tag,channel,alpha in [('strong','IvoryFitAthletic',.65277779),('full','IvoryFitFull',.75806451)]:
 ppb=data(q/(tag+'-Body.bin'))[0];ppt=data(q/(tag+'-Top.bin'))[0]
 cases=[]
 for fr in [0,1,11,25,37,49,61,75]:
  M=np.asarray(j['frames'][fr-1]).reshape(-1,4,4)@inv if fr else np.repeat(np.eye(4)[None],len(bn),axis=0)
  cases.append(make(ppb,ppt,M[mapping],alpha,tag+str(fr)))
 rows.append(solve(channel,cases,maxmm=.034))
(A/'Top-fit-correctives.json').write_text(json.dumps(rows,indent=2))
