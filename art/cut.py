"""One 94 / Aster. Coordinates X, height, anterior, in metres."""
import bpy,math,os,struct
from math import *
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from mathutils.interpolate import poly_3d_calc
exec(open('art/body.py').read())
bpy.ops.wm.read_factory_settings(use_empty=True)
V=Vector
tri=BVHTree.FromPolygons(P.tolist(),F.tolist(),all_triangles=True)
def ease(a,b,x):
 q=max(0,min(1,(x-a)/(b-a)))
 return q*q*(3-2*q)
def bell(x):return exp(-x*x)
def mix(a,b,t):return a+(b-a)*t
def axis(q):return (q.x,-q.z,q.y)
palette=[('Iris mist','b5abdd'),('Blackberry','302947'),('Heather','77669d'),('Ivory cord','fff0dd'),('Champagne','e7b673'),('Fine rib','43355c'),('Seam','55446e')]
mats=[]
for k,(name,code) in enumerate(palette):
 m=bpy.data.materials.new(name);m.use_nodes=True
 c=tuple((int(code[i:i+2],16)/255)**2.2 for i in [0,2,4])+(1,)
 m.diffuse_color=c;m.roughness=.28 if k==4 else .68;m.metallic=.83 if k==4 else 0
 bs=m.node_tree.nodes.get('Principled BSDF')
 for key,val in [('Base Color',c),('Metallic',m.metallic),('Roughness',m.roughness)]:bs.inputs[key].default_value=val
 if k!=4:
  tree=m.node_tree;w=tree.nodes.new('ShaderNodeTexWave');w.location=(-620,-40);w.inputs['Scale'].default_value=74 if k==5 else 163
  b=tree.nodes.new('ShaderNodeBump');b.location=(-270,-75);b.inputs['Strength'].default_value=.21;b.inputs['Distance'].default_value=.00019
  tree.links.new(w.outputs['Color'],b.inputs['Height']);tree.links.new(b.outputs['Normal'],bs.inputs['Normal'])
 mats.append(m)
def begin(name):
 global pool,col
 pool=[];col=bpy.data.collections.new(name);bpy.context.scene.collection.children.link(col)
def outward(p):
 x,y,z=p
 return V((x,y*0,z-(.026 if y>1 else 0))).normalized()
