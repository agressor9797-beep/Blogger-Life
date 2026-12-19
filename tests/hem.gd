extends SceneTree
func _initialize():
 var samples=[]
 for fps in [15,30,60,120]:
  var hem=preload("res://hem_motion.gd").new()
  var dt=1./fps
  hem.step(dt,0.,0.,true)
  for i in fps:
   var delta=hem.step(dt,(i+1)*dt*3.,.5,true)
   assert(delta.is_finite() and abs(delta.x)<=.13 and delta.z<=.016)
  assert(hem.offset.x<-.05 and hem.offset.z>.003)
  samples.append(hem.offset)
  for i in fps*2:hem.step(dt,3.,0.,true)
  assert(hem.offset.length()<.0001)
  assert(hem.step(dt,5.,1.,false)==Vector3.ZERO)
  assert(hem.step(dt,10.,1.,true)==Vector3.ZERO)
  assert(hem.step(.5,11.,1.,true)==Vector3.ZERO)
 for sample in samples:assert(sample.distance_to(samples[0])<.001)
 print("PASS hem response, damping, hidden state and reset at 15/30/60/120 fps")
 quit()
