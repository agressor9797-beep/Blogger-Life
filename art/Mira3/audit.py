import math,mathutils as mu
import bpy as b,json,struct,os
for nm in ['Mira','Mira-mobile']:
 b.ops.wm.read_factory_settings(use_empty=True)
 b.ops.import_scene.gltf(filepath=os.path.abspath(nm+'.glb'))
 with open(nm+'.glb','rb') as f:
  f.seek(12);size=struct.unpack('<I',f.read(4))[0];f.read(4);j=json.loads(f.read(size))
 ps=[p for m in j['meshes'] for p in m['primitives']]
 print('Audit',nm,len(j['meshes']),len(ps),sum(j['accessors'][p['indices']]['count']//3 for p in ps),sum('COLOR_0' in p['attributes'] for p in ps),[(im.name,im.size[:]) for im in b.data.images],flush=True)
 for ob in b.context.scene.objects:
  assert not ob.data.validate()
exec(open('studio.py').read().split("b.ops.wm.read_factory_settings(use_empty=True)")[1].split('b.ops.import_scene')[0])
s.world.color=(.055,.084,.103);s.cycles.samples=6
for ob in s.objects:
 if ob.type=='LIGHT':ob.data.energy*=.74
s.view_settings.look='AgX - Medium High Contrast'
render('mobile',-15,.716,.55,500,550)
render('mobilefull',0,0,2,520,1040)
