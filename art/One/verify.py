exec(open('studio.py').read())
s.view_settings.look='AgX - Medium High Contrast'
b.ops.import_scene.gltf(filepath=os.path.abspath('One-Android.glb'))
for ob in b.context.selected_objects:
 m=ob.data;print('TEST',ob.name,len(m.loop_triangles),m.validate(),len(m.uv_layers),flush=True)
for im in b.data.images:print('MAP',im.name,im.size[:],flush=True)
s.cycles.samples=10
render('face',0,1.503,.53,560,580)
render('front',0,.87,1.88,800,900)
render('angle',37,.87,1.88,800,900)
render('side',90,.87,1.88,530,900)
render('back',180,.87,1.88,800,900)
