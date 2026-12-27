"""One95 studio lookbook. Real Blender cameras and native still rendering."""
import bpy,math,os
from mathutils import Vector
from pathlib import Path
V3=Path(__file__).resolve().parents[1]
OUT=V3/'assembly'/os.environ.get('WC3_OUTPUT_DIR','renders')
CAM_PREFIX='Lookbook | '
def aim(o,p):
    o.rotation_euler=(Vector(p)-o.location).to_track_quat('-Z','Y').to_euler()
def create_studio(sc):
    for o in list(sc.objects):
        if o.type in ('LIGHT','CAMERA') or o.name in ('Studio floor','Studio backdrop'):
            bpy.data.objects.remove(o,do_unlink=True)
    stage=bpy.data.collections.new('White Cozy V3 | Photographic studio')
    sc.collection.children.link(stage)
    def link(o): stage.objects.link(o);return o
    w=bpy.data.worlds.new('Nord | ambient softbox')
    sc.world=w;w.use_nodes=True
    nd=w.node_tree.nodes;lk=w.node_tree.links
    bg=nd.get('Background');bg.inputs[0].default_value=(.75,.80,.88,1);bg.inputs[1].default_value=.38
    # Infinite seamless cyclorama, with latitude gradient tied to camera ray direction.
    tex=nd.new('ShaderNodeTexCoord');sep=nd.new('ShaderNodeSeparateXYZ')
    lk.new(tex.outputs['Generated'],sep.inputs[0]) if tex.outputs.get('Generated') else None
    bgcam=nd.new('ShaderNodeBackground');bgcam.inputs[0].default_value=(.16,.19,.225,1)
    bgcam.inputs[1].default_value=.9
    path=nd.new('ShaderNodeLightPath');mix=nd.new('ShaderNodeMixShader')
    lk.new(path.outputs['Is Camera Ray'],mix.inputs[0]);lk.new(bg.outputs[0],mix.inputs[1]);lk.new(bgcam.outputs[0],mix.inputs[2])
    lk.new(mix.outputs[0],nd.get('World Output').inputs[0])
    def light(name,pos,power,size,col,target):
        d=bpy.data.lights.new(name,'AREA');d.shape='DISK';d.energy=power;d.size=size;d.color=col
        o=link(bpy.data.objects.new(name,d));o.location=pos;aim(o,target)
    light('01 | high silk key',(-2.2,-2.9,3.8),295,2.4,(1,.942,.892),(0,0,1.15))
    light('02 | broad bounce',(2.4,-2.,2.15),138,2.9,(.86,.92,1),(0,0,1.1))
    light('03 | edge strip',(1.4,1.95,2.85),180,1.8,(.93,.96,1),(0,0,1.24))
    light('04 | rear bounce',(-2.,1.45,1.45),70,2.35,(1,.93,.87),(0,0,1.1))
    light('05 | detail rake',(1.25,-.60,1.62),44,1.12,(1,.96,.93),(0,0,1.07))
    rake=bpy.data.objects['05 | detail rake'];rake.data.shape='RECTANGLE';rake.data.size=.27;rake.data.size_y=1.28;rake.hide_render=True
    # Matte studio sweep (cylindrical, normals inward) for a soft tonal shift at every yaw.
    n=72;verts=[];polys=[]
    profiles=[(2.40,-.019),(2.70,-.012),(2.93,.04),(3.10,.17),(3.19,.40),(3.22,.70),(3.22,5.)]
    for r,z in profiles:
        for i in range(n):
            a=2*math.pi*i/n;verts.append((r*math.cos(a),r*math.sin(a),z))
    for j in range(len(profiles)-1):
        for i in range(n):
            a=j*n+i;b=j*n+(i+1)%n;polys.append((a,a+n,b+n,b))
    polys.append(tuple(range(n)))
    me=bpy.data.meshes.new('Cyclorama | continuous sweep');me.from_pydata(verts,[],polys);me.update()
    o=link(bpy.data.objects.new('Studio backdrop',me))
    for p in me.polygons:p.use_smooth=True
    m=bpy.data.materials.new('Cyclorama / blue slate');m.diffuse_color=(.17,.192,.218,1);m.use_nodes=True
    p=m.node_tree.nodes.get('Principled BSDF');p.inputs['Base Color'].default_value=m.diffuse_color;p.inputs['Roughness'].default_value=.98
    if p.inputs.get('Specular IOR Level'):p.inputs['Specular IOR Level'].default_value=.18
    me.materials.append(m)
    # Orthographic turntable views calibrated to a common 1.24 m vertical field. Source One retained.
    shots=[
        ('01-front',0,1.255,1.145,.00,0.0,False),
        ('02-back',180,1.255,1.145,.00,0.0,False),
        ('03-side',90,1.255,1.145,.00,0.0,False),
        ('04-45deg',45,1.255,1.145,.00,0.0,False),
        ('05-hood-lining',151,.65,1.32,.37,0.0,True),
        ('06-cords-and-yoke',-16,.65,1.32,.19,0.0,True),
        ('07-sleeve-and-cuff',-63,.53,1.09,.06,-.20,True),
        ('08-waist-finish',33,.59,.873,.12,0.017,True),
        ('09-garment-back',180,1.00,1.10,.03,0.,True),
        ('10-flatlock-macro',-24,.243,.944,.23,-.025,True),
    ]
    for name,yaw,scale,z,up,x,isolated in shots:
        d=bpy.data.cameras.new(name);d.type='ORTHO';d.ortho_scale=scale;d.lens=80;d.clip_start=.01;d.clip_end=30.
        cam=link(bpy.data.objects.new(CAM_PREFIX+name,d));a=math.radians(yaw);target=Vector((x,0.,z))
        # Careful to stay *inside* the studio wall.
        cam.location=target+Vector((2.30*math.sin(a),-2.30*math.cos(a),up));aim(cam,target)
        cam['garment_only']=isolated;cam['yaw_degrees']=yaw
    sc.render.engine='CYCLES';sc.cycles.samples=144;sc.cycles.use_denoising=False;sc.cycles.use_adaptive_sampling=True;sc.cycles.adaptive_threshold=.026
    sc.cycles.max_bounces=6;sc.cycles.diffuse_bounces=2;sc.cycles.glossy_bounces=2;sc.cycles.transmission_bounces=3;sc.cycles.transparent_max_bounces=7
    sc.render.resolution_x=840;sc.render.resolution_y=1080;sc.render.resolution_percentage=100
    sc.render.image_settings.file_format='PNG';sc.render.image_settings.color_mode='RGB';sc.render.image_settings.color_depth='8';sc.render.image_settings.compression=28
    sc.view_settings.view_transform='AgX';sc.view_settings.look='AgX - Medium High Contrast';sc.view_settings.exposure=0.07
    sc.camera=bpy.data.objects[CAM_PREFIX+'04-45deg']
    return shots
