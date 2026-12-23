import bpy as b,os,numpy as np
from mathutils import Vector,Matrix
from math import *
sc=b.context.scene;O=b.data.objects;o=O['body'];rig=o.parent;cam=sc.camera
m=O["shorts"].modifiers.new("Clearance","SHRINKWRAP");m.target=o;m.wrap_method="NEAREST_SURFACEPOINT";m.wrap_mode="OUTSIDE";m.offset=.003
for frame,f in [(1,0),(31,1),(61,0)]:
 sc.frame_set(frame)
 for name,angle in [('Knee.L',29),('Elbow.L',-39.5)]:
  q=rig.pose.bones[name]
  axis=q.bone.matrix_local.to_3x3().inverted() @ Vector((1,0,0))
  q.rotation_quaternion=Matrix.Rotation(radians(angle*f),3,axis).to_quaternion()
  q.keyframe_insert('rotation_quaternion',frame=frame)
sc.frame_set(1)
b.context.preferences.filepaths.save_version=0
b.ops.wm.save_as_mainfile(filepath=os.path.abspath('new/One-Studio.blend'),compress=True)
def aim(q,p):q.rotation_euler=(Vector(p)-q.location).to_track_quat('-Z','Y').to_euler()
def render(n,p,d,size,w=540,h=540):
 cam.data.ortho_scale=size;cam.location=Vector(p)+Vector(d);aim(cam,p)
 sc.render.resolution_x=w;sc.render.resolution_y=h;sc.render.resolution_percentage=100
 sc.render.filepath=os.path.abspath(n+'.png');b.ops.render.render(write_still=True)
sc.cycles.samples=10
sc.frame_set(31)
render('bend2',(0,0,.875),(.8,-1,.04),1.88,590,950)
sc.frame_set(1)
