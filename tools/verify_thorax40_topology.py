"""Derive coverage/UV/skin/topology checks from built, not source-predicted, glTF.
Usage: python tools/verify_thorax40_topology.py 39/project/data/one.glb 40/project/data/one.glb
The old shirt in this file can have been replaced by the garment branch.
"""
from pathlib import Path
import numpy as np,sys,json
from sculpt_atelier38 import GLB
from thorax_field40 import rest_sculpt,endpoint_delta
old,new=(GLB(Path(p)) for p in sys.argv[1:3])
def spec(g):
 n=next(n for n in g.doc['nodes'] if n.get('name')=='body');return g.doc['meshes'][n['mesh']]['primitives']
a,head0=spec(old);b,head=spec(new)
for key in ('nodes','skins','animations'):assert old.doc.get(key)==new.doc.get(key),key
for p,q in [(head0,head)]:
 assert p==q
 ids=[p['indices']]+list(p['attributes'].values())+[i for t in p.get('targets',[]) for i in t.values()]
 for i in ids:assert np.array_equal(old.acc(i),new.acc(i)),('face',i)
def arr(g,s,k):return g.acc(s['attributes'][k])
v=arr(old,a,'POSITION').astype(float);vv=arr(new,b,'POSITION').astype(float);n=len(v)
tri=old.acc(a['indices']).reshape(-1,3);tt=new.acc(b['indices']).reshape(-1,3)
for id in ['JOINTS_0','WEIGHTS_0','TEXCOORD_0','TEXCOORD_1']:
 assert np.array_equal(arr(old,a,id),arr(new,b,id)[:n]),id
edges=np.sort(np.vstack([tri[:,[0,1]],tri[:,[1,2]],tri[:,[2,0]]]),axis=1)
edges=np.unique(edges,axis=0);m=(v[edges[:,0]]+v[edges[:,1]])*.5
sel=(np.abs(m[:,0])<.138)&(m[:,1]>1.151)&(m[:,1]<1.321)&(m[:,2]>.036)&(np.linalg.norm(v[edges[:,0]]-v[edges[:,1]],axis=1)>.0085)
em=edges[sel];ref=np.vstack([v,m[sel]])
assert np.max(np.abs(vv-rest_sculpt(ref)))<1e-6
for k in ['TEXCOORD_0','TEXCOORD_1']:
 uv=arr(old,a,k);nuv=arr(new,b,k)
 assert np.allclose(nuv[n:],(uv[em[:,0]]+uv[em[:,1]])*.5,rtol=0.,atol=2e-7)
w=arr(new,b,'WEIGHTS_0');assert np.max(np.abs(w.sum(1)-1.0))<.001
def cr(p,t):
 f=p[t];return np.cross(f[:,1]-f[:,0],f[:,2]-f[:,0])
def area(p,t):return np.linalg.norm(cr(p,t),axis=1).sum()*.5
original_area=area(v,tri);reference_area=area(ref,tt)
assert abs(original_area-reference_area)<1e-8,(original_area,reference_area)
assert vv.shape[0]<65536 and tt.max()<len(vv)
before=cr(ref,tt);m=np.linalg.norm(before,axis=1)>1.e-10
for name,x in [('compact',vv+endpoint_delta(vv,True)),('neutral',vv),('full',vv+endpoint_delta(vv,False))]:
 now=cr(x,tt); d=(before[m]*now[m]).sum(1)/np.maximum(np.linalg.norm(before[m],axis=1)*np.linalg.norm(now[m],axis=1),1.e-16)
 assert d.min()>0.,(name,d.min())
 print(name,'no inverted skin triangles; min dot %.4f'%d.min())
assert np.array_equal(vv[:n][np.linalg.norm(rest_sculpt(v)-v,axis=1)<1e-20],v[np.linalg.norm(rest_sculpt(v)-v,axis=1)<1e-20])
print('PASS: full coverage (before tessellated area delta %.6g m2); no folded/inverted faces; portrait+expressions bytes, rest nodes, skin, original UVs/weights, unchanged area, original vertex IDs.'%(reference_area-original_area))
