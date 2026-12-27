import os,bpy
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from pathlib import Path
rt=Path(__file__).resolve().parents[2]
bpy.ops.wm.open_mainfile(filepath=str(rt/'whitecozy-v3/assembly/White-Cozy-V3-One95-FairCollar.blend'))
sc=bpy.context.scene
rig=next(o for o in sc.objects if o.type=='ARMATURE')
rig.data.pose_position='REST';bpy.context.view_layer.update()
for ob in [bpy.data.objects['One95 Reference | hair'],bpy.data.objects['One95 Reference | body']]:
 tree=BVHTree.FromObject(ob,bpy.context.evaluated_depsgraph_get());print(ob.name,ob.matrix_world)
 # tree is local space, convert to world
 passed=ob.evaluated_get(bpy.context.evaluated_depsgraph_get())
 vs=[passed.matrix_world@v.co for v in passed.data.vertices];tri=[tuple(p.vertices) for p in passed.data.polygons]
 b=BVHTree.FromPolygons(vs,tri)
 for z in [1.23,1.26,1.27,1.29,1.31,1.33,1.35,1.37,1.39,1.41,1.43,1.45]:
  vals=[]
  for x in [0,.025,.05,.075,.10,.125]:
   y=.26;hits=[]
   for _ in range(9):
    pos,n,ix,di=b.ray_cast(Vector((x,y,z)),Vector((0,-1,0)),.5)
    if pos is None:break
    hits.append(round(pos.y,3));y=pos.y-.00011
   vals.append(str(hits))
  print(z,' '.join(vals))
