extends SceneTree
# Floor footprints in the starter layout. Check a 27 cm radius around
# the root independently from the waypoint network.
const FURNITURE=[
 Rect2(-3.14,-1.92,1.26,2.20),Rect2(-.51,-1.28,.49,.51),
 Rect2(-1.,-2.2,1.60,.77),Rect2(.71,-2.2,2.58,.89),
 Rect2(1.37,-.08,1.93,.17),Rect2(1.37,0,.1,.81),
 Rect2(1.37,1.738,.1,.45),Rect2(1.61,.09,.71,.52),
 Rect2(2.48,.19,.82,1.71),Rect2(1.75,1.536,.45,.63)]
func _initialize():call_deferred("run")
func run():
 var scene=load("res://studio.tscn").instantiate()
 root.add_child(scene)
 scene.set_process(false)
 var panel=scene.panel
 var walk=scene.living.walk
 var frames=0
 var worst=0.
 for size in [0,50,100]:
  scene.state.height=size
  scene.state.legLength=size
  scene.state.foot=0 if size==0 else 4
  scene.apply()
  var original=scene.pivot.position
  panel.enter_home()
  var home=panel.apartment
  for index in [1,2,4,3,0,4,1,3,2,0]:
   home.go(index)
   var last=scene.pivot.position
   var prev=[]
   for i in 600:
    scene.animate(1./30.)
    frames+=1
    assert(last.distance_to(scene.pivot.position)<.045)
    last=scene.pivot.position
    var root_xz=Vector2(last.x,last.z)
    for obstacle in FURNITURE:
     assert(root_xz.distance_to(root_xz.clamp(obstacle.position,obstacle.end))>.27)
    var now=[]
    for side in [".L",".R"]:
     var ankle=scene.rig.find_bone("Foot"+side)
     var foot=scene.rig.global_transform*scene.rig.get_bone_global_pose(ankle)
     assert(foot.is_finite())
     now.append(foot.origin)
    if prev.size():
     worst=maxf(worst,minf(prev[0].distance_to(now[0]),prev[1].distance_to(now[1])))
    prev=now
    if not walk.active:break
   assert(not walk.active and walk.node==index)
   assert(Vector2(last.x,last.z).distance_to(walk.POINTS[index])<.001)
  home.go(4)
  for i in 45:scene.animate(.033)
  home.go(2)
  for i in 420:
   if not walk.active:break
   scene.animate(.033)
  assert(walk.node==2 and not walk.active)
  home.go(3)
  for i in 36:scene.animate(.033)
  home.exit_room()
  assert(not walk.active and scene.pivot.position==original)
 print("Walk frames ",frames," max planted ankle motion ",worst)
 assert(worst<.001)
 print("PASS walk")
 quit()
