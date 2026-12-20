extends SceneTree
func _initialize():call_deferred("run")
func run():
 var scene=load("res://studio.tscn").instantiate()
 root.add_child(scene)
 scene.set_process(false)
 var rig=scene.rig
 var worst=0.
 var previous=Vector3.ZERO
 for size in [0,50,100]:
  scene.state.legLength=size
  scene.state.torso=size
  scene.state.denims=4 if size==100 else 0
  scene.apply()
  scene.time=0.
  for frame in 1080:
   scene.animate(1./30.)
   for side in [".R",".L"]:
    var foot=rig.find_bone("Foot"+side)
    var pose=rig.get_bone_global_pose(foot)
    var rest=rig.get_bone_global_rest(foot)
    worst=maxf(worst,pose.origin.distance_to(rest.origin))
    assert(pose.basis.is_equal_approx(rest.basis))
   var hand=rig.get_bone_global_pose(rig.find_bone("Hand.R")).origin
   if frame>0:assert(hand.distance_to(previous)<.042)
   previous=hand
   if frame==595:
    assert(scene.living.device.visible and scene.expression.weights.x>.25)
    assert(hand.distance_to(scene.living.device.position)<.11)
   if size==50 and frame in [0,210,510,520,530,540,595]:
    print(frame," ",hand," ",rig.get_bone_global_pose(rig.find_bone("Hand.L")).origin," ",scene.living.device.position)
  assert(not scene.living.device.visible)
 assert(worst<.00025)
 print("PASS 3240 frames, maximum ankle error in metres ",worst)
 quit()
