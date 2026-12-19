import bpy,math,os
from mathutils import Vector,Quaternion
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=os.environ['ONE_GLB'])
s=bpy.context.scene
rig=next(o for o in s.objects if o.type=='ARMATURE')
jaw=rig.pose.bones['Jaw']
keys=[o.data.shape_keys.key_blocks for o in s.objects if o.type=='MESH' and o.data.shape_keys]
s.render.engine='BLENDER_WORKBENCH'
s.display.shading.color_type='TEXTURE'
s.display.shading.show_cavity=False
s.display.shading.show_shadows=False
s.display.shading.show_specular_highlight=False
s.display.shading.background_type='WORLD'
s.render.resolution_x=560
s.render.resolution_y=560
s.render.resolution_percentage=100
s.view_settings.view_transform='Standard'
bpy.ops.object.camera_add()
s.camera=c=bpy.context.object
c.data.type='ORTHO'
c.data.ortho_scale=.355
focus=Vector( (0,-.026,1.562) )
output=os.environ['ONE_REVIEW']
os.makedirs(output,exist_ok=True)
for mood,name,opening in [('calm','',0),('joy','Joy',.017),('sad','Sadness',0),('surprise','Surprise',.122),('annoyed','Displeasure',0)]:
 for blocks in keys:
  for block in list(blocks)[1:]:block.value=float(block.name==name or block.name=='MouthOpen' and opening>.1)
 jaw.rotation_quaternion=Quaternion(jaw.bone.matrix_local.to_3x3().inverted()@Vector((1,0,0)),opening)
 for angle in [0,45,90]:
  r=math.radians(angle)
  c.location=focus+Vector((math.sin(r)*3,-math.cos(r)*3,0))
  c.rotation_euler=(focus-c.location).to_track_quat('-Z','Y').to_euler()
  s.render.filepath=f'{output}/{mood}-{angle}.png'
  bpy.ops.render.render(write_still=True)
