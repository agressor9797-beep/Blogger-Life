exec(open('common.py').read())
# Restrict the posterior silhouette to measured torso, neckline and wrist sections.
def interp(t,points):return float(np.interp(t,*zip(*points)))
for v in m.vertices:
 x,t,d=loc(v.co);a=abs(x)
 if 190<t<340 and d< -21 and a<68:
  w=interp(t,[(190,65),(225,54),(272,44),(314,36),(340,48)])
  x=copysign(min(w,a),x);d=max(d,-39+13*(abs(x)/w)**2)
 if 420<t<483 and 68<a<104:
  x=copysign(min(a,interp(t,[(420,85),(451,84),(483,79)])),x)
 if 150<t<275 and 17<x<59 and d>10:
  d=min(d,interp(t,[(150,4),(170,6),(189,13),(210,32),(231,57),(250,61),(275,62)]))
 if 408<t<504 and a<28:d=min(d,20+a*.29)
 if t>892:
  x=copysign(min(68,max(23,a)),x)
 v.co=P(x,t,d)
m.update()
def smooth(k):
 mod=o.modifiers.new('Relax','SMOOTH');mod.factor=.94;mod.iterations=k;b.ops.object.modifier_apply(modifier=mod.name)
smooth(9)
m.remesh_voxel_size=.0062
b.ops.object.voxel_remesh()
m=o.data;smooth(6)
print('mesh',len(m.polygons),sum(len(f.vertices)==4 for f in m.polygons),flush=True)
o.name='Mira fitting study'
b.ops.wm.save_as_mainfile(filepath=os.path.abspath('Tailor.blend'),compress=True)
exec(open('fitview.py').read().split("exec(open('common.py').read())")[1])
