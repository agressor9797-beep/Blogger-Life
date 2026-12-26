from hair_gradient63 import parse,attr,calculate
import numpy as np,sys
from pathlib import Path
for src in sorted((Path(sys.argv[1])/'data/studio').glob('*.glb')):
 dest=Path(sys.argv[2])/'data/studio'/src.name
 j,b=parse(src);k,c=parse(dest)
 assert j==k
 a=j['meshes'][0]['primitives'][0]['attributes']
 p,u,t,g=calculate(j,b);q,v,s,h=calculate(k,c)
 assert np.array_equal(t,s) and np.array_equal(u,v)
 assert np.array_equal(attr(j,b,a['TEXCOORD_0']),attr(k,c,a['TEXCOORD_0']))
 assert np.isfinite(q).all() and np.isfinite(h).all()
 def area(x):
  d=x[t];return np.linalg.norm(np.cross(d[:,1]-d[:,0],d[:,2]-d[:,0]),axis=1)
 assert not np.any((area(q)<1e-14)&(area(p)>=1e-14))
 assert np.max(abs(np.linalg.norm(attr(k,c,a['NORMAL']),axis=1)-1))<.005
 print(src.stem,'OK',len(q),len(s),'bounds delta mm',np.round(np.maximum(np.max(q,0)-np.max(p,0),np.min(p,0)-np.min(q,0))*1000,3))
