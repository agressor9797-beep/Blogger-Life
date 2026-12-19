extends SceneTree

func _initialize():
 run.call_deferred()

func run():
 var output=OS.get_environment("ATELIER_FRAMES")
 if not output.is_absolute_path() or not DirAccess.dir_exists_absolute(output):
  quit(2)
  return
 var app=load("res://studio.tscn").instantiate()
 root.add_child(app)
 app.set_process(false)
 app.panel.hide()
 var expression=app.expression
 expression.automatic=false
 expression.look_wait=1000.
 for mood in 6:
  expression.mood=mood if mood<5 else 0
  expression.blink_wait=1000.
  for frame in 100:app.animate(.033)
  for angle in [0,45,90]:
   app.angle=deg_to_rad(angle)
   app.spin=app.angle
   app.hair_motion.ready=false
   for settle in 35:app.animate(.033)
   expression.blink_wait=-.095 if mood==5 else 1000.
   app.animate(.001)
   app.camera.size=.365
   app.camera.rotation=Vector3.ZERO
   app.camera.position=Vector3(0,1.58,6)
   await RenderingServer.frame_post_draw
   await RenderingServer.frame_post_draw
   var key=expression.MOODS[mood] if mood<5 else "blink"
   var result=root.get_texture().get_image().save_png(output.path_join("%s-%d.png"%[key,angle]))
   if result!=OK:
    quit(3)
    return
 quit()
