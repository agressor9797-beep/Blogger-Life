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
 var e=app.expression
 e.automatic=false
 e.rng.seed=63
 e.blink_wait=.95
 for frame in 300:
  var t=frame/24.
  e.mood=[0,1,2,3,4,0][int(t/2.1)]
  app.angle=.15*sin(t*.62)
  app.animate(1./24.)
  app.camera.rotation=Vector3.ZERO
  app.camera.size=.386
  app.camera.position=Vector3(0,1.583,6)
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png(output.path_join("%03d.png"%frame))
 quit()
