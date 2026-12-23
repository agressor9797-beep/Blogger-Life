extends SceneTree
func _initialize():
 call_deferred("test")
func test():
 var s=load("res://studio.tscn").instantiate()
 root.add_child(s)
 await process_frame
 s.panel.root.hide()
 s.set_process(false)
 print("BONES ",s.rig.get_bone_count()," parts ",s.parts.size())
 for i in [0,1,2,3,4]:
  s.state.hair=i
  s.state.vest=i%4
  s.state.denims=i%3
  s.state.foot=i%3
  s.state.legs=20+i*15
  s.state.eyeSize=30+i*10
  s.state.waist=35+i*6
  s.state.hip=30+i*10
  s.apply()
  for k in 8:s.animate(.016)
  await process_frame
  s.camera.position.x=0.
  s.camera.position.y=1.65
  s.camera.size=1.92
  await RenderingServer.frame_post_draw
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png("user://fit%d.png"%i)
  print("POSE ",i," ",s.parts.body.mesh.get_surface_count()," ",s.parts.body.mesh.get_blend_shape_count())
 print("DONE")
 quit()
