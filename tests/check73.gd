extends SceneTree
func _initialize():
 run.call_deferred()
func run():
 var rig=Skeleton3D.new()
 root.add_child(rig)
 rig.add_bone("Head");rig.add_bone("Chest")
 var hair=load("res://hair_motion.gd").new()
 hair.install(rig,ShaderMaterial.new())
 for hz in [30,60,120]:
  for style in 5:
   hair.configure({"hair":style,"length":65,"face":45,"volume":40,"density":48,"weight":38,"chest":50,"shoulder":44,"arms":50,"waist":38,"vest":0})
   var peak=0.
   var residual=0.
   for i in range(5*hz):
    var t=float(i)/hz
    rig.position.x=smoothstep(.5,1.65,t)+(6. if t>=4.5 else 0.)
    hair.update(rig,.95*smoothstep(1.7,2.1,t),1./hz)
    for k in 66:
     assert(hair.shifts[k].is_finite())
     if k%6==0:assert(hair.shifts[k]==Vector3.ZERO)
    if t<1.7:peak=maxf(peak,absf(hair.shifts[23].x))
    if t>4. and t<4.5:residual=maxf(residual,hair.points[23].distance_to(hair.previous[23]))
   print(hz," ",style," peak_x_mm=",peak*1000," settled_step_mm=",residual*1000)
 rig.free()
 quit()
