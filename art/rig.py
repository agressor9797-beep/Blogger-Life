import os,bpy,json,math,numpy as np
from mathutils import Matrix,Vector
exec(open('art/body.py').read())
bpy.ops.wm.open_mainfile(filepath=os.path.abspath('Aster.blend'))
bpy.context.preferences.filepaths.save_version=0
data=json.load(open("rig.json"))
C=Matrix.Rotation(math.pi/2,4,'X')
def coord(m):
 return C@Matrix([m[i:i+4] for i in [0,4,8,12]])@C.inverted()
rest=[coord(x[2]) for x in data['bones']]
arm=bpy.data.armatures.new('One • 94')
rig=bpy.data.objects.new('One | Aster fitting',arm)
bpy.context.scene.collection.objects.link(rig)
bpy.context.view_layer.objects.active=rig
rig.select_set(True)
bpy.ops.object.mode_set(mode='EDIT')
for i,(name,parent,_) in enumerate(data['bones']):
 b=arm.edit_bones.new(name);b.head=rest[i].translation
 b.tail=b.head+rest[i].to_3x3()@Vector((0,0,.06))
 if parent>=0:b.parent=arm.edit_bones[data['bones'][parent][0]]
bpy.ops.object.mode_set(mode='OBJECT')
arm.display_type='STICK'
rig.show_in_front=False
rig.hide_render=True
rig.hide_set(True)
for label,col in zip(['AsterTop','AsterShort'],sorted(bpy.data.collections,key=lambda c:c.name)):
 buf=np.fromfile(label+'.bin',dtype='uint32',count=2)
 raw=np.fromfile(label+'.bin',offset=8,count=15*int(buf[0]),dtype='float32').reshape(-1,15)
 cur=0
 for obj in col.objects:
  assert obj.type=='MESH'
  groups={}
  for v in obj.data.vertices:
   row=raw[cur];cur+=1
   assert (v.co-Vector((row[0],-row[2],row[1]))).length<.00001
   weights={}
   for point,factor in zip(row[9:12].astype(int),row[12:15]):
    for index,f in zip(B[point],W[point]):
     if factor*f>1e-5:weights[index]=weights.get(index,0)+factor*f
   chosen=sorted(weights.items(),key=lambda x:-x[1])[:4]
   for index,w in chosen:
    if index not in groups:groups[index]=obj.vertex_groups.new(name=names[index])
    groups[index].add([v.index],float(w/sum(t[1] for t in chosen)),'REPLACE')
  mod=obj.modifiers.new('One 94 • Skin','ARMATURE')
  mod.object=rig
 print(label,cur)
 assert cur==len(raw)
scene=bpy.context.scene
scene.frame_start=1;scene.frame_end=len(data['frames']);scene.render.fps=30
bind=[arm.bones[name].matrix_local.copy() for name,_,_ in data['bones']]
for f,frame in enumerate(data['frames'],1):
 transforms=[coord(t)@rest[i].inverted()@bind[i] for i,t in enumerate(frame)]
 for i,(name,parent,_) in enumerate(data['bones']):
  pb=rig.pose.bones[name]
  trans=bind[i].inverted()
  if parent>=0:trans=trans@bind[parent]@transforms[parent].inverted()
  pb.matrix_basis=trans@transforms[i]
  for key in ('location','rotation_quaternion','scale'):pb.keyframe_insert(data_path=key,frame=f,group=name)
rig.animation_data.action.name='One • Walk 02 • 30 fps'
scene.frame_set(1)
for a in bpy.context.screen.areas:
 if a.type=='VIEW_3D':
  s=a.spaces.active;s.region_3d.view_distance=1.23;s.region_3d.view_location=(0,0,1.05);s.region_3d.view_rotation=(.69636,.69636,.12279,.12279)
  s.shading.color_type='MATERIAL';s.shading.light='STUDIO';s.shading.show_cavity=True;s.overlay.show_overlays=False
bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath('Aster-One.blend'),compress=True)
for f in [1,20,45,75]:
 scene.frame_set(f)
 deps=bpy.context.evaluated_depsgraph_get()
 vs=[v.co for o in bpy.data.objects if o.type=='MESH' for v in o.evaluated_get(deps).data.vertices]
 print('POSE',f,np.min(vs,axis=0),np.max(vs,axis=0))