def grid(name,rows,mat,face=outward,step=None):
 n=len(rows[0]);l=len(rows)
 vs=[v for r in rows for v in r];fs=[]
 for j in range(l-1):
  for i in range(n-1):
   a=j*n+i;fs.append((a,a+1,a+n+1,a+n))
 if not face:fs=[f[::-1] for f in fs]
 if face:
  f=fs[len(fs)//2+n//3];a,b,c=[vs[i] for i in f[:3]]
  if (b-a).cross(c-a).dot(face(b))<0:fs=[f[::-1] for f in fs]
 me=bpy.data.meshes.new(name);me.from_pydata([axis(v) for v in vs],[],fs)
 ob=bpy.data.objects.new(name,me);col.objects.link(ob)
 me.materials.append(mats[mat]);me.update()
 for f in me.polygons:f.use_smooth=True
 uv=me.uv_layers.new(name='Warp')
 if not step:step=(sum((a-b).length for a,b in zip(rows[l//2],rows[l//2][1:]))/(n-1),sum((a[n//2]-b[n//2]).length for a,b in zip(rows,rows[1:]))/(l-1))
 uvs=[(i*step[0],j*step[1]) for j in range(l) for i in range(n)]
 for a in me.loops:uv.data[a.index].uv=uvs[a.vertex_index]
 pool.append((ob,vs,fs,uvs,mat))
def piping(name,points,r,mat,normal=outward,offset=0.,sides=6):
 rows=[]
 for j,p in enumerate(points):
  t=(points[min(j+1,len(points)-1)]-points[max(0,j-1)]).normalized()
  a=t.cross(normal(p)).normalized();b=a.cross(t).normalized()
  rows.append([p+b*offset+r*(a*cos(i*tau/sides)+b*sin(i*tau/sides)) for i in range(sides+1)])
 grid(name,rows,mat,None)
def save(name):
 data=[];idx=[];cached={}
 for ob,vs,fs,uvs,mat in pool:
  me=ob.data;base=len(data)
  for i,p in enumerate(vs):
   x,h,d=p
   # At the fork keep the two thigh envelopes independent.
   test=p.copy()
   if h<.802 and abs(x)<.03:test.x=copysign(max(abs(x),.019),x)
   key=tuple(round(v,5) for v in test)
   if key not in cached:
    q,no,fi,dist=tri.find_nearest(test)
    a=F[fi];c=poly_3d_calc([V(P[k]) for k in a],q)
    cached[key]=[*a,*c]
   v=me.vertices[i];nx,ny,nz=v.normal
   data.append([*p,nx,nz,-ny,*uvs[i],mat,*cached[key]])
  for a,b,c,d in fs:idx.extend([base+a,base+c,base+b,base+a,base+d,base+c])
 print(name,len(data),len(idx)//3)
 open(name+'.bin','wb').write(struct.pack('<II',len(data),len(idx))+np.array(data,dtype='f').tobytes()+np.array(idx,dtype='i').tobytes())
def smooth(rows,iterations=1):
 a=np.array(rows)
 for i in range(iterations):
  a[:,1:-1]=(a[:,:-2]+a[:,1:-1]*2+a[:,2:])/4
  a[1:-1]=(a[:-2]+a[1:-1]*2+a[2:])/4
 return [[V(v) for v in row] for row in a]
def ring(a,h,gap=.006):
 z=.023*ease(1.03,1.10,h)+.022*ease(.844,.976,h)*(1-ease(1.02,1.08,h))
 r=V((sin(a),0,cos(a)));center=V((0,h,z))
 q,n,face,dist=tri.ray_cast(center,r,.30)
 if q==None:raise ValueError((a,h))
 p=q+r*gap
 if h>1.10 and p.z>.04:
  bridge=.096+.036*bell((h-1.20)/.063)-.018*ease(1.242,1.29,h)
  p.z=mix(p.z,max(p.z,bridge),1-ease(.036,.103,abs(p.x)))
 if h<.91:
  if cos(a)>.5:p.z=mix(p.z,max(p.z,.088+.018*ease(.857,.92,h)-.004*bell(p.x/.05)),1-ease(.04,.12,abs(p.x)))
  if cos(a)<-.58:p.z=mix(p.z,min(p.z,-.110-.014*bell((h-.847)/.046)),1-ease(.052,.126,abs(p.x)))
 return p
def ribbon(name,rows,mat,side):
 grid(name,rows,mat)
 for a in [rows[0],rows[-1]]:piping(name+' binding',a,.0016,side)
def signature(origin,scale):
 for k in range(4):
  a=k*pi/2+pi/4
  pts=[]
  for j in range(21):
   t=j*pi/10;u=scale*(.52-.41*cos(t));v=scale*.215*sin(t)
   pts.append(origin+V((u*cos(a)+v*sin(a),u*sin(a)-v*cos(a),0)))
  piping('Aster • enamel',pts,.00115,4,lambda p:V((0,0,1)))
begin('01    Aster   /   cross-back bralette')
def bodice(a,v):
 ang=abs(a)
 edge=1.236+.028*bell(ang/.84)+.045*bell((ang-.86)/.355)-.023*ease(1.22,2.4,ang)
 h=mix(1.133,edge,v)
 p=ring(a,h,.0055-.002*ease(.83,1,v))
 p+=outward(p)*(.00235*bell((h-1.148)/.021)*sin(251*h+5*ang)*ease(.24,1.2,ang))
 return p
t=[-pi+tau*i/128 for i in range(129)]
rows=smooth([[bodice(a,i/32) for a in t] for i in range(33)],2)
grid('Double jersey',rows,0)
piping('Neckline folded edge',rows[-1],.0028,1)
piping('Neckline topstitch',rows[-2],.00065,3,offset=.0005)
for s in (-1,1):
 def arc(u,v):
  a=mix(.535+.42*v+.115*sin(v*pi),1.83-.47*v,u)
  return bodice(a*s,v)+V((sin(a*s),0,cos(a)))*.0019
 rr=smooth([[arc(i/12,v/30) for i in range(13)] for v in range(31)])
 grid('Contour inset',rr,2)
 for k in (0,-1):piping('Princess seam',[r[k] for r in rr],.00145,1,offset=.0008)
 piping('Satin welt',[r[0] for r in rr],.00084,3,offset=.002)
 def strap(k,u):
  # Shoulder crown wraps from chest to back, then crosses the spine.
  if k<=16:
   y=mix(1.287,1.344,k/16);x=mix(.081,.095,k/16)+u
   hit=tri.ray_cast(V((s*x,y,.23)),V((0,0,-1)))[0]
   return hit+V((0,0,.0065))
  if k<=40:
   a=(k-16)/24*pi;x=.095+u
   r=V((0,sin(a),cos(a)))
   hit=tri.ray_cast(V((s*x,1.344,-.018)),r)[0]
   return hit+r*.0048
  v=(k-40)/34;x=.095-.167*(v*v*(2.-v))+u;y=1.344-.134*v
  hit=tri.ray_cast(V((s*x,y,-.25)),V((0,0,1)))[0]
  return hit-V((0,0,.0075+(.004 if s>0 else 0)*bell((v-.65)/.32)))
 a=smooth([[strap(j,.026*(i/8-.5)) for i in range(9)] for j in range(75)],2)
 grid('Cross strap',a,1)
 for i in [0,8]:piping('Strap welt',[r[i] for r in a],.0011,2)
 for j in [5,8]:
  piping('Slide rail',a[j],.0017,4,offset=.0019)
 for i in [0,8]:piping('Slide return',[r[i] for r in a[5:9]],.0017,4,offset=.0019)
rows=smooth([[ring(a,1.097+.038*j/8,.006+ .003*ease(3,8,j)) for a in t] for j in range(9)],2)
ribbon('Underband 37 mm',rows,5,1)
for y in [1,7]:piping('Contrast chain stitch',rows[y],.00085,3,offset=.001)
signature(rows[4][64]+V((0,0,.002)),.014)
save('AsterTop')
begin('02    Aster   /   contour short')
def waist(a):
 return 1.028-.028*bell(a/.64)+.007*ease(.8,2.4,abs(a))
def hip(a,v):
 h=mix(.855,waist(a)-.045,v)
 p=ring(a,h,.0055)
 if abs(a)<.43:p.z+=.003*bell(a/.27)*bell((h-.888)/.047)
 return p
def leg(s,j,v):
 a=(j-8)/48*pi*1.5-pi*.25
 h=.694+.024*bell((a-1.6)/1.1)
 d=V((s*sin(a),0,cos(a)))
 z=mix(h,.799,v)
 q=tri.ray_cast(V((s*.092,z,.002)),d,.2)[0]
 if q is None:raise ValueError((s,j,v))
 p=q+d*(.005+.004*ease(0,.27,v)+.002*bell((z-.745)/.037)*sin(a*3+z*104)*ease(.35,1.35,a))
 if 8<=j<=56:
  aa=pi*(j-8)/48
  ref=hip(aa*s,0)
  goal=V((ref.x,.806,ref.z*(.907 if ref.z<0 else 1.0)))
 else:
  u=(j-56 if j>=56 else j+8)/16
  goal=mix(hip(pi*s,0),hip(0,0),u)
  goal.y=.806-.017*sin(u*pi)
 p=mix(p,goal,ease(.27,1.21,v) if 9<=j<=55 else ease(.37,1,v))
 return p
for s in (-1,1):
 ar=[s*pi*k/48 for k in range(49)]
 hi=smooth([[hip(a,v/26) for a in ar] for v in range(27)],2)
 lo=smooth([[leg(s,j,v/19) for j in range(65)] for v in range(20)],2)
 for i in range(8):
  for j in [i,64-i]:lo[-1][j].x=0
 for i in [8,56]:lo[-1][i].x=0
 # Spline transition between the two leg tubes & the shared waist.
 middle=[]
 for k in range(1,8):
  row=[]
  for j in range(49):
   p=mix(lo[-1][8+j],hi[0][j],k/8)
   p+=outward(p)*sin(k*pi/8)*.001
   row.append(p)
  middle.append(row)

 panel=[lo[-1][8:57]]+middle+hi
 for row in panel:row[0].x=row[-1].x=0

 surface=[r[8:57] for r in lo[:-1]]+panel
 # Relax the fork connection and filter sharp changes across rows
 verts=np.array(surface)
 for k in range(10):
  verts[1:-1]=(verts[1:-1]*2+verts[2:]+verts[:-2])/4
  verts[:,1:-1]=(verts[:,1:-1]*2+verts[:,2:]+verts[:,:-2])/4
 for j,row in enumerate(surface):
  for i,q in enumerate(row):
   w=ease(0,7,j)*(1-ease(32,44,j))
   q[:]=mix(q,V(verts[j,i]),w)
   if j>=19 and i in (0,48):q.x=0.
   if i in (0,48) and j<19:
    q.x*=1-ease(13,19,j)
   # Compress soft jersey between seam and hip.
   if 0<i<48:
    band=bell((q.y-.842)/.041)*bell((i-12)/8.)
    q+=outward(q)*.0026*band*sin(186*q.y+i*.6)
 grid('Continuous short',surface,1)
 for L in [0,56]:
  grid('Inner gusset',[r[L:L+9] for r in lo],1,lambda p:V((-s,0,0)))
 def sample(j,t):
  m=int(j);p=mix(surface[t][m],surface[t][m+1],j-m)
  return p+outward(p)*.0024
 def swoop(i,t):
  f=t/(len(surface)-1)
  a=16+4.3*sin(1.42*pi*f-.35)
  b=32-6.2*sin(1.28*pi*f-.40)
  return sample(mix(a,b,i/16),t)
 insert=[[swoop(j,i) for j in range(17)] for i in range(len(surface))]
 grid('Swept side panel',insert,2)
 for j in (0,-1):
  piping('Inlaid stripe',[row[j] for row in insert],.0018,0,offset=.0005)
  piping('Fine piping',[row[j] for row in insert],.00068,3,offset=.0022)
 piping('Outer flatlock',[row[8] for row in insert],.00094,1,offset=.0007)
 def outleg(p):return V((p.x-.092*s,0,p.z)).normalized()
 for k,r in [(0,.0025),(1,.00085),(2,.00068)]:
  piping('Twin needle hem',lo[k],r,0 if not k else 2,outleg,.0019)
 ribbon('Contoured rib',[ [ring(a,waist(a)-.047+.049*k/9,.009-.005*ease(1,9,k)) for a in ar] for k in range(10)],5,2)
 for k in [.040,.005]:
  piping('Waist stitch',[ring(a,waist(a)-k,.0098-.005*ease(.005,.047,.047-k)) for a in ar],.00085,0)
 if s>0:
  piping('Back rise lock',[r[-1] for r in panel],.00135,2,offset=.0009)
signature(ring(0,waist(0)-.022,.009),.015)
save('AsterShort')
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath('Aster.blend'),compress=True)
