import bpy,math
from mathutils import Vector
from bpy_extras.object_utils import world_to_camera_view
sc=bpy.context.scene
o=next(o for o in sc.objects if 'shell and cuffs' in o.name)
cam=next(o for o in sc.objects if o.type=='CAMERA' and '04-45deg' in o.name);sc.camera=cam;sc.render.resolution_x=840;sc.render.resolution_y=1080;sc.render.resolution_percentage=100
s=next(m for m in o.modifiers if m.type=='SOLIDIFY');s.show_viewport=False
s=next(m for m in o.modifiers if m.type=='SUBSURF');s.show_viewport=False
bpy.context.view_layer.update();ev=o.evaluated_get(bpy.context.evaluated_depsgraph_get());a=[]
for v in ev.data.vertices:
 x,y,z=world_to_camera_view(sc,cam,v.co);a.append((v.index,round(x*336,1),round((1-y)*432,1),z))
for x,y in [(188,193),(199,192),(204,178),(203,169),(193,182),(180,193),(188,185),(195,178),(201,188),(206,190)]:
 pp=min((p for p in a if abs(p[1]-x)<3 and abs(p[2]-y)<3),key=lambda p:p[3],default=None)
 if pp:
  i=pp[0];print('picked',x,y,i,tuple(round(q,3)for q in o.data.vertices[i].co),tuple(round(q,3)for q in ev.data.vertices[i].co))
