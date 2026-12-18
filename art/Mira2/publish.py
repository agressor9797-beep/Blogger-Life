exec(open('work.py').read().split('s.cycles.samples=7')[0])
def select(obs):
 b.ops.object.select_all(action='DESELECT')
 for ob in obs:ob.select_set(True)
 b.context.view_layer.objects.active=obs[0]
def combine(obs,name):
 select(obs)
 if len(obs)>1:b.ops.object.join()
 ob=obs[0];ob.name=name;return ob
def export(name):
 b.ops.export_scene.gltf(filepath=os.path.abspath(name+'.glb'),use_selection=True,export_format='GLB',export_animations=False)
extras=[ob for ob in s.objects if ob!=o and ob.type in ('MESH','CURVE')]
select(extras);b.ops.object.convert(target='MESH')
groups={}
for ob in extras:
 key=ob.name.split('.')[0]
 if key.startswith("Wisps") or key in ['Silk lock','Onyx locks 0','Onyx locks 1']:key='Locks'
 elif key in ['Lashes','Lid','Tearline','Kohl','Crease','Lower liner']:key='Eyelids'
 elif key in ['Cornea','Iris','Pupil','Softbox','Glint','Limbus']:key='Eyes'
 elif key in ['Cotton laces','Herringbone']:key='Laces'
 elif key in ['Flax','Flat fell']:key='Denim seams'
 elif key in ['Gilt stitching','Brass']:key='Hardware'
 groups.setdefault(key,[]).append(ob)
extras=[combine(obs,name) for name,obs in groups.items()]
def copy(ob):
 q=ob.copy();q.data=ob.data.copy();s.collection.objects.link(q);return q
mob=copy(o)
select([o]);b.ops.object.mode_set(mode='EDIT');b.ops.mesh.select_all(action='SELECT');b.ops.mesh.separate(type='MATERIAL');b.ops.object.mode_set(mode='OBJECT')
surfaces=[ob for ob in s.objects if ob.type=='MESH' and ob not in extras and ob!=mob]
for ob in surfaces:ob.name=ob.data.materials[0].name+' shell'
select(surfaces+extras);export('Mira')
def dec(ob,ratio,protect=False):
 select([ob]);mod=ob.modifiers.new('Reduction','DECIMATE');mod.ratio=ratio
 if protect:
  gr=ob.vertex_groups.new(name='Preserve')
  for v in ob.data.vertices:
   x,t,d=loc(v.co)
   if t<138 and d>21 or (430<t<530 and abs(x)>120):gr.add([v.index],1,'REPLACE')
  mod.vertex_group=gr.name;mod.invert_vertex_group=True;mod.vertex_group_factor=7
 b.ops.object.modifier_apply(modifier=mod.name)
dec(mob,.53,True)
def compact(obs,nm,r,metal=0):
 q=combine([copy(g) for g in obs],nm)
 me=q.data;attr=me.color_attributes.new(name='COLOR_0',type='BYTE_COLOR',domain='POINT')
 colors=[mat.node_tree.nodes['Principled BSDF'].inputs[0].default_value[:] for mat in me.materials]
 for f in me.polygons:
  for i in f.vertices:attr.data[i].color=colors[f.material_index]
 mat=material(nm,(1,1,1),r,metal)
 nt=mat.node_tree;v=nt.nodes.new('ShaderNodeVertexColor');v.layer_name='COLOR_0'
 nt.links.new(v.outputs['Color'],nt.nodes['Principled BSDF'].inputs[0])
 me.materials.clear();me.materials.append(mat)
 return q
metal=[ob for ob in extras if ob.name in ('Hardware','Fine silver')]
parts=[ob for ob in extras if ob not in metal]
lite=compact(parts,'Detail',.53);dec(lite,.57)
gold=compact(metal,'Jewels',.32,.68);dec(gold,.64)
select([mob,lite,gold]);export('Mira-mobile')
for q in [mob,lite,gold]:b.data.objects.remove(q,do_unlink=True)
select(surfaces+extras)
aim(cam,(0,-4,0),(0,0,0));cam.data.ortho_scale=2;s.render.resolution_x=720;s.render.resolution_y=1440
s.cycles.samples=32
for area in b.context.screen.areas:
 if area.type=='VIEW_3D':
  area.spaces.active.region_3d.view_perspective='CAMERA';area.spaces.active.overlay.show_overlays=False;area.spaces.active.shading.color_type='TEXTURE'
b.ops.wm.save_as_mainfile(filepath=os.path.abspath('Mira.blend'),compress=True)
s.cycles.samples=13
render('portrait',-15,.716,.55,660,720)
render('full',0,0,2,660,1320)
render('profile',90,0,2,540,1200)
render('back',180,0,2,600,1200)
render('view',36,0,2,600,1200)
render('eyes',0,.8,.205,720,720)
