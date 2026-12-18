exec(open('studio.py').read())
import bmesh
s.view_settings.look='AgX - Medium High Contrast'
b.ops.import_scene.gltf(filepath=os.path.abspath('source.glb'))
obs=list(b.context.selected_objects)
for ob in obs:
 m=ob.data
 bm=bmesh.new();bm.from_mesh(m)
 print('CHECK',ob.name,len(m.vertices),len(m.loop_triangles),len(m.uv_layers),len(m.materials),sum(e.is_boundary for e in bm.edges),sum(len(e.link_faces)>2 for e in bm.edges),sum(f.calc_area()<1e-12 for f in bm.faces),flush=True);bm.free()
 coll=b.data.collections.new(ob.name.title());s.collection.children.link(coll)
 for co in list(ob.users_collection):co.objects.unlink(ob)
 coll.objects.link(ob)
 if ob.name=='body':
  for nm,fn in [('Head',lambda x,y,z:z>1.433),('Hand.L',lambda x,y,z:x>.569),('Hand.R',lambda x,y,z:x<-.569),('Foot.L',lambda x,y,z:z<.145 and x>0),('Foot.R',lambda x,y,z:z<.145 and x<0)]:
   ob.vertex_groups.new(name='Selection.'+nm).add([v.index for v in m.vertices if fn(*v.co)],1,'REPLACE')
for im in b.data.images:assert im.packed_file
s.render.resolution_x=960;s.render.resolution_y=1080;cam.data.ortho_scale=1.88;aim(cam,(0,-4,.87),(0,0,.87))
s.cycles.samples=24
for area in b.context.screen.areas:
 if area.type=='VIEW_3D':
  area.spaces.active.region_3d.view_perspective='CAMERA';area.spaces.active.overlay.show_overlays=False;area.spaces.active.shading.color_type='TEXTURE'
b.ops.wm.save_as_mainfile(filepath=os.path.abspath('One.blend'),compress=True)
s.cycles.samples=8
render('master',0,1.503,.53,560,580)
render('original',0,.87,1.88,800,900)
