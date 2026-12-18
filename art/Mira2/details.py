from math import sin,cos,pi
import random
random.seed(18)
def paths(name,col,rough,metal,rad):
 global curve
 curve=b.data.curves.new(name,'CURVE');curve.dimensions='3D';curve.bevel_depth=rad/500;curve.bevel_resolution=0;curve.use_fill_caps=True
 item=b.data.objects.new(name,curve);s.collection.objects.link(item)
 mat=b.data.materials.new(name);mat.use_nodes=True;bs=mat.node_tree.nodes['Principled BSDF'];bs.inputs[0].default_value=(*col,1);bs.inputs['Roughness'].default_value=rough;bs.inputs['Metallic'].default_value=metal;curve.materials.append(mat)
def line(pts,taper=False):
 pts=[v for v in pts if v is not None]
 if len(pts)<3:return
 sp=curve.splines.new('POLY');sp.points.add(len(pts)-1)
 for i,(p,v) in enumerate(zip(sp.points,pts)):
  p.co=(*v,1)
  if taper:p.radius=.06+.94*abs(sin(pi*i/(len(pts)-1)))**.45
def point(x,t,back=False,r=.5):
 h=1 if back else -1
 ok,v,n,i=o.ray_cast(((x-1)/500,h,1-t/500),(0,-h,0))
 if ok:return v+mu.Vector((0,h*r/500,0))
paths('Cotton laces',(.87,.83,.77),.74,0,1.04)
for sign in [-1,1]:
 for k in range(5):
  for j in [-1,1]:
   line([point(sign*(46+i*2.15),899+k*6+j*i*.52,r=1.1+.44*j) for i in range(-5,6)])
paths('Fine silver',(.78,.68,.59),.28,.78,.62)
for w,t in [(23,205),(26,233)]:
 line([point(i,174+(t-174)*(1-(abs(i)/w)**1.22),r=.56) for i in range(-w,w+1)])
line([point(0,i,r=1) for i in range(232,260)]);line([point(i,241,r=1.1) for i in range(-6,7)])
for j in range(2):
 paths('Onyx locks '+str(j),[(.012,.009,.012),(.029,.020,.023)][j],.48,0,.29 if j else .47)
 for k in range(13):
  sign=(-1)**k;back=k<8;st=random.uniform(31,53);end=random.uniform(249,326) if back else random.uniform(139,174) if sign<0 else random.uniform(191,254)
  w=random.uniform(7,44) if back else random.uniform(26,40)
  pts=[]
  for t in np.linspace(st,end,29):
   x=sign*(w*(1-math.exp(-(t-28)/32))+3*sin(t*.036+k)+max(0,t-132)*.11)
   v=point(x,t,back,.56+sin(t*.05+k)*.34)
   if v is None or pts and abs(pts[-1].y-v.y)>.033:break
   pts.append(v)
  line(pts,True)
