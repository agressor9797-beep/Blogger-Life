"""Reopen the original sculpt. Weld coincident edge points and set up inspection cameras."""
import bpy,bmesh
from pathlib import Path
from math import sin,cos
from mathutils import Vector
sc=bpy.context.scene
sets={'Portrait':(.28,155.6,42),'Front':(0,158,34),'Three quarters':(.69,157,38),'Profile':(1.571,157,38),'Standing':(-.14,87,185),'Back':(3.14,87,185),'Side':(1.57,87,185)}
master=sc.camera
for name,(theta,z,size) in sets.items():
 cam=master
 if name!='Portrait':
  cam=master.copy();cam.data=master.data.copy();master.users_collection[0].objects.link(cam)
 cam.name=name
 cam.data.name=name
 cam.location=(320*sin(theta),-320*cos(theta),z+6)
 cam.rotation_euler=(Vector((0,0,z))-cam.location).to_track_quat('-Z','Y').to_euler()
 cam.data.ortho_scale=size
 cam.data.display_size=2
faces=quads=0
for obj in list(sc.objects):
 if obj.type!='MESH':continue
 data=obj.data
 if obj.name.startswith(('Almond •','Eyelid','Vermilion','Brow')):
  bm=bmesh.new();bm.from_mesh(data)
  bmesh.ops.remove_doubles(bm,verts=bm.verts[:],dist=.0001)
  bm.to_mesh(data);bm.free()
 data.update()
 assert not data.validate(verbose=True),obj.name
 quads+=sum(1 for p in data.polygons if p.loop_total==4)
 faces+=len(data.polygons)
print("Surface polygons:",faces,"quads:",quads)
for screen in bpy.data.screens:
 for area in screen.areas:
  if area.type=='VIEW_3D':
   space=area.spaces.active;space.overlay.show_overlays=False
   space.region_3d.view_perspective='CAMERA'
   space.region_3d.view_camera_zoom=8.
   space.shading.color_type='MATERIAL'
   space.clip_end=1600
sc.render.resolution_x=986;sc.render.resolution_y=1120
sc.render.filepath="//Study.png"
sc.cycles.samples=48
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(Path(__file__).parent/'Lina.blend'),compress=True)
