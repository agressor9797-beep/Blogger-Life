"""Inspect a saved, reopened scene without executing the modelling scripts."""
import bpy
scene=bpy.context.scene
assert len(bpy.data.cameras)==7 and scene.camera.name=="Portrait"
assert not bpy.data.libraries and not bpy.data.armatures and not bpy.data.actions
assert not any(image.source=='FILE' and image.filepath for image in bpy.data.images)
counts={}
for o in scene.objects:
 counts[o.type]=counts.get(o.type,0)+1
 if o.type=="MESH":
  assert not o.data.validate(verbose=True),o.name
print("Verified self-contained static scene",counts)
