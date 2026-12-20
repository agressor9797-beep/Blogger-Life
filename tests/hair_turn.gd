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
 scene.panel.root.hide()
 root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
 root.size=Vector2i(528,640)
 scene.state.ombre=80
 scene.state.tips=7
 scene.target=.83
 scene.aim=1.392
 for style in [0,1,2,3,4]:
  scene.panel.choose("hair",style)
  scene.angle=-.38
  scene.spin=scene.angle
  scene.animate(.45)
  for i in 32:
   var t=i/31.
   scene.angle=-.38+3.68*smoothstep(.04,.77,t)
   scene.animate(.05)
   scene.camera.position.x=0.
   await RenderingServer.frame_post_draw
   root.get_texture().get_image().save_jpg("user://%03d.jpg"%[style*32+i],.96)
 quit()
