import bpy as b,math,os
s=b.context.scene
c=s.camera
s.frame_start=1;s.frame_end=108;s.render.fps=18
pivot=b.data.objects.new('Turntable • 360',None)
s.collection.objects.link(pivot)
c.parent=pivot
for frame,z in [(1,0),(109,2*math.pi)]:
 pivot.rotation_euler.z=z
 pivot.keyframe_insert('rotation_euler',index=2,frame=frame)
for k in pivot.animation_data.action.fcurves[0].keyframe_points:k.interpolation='LINEAR'
s.frame_set(1)
b.ops.object.select_all(action='DESELECT')
h=b.data.objects['Serein • combed fibers']
b.context.view_layer.objects.active=h;h.select_set(True)
h['Dye']=0
h.id_properties_ui('Dye').update(min=0,max=2,description='0 Chestnut / 1 Onyx / 2 Flax')
for mat,name in [('Serein · silk','Dye'),('Serein · filaments','Principled BSDF')]:
 n=b.data.materials[mat].node_tree.nodes[name]
 socket=n.outputs[0] if name=='Dye' else n.inputs[0]
 for i in range(3):
  v=socket.default_value[i]
  d=socket.driver_add('default_value',i).driver
  p=d.variables.new();p.name='shade';p.targets[0].id=h;p.targets[0].data_path='["Dye"]'
  d.expression=f'{v} if shade<1 else {(.009,.008,.013)[i]} if shade<2 else {(.68,.442,.238)[i]}'
for area in b.context.screen.areas:
 if area.type=='VIEW_3D':
  a=area.spaces.active;a.overlay.show_overlays=False;a.region_3d.view_perspective='CAMERA';a.shading.color_type='MATERIAL'
 if area.type=='PROPERTIES':area.spaces.active.context='OBJECT'
for m in b.data.materials:
 if m.name.startswith('Serein'):m.diffuse_color=(.095,.032,.014,1.)
s.render.filepath='//shots/serein_';s.cycles.samples=48
s.render.use_persistent_data=False
b.context.preferences.filepaths.save_version=0
print('ASSET',len(h.data.curves),len(h.data.points),[(im.name,im.packed_file is not None) for im in b.data.images if im.users and im.source=='FILE'])
b.ops.wm.save_as_mainfile(filepath=os.path.abspath('out/Serein.blend'),compress=True)
