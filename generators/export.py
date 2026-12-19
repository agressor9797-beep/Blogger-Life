import bpy as b
b.ops.object.select_all(action='DESELECT')
for name in ['Rider','Noir','Riviera','Jade','Cloud','Jeans','Court','Luna','Iris','Haze','Muse','Stride']:
 o=b.data.objects[name];o.select_set(True);o.parent.select_set(True);o.parent.data.pose_position='REST'
 for m in o.data.materials:m.use_nodes=False;m.use_backface_culling=False
b.ops.export_scene.gltf(filepath='/workspace/collection/kit.glb',use_selection=True,export_animations=False,export_morph=False,export_rest_position_armature=True)
