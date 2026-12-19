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
 app.expression.automatic=false
 app.expression.rng.seed=65
 app.expression.blink_wait=1.3
 app.state.length=90
 app.apply()
 app.animate(.6)
 for frame in 192:
  var t=frame/24.
  app.angle=-.21+1.79*smoothstep(.35,1.52,t)+1.55*smoothstep(2.05,3.10,t)
  app.angle+=.80*smoothstep(3.75,4.35,t)-1.12*smoothstep(4.35,4.94,t)
  app.angle+=3.58*smoothstep(5.58,7.22,t)
  app.animate(1./24.)
  app.camera.size=.89
  app.camera.rotation=Vector3.ZERO
  app.camera.position=Vector3(0,1.39,6)
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png(output.path_join("%03d.png"%frame))
 quit()
