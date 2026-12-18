import bpy as b, math, mathutils as mu, os,sys,numpy as np
s=b.context.scene;cam=s.camera;o=b.context.object;m=o.data
exec('def aim'+open('studio.py').read().split('def aim')[1].split('for p,c')[0])
exec('def render'+open('studio.py').read().split('def render')[1].split('b.ops.import')[0])
im=b.data.images.new('Atelier',2048,2048,alpha=False);im.pixels.foreach_set(np.fromfile('atlas.bin','f'));im.filepath_raw=os.path.abspath('Atelier.png');im.file_format='PNG';im.save();im.pack()
for nm,r,met in [('Skin',.61,0),('Hair',.54,0),('Satin',.48,0),('Denim',.78,0),('Sneakers',.54,0),('Trim',.42,.23)]:
 mat=b.data.materials.new(nm);mat.use_nodes=True;m.materials.append(mat);nt=mat.node_tree;bs=nt.nodes.get('Principled BSDF');bs.inputs['Roughness'].default_value=r;bs.inputs['Metallic'].default_value=met
 bs.inputs['Specular IOR Level'].default_value=.21 if nm in ['Hair','Satin'] else .34
 tx=nt.nodes.new('ShaderNodeTexImage');tx.image=im;tx.location=(-520,260);nt.links.new(tx.outputs[0],bs.inputs[0])
for f,i in zip(m.polygons,open('groups','rb').read()):f.material_index=i
s.world.color=(.055,.084,.103);s.cycles.samples=6;s.cycles.max_bounces=2
for ob in s.objects:
 if ob.type=='LIGHT':ob.data.energy*=.74
s.view_settings.view_transform='AgX';s.view_settings.look='AgX - Medium High Contrast'
render('test',0,0,2,500,1000);render('close',30,.72,.53,500,540);render('rev',155,.32,1.3,500,800)
