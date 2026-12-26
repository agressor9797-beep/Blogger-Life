extends SceneTree
func _initialize():
 run.call_deferred()
func run():
 var rig=Skeleton3D.new()
 root.add_child(rig)
 rig.add_bone("Head");rig.add_bone("Chest")
 var hair=[load(OS.get_cmdline_user_args()[0]).new(),load("res://hair_motion.gd").new()]
 for h in hair:h.install(rig,ShaderMaterial.new())
 var errors=0
 var max_delta=0.
 var timings=[[],[]]
 var n=0
 for hz in [30,60,120]:
  for style in 5:
   for vest in range(5):
    for h in hair:
     h.configure({"hair":style,"length":25*vest,"face":45,"volume":40,"density":48,"weight":25*vest,"chest":50,"shoulder":44,"arms":50,"waist":38,"vest":vest},vest==0)
    for i in 150:
     var angle=sin(i*.042)*1.6
     rig.position=Vector3(sin(i*.065)*.24,0.,0.)
     for j in 2:
      var k=(i+j)%2
      var t=Time.get_ticks_usec()
      hair[k].update(rig,angle,1./hz)
      var us=Time.get_ticks_usec()-t
      if i>15:timings[k].append(us)
     if hair[0].shifts!=hair[1].shifts:
      errors+=1
      for k in hair[0].shifts.size():max_delta=maxf(max_delta,hair[0].shifts[k].distance_to(hair[1].shifts[k]))
     n+=1
 print("PAIRS ",n," differing frames ",errors," max delta ",max_delta)
 for arr in timings:
  arr.sort()
  print("us p50 ",arr[arr.size()/2]," p95 ",arr[int(.95*arr.size())])
 rig.free()
 print("backend ",hair[1].core85)
 quit(int(max_delta>0.0001 or hair[1].core85==null))
