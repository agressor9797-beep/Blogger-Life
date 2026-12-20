"""Blender 4.3: blender -b -t 3 -P blender/studio.py from repository root."""
import bpy,random,os
from math import *
from mathutils import Vector as V
import numpy as np
bpy.ops.wm.read_factory_settings(use_empty=True)
out=os.path.abspath('project/data/studio')
os.makedirs(out,exist_ok=True)
# Keep the approved graphics-stage fibre atlas untouched. Geometry uses the same
# Fiber + Motion UV channels and one draw surface. All guide sizes below in mm.
def smooth(t):
 t=max(0,min(1,t));return t*t*(3-2*t)
def spline(points):
 p=list(map(V,points)); p=[p[0]]+p+[p[-1]]
 def sample(t):
  f=t*(len(p)-3); i=min(int(f),len(p)-4); q=f-i
  a,b,c,d=p[i:i+4]
  return b+.5*q*(c-a+q*(2*a-5*b+4*c-d+q*(3*(b-c)+d-a)))
 return sample
def vertex(p,u,v,kind,tone,motion):
 verts.append((p.x*.001,-p.z*.001,p.y*.001))
 uv.append((u,1-v)); tags.append((kind+tone,1-motion))
def bridge(start,n,j):
 if j:
  for k in range(n):
   a=start+j*(n+1)+k
   faces.append((a-n-1,a-n,a+1,a))
def lock(path,width,kind=0,steps=22,n=7,flat=.52,tip=True,root=.32,hero=False,pleat=0.,cross=None):
 # Reserve curve resolution for the visible crown/fringe; the rear mass can use
 # five-sided lenticular sections. All lobes are geometry, not alpha cut-outs.
 steps=max(7,round(steps*(.62 if width<4 else (.90 if hero else .71))))
 n=(5 if hero else 4) if width<4 else (8 if hero else (5 if kind in (2,3,4,5) else 6))
 if cross:n=cross
 start=len(verts); tone=rand(.17,.83); phase=rand(0,6); side=None
 for j in range(steps+1):
  t=j/steps
  if kind==2: t=t-.053*sin(t*tau) # concentrate rings between crown and nape
  if j==steps:t=1.
  p=path(t)
  axis=(path(min(1,t+.002))-path(max(0,t-.002))).normalized()
  if side is None:
   r=V((p.x,p.y-1580,p.z))
   side=axis.cross(r.normalized())
   if side.length<.05:side=axis.orthogonal()
  side=(side-axis*side.dot(axis)).normalized()
  normal=axis.cross(side)
  w=width*(root+(1-root)*smooth(t*5))*(1+.04*sin(t*9+phase))
  if tip:
   onset=(.28 if hero else .43)+.12*(.5+.5*sin(phase))
   if style==2 and kind==2:onset=.55+.06*sin(phase)
   s=max(0.,min(1.,(t-onset)/(1-onset)))
   # Continuous drawn-out ends; start the taper above the brow/tips instead of
   # pinching a full-width cylinder into one triangular tooth in its last ring.
   w*=.005+.995*((1-s)**1.22)*(1+.88*s)
  motion={1:(1480-p.y)/175,2:(1500-p.y)/(113 if style==2 else 392),3:t,4:t}.get(kind,0)
  twist=pleat*(smooth((t-.36)/.64)-.25)
  for k in range(n+1):
   a=tau*k/n
   span=cos(a)
   arc=flat*sin(a)+(.080 if hero else .032)*(1-span*span)
   vertex(p+w*((span*cos(twist)-arc*sin(twist))*side+(arc*cos(twist)+span*sin(twist))*normal),k/n,t,kind,tone,max(0,min(1,motion)))
  bridge(start,n,j)
def skull(a,b,extra=0):
 return V(((112+extra)*sin(a)*cos(b),1583+(135+extra)*sin(b),3+(121+extra)*cos(a)*cos(b)))
def line(a):
 return .466-.68*smooth((abs(a)-.36)/1.01)-.87*smooth((abs(a)-1.38)/1.17)+.025*cos(9*a+style)
def base():
 for j in range(15):
  for k in range(65):
   a=tau*k/64-pi; b=pi/2-.001+(line(a)-pi/2+.033)*j/14
   vertex(skull(a,b),k/8,j/14,0,.19,0)
  bridge(0,64,j)
