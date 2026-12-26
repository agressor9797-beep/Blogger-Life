"""Blender 4.3: blender -b After-Rehearsal-Final.blend -P export_fit.py -- <output-dir> <scratch-dir>
One: agra_aoe (AoG.01), CC BY 4.0, adapted in Blogger Life Atelier. Offline mobile derivative of approved master.
Only wardrobe meshes and skeleton are selected. No pose, camera, environment, skin anatomy or game code exported.
"""
import bpy, sys, os, math, hashlib, re
from pathlib import Path
import numpy as np
from mathutils import Matrix
args=sys.argv[sys.argv.index('--')+1:];dest,work=map(Path,args[:2]);dest.mkdir(exist_ok=True,parents=True);work.mkdir(exist_ok=True,parents=True)
sc=bpy.context.scene
rig=bpy.data.objects['One | Fit'];rig.data.pose_position='REST'
for bon in rig.pose.bones: bon.matrix_basis=Matrix.Identity(4)
bpy.context.view_layer.update()
for ob in bpy.context.selected_objects:ob.select_set(False)
def act(o):
 bpy.ops.object.select_all(action='DESELECT');o.hide_set(False);o.select_set(True);bpy.context.view_layer.objects.active=o
def material(name):
 m=bpy.data.materials.new(name);m.use_nodes=True;m.use_backface_culling=False
 p=m.node_tree.nodes.get('Principled BSDF');p.inputs['Metallic'].default_value=0.;p.inputs['Roughness'].default_value=.79
 return m,p
def image_node(m,img):
 n=m.node_tree.nodes.new('ShaderNodeTexImage');n.image=img;n.extension='CLIP';return n
# Bake the concept's actual ivory colour ramps, UV creasing and height-dependent sole mix to a single map.
sh=bpy.data.objects['sneakers'];sm=sh.active_material;nodes=sm.node_tree.nodes;links=sm.node_tree.links
bs=nodes.get('Principled BSDF');emb=nodes.new('ShaderNodeEmission');links.new(bs.inputs['Base Color'].links[0].from_socket,emb.inputs[0]);links.new(emb.outputs[0],nodes.get('Material Output').inputs[0])
fimage=bpy.data.images.new('Ivory lace / diffuse bake',width=1024,height=1024,alpha=False);fimage.generated_color=(.72,.63,.53,1)
tex=image_node(sm,fimage);nodes.active=tex;tex.select=True
act(sh);sc.render.engine='CYCLES';sc.cycles.samples=1
bpy.ops.object.bake(type='EMIT',margin=8,use_clear=False)
fimage.filepath_raw=str(work/'ivory.png');fimage.file_format='PNG';fimage.save();fimage.pack()
shoem,shoe_p=material('62_Ivory_Leather_Canvas')
shoe_p.inputs['Roughness'].default_value=.75
cs=image_node(shoem,fimage);shoem.node_tree.links.new(cs.outputs['Color'],shoe_p.inputs['Base Color'])
nrm=sm.node_tree.nodes['Image Texture.002'].image
nn=image_node(shoem,nrm);normal=shoem.node_tree.nodes.new('ShaderNodeNormalMap');normal.inputs['Strength'].default_value=.53;shoem.node_tree.links.new(nn.outputs[0],normal.inputs['Color']);shoem.node_tree.links.new(normal.outputs[0],shoe_p.inputs['Normal'])
# Match the approved material palette, weave families and roughness. The microtexture is authored per family,
# with a mip-safe apron around each tile. All cloth geometry samples the same unlit PBR atlas.
mats=sorted([m for m in bpy.data.materials if m.name.startswith(('REHEARSAL ·','RS ·'))],key=lambda m:m.name)
W=1024;T=W//4;cols=4
C=np.ones((W,W,4),dtype='f');N=np.empty_like(C);N[:]=[.5,.5,1,1]
R=np.ones_like(C);R[:]=[1,.76,0,1]
coords=np.linspace(0,1,T,dtype='f',endpoint=False);x,y=np.meshgrid(coords,coords);rng=np.random.default_rng(413)
lookup={}
for i,m in enumerate(mats):
 cx=i%4;cy=i//4;lookup[m.name]=(cx,cy)
 name=m.name.lower();base=np.array(m.diffuse_color[:3],dtype='f');fiber=0.;rough=.78
 if 'prune' in name:s=.53*np.cos(2*np.pi*39*x)+.22*np.sin(2*np.pi*68*y)*np.sin(2*np.pi*41*x);rough=.79
 elif 'grosgrain' in name:s=np.cos(2*np.pi*46*y)*.68+.13*np.cos(2*np.pi*89*x);rough=.53
 elif 'jacquard' in name:s=.46*np.cos(2*np.pi*(37*x+22*y))+.27*np.cos(2*np.pi*(35*x-24*y));rough=.76
 elif 'compression' in name:s=.47*np.cos(2*np.pi*(56*x))+.20*np.cos(2*np.pi*(52*y+4*x));rough=.77
 elif 'interlock' in name:s=.40*np.cos(2*np.pi*(67*x+12*y))+.32*np.cos(2*np.pi*(58*y-13*x));rough=.80
 else:s=.38*np.cos(2*np.pi*(34*x+14*y))+.24*np.cos(2*np.pi*(57*y-10*x))
 s=s+.10*rng.normal(size=s.shape)
 ys=slice(cy*T,(cy+1)*T);xs=slice(cx*T,(cx+1)*T)
 C[ys,xs,:3]=np.clip(base*(1+s[:,:,None]*.085),0,1)
 yy,xx=np.gradient(s);nx=-xx*.04;ny=-yy*.04;nz=np.ones_like(xx);mag=np.sqrt(nx**2+ny**2+nz**2)
 N[ys,xs,:3]=.5+.5*np.stack([nx/mag,ny/mag,nz/mag],axis=-1);R[ys,xs,1]=rough+.014*s
