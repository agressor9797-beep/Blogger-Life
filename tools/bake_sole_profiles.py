"""Bake rest-space support hulls from One's real visible footwear, not a proxy rectangle.
From source root: python3 tools/bake_sole_profiles.py (numpy/scipy). Atlas is meters.
Empty-shoe, recolors 1/2, Court, Stride map to the source meshes used by dress().
"""
import json,struct,pathlib,sys
import numpy as np
from scipy.spatial import ConvexHull
from scipy.spatial.transform import Rotation
D=pathlib.Path("project/data")
def load(name):
 b=(D/(name+".glb")).read_bytes(); n=struct.unpack_from("<I",b,12)[0]
 g=json.loads(b[20:20+n]); data=memoryview(b)[28+n:]
 def read(i):
  a=g['accessors'][i];v=g['bufferViews'][a['bufferView']]
  dtype={5126:'<f4',5125:'<u4',5123:'<u2',5121:'u1'}[a['componentType']]
  cols={'SCALAR':1,'VEC3':3,'VEC4':4,'MAT4':16}[a['type']]
  size=np.dtype(dtype).itemsize
  return np.ndarray((a['count'],cols),dtype=dtype,buffer=data,offset=v.get('byteOffset',0)+a.get('byteOffset',0),strides=(v.get('byteStride',size*cols),size))
 def points(key,body=False):
  nd=next(n for n in g['nodes'] if n.get('name')==key)
  pp=[]
  for pr in g['meshes'][nd['mesh']]['primitives'][:1 if body else None]:
   p=read(pr['attributes']['POSITION'])
   if body:
    inds=read(pr['indices']).reshape(-1,3); p=p[np.unique(inds[np.min(p[inds,1],axis=1)<.121])]
   pp.append(p)
  return np.vstack(pp)
 def ankle(side):
  i=next(i for i,n in enumerate(g['nodes']) if n.get('name')=='Foot.'+side)
  parents={ch:i for i,n in enumerate(g['nodes']) for ch in n.get('children',[])}
  p=np.zeros(3)
  while True:
   n=g['nodes'][i];p=Rotation.from_quat(n.get('rotation',[0,0,0,1])).apply(p*np.array(n.get('scale',[1,1,1])))+np.array(n.get('translation',[0,0,0]))
   if i not in parents:break
   i=parents[i]
  return p
 return points,ankle
one,ankle=load("one");kit,_=load("kit")
bare=np.concatenate([np.array(s[2])[:,:3]*.001 for s in json.loads((D/"feet.json").read_text())])
covered=one('body',True)
std=np.concatenate([one('sneakers'),covered]);court=np.concatenate([std,kit('Court')]);stride=kit('Stride')
if __name__=='__main__':
 profiles=[]
 for tag,pts in [('bare',bare),('standard',std),('court',court),('stride',stride)]:
  prof=[]
  for side,sign in [('L',1),('R',-1)]:
   # Map any cross-centre Stride vertices by welded component rather than sign
   # when affected (very few inner eyelets). None are support points.
   p=pts[pts[:,0]*sign>=0];off=ankle(side);p=np.unique(np.round(p-off,7),axis=0)
   hull=ConvexHull(p)
   # All bottom-facing hull vertices: exact minimum in every orientation which
   # keeps the sole below the ankle (including toe-off and heel rocker).
   use=np.unique(hull.simplices[hull.equations[:,1]<0]); bottom=p[use]
   # Floor apex can lie under midsole; add lowest real vertex in every 1cm
   # horizontal column of the underside rather than using the outer hull alone.
   cells={}
   for pt in p[p[:,1]<-.026]:
    key=tuple(np.floor(pt[[0,2]]/.011).astype(int))
    if key not in cells or pt[1]<cells[key][1]:cells[key]=pt
   terrain=np.unique(np.vstack([bottom,list(cells.values())]).round(7),axis=0)
   zz=bottom[bottom[:,1]<np.min(p[:,1])+.045][:,2]
   # Rigid rocker reference must describe posterior/anterior sole, not the shoe collar.
   prof.append(dict(flat=bottom.round(6).tolist(),terrain=terrain.round(6).tolist(),heel=float(zz.min()),toe=float(zz.max()),depth=float(-p[:,1].min()),pivot_y=float(-p[:,1].min()-off[1])))
   print(tag,side,'ankle',off.round(4),'bounds',p.min(0).round(4),p.max(0).round(4),'pivots',zz.min(),zz.max(),'hull',len(bottom),'terrain',len(terrain))
  profiles.append(prof)
 (D/'sole_profiles.json').write_text(json.dumps(profiles,separators=(',',':'))+'\n')
