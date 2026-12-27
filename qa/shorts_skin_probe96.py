"""Experimental shorts barycentric skin transfer, leaves game and source unchanged."""
import numpy as np,json
from pathlib import Path
from mathutils.bvhtree import BVHTree
from mathutils import Vector
q=Path(__file__).parent;src=q/'runtime_mesh'
ns={'__file__':__file__};exec((q/'runtime_bvh96.py').read_text().split('out={}')[0],ns)
raw=np.fromfile(q.parent/'art/ivory96/IvoryShort.bin',offset=8,count=29*7822,dtype=np.float32).reshape(-1,29)
refs=raw[:,22:25].astype(int);bary=raw[:,25:28]
assert np.min(bary)>=0
def read(k):return ns['read']('def',k)
p,t,b,w=read('Short');bp,bt,bb,bw=read('Body')
j=json.load(open(src/'actual-motion-actions.json'))
# remap original rig indices to actual Skin bind order
remap2={n:i for i,n in enumerate(ns['mapbone'])}
b=np.vectorize(remap2.get)(b).astype(int);bb=np.vectorize(remap2.get)(bb).astype(int)
def ws(k,alpha):
 weights={}
 for i,a in zip(b[k],w[k]):
  weights[i]=weights.get(i,0)+(1-alpha)*a
 for r,rb in zip(refs[k],bary[k]):
  for i,a in zip(bb[r],bw[r]):
   weights[i]=weights.get(i,0)+alpha*rb*a
 v=sorted(weights.items(),key=lambda x:-x[1])[:4]
 den=max(1e-8,sum(a for _,a in v));return [i for i,a in v],[a/den for _,a in v]
def vgs(alpha):
 nb=np.zeros_like(b);nw=np.zeros_like(w)
 for k in range(len(p)):
  ii,aa=ws(k,alpha);nb[k,:len(ii)]=ii;nw[k,:len(ii)]=aa
 return nb,nw
mats={}
for k in ('Body','Short'):
 with open(src/f'dyn-{k}.bin','rb') as f:mats[k]=np.stack([ns['arr'](f,'f').reshape(-1,3) for i in range(2)])
sel=[i for i,a in enumerate(j) if a['label'] in ('idle-0','forward-10','left-turn-6','left-turn-8','left-turn-12','desk-50','desk-80','desk-120','rest-80','bed_enter-90','bed_enter-150','bed-steady','bed_exit-84','bed_exit-96','bed_exit-192')]
result={}
for i in sel:
 frame=j[i];M=np.asarray(frame['palette']).reshape(-1,4,4);wt=np.array([frame['lifts']['chestLift'],frame['lifts']['seatLift']])
 pp=p.copy();pp[:,:3]+=np.einsum('i,ijk->jk',wt,mats['Short']);bbb=bp.copy();bbb[:,:3]+=np.einsum('i,ijk->jk',wt,mats['Body'])
 body=ns['pose'](M,(bbb,bt,bb,bw));r={}
 for alpha in (0,.25,.5,.75,1.):
  nb,nw=vgs(alpha);s=ns['pose'](M,(pp,t,nb,nw));r[alpha]=ns['qa'](body,s)
 result[frame['label']]=r;print(frame['label'],[(a,i['hits'],round(i['depth_mm'],2)) for a,i in r.items()],flush=True)
(q/'shorts-bary-probe.json').write_text(json.dumps(result,indent=2))
