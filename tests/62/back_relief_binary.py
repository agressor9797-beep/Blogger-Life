"""Binary regression: no edits outside two body buffers; exact Blender delta optional.
python tests/62/back_relief_binary.py /path/to/clean/one.glb project/data/one.glb
--reference-npz may be generated using tests/62/export_back_reference.py with Blender.
"""
import argparse,sys,struct,json,hashlib
from pathlib import Path
import numpy as np
sys.path.insert(0,str(Path(__file__).resolve().parents[2]/'tools'))
from back_relief62 import access, EXPECTED
parser=argparse.ArgumentParser(description=__doc__)
parser.add_argument('base');parser.add_argument('game');parser.add_argument('--reference-npz')
args=parser.parse_args()
a=Path(args.base).read_bytes();b=Path(args.game).read_bytes()
assert hashlib.sha256(a).hexdigest()==EXPECTED
assert len(a)==len(b) and a!=b
l=struct.unpack_from('<I',a,12)[0];g=json.loads(a[20:20+l]);off=28+l
assert a[:off]==b[:off]
lo,hi=sorted([(off+g['bufferViews'][g['accessors'][i]['bufferView']].get('byteOffset',0),
 g['bufferViews'][g['accessors'][i]['bufferView']]['byteLength']) for i in (0,1)])
assert a[:lo[0]]==b[:lo[0]] and a[lo[0]+lo[1]:hi[0]]==b[lo[0]+lo[1]:hi[0]] and a[hi[0]+hi[1]:]==b[hi[0]+hi[1]:]
pos=access(a,g,off,0);new=access(b,g,off,0);dp=new-pos
assert np.count_nonzero(dp[:,0])==np.count_nonzero(dp[:,1])==0
mask=dp[:,2]!=0
assert mask.sum()==1058 and np.all(abs(pos[mask,0])<.078) and np.all(pos[mask,2]<-.016)
assert np.all((pos[mask,1]>.896)&(pos[mask,1]<1.413))
assert np.isclose(dp[:,2].max(),.006661526,atol=.0000002)
n0=access(a,g,off,1);n1=access(b,g,off,1)
assert np.array_equal(n0[~mask],n1[~mask]) and np.max(np.abs(np.linalg.norm(n1,axis=1)-1))<.001
print(f'Only 2 body accessors differ; {mask.sum()} positions locally deformed. Other GLB bytes are identical.')
if args.reference_npz:
 from scipy.spatial import cKDTree
 r=np.load(args.reference_npz)
 def convert(P):return P[:,[0,2,1]]*np.array([1,1,-1],dtype=np.float32)
 old=convert(r['basis']);approved=convert(r['sculpt']);distance,ids=cKDTree(old).query(pos)
 assert distance.max()<.0000011
 err=np.max(abs(dp-(approved[ids]-old[ids])))
 assert err<.00000005,err
 print(f'Compared {len(pos)} body vertices to original Blender shape-key displacements. Max error {err:.10f} m.')
