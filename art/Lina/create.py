"""Lina / standalone Blender model, centimeters. No external geometry or textures."""
import bpy, math, sys, os, numpy as np
from mathutils import Vector
from math import sin,cos,pi,sqrt,exp
from pathlib import Path
out=Path(__file__).parent
bpy.ops.wm.read_factory_settings(use_empty=True)
sc=bpy.context.scene
sc.unit_settings.system='METRIC'
sc.unit_settings.scale_length=.01
rng=np.random.default_rng(42)
def group(name):
 global col
 col=bpy.data.collections.new(name)
 sc.collection.children.link(col)
def rgb(code):
 a=np.array([int(code[i:i+2],16)/255 for i in [0,2,4]])
 return ((a+.055)/1.055)**2.4
def material(name,color,rough=.52,metal=0,paint=False,bump=0):
 m=bpy.data.materials.new(name);m.use_nodes=True
 tree=m.node_tree; nodes=tree.nodes; wire=tree.links.new
 bs=nodes.get('Principled BSDF'); c=rgb(color)
 m.diffuse_color=(*c,1)
 bs.inputs['Base Color'].default_value=(*c,1)
 bs.inputs['Roughness'].default_value=rough
 bs.inputs['Metallic'].default_value=metal
 bs.inputs['Specular IOR Level'].default_value=.28
 if paint:
  attr=nodes.new('ShaderNodeVertexColor');attr.layer_name="Pigment";attr.location=(-430,280)
  wire(attr.outputs[0],bs.inputs['Base Color'])
 if bump:
  tex=nodes.new('ShaderNodeTexCoord');tex.location=(-900,-150)
  n=nodes.new('ShaderNodeTexNoise');n.location=(-660,-150)
  wire(tex.outputs['Object'],n.inputs['Vector']);n.inputs['Scale'].default_value=16
  b=nodes.new('ShaderNodeBump');b.location=(-340,-150)
  b.inputs['Strength'].default_value=bump;b.inputs['Distance'].default_value=.018
  wire(n.outputs['Fac'],b.inputs['Height']);wire(b.outputs['Normal'],bs.inputs['Normal'])
 return m
def grid(name,p,mat,wrap=False,sub=0,paint=None,flip=False):
 p=np.asarray(p,dtype=float);h,w=p.shape[:2];v=p.reshape(-1,3)*[1,-1,1]
 f=[]
 for i in range(h-1):
  for j in range(w if wrap else w-1):
   a=i*w+j;b=i*w+(j+1)%w
   f.append((a,b,b+w,a+w) if not flip else (a,a+w,b+w,b))
 data=bpy.data.meshes.new(name);data.from_pydata(v.tolist(),[],f);data.update()
 data.polygons.foreach_set('use_smooth',np.ones(len(f),bool))
 obj=bpy.data.objects.new(name,data);col.objects.link(obj)
 data.materials.append(mat)
 if paint is not None:
  attr=data.color_attributes.new(name="Pigment",type='FLOAT_COLOR',domain='POINT')
  attr.data.foreach_set('color',np.c_[paint.reshape(-1,3),np.ones(len(v))].astype('f').flatten())
 if sub:
  mod=obj.modifiers.new('Surface','SUBSURF');mod.levels=mod.render_levels=sub
 return obj
def line(name,points,radius,m,profile=None):
 d=bpy.data.curves.new(name,'CURVE');d.dimensions='3D';d.bevel_depth=radius;d.bevel_resolution=2;d.use_fill_caps=True
 s=d.splines.new('POLY');s.points.add(len(points)-1)
 for i,(x,y,z) in enumerate(points):
  s.points[i].co=(x,-y,z,1)
  if profile is not None:s.points[i].radius=max(.003,profile[i])
 d.materials.append(m);o=bpy.data.objects.new(name,d);col.objects.link(o);return o
def spline(table,q):
 a=np.array(table,float);k=a[:,0];v=a[:,1:];q=np.clip(q,k[0],k[-1])
 i=np.clip(np.searchsorted(k,q,side='right')-1,0,len(k)-2)
 t=((q-k[i])/(k[i+1]-k[i]))[...,None]
 slope=np.gradient(v,k,axis=0);h=(k[i+1]-k[i])[...,None]
 return np.moveaxis(((1-t)**2*((1+2*t)*v[i]+t*h*slope[i])+t*t*((3-2*t)*v[i+1]+(t-1)*h*slope[i+1])),-1,0)
def path(points,n=42):
 return spline([[i,*p] for i,p in enumerate(points)],np.linspace(0,len(points)-1,n)).T
def G(x,z,a,b,w,h):return np.exp(-((x-a)/w)**2-((z-b)/h)**2)
def S(a,b,x):
 t=np.clip((x-a)/(b-a),0,1);return t*t*(3-2*t)
