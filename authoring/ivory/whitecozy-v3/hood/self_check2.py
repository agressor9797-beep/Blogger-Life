import os,bpy
from pathlib import Path
from mathutils.bvhtree import BVHTree
from collections import Counter
p=Path(__file__).parent
for fn in ('Hood-trims-One95-FairCollar2.blend','Hood-trims-One95-FairCollar.blend'):
 bpy.ops.wm.open_mainfile(filepath=str(p/fn))
 shell=next(o for o in bpy.data.objects if o.name.startswith('WC3 | Hood 01'))
 lining=next(o for o in bpy.data.objects if o.name.startswith('WC3 | Hood 02'))
 b=[]
 for o in (shell,lining):
  v=[q.co.copy() for q in o.data.vertices];f=[set(q.vertices) for q in o.data.polygons]
  tree=BVHTree.FromPolygons(v,[tuple(q.vertices) for q in o.data.polygons])
  pairs=[(i,j) for i,j in tree.overlap(tree) if i<j and not f[i]&f[j]]
  pairs=[(i,j) for i,j in pairs if abs(i%72-j%72)<=70] # separate lap at front
  print(fn,o.name[:15],'nonneighbor intersections',len(pairs),Counter((i%72//6) for i,j in pairs));b.append(tree)
 op=[(i,j) for i,j in b[0].overlap(b[1]) if abs(i%72-j%72)<=70]
 print(fn,'shell/lining crosses',len(op),Counter((i%72//6) for i,j in op))
