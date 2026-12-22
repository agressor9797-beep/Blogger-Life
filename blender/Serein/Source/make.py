import os,sys,bpy as b
from mathutils import Vector,Matrix
sys.path.insert(0,os.getcwd())
from groom import *
import bpy as b
b.ops.wm.read_factory_settings(use_empty=True)
sc=b.context.scene
base=os.path.abspath(os.environ['ATELIER_PROJECT'])
b.ops.import_scene.gltf(filepath=base+'/data/one.glb')
body=b.data.objects['body'];rig=body.parent
for o in list(sc.objects):
 if o not in [rig,body,b.data.objects.get('shirt'),b.data.objects.get('shorts'),b.data.objects.get('mouth')]:b.data.objects.remove(o,do_unlink=True)
for k in [-1,1]:
 bone=rig.pose.bones['UpperArm'+('.L' if k==1 else '.R')]
 bone.matrix=Matrix.Translation(bone.head)@Matrix.Rotation(radians(k*78),4,'Y')@Matrix.Translation(-bone.head)@bone.matrix
 b.context.view_layer.update()
def mat(name,c):
 m=b.data.materials.new(name);m.use_nodes=True
 p=m.node_tree.nodes.get('Principled BSDF');p.inputs[0].default_value=(*c,1);p.inputs['Roughness'].default_value=.55
 return m,p
for obj in ['shirt','shorts']:
 o=b.data.objects[obj];o.data.materials.clear();o.data.materials.append(mat(obj,(.045,.038,.057))[0])
def add(name,data):
 o=b.data.objects.new(name,data);sc.collection.objects.link(o);return o
def curves(name,rows,rad):
 cu=b.data.hair_curves.new(name)
 cu.add_curves([len(r) for r in rows])
 cu.attributes['position'].data.foreach_set('vector',np.vstack(rows).astype('f').ravel())
 cu.attributes.new('radius','FLOAT','POINT').data.foreach_set('value',np.concatenate(rad).astype('f'))
 return add(name,cu)
m,p=mat('Serein · silk',(.095,.034,.017))
nt=m.node_tree;link=nt.links.new
p.inputs['Anisotropic'].default_value=.68
p.inputs['Roughness'].default_value=.38
p.inputs['Specular IOR Level'].default_value=.28
tangent=nt.nodes.new('ShaderNodeTangent');tangent.direction_type='UV_MAP';tangent.location=(-320,-440)
link(tangent.outputs[0],p.inputs['Tangent'])
p.inputs['Anisotropic Rotation'].default_value=.25
def pigment(name,c,tree):
 node=tree.nodes.new('ShaderNodeRGB');node.name=name;node.label=name;node.location=(-790,255);node.outputs[0].default_value=(*c,1);return node
col=pigment('Dye',(.095,.032,.014),nt)
tex=nt.nodes.new('ShaderNodeTexImage');tex.image=b.data.images.load(os.path.abspath('out/Game/data/studio/Filaments.png'));tex.image.colorspace_settings.name='Non-Color';tex.location=(-840,-205)
rgb=nt.nodes.new('ShaderNodeSeparateXYZ');rgb.location=(-480,0);link(tex.outputs[0],rgb.inputs[0])
mix=nt.nodes.new('ShaderNodeMixRGB');mix.blend_type='MULTIPLY';mix.inputs[0].default_value=1;mix.location=(-245,150)
link(col.outputs[0],mix.inputs[1]);link(rgb.outputs[0],mix.inputs[2]);link(mix.outputs[0],p.inputs[0])
vs=[];faces=[];uv=[];guides=[];hairs=[];radii=[]
for v,zone,seed,level,kind in cards:
 n,w=v.shape[:2];i=len(vs);t=np.linspace(0,1,n)
 vs.extend(xyz(v.reshape(-1,3)))
 for j in range(n):
  for k in range(w):
   uv.append((seed+k/(w-1)*.32,1-t[j]))
   if k<w-1 and j<n-1:
    l=i+j*w+k;faces.append((l,l+1,l+w+1,l+w))
 guides.append(xyz(v.mean(1)))
 num=8 if kind else [96,108,66][level]
 u=rng.random(num)*(w-1);idx=u.astype(int)
 strand=v[:,idx,:]+np.diff(v,axis=1)[:,idx,:]*(u-idx)[None,:,None]
 phase=rng.random((1,num,3))*6.28
 amp=rng.exponential(.82,(1,num,1))+.12
 r=t[:,None,None]
 strand+=amp*(.3+r)*np.sin(phase+r*12)+amp*.35*np.sin(phase*3+r*27)
 strand+=r**5*rng.normal(0,11,(1,num,3))
 strand[:,:,1]+=r[:,:,0]**6*rng.normal(0,12,(1,num))
 strand+=np.sign(v[4].mean(0)-[0,1590,0])[None,None,:]*.24
 hairs.extend(xyz(strand.swapaxes(0,1)))
 radii.extend(R(.000055,.000133)*(1-.96*smooth((t-.72)/.28))*rng.uniform(.72,1.42,(num,1)))
