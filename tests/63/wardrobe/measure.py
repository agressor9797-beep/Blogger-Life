"""Feed this the JSONL emitted by capture_seam.gd, not a bind-pose proxy.
Run blender -b -P measure.py -- probe.jsonl. Normals corrected for Godot CW winding.
"""
import numpy as np,sys,json
from mathutils.bvhtree import BVHTree
from mathutils import Vector
from pathlib import Path
def xforms(data):
 d=np.asarray(data);z=np.broadcast_to(np.eye(4),(len(d),4,4)).copy()
 z[:,:3,:3]=d[:,:3,:].transpose(0,2,1);z[:,:3,3]=d[:,3,:];return z
def prepare(m):
 v=np.c_[m['v'],np.ones(len(m['v']))]
 w=np.zeros((len(v),4));js=np.zeros((len(v),4),dtype='i')
 for vi,row in enumerate(m['w']):
  for i,(j,weight) in enumerate(row):js[vi,i]=j;w[vi,i]=weight
 ip=xforms(m['ip']);rest=np.einsum('nkij,nj->nki',ip[js],v)*w[:,:,None]
 return (np.asarray(m['bones'])[js],rest)
def run(file):
 with open(file) as ff: body,cloth,*frames=map(json.loads,ff)
 mesh=prepare(body);garment=prepare(cloth)
 mask=np.asarray(cloth['region']);idx=np.where(mask)[0];garment=tuple(v[mask] for v in garment)
 faces=np.asarray(body['f'])[:,::-1].tolist();mins=[];depths=[];worst={}
 for frame in frames:
  maps=xforms(frame['bones'])
  def skin(m):
   idx,rest=m
   return np.einsum('nkij,nkj->ni',maps[idx],rest)[:,:3]
  bv=skin(mesh);cv=skin(garment);tree=BVHTree.FromPolygons(bv.tolist(),faces,all_triangles=True);m=[]
  for i,p in enumerate(cv):
   point,no,j,d=tree.find_nearest(Vector(p))
   signed=float((Vector(p)-point).dot(no))*1000.;m.append(signed)
   if not worst or signed<worst['mm']:worst={'mm':signed,'tick':frame['tick'],'state':frame['state'],'cg_vertex':int(idx[i]),'rest':cloth['v'][idx[i]],'normal':list(no)}
  mins.append(min(m));depths+=m
 return {'input':Path(file).name,'frames':len(mins),'seam_vertices':len(idx),'worst':worst,'frames_below_minus_1mm':int(sum(x< -1. for x in mins)),'samples_below_minus_1mm':int(sum(x< -1. for x in depths)),'p01_mm':float(np.percentile(depths,1))}
if __name__=='__main__':
 for f in sys.argv[sys.argv.index('--')+1:]:print('MEASURE',json.dumps(run(f)),flush=True)
