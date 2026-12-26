import os,sys,struct,json,zipfile,hashlib
from pathlib import Path
import numpy as np
z=zipfile.ZipFile(sys.argv[1]);pr=Path(sys.argv[2]);prefix=next(x.rsplit('/one.glb',1)[0].rsplit('/data',1)[0]+'/' for x in z.namelist() if x.endswith('/data/one.glb'))
changed=[];missing=[];same=0
for f in z.namelist():
 if not f.startswith(prefix) or f.endswith('/'):continue
 name=f[len(prefix):];c=pr/name
 if not c.is_file():missing.append(name)
 elif c.read_bytes()!=z.read(f):changed.append(name)
 else:same+=1
class GLB:
 def __init__(self,src):
  n=struct.unpack_from('<I',src,12)[0];self.j=json.loads(src[20:20+n]);self.b=src[28+n:];self.accessors=self.j['accessors']
 def acc(self,idx):
  a=self.accessors[idx];v=self.j['bufferViews'][a['bufferView']];ct=a['componentType'];cols={'VEC3':3,'VEC4':4,'VEC2':2,'SCALAR':1,'MAT4':16}[a['type']];dt=np.dtype({5126:'<f4',5120:'<i1',5121:'<u1',5123:'<u2',5125:'<u4'}[ct]);return np.ndarray((a['count'],cols),dt,self.b,offset=v.get('byteOffset',0)+a.get('byteOffset',0),strides=(v.get('byteStride',cols*dt.itemsize),dt.itemsize))
old=GLB(z.read(prefix+'data/one.glb'));new=GLB((pr/'data'/'one.glb').read_bytes());pa=old.j['meshes'][0]['primitives'][0]['attributes']
accessor_diff=[i for i in range(len(old.accessors)) if not np.array_equal(old.acc(i),new.acc(i))]
assert old.j==new.j, 'serialized One glTF manifest changed'
assert set(accessor_diff)<=set([pa['POSITION'],pa['NORMAL']]), accessor_diff
a=old.acc(pa['POSITION']);b=new.acc(pa['POSITION']);d=b-a;mask=np.any(d!=0,axis=1);g=a[mask]
assert not missing and np.max(np.abs(d[:,:2]))==0
assert np.max(np.abs(g[:,0]))<=.0791 and np.min(g[:,1])>=.895 and np.max(g[:,1])<=1.414 and np.max(g[:,2])<0.0
print('range',d[:,2].min(),d[:,2].max(),file=sys.stderr);assert 0.006 < np.max(np.abs(d[:,2])) <.007
print(json.dumps({'unchanged_source_files':same,'changed_source_files':changed,'missing':missing,'identical_One_gltf_manifest':True,'changed_accessors':accessor_diff,'unchanged_accessors':len(old.accessors)-len(accessor_diff),'rest_spine_vertices_changed':len(g),'depth_delta_mm':round(1000*float(np.max(d[:,2])),4),'region_min':g.min(axis=0).tolist(),'region_max':g.max(axis=0).tolist()},ensure_ascii=False,indent=2))
