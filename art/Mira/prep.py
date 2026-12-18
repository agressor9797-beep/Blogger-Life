exec(open('studio.py').read())
import numpy as np,bmesh
from math import exp,sin
bm=bmesh.new();bm.from_mesh(m)
print("boundaries",sum(not e.is_manifold for e in bm.edges))
bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
bm.to_mesh(m);bm.free()
def apply(typ,**params):
 mod=o.modifiers.new(typ,typ)
 for k,v in params.items():setattr(mod,k,v)
 b.ops.object.modifier_apply(modifier=mod.name)
apply('SMOOTH',factor=.52,iterations=3)
g=o.vertex_groups.new(name="Detail")
for v in m.vertices:
 x,y,z=v.co*500;t=500-z
 if t<142 and y<-18 or (t>430 and abs(x)>125) or 345<t<369 and abs(x)<25:g.add([v.index],1,'REPLACE')
apply('DECIMATE',ratio=.455,vertex_group=g.name,invert_vertex_group=True,vertex_group_factor=6,use_collapse_triangulate=True)
exec(open("fingers.py").read())
for v in m.vertices:
 x,y,z=v.co*500;t=500-z;x+=1
 if 65<t<140 and -y>25 and abs(x)<24:
  def G(a,b,w,h):return exp(-((abs(x)-a)/w)**2-((t-b)/h)**2)
  v.co.y-=(1.5*G(14,100,6,3)-.8*G(14,96,7,2)+1.4*G(2,118,6,1.8)+1.5*G(0,122,6,1.9)-.65*G(0,120,7,1)+.75*G(0,110,3,4))/500
 if t<327 and (y>42 or (abs(x)>30 and t<166)):
  v.co+=v.normal*(.00065*sin(.88*x+.05*t+sin(t*.049)))
m.update()
b.ops.object.mode_set(mode='EDIT');b.ops.mesh.select_all(action='SELECT');b.ops.uv.smart_project(angle_limit=1.16,island_margin=.0025,margin_method='FRACTION',rotate_method='AXIS_ALIGNED_Y');b.ops.object.mode_set(mode='OBJECT')
print(len(m.polygons),len(m.vertices))
pos=np.array([v.co[:] for v in m.vertices]);ix=np.array([l.vertex_index for l in m.loops]);uv=np.array([q.uv[:] for q in m.uv_layers.active.data]);np.column_stack((uv,pos[ix])).astype('f').tofile('uv.bin')
im=b.data.images.load(os.path.abspath('concept.png'));print(im.size[:]);np.ascontiguousarray(np.array(im.pixels[:],dtype='f').reshape(-1,887,4)[::-1]).tofile('ref.bin')
b.ops.wm.save_as_mainfile(filepath=os.path.abspath('base.blend'))