def mix(a,b,x):return a+(b-a)*np.asarray(x)[...,None]
def xyz(x,y,z):return np.stack(np.broadcast_arrays(x,y,z),axis=-1)
def spot(name,p,r,m):
 a,b=np.meshgrid(np.linspace(-pi,pi,24,endpoint=False),np.linspace(-1.568,1.568,15))
 return grid(name,p+r*xyz(np.sin(a)*np.cos(b),np.cos(a)*np.cos(b),np.sin(b)),m,True)
skin=material('Peach | skin','e6ab8e',.58,bump=.16)
tints=material('Peach | painted','e6ab8e',.58,paint=True,bump=.15)
base=rgb('e6ab8e')
ink=material('Espresso','24131b',.72)
brow=material('Brow','41252a',.67)
shade=material('Sienna','a75c52',.68)
rose=material('Wet line','cc7d72',.43)
inside=material('Mouth opening','632636',.7)
lips=material('Rose glaze','c16065',.33,paint=True,bump=.09)
eye=material('Iris | radial fibres','f3e8e1',.31,paint=True)
light=material('Reflection','ffffff',.22)
light.node_tree.nodes.get('Principled BSDF').inputs['Emission Color'].default_value=(1,1,1,1)
light.node_tree.nodes.get('Principled BSDF').inputs['Emission Strength'].default_value=1.6
group('01  •  Portrait')
# height / half width / facial plane / occiput
head=[(149.55,.09,5.55,5.47),(149.79,1.26,6.87,3.98),(150.48,2.68,7.57,1.1),(151.4,3.76,7.78,-1.47),(152.8,5.11,7.98,-3.74),(154.4,5.91,8.15,-6.18),(156.8,6.95,8.06,-8.56),(158.7,7.38,8.09,-9.6),(160.8,7.44,8.25,-10.04),(163,7.63,8.43,-10.11),(165.6,7.54,8.05,-9.61),(168,6.62,6.77,-8.56),(170,5.13,4.94,-6.95),(171.7,2.49,1.91,-3.76),(172.12,.05,-.96,-1.12)]
def facial(x,z):
 r,a,b=spline(head,z)
 c=np.sqrt(np.clip(1-(x/r)**2,0,1));x=np.abs(x)
 plane=(a+b)*.5+(a-b)*.5*c
 plane+=.88*G(x,z,4.1,158,2.6,2.4)-.59*G(x,z,3.2,160.4,2.1,1.12)
 plane+=.45*G(x,z,3.4,162.45,2.6,1.04)+.29*G(x,z,1.8,154,2.4,1.45)
 nose=1.28*G(x,z,0,158.55,.9,2.95)+1.45*G(x,z,0,156.84,.94,.98)
 nose+=.98*G(x,z,1.025,156.28,.53,.47)+.4*G(x,z,0,156.07,.27,.54)
 nose-=.18*G(x,z,.85,156,.37,.22)
 plane+=.19*G(x,z,.34,155,.22,.52)-.18*G(x,z,0,152.33,1.4,.42)
 plane+=.17*G(x,z,0,151.23,1.72,.69)
 return plane+(nose+.14*G(x,z,0,153.6,2.15,.88))*S(.05,.4,c)
a,z=np.meshgrid(np.linspace(-pi,pi,192,endpoint=False),np.unique(np.r_[np.linspace(149.55,172.12,102),np.linspace(152,163,91)]))
r,f,b=spline(head,z)
x=np.sin(a)*r;c=np.cos(a)
d=(f+b)/2+(f-b)/2*c
y=d+S(0,.35,c)*(facial(x,z)-d)
u=abs(x)
pig=mix(base,rgb('ed7867'),(.56*G(u,z,4.38,157.77,2.86,1.71)+.45*G(u,z,0,156.45,1.6,.94))*S(0,.6,c))
pig=mix(pig,rgb('8b403f'),(.62*G(u,z,3.44,161.14,2.34,1.02)+.15*G(u,z,3.4,159.55,2.2,.7)+.46*G(u,z,.69,155.99,.78,.36))*S(.2,.6,c))
pig=mix(pig,rgb('af554c'),G(u,z,0,153.63,2.9,.92)*.26*S(0,.5,c))
grid('Lina • cranium and nasal bridge',xyz(x,y,z),tints,True,1,pig)
for s in [-1,1]:
 spot('Auricle',[s*7.26,-.39,157.9],[.86,1.07,1.84],skin)
 spot('Concha',[s*7.85,-.26,157.99],[.33,.68,1.14],shade)
 p=path([[.35,0,155.99],[.6,0,156.115],[.87,0,156.145],[1.08,0,156.03]])
 p[:,1]=facial(p[:,0],p[:,2])+.026;p[:,0]*=s
 line('Nostril',p,.088,inside,np.sin(np.linspace(0,pi,len(p)))**.6)
 for i in range(25):
  a=rng.uniform(.65,5.1);z=rng.normal(157.8,.46)
  spot('Sun fleck',[s*a,facial(a,z)+.002,z],[rng.uniform(.022,.061),.031,.042],material('Fleck','b06959') if i==0 and s==-1 else bpy.data.materials['Fleck'])
