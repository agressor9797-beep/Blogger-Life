"""Cross-check spatial membership: the closest normal alone flips sign near a fold between thighs.
Capture_seam includes the entire rear-facing body patch here, so all rays go posteriorly out
of that patch. Test each of the 55 samples against five non-collinear rear rays; >2 = inside.
The closest-normal approximation and rear-occlusion are reported separately.
"""
import numpy as np,sys,json
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from pathlib import Path
sys.path.insert(0,str(Path(__file__).parent));from measure import prepare,xforms
def run(file):
 with open(file) as ff: body,cloth,*frames=map(json.loads,ff)
 mesh=prepare(body);garment=prepare(cloth);mask=np.asarray(cloth['region']);idx=np.where(mask)[0];garment=tuple(v[mask] for v in garment)
 faces=np.asarray(body['f'])[:,::-1].tolist();inside=[];unresolved=[];min_rear=1e9;outsideflip=[];max_ambig=0
 for frame in frames:
  maps=xforms(frame['bones'])
  def skin(m):
   idx,rest=m;return np.einsum('nkij,nkj->ni',maps[idx],rest)[:,:3]
  bv=skin(mesh);cv=skin(garment);tree=BVHTree.FromPolygons(bv.tolist(),faces,all_triangles=True);mat=(maps[cloth['bones'][0]]@xforms(cloth['ip'])[0])[:3,:3]
  dirs=[Vector(mat@np.array(k)).normalized() for k in [(0,0,-1),(.12,.12,-1),(-.12,.12,-1),(.12,-.12,-1),(-.12,-.12,-1)]]
  for i,t in enumerate(cv):
   q=Vector(t);pt,n,fi,dt=tree.find_nearest(q);s=(q-pt).dot(n)*1000
   rays=[]
   for di,direction in enumerate(dirs):
    x=q.copy();hits=[]
    for _ in range(12):
     hit,no,face,distance=tree.ray_cast(x,direction,.25)
     if hit is None:break
     hits.append((float((hit-q).length)*1000, no.dot(direction)));x=hit+direction*.00001
    rays.append(hits)
    if di==0 and hits:
     min_rear=min(min_rear,-max(h[0] for h in hits))
   votes=sum(len(h)%2 for h in rays)
   if votes>=3:inside.append([frame['tick'],int(idx[i]),round(s,3),votes])
   if 0<votes<5:unresolved.append([frame['tick'],int(idx[i]),round(s,3),votes])
   if s<-.1 and votes==0:outsideflip.append([frame['tick'],int(idx[i]),round(s,3)])
 return {'input':str(file),'frames':len(frames),'samples':len(frames)*len(idx),'inside_majority':len(inside),'all_five_inside':sum(q[3]==5 for q in inside),'mixed_votes':len(unresolved),'inside_worst':min(inside,key=lambda x:x[2]) if inside else None,'min_signed_outside_normal_flip':min(outsideflip,key=lambda x:x[2]) if outsideflip else None,'worst_rear_obscurer_mm':None if min_rear==1e9 else round(min_rear,2)}
for f in sys.argv[sys.argv.index('--')+1:]:print('RAYCHECK',json.dumps(run(f)),flush=True)
