"""Rebake from Portrait65. Pass original project and destination project paths."""
from hair_gradient63 import parse,attr,calculate
from pathlib import Path
import numpy as np,sys
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
from scipy.ndimage import gaussian_filter1d
from scipy.spatial.transform import Rotation
def unit(d):return d/np.maximum(np.linalg.norm(d,axis=-1,keepdims=True),1.e-10)
def bend(x):
 d=unit(np.diff(x,axis=0))
 return np.rad2deg(np.arccos(np.clip((d[1:]*d[:-1]).sum(1),-1,1)))
def bake(src,dest):
 j,raw=parse(src);b=bytearray(raw)
 p,uv,tri,_=calculate(j,b);a=j['meshes'][0]['primitives'][0]['attributes']
 v=attr(j,b,a['TEXCOORD_0'])
 ids=connected_components(coo_matrix((np.ones(tri.size),(tri.flatten(),np.roll(tri,1,1).flatten())),shape=(len(p),)*2),directed=False)[1]
 out=attr(j,b,a['POSITION']);nor=attr(j,b,a['NORMAL']);tan=attr(j,b,a['TANGENT']) if 'TANGENT' in a else None
 old=[];new=[];count=0;fringe=0
 for i in np.unique(ids):
  m=np.flatnonzero(ids==i); t=v[m];w=len(np.unique(t[:,0]));n=len(np.unique(t[:,1]))
  zone=int(uv[m,0].min())
  if zone not in (1,2,3) or w*n!=len(t) or n<10:continue
  rows=m[np.lexsort((t[:,0],t[:,1]))].reshape(n,w)
  x=p[rows]; c=x.mean(1); f=np.linspace(0,1,n)
  weight=np.clip((f-.32)/.36,0,1);weight=weight*weight*(3-2*weight)
  smooth=gaussian_filter1d(c,.86,axis=0,mode='nearest')
  target=c+weight[:,None]*(smooth-c)
  if src.stem=='Silk' and zone==1 and c[-1,1]>1.35:
   # End short flyaways just outside the cheek. Use the actual incoming tangent.
   k=np.argmin(abs(c[:n//2,1]-1.54)); side=np.sign(c[k,0])
   h=np.linspace(0,1,n-k)[:,None]
   length=.105+.042*(uv[m[0],0]%1)
   end=np.array([side*(.113+.014*np.sin(i)),c[k,1]-length,.086+.012*np.cos(i)])
   d=unit(c[k]-c[k-1])*length
   target[k:]=c[k]+(end-c[k])*h*h*(3-2*h)+d*h*(1-h)**2+np.array([side*.013,-length*.82,.018])*h*h*(h-1)
   fringe+=1
  # Parallel transport the original curved cross sections to the new centreline.
  t0=unit(np.gradient(c,axis=0));t1=unit(np.gradient(target,axis=0))
  axis=np.cross(t0,t1)
  angle=np.arctan2(np.linalg.norm(axis,axis=1),(t0*t1).sum(1))
  rot=Rotation.from_rotvec(unit(axis)*angle[:,None]).as_matrix()
  def turn(y):return np.einsum('ijk,imk->imj',rot,y)
  taper=1.-.33*np.clip((f-.70)/.30,0.,1.)**2
  out[rows]=target[:,None,:]+turn(x-c[:,None,:])*taper[:,None,None]
  nor[rows]=turn(nor[rows])
  if tan is not None:tan[rows,:3]=turn(tan[rows,:3])
  old.extend(bend(c)[n//2:]);new.extend(bend(target)[n//2:]);count+=1
 pos,_,_,grad=calculate(j,b)
 col=attr(j,b,a['COLOR_0']);col[:,:3]=np.clip(np.rint(grad*8+128),0,255)
 assert np.isfinite(pos).all() and np.isfinite(grad).all()
 data=src.read_bytes();dest.write_bytes(data[:-len(b)]+b)
 print(src.stem,'strips',count,'face locks',fringe,'triangles',len(tri),'distal bend p95 deg',round(np.percentile(old,95),2),round(np.percentile(new,95),2))
for src in sorted((Path(sys.argv[1])/'data/studio').glob('*.glb')):
 bake(src,Path(sys.argv[2])/'data/studio'/src.name)
