import bpy as b,bmesh,os
b.ops.object.select_all(action='DESELECT')
for ob in b.context.scene.objects:
 if ob.type!='MESH':continue
 ob.select_set(True);b.context.view_layer.objects.active=ob
 m=ob.data;bm=bmesh.new();bm.from_mesh(m);bmesh.ops.remove_doubles(bm,verts=list(bm.verts),dist=.000001)
 print('WELD',ob.name,len(bm.verts),sum(e.is_boundary for e in bm.edges),sum(len(e.link_faces)>2 for e in bm.edges),flush=True)
 if ob.name!='body':
  bm.to_mesh(m);m.update()
  md=ob.modifiers.new('LOD','DECIMATE');md.ratio={'hair':.76,'sneakers':.34,'shirt':.59,'shorts':.58}[ob.name]
  b.ops.object.modifier_apply(modifier=md.name)
 bm.free()
for im in list(b.data.images):
 if not im.packed_file:continue
 n=im.name.lower();r=2048 if 'basecolor' in n or 'diffuse' in n else (512 if 'roughness' in n else 1024)
 if im.size[0]>r:
  im.scale(r,r);im.pack()
b.ops.export_scene.gltf(filepath=os.path.abspath('One-Android.glb'),export_format='GLB',use_selection=True,export_animations=False)
