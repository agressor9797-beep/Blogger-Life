"""Pack the shipped rig/mesh, explicit bare feet, nail plates and thoracic endpoints."""
import bpy,sys,json,numpy as np
from pathlib import Path
from mathutils import Vector
args=sys.argv[sys.argv.index('--')+1:];project=Path(args[0]).resolve();out=Path(args[1]).resolve();sys.path.insert(0,str(Path(__file__).parent))
from thorax_field40 import endpoint_delta
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=str(project/'data/one.glb'))
body=bpy.data.objects['body'];arm=next(m.object for m in body.modifiers if m.type=='ARMATURE')
for ob in [body,bpy.data.objects['shirt']]:
 mat=ob.matrix_world.copy();p=np.array([(mat@v.co)[:] for v in ob.data.vertices]);g=p[:,[0,2,1]].copy();g[:,2]*=-1
 ob.shape_key_add(name='Basis')
 for compact,name in [(True,'Chest compact'),(False,'Chest full')]:
  k=ob.shape_key_add(name=name)
  d=endpoint_delta(g,compact)
  for i in np.flatnonzero(np.linalg.norm(d,axis=1)>1e-8):
   dx,dy,dz=d[i];k.data[int(i)].co+=mat.inverted().to_3x3()@Vector((dx,-dz,dy))
for s,kind,values,ids in json.loads((project/'data/feet.json').read_text()):
 mesh=bpy.data.meshes.new('Bare foot' if kind==0 else 'Toenails')
 pts=[(x*.001,-z*.001,y*.001) for x,y,z,*_ in values];idx=np.array(ids).reshape(-1,3)[:,::-1]
 mesh.from_pydata(pts,[],idx.tolist());mesh.update()
 ob=bpy.data.objects.new(mesh.name+('.L' if s>0 else '.R'),mesh);bpy.context.scene.collection.objects.link(ob)
 ob.parent=arm;ob.matrix_parent_inverse=arm.matrix_world.inverted()
 grp=ob.vertex_groups.new(name='Foot.L' if s>0 else 'Foot.R');grp.add(list(range(len(pts))),1,'REPLACE')
 mod=ob.modifiers.new('One','ARMATURE');mod.object=arm;mesh.polygons.foreach_set('use_smooth',np.ones(len(mesh.polygons),bool))
 ob['purpose']='Barefoot overlay. Game copies original weights at the upper ankle boundary.'
for n in ['sneakers','Icosphere']:
 if n in bpy.data.objects:bpy.data.objects[n].hide_set(True);bpy.data.objects[n].hide_render=True
bpy.ops.file.pack_all()
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(out),compress=True)
