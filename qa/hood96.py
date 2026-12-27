"""Independent actual hood self collision tester. All 75 Walk02 frames and rest."""
import bpy,numpy as np,json
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from pathlib import Path
rt=Path(__file__).resolve().parents[2]; path=Path(__file__).resolve().parent.parent/'hood/Ivory96-Hood.blend'
bpy.ops.wm.open_mainfile(filepath=str(path))
ob=next(o for o in bpy.data.objects if o.type=='MESH' and 'Fabric and stitching' in o.name)
m=ob.data;m.calc_loop_triangles()
V=np.array([v.co[:] for v in m.vertices]);T=np.array([list(r.vertices) for r in m.loop_triangles]);N=495
# Find by vertex ownership, independently of face order and materials.
outer=T[np.all(T<N,axis=1)];inner=T[np.all((T>=N)&(T<2*N),axis=1)]
assert len(outer)==len(inner)==880,(len(outer),len(inner))
j=json.load(open(Path(__file__).resolve().parent.parent/'rig.json'));bn=[a[0] for a in j['bones']];inv=np.linalg.inv(np.asarray([b[2] for b in j['bones']]).reshape(-1,4,4))
grp={g.index:bn.index(g.name) for g in ob.vertex_groups if g.name in bn}
B=np.zeros((len(V),4),int);W=np.zeros_like(B,float);H=np.c_[V[:,[0,2,1]]*np.array([1,1,-1]),np.ones(len(V))]
for v in m.vertices:
 wa=sorted(((grp[g.group],g.weight) for g in v.groups if g.group in grp),key=lambda p:-p[1])[:4]
 for k,(b,w) in enumerate(wa):B[v.index,k]=b;W[v.index,k]=w
 W[v.index]/=max(W[v.index].sum(),1e-10)
O=[set(v) for v in outer];I=[set(v) for v in inner]
def check(v):
 a=BVHTree.FromPolygons(v.tolist(),outer.tolist(),all_triangles=True);b=BVHTree.FromPolygons(v.tolist(),inner.tolist(),all_triangles=True)
 n1=sum(1 for i,j in a.overlap(a) if i<j and not O[i]&O[j])
 n2=sum(1 for i,j in b.overlap(b) if i<j and not I[i]&I[j])
 n3=len(a.overlap(b));return [n1,n2,n3]
result={}
for fr in range(76):
 if fr:
  M=np.asarray(j['frames'][fr-1]).reshape(-1,4,4)@inv
  arr=(np.einsum('nkij,nj->nki',M[B],H)*W[:,:,None]).sum(1)[:,:3]
  v=arr[:,[0,2,1]]*np.asarray([1,-1,1])
 else:v=V.copy()
 result[fr]=check(v)
 if any(result[fr]):print('FAIL',fr,result[fr])
print('IVORY96_HOOD_SELF',len(result),'motion poses; failures',len([i for i in result if any(result[i])]))
(Path(__file__).resolve().parent/'hood96-self.json').write_text(json.dumps(result,indent=2))
