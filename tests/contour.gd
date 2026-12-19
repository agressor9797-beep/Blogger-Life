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
 scene.panel.navigate(1,true)
 scene.panel.choose("denims",5)
 for size in [50,0,100]:
  if size!=50:
   for k in ["weight","muscle","shoulder","waist","hip","arms","legs","chest","legLength","torso"]:scene.state[k]=size
   scene.state.trouser=6 if size==100 else 1
   scene.state.vest=1 if size==100 else 2
  scene.apply()
  for angle in [0,90,145,180]:
   scene.angle=deg_to_rad(angle)
   scene.spin=scene.angle
   scene.animate(.45)
   await RenderingServer.frame_post_draw
   await RenderingServer.frame_post_draw
   root.get_texture().get_image().save_jpg("user://%d-%03d.jpg"%[size,angle],.97)
 quit()
