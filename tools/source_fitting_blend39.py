"""Generate editable Blender masters of the actual exported #39 shorts and tennis dress.
Usage: blender -b -t 2 -P tools/source_fitting_blend39.py -- project OUT.blend
Image maps packed. Bind names/weights, texture coordinates, split normals, material regions
and lining topology correspond to the game mesh; engine-driven body slider targets are
generated from morphs.gd at runtime and are not duplicated as thousands of static meshes.
"""
import bpy,numpy as np,sys,pathlib,struct,json,base64
from mathutils import Vector
root,dest=map(lambda x:pathlib.Path(x).resolve(),sys.argv[sys.argv.index('--')+1:][:2]);bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=str(root/'data'/'one.glb'))
shorts=next(o for o in bpy.data.objects if o.type=='MESH' and o.name=='shorts')
arm=next(m.object for m in shorts.modifiers if m.type=='ARMATURE')
for o in list(bpy.data.objects):
 if o not in [shorts,arm] and o.type!='EMPTY':bpy.data.objects.remove(o,do_unlink=True)
fname='tennisdress';bd=root/'data'/'batch1'
raw=base64.b64decode(json.loads((bd/(fname+'.json')).read_text())['stream']);n,ni=struct.unpack_from('<II',raw);v=np.frombuffer(raw,'<f4',n*20,8).reshape(n,20);t=np.frombuffer(raw,'<u4',ni,8+80*n).reshape(-1,3)[:,::-1]
def cv(p):return (float(p[0]),-float(p[2]),float(p[1]))
me=bpy.data.meshes.new('Court – sewn original / fitted 39');me.from_pydata([cv(p) for p in v],[],t.tolist());me.update()
o=bpy.data.objects.new('tennisdress',me);bpy.context.collection.objects.link(o)
uv=me.uv_layers.new(name='UVMap')
for q in me.loops:
 u,y=v[q.vertex_index,6:8];uv.data[q.index].uv=(u,1.-y)
for p in me.polygons:p.use_smooth=True
me.normals_split_custom_set_from_vertices([cv(p) for p in v[:,3:6]])
names=json.loads((bd/'bones.json').read_text());assert set(names)<=set(arm.data.bones.keys())
groups=[o.vertex_groups.new(name=k) for k in names]
for i in range(n):
 for j,w in zip(v[i,8:12].astype(int),v[i,12:16]):
  if w>1e-6:groups[j].add([i],float(w),'REPLACE')
mod=o.modifiers.new('One – original rig','ARMATURE');mod.object=arm;o.parent=arm
m=bpy.data.materials.new('Court – fabric, dual dye and ribbing');m.use_nodes=True;ns=m.node_tree.nodes;li=m.node_tree.links;pr=ns.get('Principled BSDF')
def tex(k,x,y,linear=False):
 node=ns.new('ShaderNodeTexImage');node.location=(x,y);node.image=bpy.data.images.load(str(bd/(fname+'_'+k+'.png')))
 if linear:node.image.colorspace_settings.name='Non-Color'
 return node
base=tex('base',-850,160);mask=tex('mask',-850,-90,True);normal=tex('normal',-850,-350,True)
ch=ns.new('ShaderNodeSeparateColor');ch.location=(-550,-70);li.new(mask.outputs['Color'],ch.inputs['Color'])
dye=ns.new('ShaderNodeMixRGB');dye.location=(-350,70);dye.inputs[1].default_value=(.871,.807,.694,1);dye.inputs[2].default_value=(.019,.076,.10,1);li.new(ch.outputs['Red'],dye.inputs[0])
col=ns.new('ShaderNodeMixRGB');col.blend_type='MULTIPLY';col.inputs[0].default_value=1.;col.location=(-90,130);li.new(dye.outputs[0],col.inputs[1]);li.new(base.outputs['Color'],col.inputs[2]);li.new(col.outputs[0],pr.inputs['Base Color'])
rough=ns.new('ShaderNodeMath');rough.operation='MULTIPLY_ADD';rough.inputs[1].default_value=.28;rough.inputs[2].default_value=.65;li.new(ch.outputs['Green'],rough.inputs[0]);li.new(rough.outputs[0],pr.inputs['Roughness'])
nm=ns.new('ShaderNodeNormalMap');nm.inputs['Strength'].default_value=.43;li.new(normal.outputs['Color'],nm.inputs['Color']);li.new(nm.outputs['Normal'],pr.inputs['Normal'])
me.materials.append(m);o['license']='MakeHuman2 / punkduck, CC BY 3.0 (project/BATCH1-CREDITS.txt)';shorts['fit']='Original One shorts, actual open leg holes and turned-in edges'
# Export only images/materials used by these two pieces, not the imported body world.
bpy.ops.outliner.orphans_purge(do_recursive=True);bpy.ops.file.pack_all()
bpy.ops.object.select_all(action='DESELECT');o.select_set(True);bpy.context.view_layer.objects.active=o
bpy.ops.wm.save_as_mainfile(filepath=str(dest),compress=True)
print('EDITABLE MASTER',len(shorts.data.vertices),len(o.data.vertices),'skin groups',len(groups),'armature',arm.name)
