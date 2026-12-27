import os,bpy,numpy as np,json
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from pathlib import Path
rt=Path.cwd();p=rt/'whitecozy-v3/shorts'
bpy.ops.wm.open_mainfile(filepath=str(p/'Shorts-V3.blend'))
f=open(rt/'aster2-concept/body.bin','rb')
def arr(t):return np.frombuffer(f.read(int.from_bytes(f.read(4),'little')),dtype=t)
P=arr('f').reshape(-1,3);F=arr('i').reshape(-1,3)[:,[0,2,1]];B=arr('i').reshape(len(P),-1);W=arr('f').reshape(len(P),-1);names=f.read().decode().splitlines();f.close();j=json.load(open(rt/'aster2-concept/rig.json'));bn=[a[0] for a in j['bones']];bi=np.array([bn.index(n) for n in names]);inv=np.linalg.inv(np.array([a[2] for a in j['bones']]).reshape(-1,4,4));H=np.c_[P,np.ones(len(P))]
for o in bpy.data.objects:
 if 'four-panel' not in o.name:continue
 m=o.data;ori=np.array([[v.co.x,v.co.z,-v.co.y] for v in m.vertices]);N=len(ori);weights=np.zeros((N,4));idx=np.zeros((N,4),int)
 for i,v in enumerate(m.vertices):
  for k,g in enumerate(v.groups):
   idx[i,k]=bn.index(o.vertex_groups[g.group].name);weights[i,k]=g.weight
 m.calc_loop_triangles();C=np.array([t.vertices[:] for t in m.loop_triangles]);print('VERTEX',N,'FACE',len(C),flush=True)
 for fr in [0,1,11,25,37,49,61,75]:
  if fr==0:M=np.repeat(np.eye(4)[None],len(bn),axis=0);bp=P
  else:
   M=np.array(j['frames'][fr-1]).reshape(-1,4,4)@inv;bp=(np.einsum('nkij,nj->nki',M[bi[B]],H)*W[:,:,None]).sum(1)[:,:3]/W.sum(1)[:,None]
  tree=BVHTree.FromPolygons(bp.tolist(),F.tolist(),all_triangles=True);mat=(M[idx]*weights[:,:,None,None]).sum(1);pt=np.einsum('nij,nj->ni',mat[:,:3,:3],ori)+mat[:,:3,3];ct=BVHTree.FromPolygons(pt.tolist(),C.tolist(),all_triangles=True);bad=list(set([a for a,b in ct.overlap(tree)]));sg=[];ids=[]
  for i,q in enumerate(pt):
   x,n,fi,_=tree.find_nearest(Vector(q));sg.append((Vector(q)-x).dot(n))
  arr=np.array(sg);print('frame',fr,'body-cross triangles',len(bad),'negative verts',(arr<0).sum(),'min gap (mm)',round(arr.min()*1000,3),'at original',ori[arr.argmin()],flush=True)
  if fr==0:
   ee={};
   for q in C:
    for a,b in zip(q,np.roll(q,1)):
     k=tuple(sorted([a,b]));ee[k]=ee.get(k,0)+1
   edges=[i for i,n in ee.items() if n==1];non=[i for i,n in ee.items() if n>2];edgeco=ori[list({i for e in edges for i in e})];print('boundary',len(edges), 'levels',np.unique(np.round(edgeco[:,1],2)),'nonmanifold edges',len(non),flush=True)
