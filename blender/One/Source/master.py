import os,bpy as b,numpy as np,json
from math import *
from mathutils import Vector,Matrix
from scipy.spatial import cKDTree
b.ops.wm.read_factory_settings(use_empty=True)
b.ops.import_scene.gltf(filepath=os.path.abspath('new/one.glb'))
O=b.data.objects;o=O['body'];rig=o.parent;sc=b.context.scene
def material(n,c,r=.56):
 m=b.data.materials.new(n);m.use_nodes=True;p=m.node_tree.nodes.get('Principled BSDF');p.inputs[0].default_value=(*c,1);p.inputs['Roughness'].default_value=r;m.diffuse_color=(*c,1);return m
for name,color in [('shirt',(.25,.36,.45)),('shorts',(.063,.045,.095)),('hair',(.09,.036,.023)),('Fingernails',(.75,.38,.32))]:
 q=O[name];q.data.materials.clear();q.data.materials.append(material(name+' silk',color,.31 if name=='Fingernails' else .58))
O['sneakers'].hide_render=True;O['sneakers'].hide_set(True)
O['hair'].hide_render=True
for i in [0,1]:
 m=o.data.materials[i];nt=m.node_tree;p=nt.nodes.get('Principled BSDF')
 for inp in ['Normal','Roughness','Metallic']:
  for l in list(p.inputs[inp].links):nt.links.remove(l)
 p.inputs['Roughness'].default_value=.55;p.inputs['Metallic'].default_value=0;p.inputs['Specular IOR Level'].default_value=.21
def aim(q,p):q.rotation_euler=(Vector(p)-q.location).to_track_quat('-Z','Y').to_euler()
for loc,power,color,size in [((-1.3,-1.7,2.4),80,(1,.89,.83),1.25),((1.45,-1,1.3),44,(.76,.86,1),1.3),((.65,1,2.2),110,(1,.75,.56),1),((-1,1,.65),42,(.55,.72,1),1.4)]:
 b.ops.object.light_add(type='AREA',location=loc);q=b.context.object;q.data.energy=power;q.data.color=color;q.data.shape='DISK';q.data.size=size;aim(q,(0,0,1.1))
sc.world=b.data.worlds.new('Studio');sc.world.color=(.095,.115,.15)
b.ops.object.camera_add();cam=b.context.object;sc.camera=cam;cam.data.type='ORTHO'
sc.render.engine='CYCLES';sc.cycles.samples=6;sc.cycles.max_bounces=2;sc.cycles.use_denoising=False;sc.render.use_persistent_data=True
sc.view_settings.view_transform='AgX';sc.view_settings.look='AgX - Medium High Contrast'
def render(n,p,d,size,w=540,h=540):
 cam.data.ortho_scale=size;cam.location=Vector(p)+Vector(d);aim(cam,p)
 sc.render.resolution_x=w;sc.render.resolution_y=h;sc.render.resolution_percentage=100
 sc.render.filepath=os.path.abspath(n+'.png');b.ops.render.render(write_still=True)
import bmesh
def retopo(q,levels=1):
 print('START',q.name,flush=True)
 b.ops.object.select_all(action='DESELECT');q.select_set(True);b.context.view_layer.objects.active=q
 if q.data.has_custom_normals:b.ops.mesh.customdata_custom_splitnormals_clear()
 b.ops.object.mode_set(mode='EDIT');b.ops.mesh.select_all(action='SELECT')
 b.ops.mesh.remove_doubles(threshold=.000001)
 b.ops.mesh.tris_convert_to_quads(face_threshold=.66,shape_threshold=.91,uvs=True,materials=True)
 b.ops.object.mode_set(mode='OBJECT')
 q.data.polygons.foreach_set('use_smooth',np.ones(len(q.data.polygons),bool))
 print('QUADS',q.name,len(q.data.polygons),sum(p.loop_total==4 for p in q.data.polygons))
 for m in q.modifiers:
  if m.type=='ARMATURE':m.use_deform_preserve_volume=True
 mod=q.modifiers.new('Contour • Catmull-Clark','SUBSURF');mod.levels=levels;mod.render_levels=levels
 mod.show_only_control_edges=True;mod.use_limit_surface=False;mod.quality=2
