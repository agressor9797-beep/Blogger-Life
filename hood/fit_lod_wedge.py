import os,bpy,math,numpy as np
from pathlib import Path
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from collections import Counter
p=Path(__file__).resolve().parents[2]
bpy.ops.wm.open_mainfile(filepath=str(p/'whitecozy-v3/hood/Hood-trims-One95-FairCollar-LOD1.blend'))
o=next(o for o in bpy.data.objects if "Fabric and stitching" in o.name)
N=44;D=10;U=N+1
F=(D+1)*U
pts=[v.co.copy() for v in o.data.vertices[:F]]
faces=[tuple(f.vertices) for f in o.data.polygons[:N*D]]
norm=[v.normal.copy().normalized() for v in o.data.vertices[:F]]
op=[v.co.copy() for v in o.data.vertices[F:2*F]]
# Consistent offsets for explicit triangulation, including worst-case of two diagonals.
tri=[(f[0],f[1],f[2]) for f in faces]+[(f[0],f[2],f[3]) for f in faces]
sets=[set(f) for f in tri]
def tree(v):return BVHTree.FromPolygons(v,tri,all_triangles=True)
def nrm(v):
  ns=[Vector() for a in v]
  for a,b,c in tri:
    n=(v[b]-v[a]).cross(v[c]-v[a])
    for m in (a,b,c):ns[m]+=n
  return [n.normalized() for n in ns]
def chk(v,w):
 t1=tree(v);t2=tree(w)
 q1=[(i,j) for i,j in t1.overlap(t1) if i<j and not sets[i]&sets[j]]
 q2=[(i,j) for i,j in t2.overlap(t2) if i<j and not sets[i]&sets[j]]
 q3=t1.overlap(t2)
 return len(q1),len(q2),len(q3)
print('tri base',chk(pts,op))
best=[];wins=[]
for d in [.0005,.001,.0015,.002]:
 for gap in [.0006,.001,.0015]:
  vs=[]
  for k,v in enumerate(pts):
   j,i=divmod(k,U);t=j/D;f=min(i,N-i)*2/N;sg=1 if i<=N//2 else -1
   w=math.exp(-(f/.095)**2);w0=min(1.,t/.10)
   shift=sg*d*w*w0*(1-.5*t);gapx=sg*gap*w*(1 if t<.16 else max(0,1-(t-.16)/.18))
   vs.append(v+Vector((gapx,shift,0)))
  nn=nrm(vs)
  # Offset inside all incident triangles, not the normalized averaged normal.
  inc=[[] for v in vs]
  for a,b,c in tri:
   n=(vs[b]-vs[a]).cross(vs[c]-vs[a]).normalized()
   for k in (a,b,c):inc[k].append(n)
  for r in [.00015,.0003,.00045,.0006,.00085,.001,.0012,.0014]:
   ws=[]
   for k,v in enumerate(vs):
    d0=-nn[k]*r
    for _ in range(40):
     for n in inc[k]:
      m=d0.dot(n)
      if m>-.00024:d0-=n*(m+.00024)
    ws.append(v+d0)
   stat=chk(vs,ws);cost=sum(stat);dev=max((a-b).length for a,b in zip(pts,vs))
   best.append((cost,stat,dev,d,gap,r))
   if cost==0:wins.append((dev,d,gap,r,vs,ws))
print('best',sorted(best)[:18])
if wins:
 mi=min(wins,key=lambda x:(x[0],abs(x[3]-.0012)))
 print("win",mi[:4])
 # existing LOD stays unmodified except two actual cloth layers
 for k in range(F):o.data.vertices[k].co=mi[4][k];o.data.vertices[k+F].co=mi[5][k]
 o.data.update()
 # Both layers must share exact skin weights to preserve gap during animation.
 for k in range(F):
  vi=k+F
  for gr in o.vertex_groups: gr.remove([vi])
  for a in o.data.vertices[k].groups:o.vertex_groups[a.group].add([vi],a.weight,'REPLACE')
 o['construction']='Ivory 96; smooth explicit lining; paired skinning; reduced mobile triangles';o['collar_lap_max_displacement_mm']=mi[0]*1000
 bpy.context.preferences.filepaths.save_version=0
 bpy.ops.wm.save_as_mainfile(filepath=str(Path(__file__).parent/'Ivory96-Hood.blend'),compress=True)
