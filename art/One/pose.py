import bpy as b, math, mathutils as mu, os
s=b.context.scene;cam=s.camera;rig=next(o for o in s.objects if o.type=='ARMATURE')
exec('def aim'+open('studio.py').read().split('def aim')[1].split('for p,c')[0])
exec('def render'+open('studio.py').read().split('def render')[1])
for k,sign in [('.L',1),('.R',-1)]:
 for name,a in [('UpperArm',51),('LowerArm',13)]:
  p=rig.pose.bones[name+k];q=p.matrix.copy();r=mu.Matrix.Rotation(math.radians(sign*a),4,'Y')@q;r.translation=q.translation;p.matrix=r;b.context.view_layer.update()
s.cycles.samples=6;s.view_settings.look='AgX - Medium High Contrast'
render('fit',0,.87,1.88,540,800)
