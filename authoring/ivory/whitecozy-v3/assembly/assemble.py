"""Run: blender -b --python assemble.py. Strict by default, never presents incomplete model."""
import bpy,sys,os,json,re,traceback
from pathlib import Path
HERE=Path(__file__).resolve().parent
V3=HERE.parent
ROOT=V3.parent
sys.path.insert(0,str(HERE))
import studio
scenepath=HERE/os.environ.get('WC3_SCENE_FILENAME','White-Cozy-V3-One95.blend')
base=ROOT/'whitecozy-v2'/'WhiteCozy-V2-One95.blend'
bpy.ops.wm.open_mainfile(filepath=str(base))
sc=bpy.context.scene
rig=next(o for o in sc.objects if o.type=='ARMATURE')
rig.hide_render=True;rig.hide_set(False);rig.data.pose_position='POSE'
debug=os.environ.get('WC3_STUDIO_BASELINE')=='1'
for o in list(sc.objects):
    if o.name.startswith(('Cloud ','Cloud V2','One95 original hair')) and not (debug and o.name.startswith('Cloud ')):
        bpy.data.objects.remove(o,do_unlink=True)
original_hair=bpy.data.objects['One95 Reference | hair'];original_hair.hide_set(False);original_hair.hide_render=False;original_hair.hide_viewport=False
# Original exported raw nail marker floats at origin; maintain its visibility as in fitting baseline.
coll=bpy.data.collections.new('White Cozy V3 | Garments');sc.collection.children.link(coll)
initial=set(bpy.data.objects)
parts=[
    {'label':'Hoodie','path':V3/'hoodie'/'WC3-hoodie-fair.blend','prefix':'WC3 Hoodie |','collection':'WC3_Hoodie_Final'},
    {'label':'Hood','path':V3/'hood'/os.environ.get('WC3_HOOD_FILENAME','Hood-trims-One95.blend'),'prefix':'WC3 | Hood','collection':'WC3 Hood / render'},
    {'label':'Shorts','path':V3/'shorts'/'Shorts-V3-Finished.blend','prefix':'WC3_Shorts','collection':'WC3_Shorts_Final'},
]
# Optional copy of concrete naming manifest from garment authors' iterations.
manifest=HERE/'parts.json'
if manifest.exists():
    for part,ovr in zip(parts,json.loads(manifest.read_text())):
        part.update(ovr);part['path']=V3/part['path']
imported=[]
for part in ([] if debug else parts):
    path=part['path'];assert path.is_file(),f'Missing final authored component {path}'
    # Object-only append avoids bringing alternate scene/world/cameras/author meshes into final.
    with bpy.data.libraries.load(str(path),link=False) as (src,dst):
        dst.objects=[x for x in src.objects if x.startswith(part['prefix'])]
    new=[o for o in dst.objects if o and o.type in ('MESH','CURVE') and not o.hide_render]
    assert new,f'No final objects {part["prefix"]} in {path}'
    print('ASSEMBLE:',part['label'],[o.name for o in new])
    for ob in new:
        if not coll.objects.get(ob.name):coll.objects.link(ob)
        world=ob.matrix_world.copy()
        if ob.parent:
            ob.parent=None;ob.matrix_world=world
        if part['label']=='Hoodie':
            for m in ob.modifiers:
                if m.type=='SOLIDIFY':m.use_even_offset=False
        for co in list(ob.constraints):
            if getattr(co,'target',None) and co.target.type=='ARMATURE':co.target=rig
        mods=[m for m in ob.modifiers if m.type=='ARMATURE']
        if not mods and ob.type=='MESH' and any(vg.name in rig.pose.bones for vg in ob.vertex_groups):
            mods=[ob.modifiers.new('One95 | original skeleton','ARMATURE')]
        for m in mods:
            m.object=rig;m.use_vertex_groups=True
            ob.modifiers.move(ob.modifiers.find(m.name),0)
        ob['construction_part']=part['label'];imported.append(ob)
    # Prune unrelated appended rigs, left by modifiers in library's source.
    for ob in list(bpy.data.objects):
        if ob.type=='ARMATURE' and ob!=rig and ob not in initial:bpy.data.objects.remove(ob,do_unlink=True)
if not debug:
    assert len(imported)>=3
    sys.path.insert(0,str(V3/'materials'))
    import apply_fabrics
    fabric=apply_fabrics.make_fabrics()
    print('Material roles:',apply_fabrics.apply_all(objects=imported,fabrics=fabric))
sc.frame_set(11);bpy.context.view_layer.update()
studio.create_studio(sc);sc.frame_set(11)
if not debug:
    sc['Baseline']='Blogger Life Atelier 95 / One95';sc['Workflow']='Isolated look development on original actor rig. No game files or GitHub changes.'
    readme=bpy.data.texts.new('О комплекте и камерах')
    readme.write('WHITE COZY / Примерка на One, Blogger Life Atelier №95.\n\nОтдельная сцена прототипа, не часть игровой сборки. Позу задаёт исходная анимация One, кадр 11. Одежда привязана к тому же скелету. Геометрия лица, тела и волос One не менялась.\n\nКамеры Lookbook 01–04: спереди, сзади, сбоку и 45°. Камеры 05–09: технические крупные планы самого изделия. Для них при съёмке персонаж временно скрывается, чтобы волосы и руки не закрывали швы. Материалы и карты ткани упакованы. Для повтора ткани с симуляцией используйте отдельные авторские .blend с выкройками и Cloth из комплекта исходников.\n')
    for screen in bpy.data.screens:
        for area in screen.areas:
            if area.type=='VIEW_3D':
                sp=area.spaces.active;sp.region_3d.view_perspective='CAMERA';sp.region_3d.view_camera_zoom=4
                sp.shading.type='MATERIAL';sp.overlay.show_overlays=False
    for o in bpy.context.selected_objects:o.select_set(False)
    shell=next((ob for ob in imported if 'Cloud cotton shell' in ob.name),None)
    if shell:
        shell.select_set(True);bpy.context.view_layer.objects.active=shell
    bpy.context.preferences.filepaths.save_version=0
    bpy.ops.file.pack_all()
    bpy.ops.wm.save_as_mainfile(filepath=str(scenepath),compress=True)
if os.environ.get('WC3_RENDER','1')=='1':studio.render_set(sc)
