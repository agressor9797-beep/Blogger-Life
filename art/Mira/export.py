exec(open('finish.py').read().split("render('test'")[0])
exec(open('details.py').read())
b.ops.object.select_all(action='DESELECT');o.select_set(True);b.context.view_layer.objects.active=o
b.ops.object.mode_set(mode='EDIT');b.ops.mesh.select_all(action='SELECT');b.ops.mesh.separate(type='MATERIAL');b.ops.object.mode_set(mode='OBJECT')
for obj in list(s.objects):
 if obj.type=='MESH':obj.name=obj.data.materials[0].name+' shell'
 if obj.type in ('MESH','CURVE'):obj.select_set(True)
b.ops.object.convert(target='MESH')
b.ops.export_scene.gltf(filepath=os.path.abspath('Mira.glb'),use_selection=True,export_format='GLB',export_animations=False)
print('triangles',sum(len(q.data.loop_triangles) for q in s.objects if q.type=='MESH'))
s.cycles.samples=16
aim(cam,(0,-4,0),(0,0,0));cam.data.ortho_scale=2;s.render.resolution_x=720;s.render.resolution_y=1440
b.ops.wm.save_as_mainfile(filepath=os.path.abspath('Mira.blend'),compress=True)
s.cycles.samples=12
render('portrait',-15,.716,.55,660,720)
render('full',0,0,2,660,1320)
render('profile',90,0,2,540,1200)
render('back',180,0,2,600,1200)
render('view',36,0,2,600,1200)
