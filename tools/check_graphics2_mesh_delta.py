from pathlib import Path
import json,struct,sys
import numpy as np
def glb(path):
 d=Path(path).read_bytes()
 size=struct.unpack_from('<I',d,12)[0]
 desc=json.loads(d[20:20+size]); bindata=memoryview(d)[28+size:]
 def read(i):
  a=desc['accessors'][i];v=desc['bufferViews'][a['bufferView']];n={'VEC3':3,'VEC2':2,'VEC4':4,'SCALAR':1,'MAT4':16}[a['type']]
  t=np.dtype({5121:'u1',5123:'<u2',5125:'<u4',5126:'<f4'}[a['componentType']])
  o=v.get('byteOffset',0)+a.get('byteOffset',0)
  return np.ndarray((a['count'],n),dtype=t,buffer=bindata,offset=o,strides=(v.get('byteStride',n*t.itemsize),t.itemsize))
 return desc,read
old,a=glb(sys.argv[1]);new,b=glb(sys.argv[2])
for k in ('nodes','skins','animations'):
 assert old.get(k)==new.get(k),f'{k} changed'
for ma,mb in zip(old['meshes'],new['meshes'],strict=True):
 for j,(pa,pb) in enumerate(zip(ma['primitives'],mb['primitives'],strict=True)):
  x,y=a(pa['attributes']['POSITION']),b(pb['attributes']['POSITION'])
  d=np.linalg.norm(x-y,axis=1); active=d>1e-7
  for k in ('TEXCOORD_0','JOINTS_0','WEIGHTS_0'):
   if k in pa['attributes']: assert np.array_equal(a(pa['attributes'][k]),b(pb['attributes'][k])),(ma.get('name'),j,k)
  assert np.array_equal(a(pa['indices']),b(pb['indices'])),(ma.get('name'),j,'triangles changed')
  if active.any():print(ma.get('name'),j,int(active.sum()),str(np.min(x[active],axis=0)),str(np.max(x[active],axis=0)),round(float(d.max()),4))
