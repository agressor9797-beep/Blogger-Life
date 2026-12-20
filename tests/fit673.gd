extends SceneTree
func _initialize():call_deferred("start")
func start():
 if FileAccess.file_exists("user://one-look.json"):quit(2);return
 var scene=load("res://studio.tscn").instantiate()
 root.add_child(scene)
 scene.shot="test"
 scene.set_process(false)
 await process_frame
 for mode in ["Campus","Street","Jacket"]:
  if mode=="Campus":scene.panel.campus()
  elif mode=="Street":scene.panel.street()
  else:scene.state.merge({"vest":1,"denims":1,"foot":1,"rider":true,"belt":true},true)
  for size in [0,100]:
   for k in ["weight","muscle","shoulder","waist","hip","arms","legs","chest","legLength","torso"]:scene.state[k]=size
   scene.apply()
   for angle in [0,135,225]:
    scene.angle=deg_to_rad(angle)
    scene.spin=scene.angle
    scene.animate(.45)
    await RenderingServer.frame_post_draw
    await RenderingServer.frame_post_draw
    root.get_texture().get_image().save_jpg("user://%s-%d-%03d.jpg"%[mode,size,angle],.97)
 quit()
