import sys,json
from pathlib import Path
sys.path.insert(0,'work/tools')
from refit_upper40 import GLB,surfaces
import numpy as np
old,new=[GLB(Path(d)/'project/data/one.glb') for d in ['../Atelier-One-Fit41-source','work']]
for name in ['body','hair','mouth','shirt','shorts','sneakers','Fingernails']:
 for i,pr in enumerate(surfaces(new,name)):
  a=pr['attributes'];p=new.acc(a['POSITION']);n=new.acc(a['NORMAL']);f=new.acc(pr['indices']).reshape(-1,3)
  assert np.isfinite(p).all() and np.isfinite(n).all()
  if 'WEIGHTS_0' in a:assert abs(new.acc(a['WEIGHTS_0']).sum(1)-1).max()<.0001
  if name=='Fingernails':
   print(name,len(p),len(f));continue
  o=surfaces(old,name)[i];q=old.acc(o['attributes']['POSITION'])
  assert np.array_equal(f,old.acc(o['indices']).reshape(-1,3))
  if 'TEXCOORD_0' in a:assert np.array_equal(new.acc(a['TEXCOORD_0']),old.acc(o['attributes']['TEXCOORD_0']))
  if name in ['hair','mouth','sneakers'] or i==1:assert np.array_equal(p,q)
  def cross(x):return np.cross(x[f[:,1]]-x[f[:,0]],x[f[:,2]]-x[f[:,0]])
  flip=((cross(p)*cross(q)).sum(1)<0)&(np.linalg.norm(cross(q),axis=1)>1e-9)
  print(name,i,'verts',len(p),'triangles',len(f),'peak mm',round(float(np.linalg.norm(p-q,axis=1).max()*1000),4),'flip',flip.sum(),'normal error',abs(np.linalg.norm(n,axis=1)-1).max())