# Curvilinear orbital patches. Lid rims and lashes share the same boundaries.
def orbit(t,v):
 x=3.24+1.86*t
 arc=np.maximum(0,1-t*t)**.73
 z=160.16+.115*t+arc*(-.564+1.44*v+.092*t)
 y=facial(x,z)+.062+arc*(.315+.174*4*v*(1-v))
 return x,y,z
for s in [-1,1]:
 t,v=np.meshgrid(np.linspace(-1,1,125),np.linspace(0,1,56));x,y,z=orbit(t,v)
 dx=x-3.11;dz=z-160.27;rad=np.hypot(dx,dz);ang=np.arctan2(dx,dz)
 fibres=(.72+.17*np.sin(ang*53+rad*8)+.11*np.sin(ang*98-rad*14))
 iris=mix(rgb('2c1822'),rgb('d38844'),fibres*S(160.67,159.58,z))
 iris=mix(iris,rgb('20131f'),S(.745,.864,rad))
 iris=mix(rgb('170f1c'),iris,S(.39,.455,rad))
 shade_eye=mix(rgb('ffefe8'),rgb('bf8274'),.42*t*t)
 pigment=mix(iris,shade_eye,S(.85,.89,rad))*(1-.44*v[...,None]**4)
 grid('Almond • sclera and iris',xyz(s*x,y,z),eye,False,0,pigment,flip=s<0)
 for dx,dz,radius in [(-.29,.29,.152),(.27,-.28,.074)]:
  tt=(3.11+s*dx-3.24)/1.93
  v=(160.27+dz-orbit(tt,0)[2])/(orbit(tt,1)[2]-orbit(tt,0)[2])
  X,Y,Z=orbit(tt,v);spot('Catchlight',[s*X,Y+.064,Z],[radius,.046,radius],light)
 for upper in [0,1]:
  t,v=np.meshgrid(np.linspace(-1,1,92),np.linspace(0,1,10));x,y,z=orbit(t,upper)
  z0=z.copy();arc=(1-t*t)**.6
  z=z+(1 if upper else -1)*v*arc*(.75 if upper else .52)
  yp=facial(x,z)+(y-facial(x,z0))*(1-v)**1.5+.09*arc*np.sin(v*pi)-.012*v
  pig=mix(rgb('b76159' if upper else 'd67e70'),base,v)
  grid('Eyelid',xyz(s*x,yp,z),tints,False,1,pig,flip=(s<0)==bool(upper))
  t=np.linspace(-1,1,90);x,y,z=orbit(t,upper)
  line('Lash line',xyz(s*x,y+.032,z),.111 if upper else .033,ink if upper else shade,(1-t*t)**.36*(1+.52*t))
  if upper:
   t=np.linspace(-.82,.94,62);x,y,z=orbit(t,1);z+=.41*(1-t*t)**.55
   line('Fold',xyz(s*x,facial(x,z)+.235*(1-t*t),z),.03,shade,np.sin(np.linspace(0,pi,len(t))))
   for tt in np.linspace(-.52,.994,24):
    X,Y,Z=orbit(tt,1);a=np.linspace(0,1,9);L=.16+.21*(tt+.6)
    line('Lash',xyz(s*(X+L*a*(tt+.48)),Y+L*a*.95,Z+L*(.12*a+.61*a*a)),.037,ink,(1-a)**.69)
 t,v=np.meshgrid(np.linspace(0,1,51),np.linspace(-1,1,6))
 x=1.34+t*4.53;z=162.23+.6*np.sin(t*pi*.91)-.035*t+.25*v*(1-t**2.5)*((.74+.26*np.sin(pi*t))*S(-.039,.061,t))
 grid('Brow',xyz(s*x,facial(x,z)+.038+.026*(1-v*v),z),brow,False,1,flip=s<0)
 for i in range(26):
  t=np.linspace(i/27,min(1,i/27+.086),9);x=1.34+t*4.53
  z=162.23+.6*np.sin(t*pi*.91)-.035*t+np.linspace(-.21,.245,9)*(1-t**2)
  line('Brow feather',xyz(s*x,facial(x,z)+.076,z),.03,brow,np.linspace(1,.08,9))
def seam(t):return 153.63+.222*t*t-.046*np.cos(t*2*pi)
for top in [0,1]:
 t,v=np.meshgrid(np.linspace(-1,1,75),np.linspace(0,1,14))
 x=t*2.35;w=1-t*t
 z=seam(t)+v*w*((.57+.133*np.exp(-((abs(t)-.29)/.19)**2)) if top else -.735)
 y=facial(x,z)+w*(.445*(1-v)+(.232 if top else .33)*np.sin(pi*v))+.014
 color=mix(rgb('883039'),rgb('ce565c' if top else 'f28481'),.32+.66*np.sin(v*pi*.82))
 grid("Vermilion",xyz(x,y,z),lips,False,1,color,flip=not top)
t=np.linspace(-1,1,96);z=seam(t)
line('Lip seam',xyz(t*2.35,facial(t*2.35,z)+.46*(1-t*t)+.024,z),.058,inside,(1-t*t)**.42)
