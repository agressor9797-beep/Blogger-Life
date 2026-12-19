"""Apply a studio preview to the Blender file after exporting the game meshes."""
import bpy, os
mat=bpy.data.materials.new('Chestnut • preview')
mat.use_nodes=True
nodes=mat.node_tree.nodes
links=mat.node_tree.links
bs=nodes.get('Principled BSDF')
bs.inputs['Roughness'].default_value=.47
bs.inputs['Anisotropic'].default_value=.45
tex=nodes.new('ShaderNodeTexImage')
tex.image=bpy.data.images.load(os.path.abspath('project/data/studio/fiber_atlas.png'))
tex.image.colorspace_settings.name='Non-Color'
tex.image.pack()
tex.location=(-650,280)
ramp=nodes.new('ShaderNodeValToRGB')
ramp.location=(-305,265)
ramp.color_ramp.elements[0].color=(.02,.005,.003,1)
ramp.color_ramp.elements[0].position=.2
ramp.color_ramp.elements[1].color=(.215,.103,.071,1)
ramp.color_ramp.elements[1].position=.8
links.new(tex.outputs['Color'],ramp.inputs[0])
links.new(ramp.outputs[0],bs.inputs['Base Color'])
for obj in bpy.context.scene.objects:
 if obj.type=='MESH':
  obj.data.materials.clear()
  obj.data.materials.append(mat)
  obj.data.uv_layers.active_index=0
  obj.data.uv_layers[0].active_render=True
  obj.select_set(False)
o=bpy.data.objects['Silk']
o.select_set(True)
bpy.context.view_layer.objects.active=o
for screen in bpy.data.screens:
 for area in screen.areas:
  if area.type=='VIEW_3D':
   view=area.spaces.active
   view.region_3d.view_distance=.82
   view.region_3d.view_location=(0,0,1.44)
   view.overlay.show_overlays=False
   view.shading.color_type='MATERIAL'
mat.diffuse_color=(.17,.071,.04,1)
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=bpy.data.filepath,compress=True)
