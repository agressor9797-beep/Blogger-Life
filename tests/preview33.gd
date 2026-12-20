extends SceneTree
func _initialize():call_deferred("run")
func run():
 var scene=load("res://studio.tscn").instantiate()
 root.add_child(scene)
 scene.set_process(false)
 var panel=scene.panel
 panel.campus()
 panel.choose("rider",true)
 assert(scene.state.rider and scene.state.vest==1)
 panel.pick_layer(true)
 panel.choose("leather",3)
 panel.choose("vest",4)
 assert(not scene.state.rider and scene.state.leather==3)
 panel.clear_top()
 panel.step_history(false)
 assert(scene.state.vest==4)
 var old=scene.state.duplicate()
 for cycle in 2:
  panel.enter_home()
  var h=panel.apartment
  assert(h.zone==5)
  h.zoom_by(.8)
  assert(h.cam.size<2.2)
  h.toggle_time()
  h.toggle_view()
  assert(h.zone==0)
  for n in [2,3,4,1,0]:
   h.pins[n].pressed.emit()
   for frame in 500:
    scene.animate(.033)
    h._process(.033)
    if not h.walk.active:break
   assert(not h.walk.active and h.walk.node==n and h.zone==(5 if n==0 else n))
  h.exit_room()
  assert(scene.state==old and panel.root.visible)
 print("PASS 33, editor, wardrobe, routing and lights")
 quit()
