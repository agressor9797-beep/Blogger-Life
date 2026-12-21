"""Model #54 first sunset slice, in the unmodified #53 apartment coordinate system (m).
Original authored details; no removed gameplay meshes. Run Blender -b -P this file.
Atlas painter and .png are adjacent. Blender scene stores each model as an editable object;
export batches three static zones. Purely visual; no collisions, lights or live scripts."""
import bpy, math, sys, json, random
from pathlib import Path
from mathutils import Vector
from math import sin,cos,pi
P=Path(__file__).parent; ROOT=P.parents[1]
OUT=ROOT/'project/data/sunset54';OUT.mkdir(parents=True,exist_ok=True)
bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
bpy.context.preferences.filepaths.save_version=0
rng=random.Random(1442);pal=json.loads((P/'sunset_palette.json').read_text())
img=bpy.data.images.load(str(P/'sunset_decor_atlas.png'));img.pack()
mat=bpy.data.materials.new('Atelier - Herbarium & textiles / sRGB');mat.use_nodes=True
p=mat.node_tree.nodes.get('Principled BSDF');p.inputs['Roughness'].default_value=.82;p.inputs['Specular IOR Level'].default_value=.21
tex=mat.node_tree.nodes.new('ShaderNodeTexImage');tex.image=img;mat.node_tree.links.new(tex.outputs['Color'],p.inputs['Base Color'])
def xyz(a):return Vector((a[0],-a[1],a[2]))
def abc(v):return (v.x,-v.y,v.z)
def UV(t,u=0,v=0):
 if isinstance(t,str):
  x,y=pal[t];return x/1024,1-y/1024
 return ((t%4*256+3+250*u)/1024,1-(t//4*256+253-250*v)/1024)
batches={};active_zone=''
def zone(name):
 global active_zone;active_zone=name
 batches.setdefault(name,[])
class Mesh:
 def __init__(self):self.v=[];self.f=[];self.uv=[];self.smooth=[]
 def face(self,ps,t,uv=None,aim=None,smooth=False):
  pp=[xyz(pt) for pt in ps]
  if uv is None:
   uv=[(0,0),(1,0),(1,1),(0,1)] if len(ps)==4 else [(0.5+.48*cos(j*2*pi/len(ps)),.5+.48*sin(j*2*pi/len(ps))) for j in range(len(ps))]
  if aim is not None and (pp[1]-pp[0]).cross(pp[2]-pp[0]).dot(xyz(aim))<0:pp.reverse();uv=uv[::-1]
  n=len(self.v);self.v.extend(pp);self.f.append(tuple(range(n,n+len(pp))));self.uv.extend([UV(t,*x) for x in uv]);self.smooth.append(smooth)
 def save(self,name):
  if not self.v:return
  verts=[]; faces=[];cache={}
  for face in self.f:
   indices=[]
   for idx in face:
    v=self.v[idx];key=tuple(round(float(a),6) for a in v)
    if key not in cache:cache[key]=len(verts);verts.append(v)
    indices.append(cache[key])
   faces.append(indices)
  me=bpy.data.meshes.new(name);me.from_pydata(verts,[],faces);me.materials.append(mat);me.update()
  layer=me.uv_layers.new(name='Atlas');layer.data.foreach_set('uv',[z for pair in self.uv for z in pair]);me.polygons.foreach_set('use_smooth',self.smooth)
  o=bpy.data.objects.new(name,me);bpy.context.collection.objects.link(o);batches[active_zone].append(o);self.__init__()
M=Mesh()
def cube(x,d,z,w,hdep,height,t,r=.003):
 # rounded xy profile, chamfered top and bottom; footprint in metres
 r=max(.00001,min(r,w*.4,hdep*.4,height*.25));wx=w/2;wy=hdep/2;hh=height/2
 # Sub-millimetre bevels on tiny book bands / hems have no mobile silhouette.
 # Emit those as simple closed flats rather than many invisible bevel rings.
 if r<=.0036:
  q=[(x+sx*wx,d+sy*wy,z+sz*hh) for sz in [-1,1] for sy in [-1,1] for sx in [-1,1]]
  for a,b,c,e,aim in [(0,1,3,2,(0,0,-1)),(4,5,7,6,(0,0,1)),(2,3,7,6,(0,1,0)),(0,1,5,4,(0,-1,0)),(0,2,6,4,(-1,0,0)),(1,3,7,5,(1,0,0))]:
   M.face([q[i] for i in [a,b,c,e]],t,aim=aim)
  return
 def ring(dx,r1,z1):
  rr=max(.00001,r1);pts=[]
  for angle,xx,yy in ((0,1,1),(90,-1,1),(180,-1,-1),(270,1,-1)):
   for aa in [angle,angle+45,angle+90]:
    a=aa*pi/180;pts.append((x+xx*(wx-dx-rr)+rr*cos(a),d+yy*(wy-dx-rr)+rr*sin(a),z+z1))
  return pts
 rings=[ring(r*.45,r*.55,-hh),ring(0,r,-hh+r*.55),ring(0,r,hh-r*.55),ring(r*.45,r*.55,hh)]
 for i in range(len(rings)-1):
  for j in range(12):
   k=(j+1)%12;q=[rings[i][j],rings[i][k],rings[i+1][k],rings[i+1][j]]
   aim=((q[0][0]+q[1][0])*.5-x,(q[0][1]+q[1][1])*.5-d,0);M.face(q,t,aim=aim)
 for idx in [0,-1]:
  q=rings[idx];uv=[(.5+(a-x)/w,.5+(b-d)/hdep) for a,b,c in q];M.face(q,t,uv,aim=(0,0,1 if idx<0 else -1))
def line(a,b,r,t,n=7,r2=None,cap=3):
 A=xyz(a);B=xyz(b);D=(B-A).normalized();r2=r if r2 is None else r2
 side=D.cross(Vector((0,0,1)))
 if side.length<.05:side=D.cross(Vector((1,0,0)))
 side.normalize();other=D.cross(side).normalized()
 x=[];y=[]
 for i in range(n):
  off=side*cos(2*pi*i/n)+other*sin(2*pi*i/n);x.append(abc(A+r*off));y.append(abc(B+r2*off))
 for i in range(n):
  j=(i+1)%n;M.face([x[i],x[j],y[j],y[i]],t,aim=abc((xyz(x[i])-A)+(xyz(x[j])-A)),smooth=True)
 if cap&1:M.face(x,t,aim=abc(-D))
 if cap&2:M.face(y,t,aim=abc(D))
def lathe(x,d,z,prof,t,n=18):
 for i,((a,ra),(b,rb)) in enumerate(zip(prof,prof[1:])):line((x,d,z+a),(x,d,z+b),ra,t,n,rb,1*(i==0)+2*(i==len(prof)-2))
def path(pts,rad,t,n=6):
 for i,(a,b) in enumerate(zip(pts,pts[1:])):line(a,b,rad,t,n,None,1*(i==0)+2*(i==len(pts)-2))
def card(x,d,z,w,h,t,angle=0,slope=0):
 q=[]
 for xx,zz in ((-.5,-.5),(.5,-.5),(.5,.5),(-.5,.5)):
  xx*=w;zz*=h;q.append((x+xx*cos(angle)-zz*sin(angle),d+zz*slope,z+xx*sin(angle)+zz*cos(angle)))
 M.face(q,t,[(0,0),(1,0),(1,1),(0,1)],aim=(0,1,0))
def printframe(x,d,z,w,h,t):
 cube(x,d+.013,z,w,.026,h,'framedark',.006)
 for xx in [x-w*.5+.011,x+w*.5-.011]:cube(xx,d+.032,z,.023,.027,h,'shelf',.004);cube(xx,d+.047,z,.003,.003,h-.004,'frameraised',.001)
 for zz in [z-h/2+.011,z+h/2-.011]:cube(x,d+.032,zz,w-.043,.027,.023,'shelf',.004)
 card(x,d+.030,z,w-.043,h-.044,t)
 M.save('Graphic %02d   Pressed botanical print'%t)
def book(x,d,z,w,dep,h,t,lean=0):
 start=len(M.v)
 cube(x,d,z+h*.5,w*.81,dep*.98,h*.966,'pages',.003)
 for s in (-1,1):cube(x+s*w*.45,d,z+h*.5,w*.1,dep,h,t,.002)
 cube(x,d+dep*.5-.005,z+h*.50,w,.018,h,t,.006)
 for yy in (.13,.18,.77,.89):cube(x,d+dep*.5+.0045,z+h*yy,w*.80,.002,.0035,'framegold',.0007)
 cube(x,d+dep*.50+.006,z+h*.59,w*.61,.002,h*.16,'linen',.0005)
 for j in range(3):cube(x,d+dep*.50+.008,z+h*(.62-j*.037),w*(.47-.08*j),.001,.002,'ink',.0004)
 if lean:
  for i in range(start,len(M.v)):
   v=M.v[i];sx=v.x-x;sz=v.z-z;v.x=x+sx*cos(lean)+sz*sin(lean);v.z=z-sx*sin(lean)+sz*cos(lean)
def potted(x,d,z,size=1,dark=False):
 r=.084*size
 lathe(x,d,z,[(0,r*.64),(.012*size,r*.73),(.02*size,r*.74),(.095*size,r*.94),(.13*size,r),(.136*size,r*.98)],'glaze' if dark else 'ceramic',24)
 lathe(x,d,z,[(.121*size,r*1.012),(.13*size,r*1.04),(.137*size,r*1.005)],'potshade' if dark else 'glaze',24)
 line((x,d,z+.1368*size),(x,d,z+.1382*size),r*.93,'soil',22)
def leaf(base,a,L,w,lift,sag,roll=0):
 v=Vector((cos(a),sin(a),0));side=Vector((-sin(a),cos(a),0));B=Vector(base)
 def p(t,u):
  width=.004 if t<.00001 or t>.9999 else sin(pi*t)**.64*(1+.34*math.exp(-((t-.24)/.19)**2))
  pt=B+v*(L*t-w*.24*abs(u)*math.exp(-((t-.19)/.19)**2))+side*w*u*width
  pt.z+=lift*t-sag*t*t+.029*(L/.15)*sin(t*pi)+width*(.008*(1-abs(u))+.007*u*sin(5*t+roll)+w*.55*u*sin(roll))
  return tuple(pt)
 for j in range(5):
  for i in range(2):
   u=i-1;v1=(j+1)/5
   M.face([p(j/5,u),p(j/5,u+1),p(v1,u+1),p(v1,u)],8,[(i/2,1-j/5),((i+1)/2,1-j/5),((i+1)/2,1-v1),(i/2,1-v1)],aim=(0,0,1),smooth=True)
def vinepot(x,d,z,size=1,hang=False,amber=False):
 potted(x,d,z,size,amber)
 for i in range(13 if hang else 10):
  a=i*2.3999+.22*sin(i)
  # North wall constrains rear shoots. Bias leaves into free air rather than
  # allowing half the leaf to pass through the plaster.
  a=(-math.asin(.29) if cos(a)>=0 else pi+math.asin(.29)) if sin(a)<-.29 else a
  r=size*(.060+.047*((i%4)/3));h=size*(.195+.072*((i%3)/2));sx=x+r*cos(a);sd=d+r*sin(a)
  path([(x,d,z+.130*size),(x+.52*r*cos(a-.1),d+.52*r*sin(a-.1),z+h-.013*size),(sx,sd,z+h)],.0024*size,'stem',5)
  leaf((sx,sd,z+h),a,.094*size*(1+.22*sin(i)),.035*size,.046*size,size*(.045+.03*(i%2)),i*.7)
 if hang:
  for q in range(3):
   x0=x+(q-1)*.059*size;prev=(x,d,z+.13*size)
   for j in range(8-q):
    p1=(x0+.055*size*sin(j*.8+q),d+(.143+.010*sin(j))*size,z+(.147-.076*j)*size)
    line(prev,p1,.0029*size,'stem',5);prev=p1
    a=(.20+q*.17) if j%2==0 else pi-(.2+q*.11);leaf(p1,a,.084*size,.037*size,-.029*size,.069*size,.7+q*.5)
def cloth(x,d,z,w=.27,h=.41):
 # Real mesh wrapping the existing drawer handle, with waved selvages on both sides.
 def pt(i,j):
  u=i/12;v=j/14
  return (x+w*(u-.5)+.011*v*sin(4*u),d+.019*sin(2*pi*2.25*u+.5*v)+.006*sin(2*pi*4*u)+.010*cos(v*pi*2)-.009*v,z-v*h-.010*v*cos(2*pi*2.25*u))
 for i in range(12):
  for j in range(14):M.face([pt(i,j),pt(i+1,j),pt(i+1,j+1),pt(i,j+1)],9,[(i/12,1-j/14),((i+1)/12,1-j/14),((i+1)/12,1-(j+1)/14),(i/12,1-(j+1)/14)],aim=(0,1,0))
 for j in [13.65,14]:
  p=[pt(i,j) for i in range(13)];path(p,.0013,'linen',4)
 p=[pt(i,0) for i in range(13)];p2=[(a,b-.030,c+.009) for a,b,c in p]
 for i in range(12):M.face([p[i],p[i+1],p2[i+1],p2[i]],9,aim=(0,0,1))
zone('Northeast_Herbarium')
# Wall face at z=-2.20. Gallery only occupies the dead wall to the east of the fridge.
wall=-2.196
printframe(3.414,wall,1.665,.485,.692,0)
printframe(4.017,wall,1.415,.407,.467,1)
cube(4.150,-2.083,1.91,1.027,.230,.052,10,.012)
for x in [3.765,4.52]:
 cube(x,-2.179,1.838,.032,.030,.160,'bronze');cube(x,-2.106,1.866,.032,.146,.026,'brass')
 line((x,-2.170,1.772),(x,-2.030,1.876),.007,'brass',7)
M.save('Joinery   Rounded walnut floating shelf and brass stays')
x=3.724
for j,col in enumerate(('leatherred','leathergreen','leathertan','leatherblue','leathergreen','leatherred','leathertan')):
 w=(.042,.059,.046,.054,.047,.039,.043)[j]
 book(x+w*.5,-2.087,1.938,w,.138+.009*(j%3),.207+.027*(j%3),col,lean=-.11 if j in [4,5,6] else 0)
 x+=w+.006
M.save('Bibliothèque   Seven clothbound botanical volumes')
vinepot(4.405,-2.057,1.940,1.29,True);M.save('Pothos   Celadon vessel with three trailing vines')
# Kitchen fridge blocks the gallery if it stays on the back wall. On camera the
# unoccupied east wall beyond the refrigerator is the same reading plane as the
# concept's right-hand wall. Never move a physical support or collision proxy.
for ob in batches['Northeast_Herbarium']:
 for vert in ob.data.vertices:
  gx,gd,gh=abc(vert.co)
  vert.co=xyz((4.777-(gd+2.196),-1.742+(gx-3.287),gh))
 ob.data.update()
zone('North_Kitchen_Textiles')
# Open counter area between sink and cooker. Keep planted herb on the rear ledge,
# not in the sink or on the stove. Dimensions from model source.
vinepot(1.880,-2.060,.919,.72);M.save('Herb Garden   Basil and stoneware')
cloth(1.627,-1.420,.784,.219,.341);M.save('Kitchen linen   Stripe weave and doubled hem')
# Two wood prep boards, leaning against the backsplash, behind canisters.
for j,(x,w,h,t) in enumerate([(1.435,.162,.245,'shelf'),(1.523,.122,.199,'frameraised')]):
 cube(x,-2.14+j*.019,1.018+j*.003,w,.019,h,t,.009)
 cube(x,-2.14+j*.019,1.018+h/2+.020,.038,.019,.066,t,.008)
 M.save('Prep   Handled cutting board %d'%j)
zone('North_Desk_Mementos')
# Cover only the coloured blocks standing in for printed photographs. Keep all existing objects,
# mic, cup, ring light, lamp and same environment collision shape.
for j in range(5):
 x=-.516+j*.151;h=1.65-.205*(j%2)
 card(x,-2.095,h+.012,.135,.137,2+j)
 M.save('Travel contact sheet   Original vignette %d'%(j+1))
# Retain original opening angle of the laptop screen. No new UI, no change to interaction.
card(-.22,-1.911,.923,.396,.229,7,0,-.181)
M.save('Workstation   Local editing timeline')
# Brass corners & visible thumbtacks of the cork on top of existing geometry.
for s in (-1,1):
 for v in (-1,1):
  x=-.204+s*.432;h=1.58+v*.316;cube(x-s*.015,-2.133,h,.049,.008,.012,'brass');cube(x,-2.133,h-v*.013,.012,.008,.038,'brass')
M.save('Pinboard   Corner protectors')
# Small studio plant on the unoccupied west corner of the original desk.
xp,dp,hp=-.858,-2.01,2.090
vinepot(xp,dp,hp,.85,True,True)
for i in range(3):
 ang=i*2*pi/3+.31
 lock=(xp+.072*cos(ang),dp+.072*sin(ang),hp+.119)
 path([(xp+.050*cos(ang),dp+.050*sin(ang),hp+.008),lock,(xp,dp,2.469)],.0024,'linen',5)
path([(xp,dp,2.467),(xp+.003,dp,2.496),(xp+.002,dp-.022,2.522),(xp-.005,dp-.039,2.513)],.0031,'brass',7)
M.save('Studio   Suspended peperomia, trailing vines and linen sling')
# Save genuine, editable original source with named bodies.
scene=bpy.context.scene
scene['units']='Metres. Collection covers original #53 desk, kitchen counter and north wall.'
scene['artist_note']='Every object and illustration is original. No photographic wallpaper or concept overlay.'
scene.unit_settings.system='METRIC'
for meshset in batches.values():
 for ob in meshset:ob.select_set(False)
bpy.ops.wm.save_as_mainfile(filepath=str(P/'Atelier54-SetDressing.blend'),compress=True)
for nm,members in batches.items():
 bpy.ops.object.select_all(action='DESELECT')
 for ob in members:ob.select_set(True)
 bpy.context.view_layer.objects.active=members[0];bpy.ops.object.join()
 ob=bpy.context.view_layer.objects.active;ob.name=nm;ob.data.name=nm+'_Atlas'
bpy.ops.export_scene.gltf(filepath=str(OUT/'set_dressing54.glb'),export_materials='EXPORT',export_tangents=False,export_animations=False)
for o in bpy.context.scene.objects: print(o.name,len(o.data.vertices),sum(len(f.vertices)-2 for f in o.data.polygons))
