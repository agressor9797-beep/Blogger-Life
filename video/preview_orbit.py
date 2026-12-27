"""Actual Blender Cycles frames of original #95 54-bone Walk02 in approved Ivory.
No new animation keyframes. One gait asset played at its original 30 Hz, with studio camera tracking different views.
Output is an honest studio fitting preview, not gameplay footage."""
from pathlib import Path
import bpy,math,os,sys,subprocess
from mathutils import Vector
HERE=Path(__file__).parent.resolve()
ROOT=HERE.parent.parent
SCENE=ROOT/'whitecozy-v3/assembly/White-Cozy-V3-One95-FairCollar.blend'
ASSEMBLY=ROOT/'whitecozy-v3/assembly'
sys.path.insert(0,str(ASSEMBLY))
import denoise
bpy.ops.wm.open_mainfile(filepath=str(SCENE))
sc=bpy.context.scene
rig=next(o for o in bpy.data.objects if o.type=='ARMATURE')
assert rig.animation_data.action.name=='One • Walk 02 • 30 fps'
assert sc.render.fps==30
for o in bpy.data.objects:
 if o.get('construction_part') or o.name in ('One95 Reference | body','One95 Reference | hair','One95 Reference | mouth'):
  o.hide_render=False
sc.view_settings.exposure=.07
rake=bpy.data.objects.get('05 | detail rake')
if rake:rake.hide_render=True
sc.render.engine='CYCLES';sc.cycles.samples=int(os.getenv('IV_SAMPLES','12'));sc.cycles.use_adaptive_sampling=True;sc.cycles.adaptive_threshold=.03
sc.cycles.max_bounces=4;sc.cycles.diffuse_bounces=1;sc.cycles.glossy_bounces=2;sc.cycles.transparent_max_bounces=6;sc.cycles.use_denoising=False
sc.render.use_persistent_data=True
res=int(os.getenv('IV_RES','540'));sc.render.resolution_x=res;sc.render.resolution_y=int(res*4/3)//2*2;sc.render.resolution_percentage=100
sc.render.image_settings.file_format='PNG';sc.render.image_settings.color_mode='RGB'
sc.camera=bpy.data.objects['Lookbook | 04-45deg'];cam=sc.camera
cam.data.ortho_scale=1.43
out=HERE/'frames';raw=HERE/'raw';out.mkdir(exist_ok=True);raw.mkdir(exist_ok=True)
fps=15
count=int(os.getenv('IV_COUNT','50'));first=int(os.getenv('IV_FIRST','0'))
for n in range(first,count):
 p=out/f'{n:04d}.png'
 if p.is_file():continue
 t=n/fps
 f=1+(2*n)%74
 sc.frame_set(f)
 # Different camera sides over a slow turntable. No artificial character movement added.
 a=math.radians(25+110*t)
 target=Vector((.0,0.,1.053));cam.location=(2.65*math.sin(a),-2.65*math.cos(a),1.15);cam.rotation_euler=(target-cam.location).to_track_quat('-Z','Y').to_euler()
 bpy.context.view_layer.update()
 tag=f'ivory-{n:04d}';denoise.enable(sc,raw,tag)
 sc.render.filepath=str(raw/(tag+'-raw.png'))
 print('IVORY_RENDER',n,'source_walk_frame',f,'yaw',round(math.degrees(a),2),flush=True)
 bpy.ops.render.render(write_still=True)
 denoise.apply(sc,raw,tag,p)
 # Raw frames are not packaged; actual render denoised by OIDN.
 for q in raw.glob(tag+'-*'):q.unlink(missing_ok=True)
 print('IVORY_COMPLETE',n,p,flush=True)
