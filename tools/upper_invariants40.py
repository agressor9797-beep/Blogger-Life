"""Verifies garments retained their UVs, face indices, vertex weights, assignments,
texture maps, lower skirt and linen sections; no changed vertices behind the character.
Run from the merged full-source tree: python tools/upper_invariants40.py #39/project #40/project
"""
from pathlib import Path
import numpy as np,sys,json,base64,struct
from sculpt_atelier38 import GLB
base,out=map(Path,sys.argv[1:3])
def surfaces(g,n):
 node=next(o for o in g.doc['nodes'] if o.get('name')==n and 'mesh' in o)
 return g.doc['meshes'][node['mesh']]['primitives']
def stream(path,dim):
 buf=base64.b64decode(json.loads(path.read_text())['stream']);n,ni=struct.unpack_from('<II',buf);return np.frombuffer(buf,'<f4',n*dim,8).reshape((n,dim)),buf[8+4*dim*n:]
for fname in ['one','kit']:
 a=GLB(base/f'data/{fname}.glb');b=GLB(out/f'data/{fname}.glb')
 for node in a.doc['nodes']:
  k=node.get('name')
  if 'mesh' not in node:continue
  for i,(l,r) in enumerate(zip(surfaces(a,k),surfaces(b,k))):
   if k=='body' and i==0:continue
   can=k in ['shirt','Haze','Cloud','Noir','Rider']
   assert l['material']==r['material'] and np.array_equal(a.acc(l['indices']),b.acc(r['indices'])),k
   for key,i in l['attributes'].items():
    p=a.acc(i);q=b.acc(r['attributes'][key])
    if not(can and key in ['POSITION','NORMAL','TANGENT']):
     assert np.array_equal(p,q),(k,key)
    elif key=='POSITION':
     select=(p[:,1]<1.1)|(p[:,1]>1.375)|(p[:,2]<-.002)
     assert np.array_equal(p[select],q[select]),k
for k in ['Luna','Satin','SatinTucked','Iris','IrisTucked','sportbra','tennisdress','sunvisor']:
 court=k in ['sportbra','tennisdress','sunvisor'];d='batch1' if court else 'linen';dim=20 if court else 18;name=f'data/{d}/{k}.json'
 p,f=stream(base/name,dim);q,ff=stream(out/name,dim)
 assert f==ff and np.array_equal(p[:,6:16] if court else p[:,6:],q[:,6:16] if court else q[:,6:]),k
 fix=(p[:,1]<1.1)|(p[:,1]>1.375)|(p[:,2]<-.002)
 assert np.array_equal(p[fix],q[fix]),k
 if k in ['Iris','IrisTucked','sunvisor']:assert np.array_equal(p,q)
for p in (base/'data').rglob('*'):
 if p.is_file() and p.suffix.lower() in ['.png','.jpg','.webp','.gdshader']:
  assert p.read_bytes()==(out/p.relative_to(base)).read_bytes(),p.name
print('PASS: all garment triangle order, UV & joints/weights, saved panel masks, positions outside anterior edit band, lower pieces and texture files are identical to #39.')
