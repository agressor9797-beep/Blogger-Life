exec(open('studio.py').read())
b.ops.import_scene.gltf(filepath=os.path.abspath('One-Android.glb'))
obs=list(b.context.selected_objects)
b.ops.object.armature_add(enter_editmode=True);rig=b.context.object;rig.name='One | Fit';rig.show_in_front=True
bones=rig.data.edit_bones;bones.remove(bones[0])
def bone(n,h,t,p=None):
 q=bones.new(n);q.head=h;q.tail=t
 if p:q.parent=bones[p]
bone('Hips',(0,0,.91),(0,0,1.04))
for name,z,t,p in [('Spine',1.04,1.19,'Hips'),('Chest',1.19,1.36,'Spine'),('Neck',1.36,1.45,'Chest'),('Head',1.45,1.69,'Neck')]:bone(name,(0,0,z),(0,0,t),p)
for sign,k in [(1,'.L'),(-1,'.R')]:
 for n,x,e,p in [('Shoulder',.032,.176,'Chest'),('UpperArm',.176,.397,'Shoulder'+k),('LowerArm',.397,.588,'UpperArm'+k),('Hand',.588,.72,'LowerArm'+k)]:
  bone(n+k,(sign*x,0,1.33),(sign*e,0,1.33),p)
 x=sign*.092
 bone('Thigh'+k,(x,0,.935),(x,-.017,.505),'Hips')
 bone('Shin'+k,(x,-.017,.505),(x,0,.115),'Thigh'+k)
 bone('Foot'+k,(x,0,.115),(x,-.115,.042),'Shin'+k)
b.ops.object.mode_set(mode='OBJECT');rig.data.display_type='STICK'
def ramp(x,a,d):
 t=max(0,min(1,(x-a)/(d-a)));return t*t*(3-2*t)
def weights(obj,x,y,z):
 k='.L' if x>0 else '.R';a=abs(x)
 if obj=='hair':return {'Head':1}
 if obj=='sneakers':return {'Foot'+k:1}
 if z<1.035:
  t=ramp(z,.79,.99);j=ramp(z,.447,.56);f=ramp(z,.087,.162)
  return {'Hips':t,'Thigh'+k:(1-t)*j,'Shin'+k:f*(1-j),'Foot'+k:1-f}
 if z<1.21:
  u=ramp(z,1.035,1.12);v=ramp(z,1.12,1.21)
  return {'Hips':1-u,'Spine':u-v,'Chest':v}
 w=ramp(a,.115,.208)*ramp(z,1.21,1.29)
 r=ramp(a,.142,.222);e=ramp(a,.34,.45);h=ramp(a,.56,.615)
 n=ramp(z,1.375,1.426);l=ramp(z,1.426,1.459)
 return {'Chest':(1-w)*(1-n),'Neck':(1-w)*(n-l),'Head':(1-w)*l,'Shoulder'+k:w*(1-r),'UpperArm'+k:w*(r-e),'LowerArm'+k:w*(e-h),'Hand'+k:w*h}
for o in obs:
 for v in o.data.vertices:
  w=weights(o.name,*(o.matrix_world@v.co))
  assert abs(sum(w.values())-1)<.00001 and min(w.values())>=0
  for n,a in w.items():
   if a>0:(o.vertex_groups.get(n) or o.vertex_groups.new(name=n)).add([v.index],a,'REPLACE')
 o.parent=rig;o.modifiers.new('Fit','ARMATURE').object=rig
print('BONES',len(rig.data.bones),flush=True)
aim(cam,(0,-4,.87),(0,0,.87));cam.data.ortho_scale=1.88;s.render.resolution_x=800;s.render.resolution_y=900
b.ops.wm.save_as_mainfile(filepath=os.path.abspath('One-Fit.blend'),compress=True)
