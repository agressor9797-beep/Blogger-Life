# Reconstruct a continuous, neutral fitting form under the outfit.
exec(open('common.py').read())
exec(open('refine.py').read())
for v in m.vertices:
 x,t,d=loc(v.co);a=abs(x)
 if t<340 and a<74 and d< -42:
  d=max(d,float(np.interp(t,[35,90,120,143,170,235,310,340],[-12,-50,-44,-28,-30,-41,-26,-24])))
 if t<185:
  w=float(np.interp(t,[24,50,94,119,135,150,159,168,173,184],[10,34,40,32,21,17,19,33,61,89]))
  if a>w:x*=w/a
  if t>110 and t<167 and a>20:d=min(d,float(np.interp(t,[110,128,144,167],[31,22,6,6])))
 if 175<t<325 and d>0 and a<65:
  d-=min(3,(t-175)*.15,(325-t)*.15)
 if 325<t<536 and a<97:
  if d>0:
   d=min(d,float(np.interp(t,[325,343,376,410,460,490,535],[48,42,36,32,26,23,29])))
   if t>450 and a<24:d=min(d,max(0,a*1.1))
  if 360<t<488:
   x*=1-.063*sin(pi*(t-360)/128)
   d*=1-.085*sin(pi*(t-360)/128)
  if t>459 and a<14:
   x=copysign(max(a,min(12,(t-459)*.24)),x)
 v.co=P(x,t,d)
m.update()
def apply(typ,**params):
 mod=o.modifiers.new(typ,typ)
 for k,v in params.items():setattr(mod,k,v)
 b.ops.object.modifier_apply(modifier=mod.name)
apply('SMOOTH',factor=.85,iterations=6)
m.remesh_voxel_size=.005
b.ops.object.voxel_remesh()
m=o.data
bm=bmesh.new();bm.from_mesh(m)
seen=set();parts=[]
for v in bm.verts:
 if v in seen:continue
 seen.add(v);part=[v]
 for u in part:
  for e in u.link_edges:
   q=e.other_vert(u)
   if q not in seen:part.append(q);seen.add(q)
 parts.append(part)
parts.sort(key=len,reverse=True)
for li in parts[1:]:bmesh.ops.delete(bm,geom=li,context='VERTS')
bm.to_mesh(m);bm.free()
apply('SMOOTH',factor=.83,iterations=9)
print('voxel',len(m.polygons),flush=True)
b.ops.wm.save_as_mainfile(filepath=os.path.abspath('Form.blend'),compress=True)
exec(open('fitview.py').read().split("exec(open('common.py').read())")[1])
