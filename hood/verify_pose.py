import os,bpy,numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from pathlib import Path
rt=Path(__file__).resolve().parents[2];os.chdir(rt)
bpy.ops.wm.open_mainfile(filepath=str(rt/'whitecozy-v2/WhiteCozy-V2-One95.blend'))
sc=bpy.context.scene
rig=next(o for o in sc.objects if o.type=='ARMATURE')
for path,pref in [('ivory96/hood/Ivory96-Hood.blend','WC3 | Hood'),('whitecozy-v3/hoodie/WC3-hoodie-fair.blend','WC3 Hoodie | Cloud cotton shell')]:
 with bpy.data.libraries.load(str(rt/path),link=False) as (fi,fo):fo.objects=[n for n in fi.objects if n.startswith(pref)]
 for ob in fo.objects:
  sc.collection.objects.link(ob)
  mo=ob.modifiers.new('Bind','ARMATURE');mo.object=rig;ob.modifiers.move(ob.modifiers.find(mo.name),0)
hoods=[o for o in bpy.data.objects if o.name.startswith('WC3 | Hood')]
o=next(o for o in hoods if 'Fabric and stitching' in o.name)
# exact triangulated regions; no false positives by shared vertices.
N=44;D=10;F=(D+1)*(N+1);L=N*D
def geom(ob,dg):
 o=ob.evaluated_get(dg);vs=[o.matrix_world@v.co for v in o.data.vertices];fs=[tuple(f.vertices) for f in o.data.polygons]
 return vs,fs,BVHTree.FromPolygons(vs,fs)
for frame in (0,1,11,25,37,49,61,75):
 rig.data.pose_position='REST' if frame==0 else 'POSE'
 sc.frame_set(max(1,frame));bpy.context.view_layer.update();dg=bpy.context.evaluated_depsgraph_get();b=geom(next(ob for ob in fo.objects if ob.name.startswith('WC3 Hoodie')),dg)[2]
 hair=geom(bpy.data.objects['One95 Reference | hair'],dg)[2];skin=geom(bpy.data.objects['One95 Reference | body'],dg)[2]
 vs,fs,tree=geom(o,dg)
 f1=fs[:2*L];f2=fs[2*L:4*L];t1=BVHTree.FromPolygons(vs,f1,all_triangles=True);t2=BVHTree.FromPolygons(vs,f2,all_triangles=True)
 def selfcheck(tree,tris):
  ss=[set(x) for x in tris];return [(a,b) for a,b in tree.overlap(tree) if a<b and not ss[a]&ss[b]]
 s1,s2=selfcheck(t1,f1),selfcheck(t2,f2);s3=t1.overlap(t2)
 print("frame",frame,"outer/inner/pair",len(s1),len(s2),len(s3),flush=True)
 for ob in hoods:
  _,_,t=geom(ob,dg)
  print(ob.name,'skin intersections',len(t.overlap(skin)),end='; ')
 print('')
 behind=0;bad=0;maxd=0
 for v in vs[:2*F]:
  if v.y>.079:
   h=hair.ray_cast(Vector((v.x,.32,v.z)),Vector((0,-1,0)),.32)[0]
   if h is not None:
    behind+=1
    if v.y>h.y:bad+=1;maxd=max(maxd,v.y-h.y)
 print('out hair',bad,'/',behind,'max protrusion mm',maxd*1000)