def loose():
 # Parting fans out from a curved line along the crown.
 part=[-9,0,31,-34,0][style]
 for side in (-1,1):
  for i in range(9):
   f=i/28; a=side*(.83+.46*i/9); layer=i%3
   z=89-178*f; x=part*(1-.5*f)
   p=V((x,1583+139*sqrt(max(.1,1-(z/126)**2-(x/117)**2)),z))
   q=skull(a,.07,6+layer*3)
   def fan(t):
    v=p.lerp(q,t)-V((0,1583,3))
    v.y*=.87; v.z*=.94;v.normalize()
    v*=114+layer*2+sin(pi*t)*(10 if style!=2 else 14)
    v.y*=1.174;v.z*=1.078
    return v+V((0,1583,3))
   path=spline([fan(k/5) for k in range(6)]+[skull(a,-.40,13+layer*3),skull(a,-.64,18)])
   lock(path,rand(12,21),steps=18,flat=.4)
  for i in range(43):
   a=side*(1.04+2.11*(i+.22)/43)
   layer=i%3; fly=i%9==2; w=rand(12,23) if not fly else rand(1.1,3)
   end=[rand(1090,1185)+15*cos(a*7),0,rand(1399,1410)-16*cos(a),rand(1080,1210),0][style]
   phase=rand(0,3);r=113+layer*6+fly*9
   def fall(t):
    y=1587+(end-1587)*t
    g=smooth(t*3); h=smooth((t-.18)/.5)
    x=sin(a)*(r+g*9)
    z=cos(a)*(r+8)-6
    if style==2:
     x*=1+.032*sin(t*pi)-.13*smooth((t-.61)/.39)
     z-=5*t
     z+=5*cos(a)*sin(pi*t)
    else:
     x+=side*h*(8+9*sin(6*t+phase))
     # Wrap on the shoulder as a long arc, before garment contact begins.
     # Distinct layer trajectories break up the back as well as its thin tips.
     h=smooth((t+.055)/.93)
     z-=h*(82+50*cos(a))
     swing=smooth((t-.16)/.80)
     x+=side*(5.5*sin(3.2*t+1.7*abs(a)+phase)+4.2*sin(8.3*t+abs(a)))*swing
     z+=swing*(7*sin(5.4*t+2.6*abs(a)+phase)+3.0*layer)
     x+=side*(7.3*sin(2.8*abs(a)+phase)-6.)*t*t
     z+=t*t*(6.3*sin(4*abs(a)+phase))
     if style==3:
      x+=side*g*20*sin(17*t+phase*.78+abs(a)*2.1)
      z+=g*13*cos(15*t+phase*.62)
    return V((x,y,z))
   f=i/42; z=78-172*f; x=part*(1-.5*f)
   p=V((x,1583+139*sqrt(max(.1,1-(z/126)**2-(x/117)**2)),z))
   q=fall(0)
   crown=[]
   for j in range(6):
    t=j/6
    v=p.lerp(q,t)-V((0,1583,3))
    v.y*=.87;v.z*=.94
    v.normalize()
    v*=114+(r-114)*t+sin(pi*t)*(8+layer*2)
    v.y*=1.178;v.z*=1.078
    crown.append(v+V((0,1583,3)))
   count=18 if style==3 else 7 if style==2 else 11
   path=spline(crown+[fall(k/count) for k in range(count+1)])
   lock(path,w,2,steps=38 if style==3 else 29,flat=.49,cross=4 if layer==0 or fly else 5,pleat=.13*side)
   if i in (5,14,23,35):
    # Rear fork: small independent strand peeling back from a major lock.
    # A local RNG save means the next existing clump retains its seeded path.
    state=random.getstate()
    def split(t):
     p=path(.66+.34*t);g=smooth(t)
     p.x+=side*(3+5.4*sin(pi*t)+4*g)*(.4+abs(sin(a))*.6)
     p.z+=cos(a)*(1.5+3.4*sin(pi*t))+2.4*t
     p.y-=g*(8+8*abs(sin(a)));return p
    lock(split,3.3,2,steps=16,flat=.32,root=.28,cross=4,pleat=-side*.16)
    random.setstate(state)
