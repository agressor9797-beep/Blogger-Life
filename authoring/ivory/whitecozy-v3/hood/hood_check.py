import os,bpy,numpy as np,math
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from pathlib import Path
rt=Path(__file__).resolve().parents[2];os.chdir(rt)
bpy.ops.wm.open_mainfile(filepath=str(rt/'whitecozy-v3/hood/Hood-trims-One95.blend'))
f=open('aster2-concept/body.bin','rb')
def arr(t):return np.frombuffer(f.read(int.from_bytes(f.read(4),"little")),dtype=t)
P=arr('f').reshape(-1,3)[:,[0,2,1]].copy();P[:,1]*=-1;T=arr('i').reshape(-1,3)[:,::-1]
bvh=BVHTree.FromPolygons([Vector(t) for t in P],T.tolist(),all_triangles=True)
for o in bpy.data.objects:
 v=list(o.data.vertices);T=[tuple(p.vertices) for p in o.data.polygons];pts=[q.co.copy() for q in v]
 tree=BVHTree.FromPolygons(pts,T)
 pen=[]
 for i,p in enumerate(pts):
  q,n,_,d=bvh.find_nearest(p);sd=(p-q).dot(n)
  if sd<-.001:pen.append((round(sd*1000,2),tuple(round(c,3) for c in p)))
 print(o.name,len(v),'overlap',len(tree.overlap(bvh)),'inside1mm',len(pen),'worst',min(pen) if pen else '-')
