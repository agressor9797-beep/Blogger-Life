import os,bpy,math,numpy as np
from pathlib import Path
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from collections import Counter
p=Path(__file__).resolve().parents[2]
for name in ['Hood-trims-One95-FairCollar.blend','Hood-trims-One95-FairCollar-LOD1.blend']:
 bpy.ops.wm.open_mainfile(filepath=str(p/'whitecozy-v3/hood'/name))
 print('---',name)
 obs=[o for o in bpy.data.objects if o.name.startswith('WC3 | Hood')]
 for o in obs[:4]: print(o.name,len(o.data.vertices),len(o.data.polygons),[m.name for m in o.data.materials])
