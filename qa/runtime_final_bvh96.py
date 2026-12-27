"""Final exact engine-extracted meshes, complete skin palette and all live morph values."""
import numpy as np, json,sys,os
from pathlib import Path
from mathutils import Vector
from mathutils.bvhtree import BVHTree
q=Path(__file__).parent;src=Path(os.environ['IVORY96_QA_MESH'])
ns={'__file__':__file__}
exec((q/'runtime_bvh96.py').read_text().split('out={}')[0],ns)
def model(item):
 f=open(src/f'all-{item}.bin','rb')
 n=int.from_bytes(f.read(4),'little')
 arr=ns['arr']
 P=arr(f,'f').reshape(-1,3);T=arr(f,'i').reshape(-1,3)[:,[0,2,1]];B=arr(f,'i').reshape(len(P),-1);W=arr(f,'f').reshape(len(P),-1)
 delta=np.stack([arr(f,'f').reshape(-1,3) for _ in range(n)])
 return P,T,B,W,delta
it=['Body','Top','Short']
assets={k:model(k) for k in it}
frames=json.load(open(src/'actual-motion-final.json'));out=[]
for ph in frames:
 M=np.asarray(ph['palette']).reshape(-1,4,4);a={}
 for j,k in enumerate(it):
  p,t,b,w,d=assets[k];v=p+np.einsum('i,ijk->jk',np.array(ph['weights'][j]),d)
  a[k]=ns['pose'](M,(np.c_[v,np.ones(len(v))],t,b,w))
 i={k:ns['qa'](a['Body'],a[k]) if ph.get('visible',[True,True])[j] else dict(hits=0,area_pct=0,depth_mm=0,hidden=True) for j,k in enumerate(('Top','Short'))}
 out.append(dict(label=ph['label'],visible=ph.get('visible',[True,True]),results=i))
 print(ph['label'],[(k,v['hits'],round(v['area_pct'],3),round(v['depth_mm'],2)) for k,v in i.items()],flush=True)
(src/'runtime-final-bvh96.json').write_text(json.dumps(out,indent=2))