# Shoe insert kept on the source mesh but hidden for barefoot preview
transparent=b.data.materials.new('Footwear insert • hidden');transparent.use_nodes=True
nt=transparent.node_tree;nt.links.new(nt.nodes.new('ShaderNodeBsdfTransparent').outputs[0],nt.nodes['Material Output'].inputs[0])
o.data.materials.append(transparent)
V=np.array([v.co.z for v in o.data.vertices]);indices=np.array([p.vertices[:] for p in o.data.polygons]);mi=np.array([p.material_index for p in o.data.polygons],'i');mi[V[indices].min(1)<.121]=2;o.data.polygons.foreach_set('material_index',mi)
for q in [O['shirt'],O['shorts']]:retopo(q)
skin=material('Instep',(.479,.310,.254));plate=material('Pearl',(.84,.36,.33),.32)
for sign,part,rows,inds in json.load(open('new/feet.json')):
 side='L' if sign==1 else 'R'
 me=b.data.meshes.new('Foot shell')
 v=np.array(rows)[:,:3][:,[0,2,1]]*[.001,-.001,.001];t=np.array(inds).reshape(-1,3)
 if np.median((np.cross(v[t[:,1]]-v[t[:,0]],v[t[:,2]]-v[t[:,0]])*(np.array(rows)[t[:,0],3:][:,[0,2,1]]*[1,-1,1])).sum(1))<0:t=t[:,::-1]
 me.from_pydata(v,[],t);me.update();me.materials.append(plate if part else skin)
 q=b.data.objects.new(('Toe nails.' if part else 'Bare foot.')+side,me);sc.collection.objects.link(q)
 q.vertex_groups.new(name='Foot.'+side).add(list(range(len(v))),1,'REPLACE')
 q.modifiers.new('One','ARMATURE').object=rig
 if not part:pass
b.ops.object.select_all(action='DESELECT');o.select_set(True);b.context.view_layer.objects.active=o
b.ops.object.mode_set(mode='EDIT')
bm=bmesh.from_edit_mesh(o.data)
bmesh.ops.delete(bm,geom=[f for f in bm.faces if f.material_index==2],context='FACES')
bmesh.update_edit_mesh(o.data)
b.ops.object.mode_set(mode='OBJECT')
for side in ['L','R']:O['Bare foot.'+side].select_set(True)
b.ops.object.join()
retopo(o)
print("KEYS",[(key.name,len(key.data)) for key in o.data.shape_keys.key_blocks],flush=True)
for q in [O['Fingernails'],O['Toe nails.L'],O['Toe nails.R']]:
 retopo(q)
def rotate(name,axis,degrees):
 q=rig.pose.bones[name];p=q.head.copy()
 q.matrix=Matrix.Translation(p)@Matrix.Rotation(radians(degrees),4,axis)@Matrix.Translation(-p)@q.matrix
 b.context.view_layer.update()
def pose(frame,flex):
 sc.frame_set(frame)
 for q in rig.pose.bones:q.matrix_basis=Matrix.Identity(4)
 b.context.view_layer.update()
 for side,k in [('L',1),('R',-1)]:
  rotate('UpperArm.'+side,'Y',k*(74-flex*12))
  rotate('UpperArm.'+side,'X',-7)
  if side=='L':
   rotate('LowerArm.L','X',-flex*79)
   rotate('Thigh.L','X',-flex*35)
   rotate('Shin.L','X',flex*58)
   rotate('Foot.L','X',flex*9)
  for finger in ['Index','Middle','Ring','Little']:
   for ix in range(1,4):
    q=rig.pose.bones[finger+str(ix)+'.'+side]
    q.rotation_mode='QUATERNION'
    axis=q.bone.matrix_local.to_3x3().inverted() @ Vector((0,k,0))
    q.rotation_quaternion=Matrix.Rotation(radians(4+flex*(23 if ix<3 else 14)),3,axis).to_quaternion()
 for q in rig.pose.bones:
  q.rotation_mode='QUATERNION'
  for prop in ['rotation_quaternion','location','scale']:q.keyframe_insert(prop,frame=frame)
 b.context.view_layer.update()
for frame,f in [(1,0),(31,1),(61,0)]:pose(frame,f)
sc.frame_start=1;sc.frame_end=60;sc.frame_set(1)
O['hair'].hide_set(True)
with b.data.libraries.load(os.path.abspath('../../Serein/Serein.blend'),link=False) as (src,dst):
 dst.objects=[x for x in src.objects if x.startswith('Serein •')]
for q in dst.objects:
 sc.collection.objects.link(q);q.parent=rig;q.parent_type='BONE';q.parent_bone='Head'
 b.context.view_layer.update();q.matrix_world=Matrix.Identity(4)
cam.location=(.55,-4,1.22);aim(cam,(0,0,.87));cam.data.ortho_scale=1.87
sc.render.resolution_x=660;sc.render.resolution_y=990;sc.cycles.samples=24
b.ops.object.select_all(action='DESELECT');o.select_set(True);b.context.view_layer.objects.active=o
for a in b.context.screen.areas:
 if a.type=='VIEW_3D':
  a.spaces.active.region_3d.view_perspective='CAMERA';a.spaces.active.overlay.show_overlays=False;a.spaces.active.shading.color_type='MATERIAL'
b.context.preferences.filepaths.save_version=0
b.ops.file.pack_all()
b.ops.wm.save_as_mainfile(filepath=os.path.abspath('new/One-Studio.blend'),compress=True)
sc.cycles.samples=9
render('portrait',(0,-.038,1.51),(.36,-1,.04),.485,660,780)
render('full',(0,0,.875),(.16,-1,.08),1.88,590,950)
sc.frame_set(31)
render('flex',(0,0,.875),(.8,-1,.04),1.88,590,950)
sc.frame_set(1)
render('bare',(.02,-.04,.068),(.38,-1,.72),.36,650,470)
