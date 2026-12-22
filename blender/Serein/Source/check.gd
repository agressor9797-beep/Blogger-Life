extends SceneTree
func _initialize():
 call_deferred("test")
func test():
 var s=load("res://studio.tscn").instantiate()
 root.add_child(s)
 s.panel.root.hide()
 s.set_process(false)
 s.target=.9
 s.aim=1.35
 for id in [0,1,2,3,4,0]:
  s.state.hair=id
  s.apply()
  for i in 12:s.animate(.016)
  var mesh=s.parts.hair.mesh
  print("STYLE ",id," ",s.styles.current," ",mesh.surface_get_array_len(0)," ",mesh.surface_get_array_index_len(0)/3," ",s.styles.material.get_shader_parameter("fibers").resource_path)
 for sweep in [0.,1.5,-1.5,0.]:
  s.angle=sweep
  var peak=0.0
  for frame in 40:
   s.animate(1./60.)
   for pos in s.hair_motion.shifts:
    assert(pos.is_finite())
    peak=max(peak,pos.length())
  print("TURN ",sweep," peak ",peak)
 if DisplayServer.get_name()!="headless":
  for k in range(5):
   s.angle=[0.,.75,1.57,3.14159,-.65][k]
   s.state.hue=[0,5,0,0,1][k]
   s.apply()
   for i in 90:s.animate(.0166667)
   s.camera.position.x=0.
   s.camera.size=.9
   s.camera.position.y=2.14
   await RenderingServer.frame_post_draw
   await RenderingServer.frame_post_draw
   root.get_texture().get_image().save_png("user://game%d.png"%k)
 quit()
