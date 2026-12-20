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
 scene.panel.root.hide()
 root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
 root.size=Vector2i(444,720)
 scene.state.quality=1
 scene.apply()
 scene.target=1.84
 scene.spin=-.2
 for i in 84:
  var t=i/20.
  scene.angle=-.2+1.48*smoothstep(.35,1.35,t)-1.96*smoothstep(1.95,3.15,t)
  scene.animate(.05)
  scene.camera.position.x=0.
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_jpg("user://%03d.jpg"%i,.96)
 quit()
