"""Checks actual exported Godot shape-key/pose streams using a nearest-triangle BVH.
Usage: blender -b -t 1 --python tools/linen_source/measure_fit.py -- qa_linen/captured
The inside sign is local to the oriented body triangle (not a watertight volume).
No masks are applied to the fitting form. Measures garment-to-body only."""
import os,sys,json,struct,pathlib
from mathutils.bvhtree import BVHTree
import numpy as np
D=pathlib.Path(sys.argv[-1]);J=json.loads((D/'capture.json').read_text()); meshes=J['meshes'];cache={}
def surface(k,body):
 if (k,body) not in cache:
  with open(D/(f'{k}@{body}.bin'),'rb') as f:
   out=[]
   for i in range(meshes[k]['surfaces']):
    row=[]
    for dt,n in [('f4',3),('f4',3),('f4',3),('f4',2),('i4',4),('f4',4),('i4',3)]:
     size=struct.unpack('<I',f.read(4))[0];row.append(np.frombuffer(f.read(size),dt).reshape((-1,n)))
    out.append(row)
   cache[k,body]=out
 return cache[k,body][0]
def aff(x):
 a=np.array(x).reshape(-1,3,4);return np.concatenate([a,np.broadcast_to([0,0,0,1],(len(a),1,4))],axis=1)
def skin(k,c):
 orig,m,normal,uv,b,w,ix=surface(k,c['body']);names=meshes[k]['bones']
 A=(aff([c['bones'][x] for x in names])@aff(meshes[k]['inv']))[:,:3,:];p=np.zeros_like(m);n=np.zeros_like(normal)
 for i in range(4):
  M=A[b[:,i]];p+=(np.einsum('nij,nj->ni',M[:,:,:3],m)+M[:,:,3])*w[:,i,None];n+=np.einsum('nij,nj->ni',M[:,:,:3],normal)*w[:,i,None]
 return orig,p,n,ix
counts={};worst={};W={};maxgap={}
for c in J['captures']:
 if c['phase'] not in ['idle','start','turn','walk','walk_b','rig_seated','rig_squat','at_desk','phone']:continue
 orig,v,n,ix=skin('body',c)
 keep=(orig[ix,1].max(1)>.73)&(orig[ix,1].min(1)<1.465)
 ix=ix[keep];tri=v[ix];normal=np.cross(tri[:,1]-tri[:,0],tri[:,2]-tri[:,0]);normal/=np.maximum(np.linalg.norm(normal,axis=1,keepdims=True),1e-14)
 normal*=np.sign(np.sum(normal*n[ix].mean(1),axis=1,keepdims=True));bvh=BVHTree.FromPolygons(v.tolist(),ix.tolist(),all_triangles=True)
 ixbody=ix.copy()
 for k in (['Luna','Iris'] if c['set']=='base-underwear' else ['Satin']):
  o,p,n,ix=skin(k,c)
  for name,cond in ([('SatinTop',o[:,1]>1.10),('SatinBottom',o[:,1]<1.1)] if k=='Satin' else [(k,o[:,1]>0)]):
   ids=np.flatnonzero(cond)[::7]; ds=[];pos=[];sources=[]
   for i in ids:
    q,_,j,d=bvh.find_nearest(p[i]);ds.append(d*np.sign((p[i]-q)@normal[j]));pos.append(i);sources.append(j)
   d=1000*np.array(ds);i=d.argmin();sig=(name,c['body'],c['phase'])
   counts[sig]=[len(d),int(sum(d< -2)),round(float(d.min()),2),round(float(np.percentile(d,1)),2),round(float(np.percentile(d,95)),2)]
   if min(d)<worst.get(name,1e4):worst[name]=min(d);W[name]=[sig,o[ids[i]].tolist(),orig[ixbody[sources[i]]].mean(0).tolist()]
   maxgap[name]=max(maxgap.get(name,0),float(np.percentile(d,95)))
for nm in W:
 vals=[x for k,x in counts.items() if k[0]==nm];print(nm,'n',sum(x[0] for x in vals),'<-2mm',sum(x[1] for x in vals),'worst',worst[nm],W[nm],'95th max gap',maxgap[nm],flush=True)
(D/'underwear_clearance.json').write_text(json.dumps({'columns':['sampled_vertices','under_-2mm','min_mm','p01_mm','p95_mm'],'rows':[list(k)+v for k,v in counts.items()]},indent=1))
