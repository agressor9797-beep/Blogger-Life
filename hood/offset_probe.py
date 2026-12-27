import os,bpy,math,numpy as np
from pathlib import Path
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from collections import Counter
p=Path(__file__).resolve().parents[2]
bpy.ops.wm.open_mainfile(filepath=str(p/'whitecozy-v3/hood/Hood-trims-One95-FairCollar.blend'))
shell=next(o for o in bpy.data.objects if o.name.startswith('WC3 | Hood 01'))
lining=next(o for o in bpy.data.objects if o.name.startswith('WC3 | Hood 02'))
N=72;D=18;U=N+1
pts=[v.co.copy() for v in shell.data.vertices]
faces=[tuple(f.vertices) for f in shell.data.polygons]
norm=[v.normal.copy().normalized() for v in shell.data.vertices]
op=[v.co.copy() for v in lining.data.vertices]
dat=[(o-p).dot(n) for o,p,n in zip(op,pts,norm)];print('existing normals dot',np.percentile(dat,[0,1,25,50,75,99,100]))
# use correspondence same winding in trees; classify nonadjacent pairs
def check(v):
 t1=BVHTree.FromPolygons(pts,faces);t2=BVHTree.FromPolygons(v,faces)
 pairs=t1.overlap(t2)
 fsets=[set(f) for f in faces]
 q=[(i,j) for i,j in t2.overlap(t2) if i<j and not fsets[i]&fsets[j]]
 return pairs,q
print("ORIG",[(len(x),Counter((i%N//6) for i,j in x)) for x in check(op)])
for r in [-.002,-.00144,-.0008,-.0004,-.00015,-.00005,.00005,.00015,.0004,.0008,.00144,.002]:
 v=[p+n*r for p,n in zip(pts,norm)];pair,selfs=check(v)
 print('r',r,'pair',len(pair),Counter((i%N//6) for i,j in pair),'selfs',len(selfs))
 print('sample',pair[:7])
