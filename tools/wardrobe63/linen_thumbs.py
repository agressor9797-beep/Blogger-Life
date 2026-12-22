"""Render the two preview cards from the *same* Satin sewing panels/UVs used by sewn_linen.gd,
not a generated garment or a body screenshot. Godot data axes -> Blender (x,-z,y).
blender -b -t 2 -P linen_thumbs.py -- ../project
"""
import bpy,numpy as np,sys,json,base64,struct,math
from pathlib import Path
from mathutils import Vector
p=Path(sys.argv[sys.argv.index('--')+1]);dest=p/'data/rehearsal62'
raw=base64.b64decode(json.loads((p/'data/linen/Satin.json').read_text())['stream'])
n,ni=struct.unpack_from('<II',raw,0);a=np.frombuffer(raw,'<f4',n*18,8).reshape((n,18));ix=np.frombuffer(raw,'<u4',ni,8+n*72).reshape((-1,3))
for upper,id in [(True,'linen_top63'),(False,'linen_bottom63')]:
 bpy.ops.wm.read_factory_settings(use_empty=True);s=bpy.context.scene
 s.render.engine='CYCLES';s.cycles.samples=32;s.cycles.use_denoising=False;s.render.resolution_x=s.render.resolution_y=368;s.render.resolution_percentage=100;s.render.film_transparent=True
 s.world=bpy.data.worlds.new('Studio fill');s.world.use_nodes=True;s.world.node_tree.nodes['Background'].inputs[0].default_value=(.62,.66,.72,1);s.world.node_tree.nodes['Background'].inputs[1].default_value=.55
 fs=ix[np.all((a[ix,8]>.5)==upper,axis=1)][:,::-1];inds=np.unique(fs);remap=np.zeros(len(a),dtype=int);remap[inds]=np.arange(len(inds));fs=remap[fs]
 av=a[inds];c=av[:,:3].astype(float);c=c[:,[0,2,1]];c[:,1]*=-1;pivot=(c.max(0)+c.min(0))/2;c-=pivot
 me=bpy.data.meshes.new(id);me.from_pydata(c.tolist(),[],fs.tolist());me.update();gar=bpy.data.objects.new(id,me);s.collection.objects.link(gar);uv=me.uv_layers.new(name='Sewn UV')
 for l in me.loops:uv.data[l.index].uv=av[l.vertex_index,6:8]
 me.polygons.foreach_set('use_smooth',np.ones(len(fs),dtype=bool))
 normals=av[:,3:6].copy()[:,[0,2,1]];normals[:,1]*=-1;me.normals_split_custom_set_from_vertices(normals.tolist())
 for j in range(2):
  m=bpy.data.materials.new('Cotton jersey, dyed' if j==0 else 'Bound facing');m.use_nodes=True
  nd=m.node_tree.nodes;bs=nd['Principled BSDF'];bs.inputs['Base Color'].default_value=(.078,.043,.075,1) if j==0 else (.043,.027,.049,1);bs.inputs['Roughness'].default_value=.82;bs.inputs['Sheen Weight'].default_value=.27
  tex=nd.new('ShaderNodeTexImage');tex.image=bpy.data.images.load(str(p/'data/cotton_jersey_nor_gl.png'),check_existing=True);tex.image.colorspace_settings.name='Non-Color';no=nd.new('ShaderNodeNormalMap');no.inputs['Strength'].default_value=.18;m.node_tree.links.new(tex.outputs['Color'],no.inputs['Color']);m.node_tree.links.new(no.outputs['Normal'],bs.inputs['Normal']);me.materials.append(m)
 me.polygons.foreach_set('material_index',(np.mean(av[fs,9],axis=1)>.55).astype('i'))
 def aim(o):o.rotation_euler=(-o.location).to_track_quat('-Z','Y').to_euler()
 bpy.ops.object.camera_add(location=(.23,-.88,.16 if upper else .09));cam=bpy.context.object;aim(cam);cam.data.type='ORTHO';cam.data.ortho_scale=.34 if upper else .342;s.camera=cam
 for pos,power,color,size in [((-.43,-.72,.59),15,(1,.91,.85),.68),((.63,-.31,.1),9,(.86,.89,1),.68),((-.24,.34,.59),17,(1,.8,.69),.49)]:
  light=bpy.data.lights.new('Softbox','AREA');light.energy=power;light.shape='DISK';light.size=size;light.color=color;o=bpy.data.objects.new('Card light',light);s.collection.objects.link(o);o.location=pos;aim(o)
 s.render.image_settings.file_format='PNG';s.render.image_settings.color_mode='RGBA';s.render.filepath=str(dest/(id+'.png'));bpy.ops.render.render(write_still=True)
