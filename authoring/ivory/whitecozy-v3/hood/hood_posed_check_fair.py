import os,bpy,numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from pathlib import Path
rt=Path(__file__).resolve().parents[2];os.chdir(rt)
bpy.ops.wm.open_mainfile(filepath=str(rt/'whitecozy-v3/assembly/White-Cozy-V3-One95-FairCollar.blend'))
sc=bpy.context.scene
rig=next(o for o in sc.objects if o.type=='ARMATURE')
for path,pref in [('whitecozy-v3/hood/Hood-trims-One95-FairCollar.blend','WC3 | Hood'),('whitecozy-v3/hoodie/WC3-hoodie-fair.blend','WC3 Hoodie | Cloud cotton shell')]:
 with bpy.data.libraries.load(str(rt/path),link=False) as (fi,fo):fo.objects=[n for n in fi.objects if n.startswith(pref)]
 for ob in fo.objects:
  sc.collection.objects.link(ob)
  mo=ob.modifiers.new('Bind','ARMATURE');mo.object=rig;ob.modifiers.move(ob.modifiers.find(mo.name),0)
def geom(ob,dg):
 o=ob.evaluated_get(dg);vs=[o.matrix_world@v.co for v in o.data.vertices];fs=[tuple(f.vertices) for f in o.data.polygons]
 return vs,fs,BVHTree.FromPolygons(vs,fs)
for frame in (0,1,11,25,75):
 rig.data.pose_position='REST' if frame==0 else 'POSE'
 sc.frame_set(max(1,frame));bpy.context.view_layer.update();dg=bpy.context.evaluated_depsgraph_get();b=geom(next(ob for ob in fo.objects if ob.name.startswith('WC3 Hoodie')),dg)[2]
 hair=geom(bpy.data.objects['One95 Reference | hair'],dg)[2];skin=geom(bpy.data.objects['One95 Reference | body'],dg)[2]
 print('--------------',frame)
 for ob in [q for q in sc.objects if q.name.startswith('WC3 | Hood') and ('shell' in q.name or 'facing' in q.name or 'plaited' in q.name)]:
  vs,fs,tree=geom(ob,dg)
  crosses=len(tree.overlap(skin))
  if 'plaited' in ob.name:
   visible=[];ys=[];phys=[]
   for j in range(len(vs)//8):
    c=sum(vs[j*8:j*8+8],Vector())/8
    pt=b.ray_cast(Vector((c.x,-.4,c.z)),Vector((0,1,0)),.72)[0]
    if pt is not None:visible.append(round((pt.y-c.y)*1000,1))
   print(ob.name,'skin Xs',crosses,'front clear mms', visible[::4])
  else:
   behind=0;bad=0;maxd=0
   for v in vs:
    if v.y>.079:
     h=hair.ray_cast(Vector((v.x,.32,v.z)),Vector((0,-1,0)),.32)[0]
     if h is not None:
      behind+=1
      if v.y>h.y:bad+=1;maxd=max(maxd,v.y-h.y)
   print(ob.name,'skin Xs',crosses,'out hair',bad,'/',behind,'max protrusion mm',maxd*1000)
