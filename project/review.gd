extends SceneTree
func _initialize():call_deferred("start")
func start():
 var scene=load("res://studio.tscn").instantiate()
 root.add_child(scene)
 scene.shot="test"
 scene.set_process(false)
 await process_frame
 for view in ["start","rear","street","side","jeans","boots","large","small","denim","hide"]:
  if view=="rear":scene.panel.campus()
  if view=="street":scene.angle=-.12
  if view=="side":scene.angle=1.38
  if view=="rear":scene.angle=3.10
  if view=="jeans":
   scene.angle=-.2
   scene.panel.navigate(1,true)
   scene.panel.choose("vest",1)
  if view=="boots":
   scene.panel.navigate(2,true)
   scene.aim=.22
   scene.target=.48
   scene.angle=-.61
  if view in ["large","small"]:
   scene.panel.campus()
   scene.target=1.86
   scene.aim=.87
   scene.angle=3.55 if view=="large" else 1.5
   for k in ["weight","muscle","shoulder","waist","hip","arms","legs","chest"]:scene.state[k]=100 if view=="large" else 0
  if view in ["denim","hide"]:
   for k in ["weight","muscle","shoulder","waist","hip","arms","legs","chest"]:scene.state[k]=50
   scene.angle=-.2
   scene.panel.street()
   if view=="hide":scene.panel.choose("rider",true)
  scene.spin=scene.angle
  scene.apply()
  scene.animate(1.)
  await RenderingServer.frame_post_draw
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_jpg("/workspace/collection/"+view+".jpg",.95)
 quit()
