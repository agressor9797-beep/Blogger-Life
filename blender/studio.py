"""Blender 4.3: blender -b -t 3 -P blender/studio.py from repository root."""
import bpy,random,os
from math import *
from mathutils import Vector as V
import numpy as np
bpy.ops.wm.read_factory_settings(use_empty=True)
out=os.path.abspath('project/data/studio')
os.makedirs(out,exist_ok=True)
# Seamless fibre atlas: colour, tangent perturbation, secondary gloss.
v,u=np.mgrid[0:512,0:1024]
u=u/1024;v=v/512
rng=np.random.default_rng(59)
s=u+.002*sin(.2)*np.sin(tau*v)+.002*np.sin(tau*(3*u+v))
tex=np.zeros_like(u)
for freq in [6,12,22,44,90,168,288]:
 a=rng.uniform(-1,1,freq)
 t=s*freq; i=np.floor(t).astype(int); f=t-i
 tex+=(a[i%freq]*(1-f)+a[(i+1)%freq]*f)*.105
im=bpy.data.images.new('Fiber',width=1024,height=512,alpha=False)
im.colorspace_settings.name='Non-Color'
im.pixels.foreach_set(np.stack([.5+tex,.5+2*(np.roll(tex,1,1)-tex),.5+.25*np.sin(tau*(s*26+v)),np.ones_like(u)],2).clip(0,1).astype('f').ravel())
im.filepath_raw=out+'/fiber_atlas.png'; im.file_format='PNG'; im.save(); im.pack()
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
def lock(path,width,kind=0,steps=22,n=7,flat=.52,tip=True,root=.32):
 steps=max(6,round(steps*(.57 if width<4 else .73)))
 n=4 if width<4 else 6
 start=len(verts); tone=rand(.17,.83); phase=rand(0,6); side=None
 for j in range(steps+1):
  t=j/steps;p=path(t)
  axis=(path(min(1,t+.002))-path(max(0,t-.002))).normalized()
  if side is None:
   r=V((p.x,p.y-1580,p.z))
   side=axis.cross(r.normalized())
   if side.length<.05:side=axis.orthogonal()
  side=(side-axis*side.dot(axis)).normalized()
  normal=axis.cross(side)
  w=width*(root+(1-root)*smooth(t*5))*(1+.07*sin(t*12+phase))
  if tip:
   onset=.56+.19*(.5+.5*sin(phase))
   if style==2 and kind==2:onset=.73+.07*sin(phase)
   w*=1-.974*smooth((t-onset)/(1-onset))
  motion={1:(1480-p.y)/175,2:(1500-p.y)/(113 if style==2 else 392),3:t,4:t}.get(kind,0)
  for k in range(n+1):
   a=tau*k/n
   vertex(p+w*(cos(a)*side+flat*sin(a)*normal),k/n,t,kind,tone,max(0,min(1,motion)))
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
     z-=h*(85+55*cos(a))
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
   lock(path,w,2,steps=38 if style==3 else 29,n=4 if fly else 7,flat=.55)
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
   lock(sweep,rand(9,17) if not thin else 1.4,steps=24,n=7 if not thin else 4,flat=.38,tip=False,root=.48)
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
 for side in (-1,1):
  for i in range(10):
   f=i/9; thin=i in [2,8]
   start=[-9,11,34,-35,-16][style]
   end=[1560,1503,1583,1540,1520][style]+rand(-10,10)
   sx=side*(80+32*f)
   if style==2 and side<0:sx=side*(8+93*f);end=1610-36*f
   if style==0:sx=side*(8+84*f);end=1577+16*f+6*sin(8*f)+rand(-6,6)
   if style==1 and side<0:sx=-78-27*f
   if style==4:end+=35*f
   paths=[(start,1704,64),(start*.63+sx*.34,1684+9*f,102-22*f),(sx*.76,1642+10*f,125-43*f),(sx,1606,133-61*(abs(sx)/110)**2),(sx,end,132-68*(abs(sx)/110)**2)]
   if style in [1,3,4]:
    paths[2]=(sx*.72,1650,106-16*f)
    paths[3]=(sx,1590,82-31*f)
    paths[4]=(sx*.96,end,69-32*f)
   if style==4 and side>0:
    paths=[(-34,1700,75),(12,1688,110),(56,1635,115),(96,1575,65),(99,1500,20)]
   if style==1 and side<0:
    paths=[(12,1714,45),(-25,1688,97),(-67,1633,107),(-98,1594,71),(-105,1532,27)]
   lock(spline(paths),rand(9,16) if not thin else 1.7,steps=18,flat=.36)
  for i in range(9):
   t=i/8; thin=i%3==1
   end=[1280,1432,1409,1260,1385][style]+rand(-25,32)
   x=side*(94+17*t)
   p=[(side*72,1645,77),(x,1570,60-31*t),(x*1.04,1497,43-26*t)]
   if style==3:p.extend([(x*.8,1420,92),(x*1.19,1348,145),(x*.86,end,170)])
   elif style==0:p.extend([(x,1400,65),(x*.79,end,129)])
   else:p.extend([(x*.93,(end+1490)/2,57),(x*(.79+.18*t),end,80)])
   lock(spline(p),rand(6,11) if not thin else rand(.65,1.8),1,steps=19,flat=.47)
  for j in range(9):
   a=side*rand(.12,1.34)
   lock(lambda t:skull(a+t*.17*side,line(a)+.21-.247*t,3+3*sin(pi*t)),rand(.6,1.7),steps=8,n=4)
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
