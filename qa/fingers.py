from pathlib import Path
import sys,types,json
from mathutils.bvhtree import BVHTree
sys.modules['scipy.spatial']=types.ModuleType('scipy.spatial');sys.modules['scipy.spatial'].cKDTree=None
sys.modules.setdefault('scipy',types.ModuleType('scipy'))
sys.argv=['audit',sys.argv[-1]]
exec(Path('work/tools/wardrobe_audit/measure.py').read_text().split('out=[]')[0])
import itertools
from collections import Counter
flags=Counter()
for cp in J['captures']:
 s=read('body',cp['body'])[0]
 v=skin('body',s,cp);org,m,n,uv,b,w,f,*_=s
 for side in ['L','R']:
  trees={}
  for digit in ['Thumb','Index','Middle','Ring','Little']:
   ids=[meshes['body']['bones'].index(digit+str(i)+'.'+side) for i in [1,2,3]]
   sel=(np.isin(b,ids)*w).sum(axis=1)>.75
   triangles=f[sel[f].all(1)]
   vertices,ix=np.unique(triangles,return_inverse=True)
   trees[digit]=BVHTree.FromPolygons(v[vertices].tolist(),ix.reshape(-1,3).tolist(),all_triangles=True)
  for a,h in itertools.combinations(trees,2):
   if trees[a].overlap(trees[h]):flags[(side,a,h,cp['phase'])]+=1
print('FINGER PAIRS',len(J['captures']),sum(flags.values()),flags.most_common(15))
