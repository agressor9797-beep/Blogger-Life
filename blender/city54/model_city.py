"""Atelier original three-dimensional skyline. Blender 4.x background script. All units in view-space metres
except art-direction floor counts; distant scenery is forced-perspective to stay inside #53's 45m far plane.
Run from Candidate/: blender -b -P blender/city54/model_city.py. UV convention in recipes is top left.
"""
import bpy,math,random,pathlib
from mathutils import Vector
root=pathlib.Path.cwd();src=root/'blender/city54';out=root/'project/data/sunset_city54'
bpy.ops.wm.read_factory_settings(use_empty=True);rng=random.Random(5453)
class Batch:
 def __init__(s):s.v=[];s.f=[];s.uv=[]
 def quad(s,ps,uv):
  st=len(s.v);s.v.extend([(x,-z,y) for x,y,z in ps]);s.f.append(tuple(range(st,st+4)));s.uv.extend([(u,1-v) for u,v in uv])
 def build(s, name, image):
  mesh=bpy.data.meshes.new(name);mesh.from_pydata(s.v,[],s.f);mesh.update(); obj=bpy.data.objects.new(name,mesh);bpy.context.scene.collection.objects.link(obj);uv=mesh.uv_layers.new(name='Atlas');
  for i,coords in enumerate(s.uv):uv.data[i].uv=coords
  mat=bpy.data.materials.new(name+'_author_preview');mat.use_nodes=True;nt=mat.node_tree;tx=nt.nodes.new('ShaderNodeTexImage');tx.image=bpy.data.images.load(str(out/image));tx.image.pack();em=nt.nodes.new('ShaderNodeEmission');nt.links.new(tx.outputs['Color'],em.inputs['Color']);nt.links.new(em.outputs[0],nt.nodes['Material Output'].inputs['Surface']);mesh.materials.append(mat);return obj
geo=Batch();sky=Batch()
def tile(i):
 u=i%4/4;v=i//4/4; a=.003;b=.247;return [(u+a,v+b),(u+b,v+b),(u+b,v+a),(u+a,v+a)]
