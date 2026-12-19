extends SceneTree
func _initialize():call_deferred("run")
func run():
 var scene=load("res://studio.tscn").instantiate()
 root.add_child(scene)
 var panel=scene.panel
 var state=scene.state.duplicate()
 for cycle in 2:
  var before=scene.pivot.position
  var zoom=scene.target
  panel.enter_home()
  var home=panel.apartment
  assert(home.cam.current and home.visible and not panel.root.visible)
  for slot in ["Floor","Walls","Window","Bed","Desk","Storage","Kitchen","Bath","Rug","Entry","Wear"]:
   assert(home.room.get_node(slot) is MeshInstance3D)
  for i in 5:
   home.focus_zone(i,true)
   assert(home.cam.transform.is_finite())
  home.focus_zone(0,true)
  assert(home.zone_at(home.cam.unproject_position(Vector3(-2.52,.66,-.86)))==1)
  assert(home.zone_at(home.cam.unproject_position(Vector3(-.21,.94,-1.74)))==2)
  home.toggle_time()
  scene.animate(.033)
  home.exit_room()
  assert(scene.camera.current and not home.visible and panel.root.visible)
  assert(scene.pivot.position==before and scene.target==zoom)
  assert(scene.state==state)
 print("PASS 11 slots, 5 cameras, 2 light settings, editor restored")
 quit()
