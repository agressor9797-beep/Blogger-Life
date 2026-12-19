extends SceneTree
func _initialize():call_deferred("start")
func start():
 var scene=load("res://studio.tscn").instantiate()
 root.add_child(scene)
 scene.set_process(false)
 scene.shot="test"
 await process_frame
 var base=scene.state.duplicate()
 scene.panel.underwear()
 for i in 180:
  if i==22:scene.panel.campus()
  if i==86:
   scene.panel.navigate(1,true)
   scene.panel.choose("vest",1)
  if i==112:
   scene.panel.navigate(2,true)
  if i==138:
   scene.panel.campus()
   scene.panel.navigate(3)
  if i<22:scene.angle=-.38+.032*i
  elif i<86:scene.angle=.28+TAU*smoothstep(22.,84.,float(i))
  elif i<112:
   scene.target=.92
   scene.aim=.86
   scene.angle=TAU+2.9*smoothstep(86.,110.,float(i))
  elif i<138:
   scene.target=.49
   scene.aim=.22
   scene.angle=TAU+2.9-3.68*smoothstep(112.,135.,float(i))
  else:
   var ratio=sin(TAU*(i-138.)/42.)
   for key in ["weight","hip","waist","muscle","shoulder","chest","legs"]:
    scene.state[key]=clampi(roundi(base[key]+ratio*26),0,100)
   scene.angle=TAU-.75+1.4*smoothstep(138.,180.,float(i))
   scene.apply()
   if i%4==0:scene.panel.refresh()
  scene.animate(1./15.)
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_jpg("/dev/shm/collection/frames/%04d.jpg"%i,.96)
 quit()
