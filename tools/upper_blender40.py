"""Generate editable, skinned Blender masters, preserving all plies, cut seams,
training UVs, per-surface partitions and skin influences; signed atlas maps packed.
Usage: blender -b -t 2 -P tools/upper_blender40.py -- project MASTER.blend [extra module dirs]
"""
import bpy,numpy as np,sys,json,base64,struct
from pathlib import Path
args=sys.argv[sys.argv.index('--')+1:];P=Path(args[0]).resolve();out=Path(args[1]).resolve();sys.path[:0]=[str(Path(__file__).parent)]+args[2:]
from sculpt_atelier38 import GLB
from thorax_field40 import endpoint_delta
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=str(P/'data/one.glb'))
arm=next(m.object for o in bpy.data.objects if o.name=='shirt' for m in o.modifiers if m.type=='ARMATURE')
for o in list(bpy.data.objects):
 if o!=arm and o.type!='EMPTY':bpy.data.objects.remove(o,do_unlink=True)
bpy.ops.outliner.orphans_purge(do_recursive=True)
def cv(p):return np.stack([p[:,0],-p[:,2],p[:,1]],axis=1).astype('f4')
def mat(label,basepath,normalpath,roughpath=None,packed_rough=False):
 key=label+' · Atelier'
 if key in bpy.data.materials:return bpy.data.materials[key]
 m=bpy.data.materials.new(key);m.use_nodes=True;nt=m.node_tree;pr=nt.nodes.get('Principled BSDF');pr.inputs['Roughness'].default_value=.72
 def tex(path,n,x,y,color=False):
  if not path or not path.is_file():return
  t=nt.nodes.new('ShaderNodeTexImage');t.location=(x,y);t.label=n;t.image=bpy.data.images.load(str(path),check_existing=True)
  if not color:t.image.colorspace_settings.name='Non-Color'
  return t
 base=tex(basepath,'Original woven fabric',-720,120,True)
 if base:nt.links.new(base.outputs['Color'],pr.inputs['Base Color'])
 normal=tex(normalpath,'Fabric relief',-720,-160)
 if normal:
  nn=nt.nodes.new('ShaderNodeNormalMap');nn.inputs['Strength'].default_value=.32;nn.location=(-280,-110);nt.links.new(normal.outputs['Color'],nn.inputs['Color']);nt.links.new(nn.outputs['Normal'],pr.inputs['Normal'])
 rough=tex(roughpath,'Packed material channels',-720,-400)
 if rough:
  split=nt.nodes.new('ShaderNodeSeparateColor');split.location=(-350,-325);nt.links.new(rough.outputs['Color'],split.inputs['Color']);nt.links.new(split.outputs['Green'],pr.inputs['Roughness'])
 return m
d=P/'data';gs=[GLB(d/'one.glb'),GLB(d/'kit.glb')]
ids=['shirt','Cloud','Noir','Haze','Rider','sportbra','tennisdress','Luna','Satin','SatinTucked'];obj_count=0
for id in ids:
 col=bpy.data.collections.new(id+' · №40');bpy.context.scene.collection.children.link(col)
 if id in ['sportbra','tennisdress','Luna','Satin','SatinTucked']:
  court=id in ['sportbra','tennisdress'];dir=d/('batch1' if court else 'linen')
  buf=base64.b64decode(json.loads((dir/(id+'.json')).read_text())['stream']);n,ni=struct.unpack_from('<II',buf);dim=20 if court else 18;v=np.frombuffer(buf,'<f4',n*dim,8).reshape((n,dim));f=np.frombuffer(buf,'<u4',ni,8+4*dim*n).reshape(-1,3)
  names=json.loads((dir/'bones.json').read_text());o=8 if court else 10
  material=mat(id,dir/(id+'_base.png'),dir/(id+'_normal.png'),dir/(id+'_mask.png')) if court else mat('Tailored jersey',d/'cotton_jersey_Diffuse.png',d/'cotton_jersey_nor_gl.png',d/'cotton_jersey_arm.png')
  rows=[(id,v[:,:3],v[:,3:6],v[:,6:8],v[:,o:o+4].astype(int),v[:,o+4:o+8],f[:,::-1],material,v[:,8:10] if not court else None)]
 else:
  g=gs[int(id!='shirt')];nd=next(k for k in g.doc['nodes'] if k.get('name')==id and 'mesh' in k);names=[g.doc['nodes'][i]['name'] for i in g.doc['skins'][nd['skin']]['joints']];rows=[]
  for pr in g.doc['meshes'][nd['mesh']]['primitives']:
   a=pr['attributes'];p,no,uv,j,w=[g.acc(a[k]) for k in ('POSITION','NORMAL','TEXCOORD_0','JOINTS_0','WEIGHTS_0')];f=g.acc(pr['indices']).reshape(-1,3);label=g.doc['materials'][pr['material']]['name']
   fabric='brown_leather' if id=='Rider' else 'cotton_jersey'
   material=mat(id+': '+label,d/(fabric+'_Diffuse.png'),d/(fabric+'_nor_gl.png'),d/(fabric+'_arm.png'));rows.append((label,p,no,uv,j,w,f,material,None))
 for s,(label,p,no,uv,j,w,f,m,mask) in enumerate(rows):
  me=bpy.data.meshes.new(id+' / '+label);me.from_pydata(cv(p).tolist(),[],f.tolist());me.update()
  obj=bpy.data.objects.new(id+' / '+label,me);col.objects.link(obj)
  # Preserve complete triangle data (do not decimate lining/rims or weld UV seams).
  b_uv=me.uv_layers.new(name='Pattern UV');ld=np.fromiter((l.vertex_index for l in me.loops),dtype=int);u=uv[ld].copy();u[:,1]=1.-u[:,1];b_uv.data.foreach_set('uv',u.astype('f4').ravel())
  me.polygons.foreach_set('use_smooth',np.ones(len(me.polygons),dtype=bool));me.normals_split_custom_set_from_vertices(cv(no).tolist());me.materials.append(m)
  if mask is not None:
   cm=me.color_attributes.new(name='Cut selection / binding',type='FLOAT_COLOR',domain='POINT');color=np.ones((len(p),4),'f4');color[:,2]=0.;color[:,:2]=mask;cm.data.foreach_set('color',color.ravel())
  groups=[obj.vertex_groups.new(name=n) for n in names]
  for i in range(len(p)):
   for k,h in zip(j[i],w[i]):
    if h>1e-6:groups[int(k)].add([i],float(h),'REPLACE')
  mod=obj.modifiers.new('Original One rig','ARMATURE');mod.object=arm;obj.parent=arm
  obj.shape_key_add(name='Basis')
  for key,compact in [('Chest / smaller',True),('Chest / larger',False)]:
   sk=obj.shape_key_add(name=key);sk.data.foreach_set('co',cv(p+endpoint_delta(p.astype(float),compact)).ravel())
  obj['source']='Atelier #40 exact game mesh and cut; no naked skin present in this file'
  obj.hide_set(id!='sportbra');obj.hide_render=id!='sportbra';obj_count+=1
arm.hide_set(True);bpy.ops.file.pack_all()
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(out),compress=True)
print('BUILT upper master #40; actual distinct cuts 9 + tucked variant; editable mesh sections:',obj_count)
