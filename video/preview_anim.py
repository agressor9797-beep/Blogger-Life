"""Actual Blender Cycles frames of original #95 54-bone Walk02 in approved Ivory.
The unchanged 75-frame gait motion plays at its original 30 Hz; studio root path and heading authored solely for demonstration.
The original game feet (feet.json) are restored below existing game's CUT. This is a studio fitting preview, not gameplay footage."""
from pathlib import Path
import bpy,math,os,sys,subprocess
from mathutils import Vector
HERE=Path(__file__).parent.resolve()
ROOT=HERE.parent.parent
SCENE=ROOT/'ivory96/authoring/ivory/Ivory96-Mobile.blend'
ASSEMBLY=ROOT/'whitecozy-v3/assembly'
sys.path.insert(0,str(HERE));sys.path.insert(0,str(ASSEMBLY))
import denoise
from game_feet import attach_feet
bpy.ops.wm.open_mainfile(filepath=str(SCENE))
sc=bpy.context.scene
import studio
studio.create_studio(sc)
rig=next(o for o in bpy.data.objects if o.type=='ARMATURE')
assert rig.animation_data.action.name=='One • Walk 02 • 30 fps'
assert sc.render.fps==30
for o in bpy.data.objects:
 if o.name.startswith('WC3') or o.name in ('One95 Reference | body','One95 Reference | hair','One95 Reference | mouth'):o.hide_render=False
feet=attach_feet(sc,ROOT,rig)
# World turntable and translation move skin, original rig and all original wardrobe geometry together.
turn=bpy.data.objects.new('Ivory review | preview movement root',None);sc.collection.objects.link(turn)
actors=[o for o in list(sc.objects) if o==rig or o==feet or o.name.startswith('One95 Reference | ') or o.name.startswith('WC3')]
for o in actors:
 if o.parent in actors:continue
 mw=o.matrix_world.copy();o.parent=turn;o.matrix_world=mw
sc.view_settings.exposure=.07
rake=bpy.data.objects.get('05 | detail rake')
if rake:rake.hide_render=True
sc.render.engine='CYCLES';sc.cycles.samples=int(os.getenv('IV_SAMPLES','8'));sc.cycles.use_adaptive_sampling=True;sc.cycles.adaptive_threshold=.055
sc.cycles.max_bounces=4;sc.cycles.diffuse_bounces=1;sc.cycles.glossy_bounces=1;sc.cycles.transparent_max_bounces=6;sc.cycles.use_denoising=False
sc.render.use_persistent_data=True
res=int(os.getenv('IV_RES','432'));sc.render.resolution_x=res;sc.render.resolution_y=int(res*4/3)//2*2;sc.render.resolution_percentage=100
sc.render.image_settings.file_format='PNG';sc.render.image_settings.color_mode='RGB'
sc.camera=bpy.data.objects['Lookbook | 04-45deg'];cam=sc.camera
cam.data.ortho_scale=1.94
out=HERE/'frames';raw=HERE/'raw';out.mkdir(exist_ok=True);raw.mkdir(exist_ok=True)
fps=15
count=int(os.getenv('IV_COUNT','80'));first=int(os.getenv('IV_FIRST','0'))
def s(t):t=max(0,min(1,t));return t*t*(3-2*t)
def heading(t):return math.radians(35-170*s((t-1.6)/1.8))
# actual traveling arc approximating pace in original source; same unmodified local Walk02 clip.
def root_at(n):
 p=Vector((-.9,.43,0.0))
 for j in range(n):
  a=heading((j+.5)/fps);p+=Vector((math.sin(a),-math.cos(a),0))*(.69/fps)
 return p
for n in range(first,count):
 p=out/f'{n:04d}.png'
 if p.is_file():continue
 t=n/fps
 f=1+(2*n)%74
 sc.frame_set(f)
 a=heading(t);rootpos=root_at(n);turn.rotation_euler.z=a;turn.location=rootpos
 backdrop=bpy.data.objects['Studio backdrop'];backdrop.location.x=rootpos.x;backdrop.location.y=rootpos.y
 for o in sc.objects:
  if o.type=='LIGHT':
   if 'base_xy' not in o:o['base_xy']=(o.location.x,o.location.y)
   o.location.x=float(o['base_xy'][0])+rootpos.x;o.location.y=float(o['base_xy'][1])+rootpos.y
 bpy.context.view_layer.update()
 ev=feet.evaluated_get(bpy.context.evaluated_depsgraph_get());minfoot=min((feet.matrix_world@v.co).z for v in ev.data.vertices);turn.location.z+=.006-minfoot
 bpy.context.view_layer.update()
 target=Vector((rootpos.x,rootpos.y,.885));cam.location=(rootpos.x+0.,rootpos.y-2.85,1.10);cam.rotation_euler=(target-cam.location).to_track_quat('-Z','Y').to_euler()
 bpy.context.view_layer.update()
 tag=f'ivory-{n:04d}';denoise.enable(sc,raw,tag)
 sc.render.filepath=str(raw/(tag+'-raw.png'))
 print('IVORY_RENDER',n,'source_walk_frame',f,'root yaw',round(math.degrees(a),2),'root pos',tuple(rootpos),flush=True)
 bpy.ops.render.render(write_still=True)
 denoise.apply(sc,raw,tag,p)
 for q in raw.glob(tag+'-*'):q.unlink(missing_ok=True)
 print('IVORY_COMPLETE',n,p,flush=True)