def render_set(sc):
    previews=os.environ.get('WC3_PREVIEW','')=='1'
    select=os.environ.get('WC3_SHOTS','').split(',')
    OUT.mkdir(exist_ok=True,parents=True)
    source={o:o.hide_render for o in sc.objects if o.name.startswith('One95 Reference | ')}
    default=sc.camera
    for cam in sorted([o for o in sc.objects if o.type=='CAMERA' and o.name.startswith(CAM_PREFIX)],key=lambda o:o.name):
        name=cam.name[len(CAM_PREFIX):]
        if select!=[''] and not any(name.startswith(p) for p in select):continue
        isolated=bool(cam['garment_only'])
        for o,old in source.items():o.hide_render=old or isolated
        sc.view_settings.exposure=-.25 if isolated else .07
        edge=bpy.data.objects.get('03 | edge strip')
        if edge:edge.data.energy=128 if isolated else 180
        rake=bpy.data.objects.get('05 | detail rake')
        if rake:rake.hide_render=not isolated
        fill=bpy.data.objects.get('02 | broad bounce')
        if fill:fill.data.energy=86 if isolated else 138
        for ob in sc.objects:
            part=ob.get('construction_part','')
            if part:
                ob.hide_render=(name.startswith(('05','06','07')) and part=='Shorts') or (name.startswith(('08','10')) and part!='Shorts')
        sc.camera=cam
        sc.render.resolution_x,sc.render.resolution_y=(960,810) if isolated and not name.startswith('09') else (840,1080)
        if name.startswith('05'):cam.data.ortho_scale=.53
        if name.startswith('06'):cam.data.ortho_scale=.43
        if name.startswith('09'):sc.render.resolution_x,sc.render.resolution_y=(760,940)
        sc.render.resolution_percentage=40 if previews else int(os.environ.get('WC3_SCALE','100'))
        sc.cycles.samples=6 if previews else int(os.environ.get('WC3_SAMPLES','144'))
        sc.cycles.adaptive_threshold=.14 if previews else float(os.environ.get('WC3_ADAPT','.045'))
        path=OUT/(('test-' if previews else '')+name+'.png');sc.render.filepath=str(path)
        use_denoise=(not previews) or os.environ.get('WC3_PREVIEW_DENOISE')=='1'
        if use_denoise:
            import denoise
            raw=OUT/'raw';raw.mkdir(exist_ok=True)
            denoise.enable(sc,raw,path.stem)
            sc.render.filepath=str(raw/path.name)
        print('RENDERING',name,'isolated' if isolated else 'original One',str(path),flush=True)
        bpy.ops.render.render(write_still=True)
        if use_denoise:denoise.apply(sc,raw,path.stem,path)
    for o,old in source.items():o.hide_render=old
    sc.camera=default
    for ob in sc.objects:
        if ob.get('construction_part',''):ob.hide_render=False
    if bpy.data.objects.get('05 | detail rake'):bpy.data.objects['05 | detail rake'].hide_render=True