def save_tex(name,arr,data=False):
 im=bpy.data.images.new(name,width=W,height=W,alpha=False,is_data=data);im.colorspace_settings.name='Non-Color' if data else 'sRGB';im.pixels.foreach_set(np.ascontiguousarray(arr,dtype='f').ravel());im.update();im.filepath_raw=str(work/(name+'.png'));im.file_format='PNG';im.save();im.pack();return im
# Blender byte Image.pixels expects normalized *encoded* values; albedo is supplied in scene-linear.
C[:, :, :3] = np.where(C[:, :, :3] <= .0031308, 12.92*C[:, :, :3], 1.055*np.power(C[:, :, :3],1/2.4)-.055)
cmap=save_tex('62_Fabric_Albedo',C);nmap=save_tex('62_Fabric_Weave',N,True);orm=save_tex('62_Fabric_ORM',R,True)
cloth,clp=material('62_Studio_Textile_Atlas')
an=image_node(cloth,cmap);cloth.node_tree.links.new(an.outputs[0],clp.inputs['Base Color'])
nn=image_node(cloth,nmap);normal=cloth.node_tree.nodes.new('ShaderNodeNormalMap');normal.inputs['Strength'].default_value=.58;cloth.node_tree.links.new(nn.outputs['Color'],normal.inputs['Color']);cloth.node_tree.links.new(normal.outputs['Normal'],clp.inputs['Normal'])
rr=image_node(cloth,orm);sep=cloth.node_tree.nodes.new('ShaderNodeSeparateColor');cloth.node_tree.links.new(rr.outputs['Color'],sep.inputs['Color']);cloth.node_tree.links.new(sep.outputs['Green'],clp.inputs['Roughness']);cloth.node_tree.links.new(sep.outputs['Blue'],clp.inputs['Metallic'])
groups={'RehearsalTop':[],'RehearsalLeggings':[],'RehearsalShoes':[]}
def map_atlas(o,matname):
 me=o.data;cx,cy=lookup[matname];uv=me.uv_layers.active;default=uv is None
 if uv is None:uv=me.uv_layers.new(name='Atlas')
 for loop in me.loops:
  d=uv.data[loop.index]
  if default:
   p=me.vertices[loop.vertex_index].co;u=.5+.4*np.sin(p.x*11+p.z*6);v=.5+.42*np.sin(p.z*17+p.y*8)
  else:u,v=d.uv[:]
  d.uv=((cx+.045+.91*max(0,min(1,u)))*.25,(cy+.045+.91*max(0,min(1,v)))*.25)
 for uvs in list(me.uv_layers):
  if uvs!=uv:me.uv_layers.remove(uvs)
 uv.name='TEXCOORD_0'
