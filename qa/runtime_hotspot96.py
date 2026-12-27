"""Numerical collision on actual packed runtime ArrayMesh shape & weight data read in Godot 4.5.1."""
import numpy as np,json
from pathlib import Path
from mathutils import Vector
from mathutils.bvhtree import BVHTree
rt=Path(__file__).resolve().parents[2];q=Path(__file__).parent
j=json.load(open(Path(__file__).resolve().parent.parent/'rig.json'));bn=[a[0] for a in j['bones']];inv=np.linalg.inv(np.asarray([b[2] for b in j['bones']]).reshape(-1,4,4))
f=open(Path(__file__).resolve().parent.parent/'body.bin','rb')
def arr(f,t):return np.frombuffer(f.read(int.from_bytes(f.read(4),'little')),dtype=t)
for t in ('f','i','i','f'):arr(f,t)
names=f.read().decode().splitlines();f.close();mapbone=np.asarray([bn.index(n) for n in names])
def read(tag,k):
 f=open(q/'runtime_mesh'/f'{tag}-{k}.bin','rb')
 P=arr(f,'f').reshape(-1,3);T=arr(f,'i').reshape(-1,3)[:,[0,2,1]];B=arr(f,'i').reshape(len(P),-1);W=arr(f,'f').reshape(len(P),-1);f.close()
 return (np.c_[P,np.ones(len(P))],T,mapbone[B],W)
def pose(m,asset):
 p,t,b,w=asset
 v=(np.einsum('nkij,nj->nki',m[b],p)*w[:,:,None]).sum(1)[:,:3]/np.maximum(1e-10,w.sum(1))[:,None]
 return v,t,BVHTree.FromPolygons(v.tolist(),t.tolist(),all_triangles=True)
def qa(b,part):
 bv,t,bt=b;v,ts,tr=part
 ix=sorted({i for i,j in tr.overlap(bt)})
 if not ix:return dict(hits=0,area_pct=0,depth_mm=0)
 near=sorted({int(i) for i in ts[ix].flatten()})
 deep=0;worst=None;hot=[]
 for i in near:
  pt=Vector(v[i]);x,n,j,d=bt.find_nearest(pt);d=(pt-x).dot(n)
  if d<deep:deep=d;worst=v[i].tolist()
  if d<-.001:hot.append((float(d),int(i),v[i].tolist(),tuple(x),tuple(n)))
 areas=.5*np.linalg.norm(np.cross(v[ts[:,1]]-v[ts[:,0]],v[ts[:,2]]-v[ts[:,0]]),axis=1)
 return dict(hits=len(ix),area_pct=float(100*areas[ix].sum()/max(1e-10,areas.sum())),depth_mm=float(-deep*1000),worst=worst,hotspots=sorted(hot)[:20])
out={}
for tag in ['strong','full']:
 assets={k:read(tag,k) for k in ('Body','Top','Short')};out[tag]={}
 for frame in [1,11,25,37,49,61,75]:
  M=np.asarray(j['frames'][frame-1]).reshape(-1,4,4)@inv if frame else np.repeat(np.eye(4)[None],len(bn),axis=0)
  a={k:pose(M,v) for k,v in assets.items()}
  i={k:qa(a['Body'],a[k]) for k in ('Top','Short')};out[tag][frame]=i
  print(tag,frame,[(k,r['hits'],round(r['area_pct'],3),round(r['depth_mm'],2)) for k,r in i.items()],flush=True)
(q/'runtime-hotspots96.json').write_text(json.dumps(out,indent=2))
