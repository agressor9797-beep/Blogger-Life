extends SceneTree
func _initialize():call_deferred("run")
func run():
 var scene=load("res://studio.tscn").instantiate()
 root.add_child(scene)
 scene.panel.campus()
 scene.panel.enter_home()
 var home=scene.panel.apartment
 for i in 6:
  home.focus_zone(i%5,true)
  if i==5:home.toggle_time()
  await RenderingServer.frame_post_draw
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png("/tmp/home%d.png"%i)
 quit()
