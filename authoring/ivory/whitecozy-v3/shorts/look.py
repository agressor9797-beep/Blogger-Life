import bpy,math,os
from pathlib import Path
from mathutils import Vector
rt=Path.cwd();out=rt/'whitecozy-v3/shorts'
bpy.ops.wm.open_mainfile(filepath=str(rt/'whitecozy-v3/assembly/White-Cozy-V3-One95-FairCollar.blend'));sc=bpy.context.scene
rig=next(o for o in bpy.data.objects if o.type=='ARMATURE')
for ob in list(bpy.data.objects):
 if ob.type=='MESH' and any(m.type=='ARMATURE' for m in ob.modifiers) and not ob.name.startswith('One95') and not 'hood' in ob.name.lower() and not 'sleeve' in ob.name.lower():bpy.data.objects.remove(ob,do_unlink=True)
with bpy.data.libraries.load(str(out/'Shorts-V3.blend'),link=False) as (src,dst):
 dst.objects=[x for x in src.objects if x.startswith('WC3_Shorts')]
for o in dst.objects:
 sc.collection.objects.link(o)
 for m in o.modifiers:
  if m.type=='ARMATURE':m.object=rig
sc.frame_set(11);sc.cycles.samples=6;sc.cycles.use_denoising=False;sc.render.resolution_x=370;sc.render.resolution_y=350;sc.render.resolution_percentage=100;cam=sc.camera
for tag,p in [('front',(0,-3.3,.99)),('back',(0,3.3,.99)),('angle',(2.5,-2.5,1.00)),('side',(3.3,0,.99))]:
 cam.location=p;cam.rotation_euler=(Vector((0,.0,.87))-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.ortho_scale=.55;sc.render.filepath=str(out/(tag+'.png'));bpy.ops.render.render(write_still=True)
