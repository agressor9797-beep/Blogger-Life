"""Actual engine skin palette plus actual dynamic lift target values for idle/turns."""
import numpy as np,json
from pathlib import Path
from mathutils import Vector
from mathutils.bvhtree import BVHTree
q=Path(__file__).parent
ns={'__file__':__file__}
pre=(q/'runtime_bvh96.py').read_text().split('out={}')[0]
exec(pre,ns)
assets={k:ns['read']('def',k) for k in ('Body','Top','Short')};frames=json.load(open(q/'runtime_mesh/actual-motion-actions.json'))
# actual palette uses Skin bind index, not rig order (original rig order remapping undone)
remap=np.argsort(ns['mapbone'])
# use inverse mapping bone indices global order may omit some bind bones; direct map back
remap2={n:i for i,n in enumerate(ns['mapbone'])}
for k,(p,t,b,w) in assets.items():
 assets[k]=(p,t,np.vectorize(remap2.get)(b).astype(int),w)
def vecs(k):
 with open(q/'runtime_mesh'/f'dyn-{k}.bin','rb') as f:
  return np.stack([ns['arr'](f,'f').reshape(-1,3) for i in range(2)])
delta={k:vecs(k) for k in assets}
out=[]
for ph in frames:
 M=np.asarray(ph['palette']).reshape(-1,4,4);a={}
 w=np.array([ph['lifts']['chestLift'],ph['lifts']['seatLift']])
 for k,(p,t,b,ww) in assets.items():
  v=p.copy();v[:,:3]+=np.einsum('i,ijk->jk',w,delta[k]);a[k]=ns['pose'](M,(v,t,b,ww))
 i={k:ns['qa'](a['Body'],a[k]) if ph.get('visible',[True,True])[j] else dict(hits=0,area_pct=0,depth_mm=0,hidden=True) for j,k in enumerate(('Top','Short'))}
 out.append(dict(label=ph['label'],visible=ph.get('visible',[True,True]),results=i))
 print(ph['label'],[(k,v['hits'],round(v['area_pct'],3),round(v['depth_mm'],2)) for k,v in i.items()],flush=True)
(q/'runtime-action-bvh96.json').write_text(json.dumps(out,indent=2))
