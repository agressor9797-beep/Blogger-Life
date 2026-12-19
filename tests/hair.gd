extends SceneTree
func _initialize():call_deferred("run")
func run():
 var scene=load("res://studio.tscn").instantiate()
 root.add_child(scene)
 scene.set_process(false)
 scene.shot="test"
 var motion=scene.hair_motion
 var frames=0
 var contacts=0
 for style in [0,1,2,3,4,0]:
  scene.panel.choose("hair",style)
  assert(scene.styles.extra.visible==(style in [1,4]))
  assert(scene.parts.hair.mesh.surface_get_arrays(0)[0].size()==scene.styles.source[0].size())
  for outfit in [1,2,3,4]:
   scene.state.vest=outfit
   scene.state.rider=outfit==1
   for size in [0,100]:
    for k in ["length","volume","density","shoulder","weight","chest","face"]:scene.state[k]=size
    scene.apply()
    for frame in 36:
     scene.angle=sin(frame*.24)*1.45
     scene.animate(1./30.)
     frames+=1
     contacts+=motion.contacts
     for i in motion.COUNT:
      assert(motion.shifts[i].is_finite() and motion.shifts[i].length()<.46)
      if i%motion.ROWS==0:assert(motion.shifts[i]==Vector3.ZERO)
 assert(contacts>0)
 print("PASS hair ",frames," frames, ",contacts," guide corrections")
 quit()
