"""Blender 4.3: run from repository root with blender -b -P tools/head_studio.py."""
import bpy as b, bmesh, math, random, os
from mathutils import Vector
from pathlib import Path
from math import exp, sin, cos
out=Path('build/studio').resolve()
out.mkdir(parents=True,exist_ok=True)
b.ops.wm.read_factory_settings(use_empty=True)
b.ops.import_scene.gltf(filepath=str(Path('www/female.glb').resolve()))
scene=b.context.scene
objects=b.data.objects
keep={'skin','eyes','brows','lashes','hair1'}
for ob in list(objects):
    if ob.type=='MESH' and ob.name not in keep:
        b.data.objects.remove(ob,do_unlink=True)
b.ops.object.select_all(action='DESELECT')
for name in keep:
    obj=objects[name]
    mesh=obj.data
    if name in ['skin','eyes','hair1']:
        bm=bmesh.new()
        bm.from_mesh(mesh)
        bmesh.ops.remove_doubles(bm,verts=list(bm.verts),dist=.000001 if name!="hair1" else .000000001)
        bm.to_mesh(mesh)
        bm.free()
        mod=obj.modifiers.new('Portrait surface','SUBSURF')
        mod.levels=1
        mod.render_levels=2
    for p in mesh.polygons:p.use_smooth=True
    if mesh.shape_keys:
        for key in mesh.shape_keys.key_blocks:
            key.value={'eyeSize':.36,'nose':-.32,'lips':.34,'smile':.08}.get(key.name,0)
    mat=obj.active_material
    nodes=mat.node_tree.nodes
    links=mat.node_tree.links
    bs=next(n for n in nodes if n.type=='BSDF_PRINCIPLED')
    bs.inputs['Roughness'].default_value={'eyes':.23,'hair1':.62,'skin':.54}.get(name,.68)
    color=bs.inputs['Base Color']
    tex=next(n for n in nodes if n.type=='TEX_IMAGE')
    if name in ('hair1','brows','lashes'):
        mix=nodes.new('ShaderNodeMixRGB')
        mix.blend_type='MULTIPLY'
        mix.inputs[0].default_value=1
        mix.inputs[2].default_value=(.08,.063,.095,1) if name=='hair1' else (.3,.15,.14,1)
        links.new(tex.outputs[0],mix.inputs[1])
        links.new(mix.outputs[0],color)
    if name=='eyes':
        # Store a local iris coordinate on both eyeballs, independent of atlas UVs.
        iris=mesh.attributes.new('IrisLocal','FLOAT_VECTOR','POINT')
        for v in mesh.vertices:
            x,y,z=v.co
            iris.data[v.index].vector=((abs(x)-.0304)*122,(z-1.5005)*122,0)
        coords=nodes.new('ShaderNodeAttribute')
        coords.attribute_name='IrisLocal'
        radius=nodes.new('ShaderNodeVectorMath')
        radius.operation='LENGTH'
        links.new(coords.outputs['Vector'],radius.inputs[0])
        ramp=nodes.new('ShaderNodeValToRGB')
        ramp.color_ramp.elements[0].color=(.002,.001,.001,1)
        ramp.color_ramp.elements[1].color=(.77,.67,.59,1)
        for pos,c in [(.37,(.004,.002,.001,1)),(.43,(.18,.076,.023,1)),(.68,(.084,.034,.011,1)),(.77,(.012,.006,.003,1)),(.81,(.015,.009,.006,1)),(.86,(.6,.51,.45,1))]:
            ramp.color_ramp.elements.new(pos).color=c
        links.new(radius.outputs['Value'],ramp.inputs[0])
        links.new(ramp.outputs[0],color)
        bs.inputs['Roughness'].default_value=.12
        bs.inputs['Specular IOR Level'].default_value=.85
    if name!='skin':continue
    bs.inputs['Subsurface Weight'].default_value=.09
    bs.inputs['Subsurface Scale'].default_value=.002
    def gauss(x,y,w,h):return exp(-((x/w)**2+(y/h)**2))
    keys=[obj.shape_key_add(name=n,from_mix=False) for n in ['Jaw taper','Cheek arch','Nose bridge','Lip bow']]
    attr=mesh.color_attributes.new(name='Rouge',type='FLOAT_COLOR',domain='POINT')
    for i,vert in enumerate(mesh.vertices):
        X,Y,Z=vert.co
        x,y,z=abs(X)*1000,(Z-1.469)*1000,-Y*1000
        front=min(1,max(0,(z-40)/55))
        keys[0].data[i].co.x-=X*.17*gauss(x-36,y+48,54,33)*front
        keys[0].data[i].co.z-=.003*gauss(x,y+72,26,17)*front
        keys[1].data[i].co.y-=.003*gauss(x-44,y-1,24,16)*front
        keys[2].data[i].co.y+=.004*gauss(x,y+6,16,24)*front
        keys[3].data[i].co.z+=.0018*gauss(x-21,y+37,8,9)*front
        blush=gauss(x-44,y,26,17)*front
        shade=gauss(x-33,y-37,24,11)*front
        lip=exp(-((x/21)**4+((y+37)/8)**4))*front
        attr.data[i].color=(1-.23*lip-.29*shade,.88-.61*lip-.24*blush-.37*shade,.8-.46*lip-.17*blush-.27*shade,1)
    for k in keys:k.value=1
    tint=nodes.new('ShaderNodeVertexColor')
    tint.layer_name='Rouge'
    mix=nodes.new('ShaderNodeMixRGB')
    mix.blend_type='MULTIPLY'
    mix.inputs[0].default_value=1
    links.new(tex.outputs[0],mix.inputs[1])
    links.new(tint.outputs[0],mix.inputs[2])
    links.new(mix.outputs[0],color)
