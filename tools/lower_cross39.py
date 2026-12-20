"""Check the OUTER shell of each sewn lower using exported Godot GL morphs/skins, not a weight proxy.
Run: blender -b -P tools/lower_cross39.py -- <qa-dir> <qa-measure.py>. Accounts for the legacy
jeans hip shader mask separately; reports raw intersections (not necessarily visible clipping).
"""
import sys,os,numpy as np,pathlib
from mathutils.bvhtree import BVHTree
args=sys.argv[sys.argv.index('--')+1:];sys.argv=[args[1],args[0]]
exec(open(args[1]).read().split('out=[]\nfor cap')[0])
def bvh(V,F):
 I,ff=np.unique(F,return_inverse=True)
 return BVHTree.FromPolygons(V[I].tolist(),ff.reshape(-1,3).tolist(),all_triangles=True)
from collections import Counter
total=Counter();results=Counter();triangles=Counter()
for cap in J['captures']:
 keys=list(set(cap['items']).intersection(['Muse','shorts','Jeans','Riviera','tennisdress']))
 if not keys:continue
 phase=cap['phase']
 if phase not in ['idle','walk','walk_b','turn','phone','rig_seated','rig_squat']:continue
 k=keys[0];body=read('body',cap['body'])[0];ref,_,_,_,_,_,ix,*_=body;V=skin('body',body,cap);P=ref[ix].mean(1)
 z1=ix[np.abs(P[:,0])>.5]
 if not len(z1):continue
 hands=bvh(V,z1)
 lower=bvh(V,ix[(abs(P[:,0])<.29)&(P[:,1]<1.079)&(P[:,1]>.65)])
 s=read(k,cap['body'])[0];p=skin(k,s,cap);f=s[6];pt=s[0][f].mean(1)
 f=f[pt[:,1]<1.03]
 cloth=bvh(p,f);key=(k,cap['body']);total[key]+=1
 for label,B in [('hands',hands),('legs',lower)]:
  hits=cloth.overlap(B)
  if hits:
   results[key+(label,)]+=1;triangles[key+(label,)]+=len(set(i for i,_ in hits))
for key in sorted(total):
 print(key,total[key],[(c,results[key+(c,)],triangles[key+(c,)]) for c in ['hands','legs']])
