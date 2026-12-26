"""Reopen the exact shipping mobile artist meshes in Blender with an editable A/B sewing allowance.
A companion source to the unmodified high-density concept retained at concepts/rehearsal62/.
blender -b -t 2 -P master.py -- project/data/rehearsal62/outfit.glb concepts/wardrobe63/After-Rehearsal-Fit63.blend
"""
import bpy,sys,numpy as np
from pathlib import Path
from mathutils import Vector
sys.path.insert(0,str(Path(__file__).parent));from gusset import delta
f,out=map(Path,sys.argv[sys.argv.index('--')+1:]);bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=str(f));ob=bpy.data.objects['RehearsalLeggings']
basis=ob.shape_key_add(name='Basis / #62 pattern')
key=ob.shape_key_add(name='Rear gusset / #63 sewing allowance')
M=ob.matrix_world;local_from_world=M.inverted().to_3x3()
coords=np.array([list(M@v.co) for v in ob.data.vertices]);src=coords[:,[0,2,1]].copy();src[:,2]*=-1
old=src.copy()
for i in range(24):old[:,2]=src[:,2]-delta(old)
for i in np.flatnonzero(abs(src[:,2]-old[:,2])>1e-8):
 local=local_from_world@Vector((0.,src[i,2]-old[i,2],0.))
 basis.data[i].co=key.data[i].co+local
key.value=1.;ob['source_mesh']='Exact #63 shipping model; artist slider shows #62 pattern on the same #63 weights at zero. Body, UV, topology unaffected.'
for img in bpy.data.images:
 if img.filepath and not img.packed_file:
  try:img.pack()
  except RuntimeError as err:print(err)
bpy.context.view_layer.objects.active=ob
for o in bpy.context.selected_objects:o.select_set(False)
ob.select_set(True)
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(out),compress=True)