def tied():
 target=V((0,1642,-115)) if style==1 else V((0,1694,-84))
 for side in (-1,1):
  for i in range(49):
   a=side*(i+.22)/49*pi
   start=skull(a,line(a)+rand(-.026,.026),1)
   lift=rand(4,11); thin=i%7==3
   def sweep(t):
    c=V((0,1583,3))
    v=start.lerp(target,t)-c
    v.y/=1.2;v.z/=1.09
    v.y+=(32 if style==1 else 12)*sin(pi*t)*max(0,cos(a))
    v.x+=side*(20 if style==1 else 8)*sin(t*pi)*sin(abs(a)*2)
    v.normalize()
    v*=112+lift*sin(t*pi)+thin*4
    v.y*=1.21;v.z*=1.09
    return (v+c).lerp(target,smooth((t-.85)/.15))
   lock(sweep,rand(9,17) if not thin else 1.4,steps=24,cross=5 if not thin else 4,flat=.38,tip=False,root=.21)
 if style==1:
  for i in range(32):
   a=i*2.39996; r=sqrt((i+.5)/32);thin=i%8==5
   l=rand(410,485)
   def tail(t):
    rad=r*(10+38*sin(pi*t)**.8)*(.44+.56*smooth(t*6))
    return V((rad*cos(a+t)+13*sin(t*6)+r*7*t,1642+58*sin(min(pi,t*8))-l*t**1.65+rad*.47*sin(a)*sin(pi*t),-117-106*sin(min(pi*.5,t*4.4))+rad*sin(a+t)+19*sin(t*7)*t))
   lock(tail,rand(10,18) if not thin else 1.6,3,steps=30,flat=.79,root=.98)
  for j in range(3):
   lock(lambda t:V((23*cos(tau*t),1661+18*sin(tau*t)+j*3,-149+9*sin(tau*t)-j*3)),5,5,steps=26,flat=1,tip=False,root=1)
 else:
  for i in range(34):
   phase=tau*i/34;rad=rand(49,67); thin=i%8==0
   def coil(t):
    a=phase+t*4.3; r=rad*sin(t*pi)**.82
    return V((r*cos(a),1685+77*t+sin(a)*r*.58+11*sin(pi*t),-76-91*t+cos(.3)*r*sin(a)*.78))
   lock(coil,rand(12,21) if not thin else 1.5,4,steps=26,flat=.68)
def fringe():
 # Four to seven principal ribbons per side describe the haircut. Companion
 # wisps split away along the actual sweep (not tiny parallel clone cones).
 for side in (-1,1):
  part=[-10,11,27,-29,-16][style]
  for i in range(7):
   f=i/6; d=side
   if style==0:
    # Curtain / softly side-swept eyebrow fringe. Asymmetric open spaces let
    # a little forehead show without moving the hairline or obscuring the eyes.
    x=part+d*(11+91*f)+(4 if side==1 else 0)
    y=1593-8*sin(pi*f)-16*f*f+3*sin(2.4*i+side)
    w=11.1+2.5*sin(pi*f)
    profile=[(part+d*(.5+i*1.0),1708+2*f,55-i*2),
       (part+d*(8+14*f),1696+2*f,83-i*2),
       (part+d*(16+33*f),1673+3*f,102-9*f),
       (part+d*(15+57*f),1648+4*f,122-20*f),
       (x+d*(5-5*f),1622+4*f,133-43*f*f),
       (x+d*1.2,y+13,135-50*f*f),(x-d*(5.0+4*f),y,135-56*f*f)]
   elif style==2:
    # Bob has a stronger diagonal part; leave an eyebrow window on the
    # short side and sweep the long side across the forehead towards temple.
    long=side==-1;x=part+d*((19+112*f) if long else (35+43*f))
    y=(1603-20*f-14*f*f if long else 1583-40*f)+3*sin(i*1.8);w=11.7+2*sin(pi*f)
    profile=[(part+d*i,1706,48-i),(part+d*(7+16*f),1690,87-8*f),
      (part+d*(20+34*f),1666,112-15*f),(part+(x-part)*.85,1638,128-33*f),
      (x+d*5,lerpval(1638,y,.65),131-47*(abs(x)/110)**2),
      (x-d*3,y,134-58*(abs(x)/110)**2)]
   else:
    # Tied/wavy designs keep open foreheads and long face-framing sweeps.
    x=d*(78+28*f);y=[0,1539,0,1549,1531][style]+d*8-21*f+4*sin(i*1.9)
    w=9.8+2.2*sin(pi*f)
    profile=[(part+d*(2+i),1705+4*f,59-10*f),(part+d*(17+10*f),1688+2*f,91-10*f),
      (part*.36+x*.52,1660+5*f,109-15*f),(x*.81,1628+4*f,109-24*f),
      (x,1590+4*f,95-34*f),(x+d*4,y+19,75-29*f),(x-d*(3+6*f),y,74-29*f)]
   path=spline(profile)
   lock(path,w,steps=24,flat=.245,root=.38,hero=True,pleat=d*(.22+.14*f))
   if i in (0,2,3,5,6):
    # Interleave an off-axis short half-lock with a long, much finer curved
    # end. Roots are tucked into the parent ribbon instead of floating.
    tail=path(1.0)
    for j in range(2 if i in (2,5) else 1):
     exterior=(1 if (i+j)%2 else -1)*d
     length=(6.5+3.8*sin(i*1.3+j))*(1.45 if j else 1.)
     def wisp(t):
      u=.48+.52*t;g=smooth(t)
      p=path(u);p.x+=exterior*(.8+3.8*sin(pi*t)+3.2*g)-d*2*t*t
      p.y-=length*g; p.z+=.9+1.8*sin(pi*t)-1.7*t*t
      return p
     lock(wisp,2.3 if not j else 1.25,steps=16,flat=.38,root=.3,hero=True,pleat=-d*.28)
  for i in range(7):
   f=i/6; thin=i in (2,5);x=side*(92+19*f)
   # S-shaped pieces curve in front of the ears. Ends release from the
   # major volume at staggered lengths, not one barbershop-straight cut.
   end=[1288,1441,1414,1273,1396][style]+16*sin(i*2.21+side)+16*f
   pts=[(side*(67+6*f),1653,77-10*f),(x-2*side,1600,73-28*f),
      (x*1.05,1542,55-27*f),(x*1.035,1490,47-24*f)]
   if style==3:pts.extend([(x*.81,1427,92),(x*1.14,1351,143),(x*.82,end,165-6*f)])
   elif style==0:pts.extend([(x*.99,1421,64+9*f),(x*.92,1358,100+5*f),(x*(.74+.10*f),end,123+8*f)])
   else:pts.extend([(x*.98,(end+1490)/2,59),(x*(.80+.15*f),end,78+3*f)])
   path=spline(pts);lock(path,(2.2 if thin else 7.8+1.5*sin(i)),1,steps=25,flat=.40,hero=not thin,pleat=side*.19)
   if i in (0,3,6):
    def strand(t):
     p=path(.56+.44*t);p.x+=side*(1.2+4*sin(pi*t)+2*t);p.y-=9*t*t;p.z+=2.5*sin(pi*t)-1.7*t*t;return p
    lock(strand,2.2,1,steps=18,flat=.42,root=.35,hero=True,pleat=side*.35)
  for j in range(7):
   a=side*rand(.16,1.33)
   lock(lambda t:skull(a+t*.16*side,line(a)+.23-.255*t,2.3+2.8*sin(pi*t)),rand(.65,1.3),steps=8,n=4)
 # Underlayer of laid hair along the scalp, rather than exposing a flat
 # straight cut between the fringe / temple roots. Geometry is curved both in
 # latitude and longitude and rooted under the main sheet.
 for side in (-1,1):
  count=11 if style in (1,3,4) else 8
  for i in range(count):
   f=(i+.35)/count
   az=side*(.04+1.20*f)
   end=line(az)-(.010+.038*(.5+.5*sin(i*3.7+style)))
   bend=side*(.045+.047*sin(i*1.7+.5)) if style in (1,3,4) else side*.075
   def laid(t):
    a=az-bend*(1-smooth(t))
    b=end+.222*(1-t)+.013*sin(t*pi)
    return skull(a,b,1.9+1.1*sin(t*pi)-.16*t)
   lock(laid,2.3+1.7*(.5+.5*sin(i*2.03)),steps=12,flat=.24,root=.38,cross=4,pleat=side*.20)
 if style in (0,2):
  # Bridge the central part with a low staggered underlock. It ends above
  # the other bangs, covering the artificial exposed cap edge, not the eyes.
  x= -10 if style==0 else 24
  for i in range(2):
   xo=x+(-4 if i else 4)
   pts=[(x,1696,69),(xo-2,1669,102),(xo+4,1640,119),
    (xo+3,1620,132),(xo-4-i*3,1602+6*i,135)]
   lock(spline(pts),6.3-i*.65,steps=22,flat=.25,root=.34,hero=True,pleat=-.14)
