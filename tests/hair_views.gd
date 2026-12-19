extends SceneTree
func _initialize():call_deferred("start")
func start():
 if FileAccess.file_exists("user://one-look.json"):quit(2);return
 var scene=load("res://studio.tscn").instantiate()
 root.add_child(scene)
 scene.shot="test"
 scene.set_process(false)
 await process_frame
 scene.panel.campus()
 scene.panel.navigate(2)
 scene.state.ombre=84
 scene.state.tips=7
 for style in [1,4,2,3,0]:
  scene.panel.choose("hair",style)
  for angle in [0,90,160]:
   scene.angle=deg_to_rad(angle)
   scene.spin=scene.angle
   scene.animate(.45)
   await RenderingServer.frame_post_draw
   await RenderingServer.frame_post_draw
   root.get_texture().get_image().save_jpg("user://%d-%03d.jpg"%[style,angle],.97)
 quit()
