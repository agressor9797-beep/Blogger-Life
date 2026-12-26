extends SceneTree
func _initialize():
 run.call_deferred()
func run():
 var rig=Skeleton3D.new()
 root.add_child(rig)
 rig.add_bone("Head");rig.add_bone("Chest")
 var hair=load("res://hair_motion.gd").new()
 hair.install(rig,ShaderMaterial.new())
 var errors=0
 var count=0
 for hz in [30,60,120]:
  for style in 5:
   for length in [0,65,96,100]:
    for hood in [false,true]:
     rig.position=Vector3.ZERO
     hair.configure({"hair":style,"length":length,"face":45,"volume":40,"density":48,"weight":38,"chest":50,"shoulder":44,"arms":50,"waist":38,"vest":0},hood)
     hair.ready=false
     var peak=0.;var separation=0.;var residual=0.;var rebound=0.;var baseline=0.
     var outer_tail=0.
     for i in range(5*hz):
      var t=float(i)/hz
      var a=1.32*smoothstep(.15,.55,t)-2.55*smoothstep(.84,1.41,t)+1.23*smoothstep(1.75,2.13,t)
      hair.update(rig,a,1./hz)
      for k in hair.shifts.size():
       if not hair.shifts[k].is_finite() or (k%6==0 and hair.shifts[k]!=Vector3.ZERO):errors+=1
      peak=maxf(peak,absf(hair.shifts[23].x))
      if style in [0,1,3] and hair.shifts.size()>66:
       if t>4.5:outer_tail=maxf(outer_tail,hair.points[89].distance_to(hair.previous[89]))
       separation=maxf(separation,hair.shifts[23].distance_to(hair.shifts[89]))
      if t>2.3 and t<2.9:rebound=maxf(rebound,absf(hair.shifts[23].x))
      if t>4.5:residual=maxf(residual,hair.points[23].distance_to(hair.previous[23]))
     rig.position.x=5.
     hair.update(rig,0.,1./hz)
     # Compare the teleport with fresh attachment in the same pose.
     var after=hair.shifts.duplicate()
     hair.ready=false
     hair.update(rig,0.,1./hz)
     for k in after.size():
      if after[k].distance_to(hair.shifts[k])>.00001:errors+=1
     if length==96 and not hood:print("STAT ",hz," ",style," ",peak*1000," ",separation*1000," ",rebound*1000," ",residual*1000," ",outer_tail*1000)
     count+=1
 print("TOTAL ",count," errors ",errors)
 rig.free();quit(1 if errors else 0)