# Fine swept strands are separate from the existing textured cards.
rng=random.Random(44)
for j in range(3):
    curve=b.data.curves.new('Face framing','CURVE')
    curve.dimensions='3D'
    curve.resolution_u=4
    curve.bevel_depth=.00019
    curve.bevel_resolution=0
    obj=b.data.objects.new('Fringe '+str(j),curve)
    scene.collection.objects.link(obj)
    mat=b.data.materials.new('Espresso '+str(j))
    mat.use_nodes=True
    shader=mat.node_tree.nodes.get('Principled BSDF')
    shader.inputs['Base Color'].default_value=[(.008,.004,.006,1),(.027,.013,.012,1),(.049,.024,.021,1)][j]
    shader.inputs['Roughness'].default_value=.44
    curve.materials.append(mat)
    for s in [-1,1]:
        for _ in range([144,73,26][j]):
            k=rng.random()**.87
            extra=rng.random()<.05
            a=rng.uniform(-.011,.008) if extra else rng.uniform(-.003,.003)
            sweep=(.042 if s>0 else .071)+(.039 if s>0 else .013)*k
            pts=[(.002+.009*k,.061,1.626),(.026+.019*k,.113,1.601),
                 (sweep*.83,.143-.033*k,1.558), (sweep,(.155 if s>0 else .112)-.041*k,1.514+.024*k),
                 (sweep+.019,(.131 if s>0 else .084)-.04*k,1.477+.018*k),
                 (.086+.011*k,.077,1.42),(.089+.024*k,.078,1.354),
                 (.112+.02*k,.163,1.269),(.134+.03*k,.171,1.19+rng.random()*.04)]
            sp=curve.splines.new('BEZIER')
            sp.bezier_points.add(len(pts)-1)
            for i,(pt,(x,d,z)) in enumerate(zip(sp.bezier_points,pts)):
                pt.co=(s*(x+a+.002*sin(i+k*5)),-d+a,z+a)
                pt.handle_left_type=pt.handle_right_type='AUTO'
                pt.radius=(.22 if extra else 1.15)*(.04+sin(math.pi*i/8)**.6)
