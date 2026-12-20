import sys,json,struct,pathlib
from mathutils import Vector
from mathutils.bvhtree import BVHTree
import numpy as np
P=pathlib.Path.cwd();sys.path.insert(0,str(P/'tools'));from sculpt_atelier38 import GLB
g=GLB(P/'project/data/one.glb');pr=g.doc['meshes'][0]['primitives'][0];a=pr['attributes'];v=g.acc(a['POSITION']);f=g.acc(pr['indices']).reshape(-1,3);b=BVHTree.FromPolygons(v.tolist(),f.tolist(),all_triangles=True)
def ray(o,d):
 h=b.ray_cast(o,d);return tuple(round(x,4) for x in h[0]) if h[0] else None
for x in [0,.012,.024,.04,.065,.09,.12,.14,.16,.18]:
 print(x,'vertical', [(z,ray((x,.60,z),(0,1,0))) for z in [-.075,-.05,-.025,0,.025,.05,.075]])
for y in [.78,.80,.82,.84,.86,.89,.93,.98,1.01,1.04,1.06]:
 print(y,'front', [ray((x,y,.5),(0,0,-1)) for x in [0,.02,.04,.06,.08,.10,.14,.16]]);print(y,'back', [ray((x,y,-.5),(0,0,1)) for x in [0,.02,.04,.06,.08,.10,.14,.16]])