def crop(i,u0,v0,u1,v1):return [(i%4/4+u/4,i//4/4+v/4) for u,v in [(u0,v1),(u1,v1),(u1,v0),(u0,v0)]]
def solid(s):
 u,v=[(.22,.22),(.64,.22),(.21,.64),(.65,.66)][s%4];return crop(15,u-.03,v-.03,u+.03,v+.03)
def tower(cx,z,angle,w,d,y0,y1,f,trim=0,basegeom=False):
 # Four faces and true roof. Multiple wings are deliberately distinct volumes,
 # rather than billboards locked to the camera. Negative normals are avoided.
 def pt(x,y,zz):return (cx+x*math.cos(angle)+zz*math.sin(angle),y,z-x*math.sin(angle)+zz*math.cos(angle))
 p=[(-w/2,-d/2),(w/2,-d/2),(w/2,d/2),(-w/2,d/2)]
 for i in range(4):
  a,b=p[i],p[(i+1)%4];uv=tile((f+i*3)%15) if f>=0 else solid(trim)
  if f>=0:
   # Window density follows bounds; no seven-storey UVs compressed into a rooftop shed.
   span=w if i%2==0 else d;levels=max(.11,min(1.,(y1-y0)/6.7));panels=max(.16,min(1.,span/1.82));uv=crop((f+i*3)%15,.013,.024,.013+.973*panels,.024+.965*levels)
  geo.quad([pt(*q) for q in [(b[0],y0,b[1]),(a[0],y0,a[1]),(a[0],y1,a[1]),(b[0],y1,b[1])]],uv)
 geo.quad([pt(x,y1,zz) for x,zz in p[::-1]],solid(trim))
def ring(cx,z,rad0,rad1,y0,y1,mat=0,n=12):
 for i in range(n):
  a=math.tau*i/n;b=math.tau*(i+1)/n
  coord=lambda t,r,y:(cx+math.sin(t)*r,y,z+math.cos(t)*r)
  geo.quad([coord(a,rad0,y0),coord(b,rad0,y0),coord(b,rad1,y1),coord(a,rad1,y1)],solid(mat))
# Cylinder wall r=31, 228° arc; distance-based parallax comes from the actual multi-depth skyline.
# Cloud bank horizon is centred at world eye height. Static and single-surface.
for j in range(30):
 a0=math.radians(-114+228*j/30);a1=math.radians(-114+228*(j+1)/30)
 xy=lambda a,h:(31*math.sin(a)-.9,h,-2.62-31*math.cos(a))
 sky.quad([xy(a0,-11),xy(a1,-11),xy(a1,24),xy(a0,24)],[(j/30,1),((j+1)/30,1),((j+1)/30,0),(j/30,0)])
for row,(rad,step,spawn_h,hspan,wmin,wmax,depth) in enumerate([(23.2,4.0,1.30,2.4,.70,1.7,.8),(15.1,7.2,.65,2.25,1.05,2.8,1.30),(8.7,15.2,-1.30,1.55,1.45,3.8,1.72)]):
 i=0;t=-106.
 while t<=107:
  a=math.radians(t+rng.uniform(-.55,.55));r=rad+rng.uniform(-.7,.7);cx=r*math.sin(a)-1.;z=-2.64-r*math.cos(a);y=spawn_h+rng.uniform(-hspan,hspan);w=rng.uniform(wmin,wmax);d=depth*rng.uniform(.78,1.3);ang=-a+rng.uniform(-.16,.16);bottom=-7.65+rng.uniform(-.5,.4);f=(i*5+row*2+rng.randrange(4))%15
  if row==1 and i%7==3:y+=.87
  tower(cx,z,ang,w,d,bottom,y,f,i);tower(cx,z,ang,w*1.025,d*1.035,y,y+.07,-1,i%3+1)
  if i%4!=0:
   h=rng.uniform(.16,.76) if row<2 else rng.uniform(.15,.43);tower(cx+rng.uniform(-.12,.12),z-.1,ang,w*rng.uniform(.36,.75),d*.69,y+.07,y+h,f+3 if h>.40 else -1,2)
   if i%7==0:tower(cx,z-.1,ang,w*.23,d*.43,y+h,y+h+.32,-1,0)
  if row>0 and i%5==1:
   # Slim vertical pier, recessed balcony wing and two real projecting eyebrows.
   # Limited geometry on nearest row alone contributes depth when viewed obliquely.
   for off in (-.43,.43):
    xx=cx+off*w*math.cos(ang)+.48*d*math.sin(ang);zz=z-off*w*math.sin(ang)+.48*d*math.cos(ang)
    tower(xx,zz,ang,.052,d*.14,bottom,y-.03,-1,1)
   for floor in range(2 if row==2 else 1):
    ht=y-.75-floor*.93
    tower(cx+.50*d*math.sin(ang),z+.50*d*math.cos(ang),ang,w*1.03,d*.18,ht,ht+.075,-1,0)
  if row==2 and i%3==1:
   # Rounded rooftop cistern, skirt, conical cap and support. Solid texture tile.
   xx=cx+.19*w;zz=z-.12*d;ring(xx,zz,.20,.18,y,y+.12,3,10);ring(xx,zz,.23,.23,y+.12,y+.65,0,10);ring(xx,zz,.25,.055,y+.65,y+.76,2,10)
  if row==2 and i%2==0:
   # near roof pilots, chimneys, raised front cornice and one terraced annex
   tower(cx+.18,z-.24,ang,.11,.14,y,y+.46,-1,3);tower(cx-.22,z+.17,ang,.17,.19,y,y+.31,-1,3)
   wing_off=w*.48;tower(cx+wing_off*math.cos(ang),z-wing_off*math.sin(ang),ang,w*.56,d*.94,bottom,y-.75,f+4,0)
  t+=step; i+=1
# Two recognizable towers: subtly stepped crown/needle and two-tier hotel top.
for angle,r,h,needle in [(-16.5,20.8,3.46,True),(-56,19.5,2.58,False),(24,23.,3.55,True)]:
 a=math.radians(angle);cx=r*math.sin(a)-.8;z=-2.64-r*math.cos(a);ang=-a+.08
 for w,d,low,hi in [(1.19,.9,-6.8,h),(.83,.70,h,h+.50),(.56,.49,h+.50,h+.94),(.28,.29,h+.94,h+1.23)]:tower(cx,z,ang,w,d,low,hi,4,0)
 if needle and angle<0:
  # The landmark has a tapered fluted metal crown, not a stack of shrinking rectangular blocks.
  ring(cx,z,.22,.102,h+1.20,h+1.74,2,10);ring(cx,z,.11,.015,h+1.74,h+2.22,0,8)
 elif needle:
  tower(cx+.10,z+.04,ang,.14,.12,h+1.20,h+1.49,-1,0)
  ring(cx+.10,z+.04,.047,.011,h+1.49,h+1.77,3,7)
# Distant floor seals low view through glass, no z-fighting with architecture.
geo.quad([(-32,-8.25,-2),(32,-8.25,-2),(32,-8.25,-36),(-32,-8.25,-36)],solid(2))
geo.build('EmbankmentBuildings','facades.jpg');sky.build('CloudbankDome','cloudbanks.jpg')
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(src/'Atelier-Horizon-54.blend'),compress=True)
bpy.ops.export_scene.gltf(filepath=str(out/'embankment54.glb'),export_format='GLB',export_materials='NONE',export_normals=True,export_tangents=False,export_animations=False,export_cameras=False,export_lights=False)
print('COUNTS',len(geo.f)*2,len(sky.f)*2)
