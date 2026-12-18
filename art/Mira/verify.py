import bpy as b,json,struct
b.ops.wm.read_factory_settings(use_empty=True)
import os
b.ops.import_scene.gltf(filepath=os.path.abspath('Mira.glb'))
print([(o.name,len(o.data.polygons),o.data.validate()) for o in b.context.scene.objects])
print([(im.name,im.size[:]) for im in b.data.images])
f=open('Mira.glb','rb');f.seek(12);size=struct.unpack('<I',f.read(4))[0];f.read(4);j=json.loads(f.read(size));print('triangles',sum(j['accessors'][p['indices']]['count']//3 for m in j['meshes'] for p in m['primitives']))
