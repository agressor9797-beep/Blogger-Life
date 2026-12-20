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
  assert(scene.styles.current==style)
  var hair=scene.parts.hair
  var arrays=hair.mesh.surface_get_arrays(0)
  assert(hair.mesh.get_surface_count()==1 and hair.get_surface_override_material(0)==motion.material)
  assert(arrays[Mesh.ARRAY_TEX_UV2]!=null and arrays[Mesh.ARRAY_TANGENT]!=null)
  var groups={}
  for tag in arrays[Mesh.ARRAY_TEX_UV2]:groups[int(tag.x)]=true
  assert(groups.has(0) and groups.has(1))
  assert(groups.has(2)==(style in [0,2,3]))
  assert(groups.has(3)==(style==1) and groups.has(4)==(style==4))
  assert(arrays[Mesh.ARRAY_INDEX].size()<=120000)
  print(scene.styles.MODELS[style]," triangles: ",arrays[Mesh.ARRAY_INDEX].size()/3)
  scene.state.chain=true
  scene.state.watch=true
  for outfit in [1,2,3,4]:
   scene.state.vest=outfit
   scene.state.rider=outfit==1
   for size in [0,100]:
    for k in ["length","volume","density","shoulder","weight","chest","face"]:scene.state[k]=size
    scene.apply()
    assert(scene.necklace.visible and scene.bracelet.visible)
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
