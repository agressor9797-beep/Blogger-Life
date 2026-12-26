extends SceneTree
func _initialize():call_deferred("start")
func start():
 var scene=load("res://studio.tscn").instantiate()
 root.add_child(scene)
 scene.set_process(false)
 scene.shot="test"
 await process_frame
 scene.panel.campus()
 scene.spin=-.28
 scene.angle=scene.spin
 scene.animate(.64)
 for i in 4:
  scene.animate(.05)
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_jpg("/workspace/collection/cover"+str(i)+".jpg",.97)
 quit()