for o in sorted(list(bpy.data.objects),key=lambda ob:ob.name):
 if o.type!='MESH':continue
 mt=re.match(r'(\d+)',o.name)
 if mt:part='RehearsalTop' if int(mt.group(1))<=9 else 'RehearsalLeggings'
 elif o==sh or o.name.startswith('Кеды '):part='RehearsalShoes'
 else:continue
 act(o)
 for mod in list(o.modifiers):o.modifiers.remove(mod)
 # Collapse each panel in isolation; preserve trim paths and never shrink the original sole silhouette.
 # This exports exterior pattern panels double-sided instead of hidden solidify backing.
 if o==sh:ratio=.81
 elif o.name.startswith('Кеды '):ratio=.61
 elif 'gusset' in o.name:ratio=.48
 elif 'band ' in o.name or 'selvedge' in o.name:ratio=.33
 elif 'shoulder' in o.name.lower():ratio=.29
 elif len(o.data.vertices)>320:ratio=.24
 else:ratio=.86
 if ratio<1:
  md=o.modifiers.new('Mobile bounded reduction','DECIMATE');md.ratio=ratio
  bpy.ops.object.modifier_apply(modifier=md.name)
 if o!=sh:
  orig=o.data.materials[0].name;map_atlas(o,orig);o.data.materials.clear();o.data.materials.append(cloth)
 else:
  o.data.materials.clear();o.data.materials.append(shoem)
  for layer in list(o.data.attributes):
   if layer.name=='sole_h':o.data.attributes.remove(layer)
  o.data.uv_layers.active.name='TEXCOORD_0'
 for poly in o.data.polygons:poly.use_smooth=True
 o.data.name=o.name+' Mobile';groups[part].append(o)
for name,objs in groups.items():
 bpy.ops.object.select_all(action='DESELECT')
 for o in objs:o.select_set(True)
 bpy.context.view_layer.objects.active=objs[0]
 if len(objs)>1:bpy.ops.object.join()
 o=bpy.context.view_layer.objects.active;o.name=name;o.data.name=name;o.parent=rig
 md=o.modifiers.new('Bind One','ARMATURE');md.object=rig
 # Clamp to 4 influences and normalize the actual vertex groups before glTF encoding.
 act(o);bpy.ops.object.vertex_group_limit_total(group_select_mode='ALL',limit=4);bpy.ops.object.vertex_group_normalize_all(group_select_mode='ALL',lock_active=False)
 print('MOBILE',name,len(o.data.vertices),len(o.data.polygons),o.matrix_world,[x.name for x in o.data.materials],flush=True)
bpy.ops.object.select_all(action='DESELECT')
for nm in groups:bpy.data.objects[nm].select_set(True)
rig.select_set(True);bpy.context.view_layer.objects.active=rig
bpy.ops.export_scene.gltf(filepath=str(dest/'outfit.glb'),export_format='GLB',use_selection=True,export_yup=True,export_animations=False,export_morph=False,export_skins=True,export_rest_position_armature=True,export_armature_object_remove=False,export_texcoords=True,export_normals=True,export_tangents=True,export_cameras=False,export_lights=False)