me=b.data.meshes.new('Cards');me.from_pydata(vs,[],faces);me.update()
ob=add('Serein • Android cards',me);me.materials.append(m)
layer=me.uv_layers.new(name='Fiber UV')
layer.data.foreach_set('uv',np.asarray(uv,'f')[np.asarray(faces).ravel()].ravel())
me.polygons.foreach_set('use_smooth',np.ones(len(faces),bool))
gd=curves('Comb • 202 guides',guides,[np.full(len(r),.00028) for r in guides]);gd.hide_render=True;gd.hide_set(True)
hair=curves('Serein • combed fibers',hairs,radii)
mh,ph=mat('Serein · filaments',(.1,.04,.019))
hair.data.materials.append(mh)
ph.inputs['Roughness'].default_value=.42
ph.inputs['Specular IOR Level'].default_value=.18
ph.inputs['Anisotropic'].default_value=.69
print('CURVES',len(hairs))
def aim(o,p):o.rotation_euler=(Vector(p)-o.location).to_track_quat('-Z','Y').to_euler()
def lamp(loc,power,size,col):
 b.ops.object.light_add(type='AREA',location=loc);l=b.context.object;l.data.energy=power;l.data.shape='DISK';l.data.size=size;l.data.color=col;aim(l,(0,0,1.47))
lamp((-1.15,-1.7,2.4),68,1.15,(1,.89,.82))
lamp((1.4,-1.4,1.6),40,1.2,(.77,.85,1))
lamp((.88,.97,2.3),80,.91,(1,.84,.71))
lamp((-1.05,1,1.6),49,.86,(.69,.81,1))
sc.world=b.data.worlds.new('Slate');sc.world.color=(.135,.154,.197)
b.ops.object.camera_add();cam=b.context.object;sc.camera=cam;cam.data.type='ORTHO'
sc.render.engine='CYCLES';sc.cycles.samples=3;sc.cycles.max_bounces=2;sc.cycles.use_denoising=False
sc.render.resolution_percentage=100
sc.view_settings.view_transform='AgX';sc.view_settings.look='AgX - Medium High Contrast'
sc.render.resolution_x=456;sc.render.resolution_y=564
def shot(a):
 cam.data.ortho_scale=.89;cam.location=(3*sin(radians(a)),-3*cos(radians(a)),1.54);aim(cam,(0,0,1.35))
shot(0)
sc.render.use_persistent_data=True
sc.render.resolution_x=720;sc.render.resolution_y=900;sc.cycles.samples=7
if 'save' in sys.argv:
 b.ops.file.pack_all()
 b.context.preferences.filepaths.save_version=0
 b.ops.wm.save_as_mainfile(filepath=os.path.abspath('out/Serein.blend'),compress=True)
def render(path):
 sc.render.filepath=os.path.abspath(path+'.png');b.ops.render.render(write_still=True)
if 'beauty' in sys.argv:
 for a in [0,45,180,90]:
  shot(a);render('still/view%d'%a)
 for name,eye,target,size in [('part',(.28,-1.2,2.95),(0,-.055,1.66),.255),('crown',(.02,.35,3.8),(0,0,1.64),.386),('ends',(-.34,2,1.05),(0,.14,1.135),.407)]:
  cam.location=eye;aim(cam,target);cam.data.ortho_scale=size;render('still/'+name)
 for name,c in [('onyx',(.009,.008,.013)),('flax',(.68,.442,.238))]:
  col.outputs[0].default_value=(*c,1);ph.inputs[0].default_value=(*c,1)
  shot(45);render('still/'+name)
if 'movie' in sys.argv:
 sc.render.resolution_x=400;sc.render.resolution_y=500;sc.cycles.samples=2;sc.cycles.max_bounces=1
 for i in range(108):
  shot(i*360/108);render('movie/%03d'%i)
