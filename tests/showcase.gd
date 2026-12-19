extends SceneTree

# Use a clean XDG_DATA_HOME when capturing. Disable automatic saving.
func _initialize():
 run.call_deferred()

func run():
 var output=OS.get_environment("ATELIER_FRAMES")
 if not output.is_absolute_path() or not DirAccess.dir_exists_absolute(output):
  quit(2)
  return
 var app=load("res://studio.tscn").instantiate()
 root.add_child(app)
 app.shot="showcase"
 var ui=app.panel
 app.expression.automatic=false
 app.expression.rng.seed=64
 app.expression.blink_wait=1.65
 ui.navigate(1)
 app.animate(.8)
 var slider
 for frame in 144:
  match frame:
   0:slider=ui.pane.find_children("*","HSlider",false,false)[0]
   9:slider.drag_started.emit()
   32:slider.drag_ended.emit(true)
   36:ui.preset("Мягкий")
   42:app.expression.mood=1
   57:ui.show_morphs(1)
   60:ui.preset("Утончённый")
   72:app.expression.mood=0
   75:ui.navigate(3)
   90:ui.preset("Спортивный")
   104:ui.show_morphs(1)
   111:ui.preview(true)
   124:ui.preview(false)
  if frame>=9 and frame<32:
   slider.value=45+38*sin((frame-9)*TAU/23.)
  app.angle=.28*sin(frame*.058)
  app.animate(1./18.)
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png(output.path_join("%03d.png"%frame))
 quit()