# Trace fine strands over the evaluated hair cards.
from mathutils.bvhtree import BVHTree
b.context.view_layer.update()
cap=BVHTree.FromObject(objects['hair1'],b.context.evaluated_depsgraph_get())
origin=Vector((0,-.015,1.51))
for side in [-1,1]:
    for j in range(650):
        theta=rng.uniform(.14,3.14)
        strand=objects['Fringe '+str(rng.choices([0,1,2],[5,4,1])[0])].data.splines.new('BEZIER')
        pts=[]
        h=rng.uniform(.001,.005)
        for i in range(20):
            phi=.02+i*.114
            a=theta+.09*sin(phi*2+theta)
            ray=Vector((side*sin(phi)*sin(a),-sin(phi)*cos(a),cos(phi)))
            hit=cap.ray_cast(origin+ray*.23,-ray,.21)[0]
            if hit is None:break
            if pts and (pts[-1]-hit).length>.04:break
            pts.append(hit+ray*h)
        if len(pts)<2:continue
        strand.bezier_points.add(len(pts)-1)
        for i,(pt,co) in enumerate(zip(strand.bezier_points,pts)):
            pt.co=co
            pt.handle_left_type=pt.handle_right_type='AUTO'
            pt.radius=.95*max(0,sin(math.pi*i/(len(pts)-1)))**.45

# Centre part: comb outwards across the upper seams, following the skull.
for side in [-1,1]:
    for j in range(510):
        start=rng.uniform(.71,1.67)
        lift=rng.uniform(.002,.006)
        pts=[]
        for i in range(17):
            t=i/16
            phi=start+t*.88
            theta=side*(.004+1.29*t**.74)
            ray=Vector((sin(phi)*sin(theta),-sin(phi)*cos(theta),cos(phi)))
            hit=cap.ray_cast(origin+ray*.23,-ray,.21)[0]
            if hit is None:break
            if pts and (pts[-1]-hit).length>.035:break
            pts.append(hit+ray*(lift+.009*sin(math.pi*t)**.6))
        if len(pts)<4:continue
        strand=objects['Fringe '+str(rng.choices([0,1,2],[5,4,1])[0])].data.splines.new('BEZIER')
        strand.bezier_points.add(len(pts)-1)
        for i,(pt,co) in enumerate(zip(strand.bezier_points,pts)):
            pt.co=co
            pt.handle_left_type=pt.handle_right_type='AUTO'
            pt.radius=1.48*(1-(i/(len(pts)-1))**4)

# Low velvet neckband
b.ops.mesh.primitive_cylinder_add(vertices=96,radius=.062,depth=.012,location=(0,-.013,1.364))
band=b.context.object
band.scale.y=1.05
band.name='Velvet'
m=b.data.materials.new('Velvet')
m.diffuse_color=(.009,.005,.009,1)
band.data.materials.append(m)
scene.render.engine='CYCLES'
scene.render.use_persistent_data=True
scene.cycles.samples=int(os.getenv('SAMPLES','5'))
scene.cycles.use_denoising=False
scene.cycles.transparent_max_bounces=20
scene.cycles.max_bounces=3
scene.render.resolution_x=int(os.getenv('WIDTH','400'))
scene.render.resolution_y=int(scene.render.resolution_x*1.14)
scene.render.resolution_percentage=100
scene.world=b.data.worlds.new('Studio')
scene.world.color=(.17,.125,.12)
target=Vector((0,-.045,1.491))
def point(o):
    o.rotation_euler=(target-o.location).to_track_quat('-Z','Y').to_euler()
def light(loc,power,size,rgb):
    b.ops.object.light_add(type='AREA',location=loc)
    ob=b.context.object
    ob.data.energy=power
    ob.data.shape='DISK'
    ob.data.size=size
    ob.data.color=rgb
    point(ob)
light((-.32,-.44,1.85),5,.4,(1,.86,.75))
light((.31,-.42,1.52),2.1,.42,(.8,.85,1))
light((.23,.16,1.85),5,.35,(1,.74,.62))
b.ops.object.camera_add()
cam=b.context.object
cam.data.lens=83
cam.data.clip_start=.01
scene.camera=cam
for i,angle in enumerate([0,.66,1.5][:int(os.getenv('VIEWS','1'))]):
    cam.location=target+Vector((.79*sin(angle),-.79*cos(angle),.017))
    point(cam)
    scene.render.filepath=str(out/f'portrait{i}.png')
    if i==0:
        b.ops.file.pack_all()
        b.ops.wm.save_as_mainfile(filepath=str(out/'Head.blend'),compress=True)
    b.ops.render.render(write_still=True)
