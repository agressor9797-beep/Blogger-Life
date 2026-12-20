"""Blender companion source for the four existing garments with repaired armhole weights."""
import bpy,sys,os
from pathlib import Path
args=sys.argv[sys.argv.index('--')+1:];data=Path(args[0]);outfile=Path(args[1])
bpy.ops.wm.read_factory_settings(use_empty=True)
for name,kee in [('one',{'shirt'}),('kit',{'Cloud','Rider','Haze'})]:
 old=set(bpy.data.objects)
 bpy.ops.import_scene.gltf(filepath=str(data/(name+'.glb')))
 for o in set(bpy.data.objects)-old:
  if o.type=='MESH' and o.name not in kee:bpy.data.objects.remove(o,do_unlink=True)
  elif o.type=='ARMATURE':o.name=f'{name}-original-rig';o.show_in_front=False
bpy.ops.outliner.orphans_purge(do_recursive=True);bpy.ops.file.pack_all()
for o in bpy.context.scene.objects:o.select_set(False)
bpy.ops.wm.save_as_mainfile(filepath=str(outfile.resolve()),compress=True)
print("SAVED",[(o.name,len(o.data.vertices),len(o.vertex_groups)) for o in bpy.context.scene.objects if o.type=='MESH'])
