"""Verify strict #40 -> #41 boundaries, including all avatar/motion/save assets."""
from refit_upper40 import surfaces,stream,GLB
from pathlib import Path
import numpy as np,sys,json,hashlib
base,out=map(Path,sys.argv[1:3])
def files(d):
 return {p.relative_to(d) for p in d.rglob('*') if p.is_file() and not p.relative_to(d).parts[0].startswith('.')}
lhs,rhs=files(base),files(out)
assert lhs==rhs,(lhs-rhs,rhs-lhs)
expected={Path('data/one.glb'),Path('data/batch1/tennisdress.json'),Path('data/batch1/sportbra.json')}
changed={p for p in lhs if hashlib.sha256((base/p).read_bytes()).digest()!=hashlib.sha256((out/p).read_bytes()).digest()}
assert changed==expected,changed
A,B=GLB(base/'data/one.glb'),GLB(out/'data/one.glb')
assert A.doc.keys()==B.doc.keys()
for k in A.doc:
 if k!='accessors':assert A.doc[k]==B.doc[k],k
assert len(A.doc['accessors'])==len(B.doc['accessors'])
shirt=surfaces(A,'shirt')[0];pidx=shirt['attributes']['POSITION']
edited=[shirt['attributes'][k] for k in ('POSITION','NORMAL','WEIGHTS_0')]
for i,(l,r) in enumerate(zip(A.doc['accessors'],B.doc['accessors'])):
 assert l==r or i==pidx and {k:v for k,v in l.items() if k not in ('min','max')}=={k:v for k,v in r.items() if k not in ('min','max')}
 if i not in edited:
  v=A.doc['bufferViews'][l['bufferView']];o=v.get('byteOffset',0);nn=v['byteLength'];assert A.bin[o:o+nn]==B.bin[o:o+nn],i
sg=shirt['attributes']['WEIGHTS_0'];a,b=A.acc(sg),B.acc(sg);assert np.allclose(a.sum(1),b.sum(1),atol=2e-6) and b.min()>=0 and b.max()<=1.0001
print('PASS: only 3 assets differ. All',len(lhs)-3,'other runtime files byte-identical; One body incl face, rig, original shape accessors identical.')
for k in ['shirt','tennisdress','sportbra']:
 if k=='shirt':
  ia=shirt['attributes'];l=A.acc(ia['POSITION']);r=B.acc(ia['POSITION']);f=A.acc(shirt['indices']).reshape(-1,3)
 else:
  pp=Path('data/batch1')/(k+'.json');p,f=stream(base/pp,20);q,t=stream(out/pp,20)
  assert np.array_equal(f,t) and np.array_equal(p[:,6:16],q[:,6:16]) and np.array_equal(p[:,19],q[:,19]);l=p[:,:3];r=q[:,:3]
  if k=='tennisdress':
   take=l[:,1]<.84;assert np.array_equal(p[take],q[take]);print('PASS: lower skirt hem byte-identical;',take.sum(),'vertices.')
 a0=np.cross(l[f[:,1]]-l[f[:,0]],l[f[:,2]]-l[f[:,0]]);a1=np.cross(r[f[:,1]]-r[f[:,0]],r[f[:,2]]-r[f[:,0]])
 keep=np.linalg.norm(a0,axis=1)>1.e-7
 cs=np.einsum('ij,ij->i',a0[keep],a1[keep])/(np.linalg.norm(a0[keep],axis=1)*np.linalg.norm(a1[keep],axis=1)).clip(1e-14)
 print(k,'triangle faces',len(f),'nontrivial',keep.sum(),'reversed',sum(cs<0),'area-normal cosine p01/median',np.percentile(cs,[1,50]).round(4))
 assert np.min(cs)>.0,(k,'face reversal')
