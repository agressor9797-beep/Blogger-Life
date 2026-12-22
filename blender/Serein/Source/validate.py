import bpy as b
s=b.context.scene;h=b.data.objects['Serein • combed fibers']
for i in [0,1,2]:
 h['Dye']=i;h.update_tag()
 s.frame_set(1+i*27)
 b.context.view_layer.update()
 print('TEST',i,s.camera.matrix_world.translation[:],h.active_material.node_tree.nodes['Principled BSDF'].inputs[0].default_value[:],b.data.materials['Serein · silk'].node_tree.nodes['Dye'].outputs[0].default_value[:])
print('PACKED',[(im.name,im.packed_file is not None) for im in b.data.images if im.users and im.source=='FILE'])