def lerpval(a,b,t): return a+(b-a)*t
for style,name in enumerate(['Silk','Pony','Bob','Waves','Knot']):
 random.seed(691+style);rand=random.uniform
 verts=[];faces=[];uv=[];tags=[]
 base()
 if style in (1,4):tied()
 else:loose()
 fringe()
 mesh=bpy.data.meshes.new(name)
 mesh.from_pydata(verts,[],faces);mesh.update()
 for key,items in [('Fiber',uv),('Motion',tags)]:
  layer=mesh.uv_layers.new(name=key)
  layer.data.foreach_set('uv',np.asarray([items[l.vertex_index] for l in mesh.loops],dtype='f').ravel())
 for poly in mesh.polygons:poly.use_smooth=True
 obj=bpy.data.objects.new(name,mesh)
 bpy.context.collection.objects.link(obj)
 bpy.ops.object.select_all(action='DESELECT')
 obj.select_set(True);bpy.context.view_layer.objects.active=obj
 bpy.ops.export_scene.gltf(filepath=out+'/'+name+'.glb',use_selection=True,export_materials='NONE',export_normals=True,export_texcoords=True)
 print(name,len(verts),len(faces)*2,flush=True)
 obj.hide_set(True);obj.hide_render=True
bpy.data.objects['Silk'].hide_set(False);bpy.data.objects['Silk'].hide_render=False
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath('blender/OneHair.blend'),compress=True)
