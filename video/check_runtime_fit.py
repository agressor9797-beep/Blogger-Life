"""Numerical collision check of actual #96 Godot gameplay sampled poses with production mesh and exact morph data.
No body deletion or shader mask. Distances signed along original body's outward-normal, intersections exact BVH triangle pairs."""
import json,sys,numpy as np,math
from pathlib import Path
from mathutils import Vector
from mathutils.bvhtree import BVHTree
HERE=Path(__file__).parent.resolve()
r=HERE/'runtime';art=HERE.parent/'art'/'ivory96'
def loadm(i):
 f=open(r/(str(i)+'.bin'),'rb')
 n=int.from_bytes(f.read(4),'little');c=int.from_bytes(f.read(4),'little');assert n==1 and c==13,(n,c)
 def arr(t):return np.frombuffer(f.read(int.from_bytes(f.read(4),'little')),dtype=t)
 P=arr('f').reshape(-1,3);T=arr('i').reshape(-1,3)[:,::-1];B=arr('i').reshape(len(P),-1);W=arr('f').reshape(len(P),-1);f.close()
 key='body' if i==0 else ('IvoryTop' if i==1 else 'IvoryShort')
 if i!=0:
  bin=np.fromfile(art/(key+'.bin'),dtype='uint32',count=2)
  n0,ni=map(int,bin);x=np.fromfile(art/(key+'.bin'),offset=8,count=29*n0,dtype=np.float32).reshape(n0,29)
  assert len(P)==n0 and np.abs(P-x[:,:3]).max()<.000001, f'base mismatch {key}'
  assert np.max(np.abs(B-x[:,14:18]))==0
  assert np.max(np.abs(W-x[:,18:22]))<.001
 filename=r/'body-targets.bin' if i==0 else art/(key+'-targets.bin')
 h=np.fromfile(filename,count=2,dtype=np.uint32);assert int(h[0])==len(P) and h[1]==13
 tg=np.fromfile(filename,offset=8,dtype=np.float32).reshape(13,len(P),3)-P[None,:,:]
 print('QA MESH',key,len(P),len(T),'morphs',tg.shape,'max morph',np.linalg.norm(tg,axis=2).max(),flush=True)
 return key,P,T.tolist(),T,B,W,tg
models=[loadm(i) for i in range(3)]
raw=json.load(open(r/'runtime_poses.json'))
frames=raw['frames']
def evalm(model,M,values):
 name,P,T,tri,B,W,tg=model
 p=P+np.einsum('m,mni->ni',values,tg,optimize=True)
 A=M[B]
 q=(np.einsum('nkij,nj->nki',A,np.c_[p,np.ones(len(p))])*W[:,:,None]).sum(1)[:,:3]/np.maximum(.00001,W.sum(1))[:,None]
 return q
out=[]
for k,frame in enumerate(frames):
 M=np.asarray(frame['pose']).reshape(-1,4,4);pts=[evalm(m,M,weights) for m,weights in zip(models,frame['weights'])]
 b=pts[0];tree=BVHTree.FromPolygons(b.tolist(),models[0][2],all_triangles=True)
 result={'label':frame['label'],'k':frame['k'],'yaw':frame['yaw'],'pos':frame['pos'],'visible':frame['visible']}
 for j,name in ((1,'IvoryTop'),(2,'IvoryShort')):
  vs=pts[j];tri=models[j][3];tr=BVHTree.FromPolygons(vs.tolist(),models[j][2],all_triangles=True);ht=sorted({x for x,y in tr.overlap(tree)})
  hit_ids=np.unique(tri[ht].ravel()) if ht else np.zeros(0,int)
  area=np.linalg.norm(np.cross(vs[tri[:,1]]-vs[tri[:,0]],vs[tri[:,2]]-vs[tri[:,0]]),axis=1)*.5
  sdf=[]
  for i in hit_ids:
   p=Vector(vs[i]);q,n,_,_=tree.find_nearest(p);sdf.append(((p-q).dot(n),int(i)))
  sdf.sort();depth=0 if not sdf else max(0,-sdf[0][0])*1e3
  result[name]={'hit_tri':len(ht),'area_pct':float(area[ht].sum()/max(area.sum(),1e-8)*100),'deep_mm':depth,'worst_bind':models[j][1][sdf[0][1]].tolist() if sdf else None,'worst_pose':vs[sdf[0][1]].tolist() if sdf else None}
 out.append(result)
 print('Frame',k,result['label'],result['k'],'yaw',round(result['yaw'],2),'top',result['IvoryTop']['hit_tri'],round(result['IvoryTop']['deep_mm'],2),'short',result['IvoryShort']['hit_tri'],round(result['IvoryShort']['deep_mm'],2),flush=True)
json.dump(out,open(r/'collision_runtime.json','w'),indent=2)
