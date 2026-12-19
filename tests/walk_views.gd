extends SceneTree
func _initialize():call_deferred("run")
func run():
 var scene=load("res://studio.tscn").instantiate()
 root.add_child(scene)
 scene.set_process(false)
 scene.panel.campus()
 scene.panel.enter_home()
 var home=scene.panel.apartment
 home.set_process(false)
 home.go(3)
 for frame in 114:
  for step in 2:scene.animate(1./32.)
  home._process(1./16.)
  if home.movement and home.movement.is_valid():
   home.movement.pause()
   home.movement.custom_step(1./16.)
  if frame<int(OS.get_environment("WALK_START")):continue
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_jpg("/tmp/stride%03d.jpg"%frame,.94)
 quit()
