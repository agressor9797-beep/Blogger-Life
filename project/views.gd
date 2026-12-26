extends SceneTree
func _initialize():call_deferred("start")
func start():
 var scene=load("res://studio.tscn").instantiate()
 root.add_child(scene)
 await process_frame
 for view in ["base","open","wide","old"]:
  scene.state.merge({"vest":0 if view=="base" else (2 if view=="old" else 1),"foot":0 if view=="base" else 1,"denims":0 if view=="base" else 1,"rider":view in ["wide","old"],"belt":false},true)
  scene.panel.navigate(1,true)
  if view=="wide":scene.state.shoulder=86
  scene.apply()
  scene.animate(1.)
  await RenderingServer.frame_post_draw
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png("/workspace/fit671/"+view+".png")
 quit()
