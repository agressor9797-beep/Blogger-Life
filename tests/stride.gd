extends SceneTree
func _initialize():call_deferred("run")

# Measure the animated skeleton, not just the desired IK targets.
func run():
 var scene=load("res://studio.tscn").instantiate()
 root.add_child(scene)
 scene.set_process(false)
 scene.panel.campus()
 scene.panel.enter_home()
 var rig=scene.rig
 var home=scene.panel.apartment
 var walk=scene.living.walk
 home.go(3)
 var peaks={}
 var timing={}
 var low=0.
 var high=0.
 var samples=0
 for frame in 360:
  scene.animate(1./60.)
  if not walk.active:break
  if walk.duration==0.:continue
  var i=posmod(walk.step+walk.support,2)
  var s=".L" if i==0 else ".R"
  var hip=rig.get_bone_global_pose(rig.find_bone("Thigh"+s)).origin
  var knee=rig.get_bone_global_pose(rig.find_bone("Shin"+s)).origin
  var ankle=rig.get_bone_global_pose(rig.find_bone("Foot"+s)).origin
  assert(ankle.is_finite() and knee.is_finite())
  var angle=rad_to_deg((knee-hip).angle_to(ankle-knee))
  if angle>peaks.get(walk.step,0.):
   peaks[walk.step]=angle
   timing[walk.step]=walk.elapsed/walk.duration
  high=maxf(high,walk.pitch[i])
  low=minf(low,walk.pitch[i])
  samples+=1
 assert(not walk.active and walk.node==3 and samples>100)
 var full=0
 for step in peaks:
  assert(peaks[step]<80.)
  if peaks[step]>57.:
   full+=1
   assert(timing[step]>.22 and timing[step]<.51)
 assert(full>=3 and high>.45 and low<-.12)
 print("PASS stride, full steps ",full,", peak flexion ",peaks.values().max(),", heel and toe pitch ",rad_to_deg(high)," ",rad_to_deg(low))
 quit()
