"""Run from the root with Python, NumPy and Pillow. Check actual GLB bytes."""
import io
import sys
from pathlib import Path
import numpy as np
from PIL import Image

sys.path.insert(0,str(Path(__file__).resolve().parents[2]/'tools'))
from sculpt_atelier38 import GLB

root=Path('project/data')
g=GLB(root/'one.glb')
pr=g.doc['meshes'][next(n['mesh'] for n in g.doc['nodes'] if n['name']=='body')]['primitives'][0]
attrs=pr['attributes']
xyz=g.acc(attrs['POSITION'])
uv=g.acc(attrs['TEXCOORD_0'])
tri=g.acc(pr['indices']).reshape(-1,3)
assert np.isfinite(xyz).all() and tri.max()<len(xyz)
assert np.max(abs(np.linalg.norm(g.acc(attrs['NORMAL']),axis=1)-1))<.001
assert np.max(abs(g.acc(attrs['WEIGHTS_0']).sum(1)-1))<.001
for im in g.doc['images'][:3]:
    v=g.doc['bufferViews'][im['bufferView']]
    start=v['byteOffset']
    raw=g.bin[start:start+v['byteLength']]
    assert raw==(root/('one_'+im['name']+'.png')).read_bytes()
    if im['name']=='diffuse_body':
        albedo=np.asarray(Image.open(io.BytesIO(raw)).convert('RGB')).astype(int)
samples=xyz[tri].mean(1)
for name,lo,hi in [('torso',1.16,1.289),('hips',.74,1.015)]:
    area=(samples[:,1]>lo)&(samples[:,1]<hi)&(abs(samples[:,0])<.145)
    pixels=(uv[tri[area]].mean(1)*np.array(albedo.shape[1::-1])).astype(int)
    rgb=albedo[pixels[:,1],pixels[:,0]]
    assert len(rgb)>4000
    assert (rgb[:,0]-rgb[:,2]).max()<56, name
    print(name,len(rgb),'neutral samples')

# The replacement neckline must be a single sheet with no inward folds or
# unpaired edges. UV seam duplicates share positions in the bind pose.
_,weld=np.unique(xyz,axis=0,return_inverse=True)
weld=weld.ravel()
faces=weld[tri]
def edges(f):
    return np.sort(np.stack((f.ravel(),np.roll(f,1,1).ravel()),1),axis=1)
patch=tri[-1836:]
a,b,c=xyz[patch].transpose(1,0,2)
assert (np.cross(b-a,c-a)[:,2]>0).all()
pairs,totals=np.unique(edges(faces),axis=0,return_counts=True)
counts=dict(zip(map(tuple,pairs),totals))
assert all(counts[tuple(edge)]==2 for edge in edges(weld[patch]))
print('neckline: continuous, outward-facing patch')
# The new island used to be transparent padding. Verify its edges too,
# beyond the central band that the old shader covered.
rgba=np.asarray(Image.open(root/'one_diffuse_body.png').convert('RGBA'))
texels=(uv[np.unique(patch)]*np.array(rgba.shape[1::-1])).astype(int)
samples=rgba[texels[:,1],texels[:,0]]
assert samples[:,3].min()==255 and samples[:,0].min()>=180
print('neckline: opaque UV island')

# Compare actual skin influences on duplicate vertices across the new UV cut.
old=np.unique(tri[:-len(patch)])
new=np.unique(patch)
outer={weld[i]:i for i in old}
seam=[(outer[weld[i]],i) for i in new if weld[i] in outer]
assert len(seam)==82
left,right=np.asarray(seam).T
for key in ['JOINTS_0','WEIGHTS_0']:
    array=g.acc(attrs[key])
    assert np.array_equal(array[left],array[right]),key
print('neckline: 82 matching skin bindings')
