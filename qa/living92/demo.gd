extends SceneTree

func _initialize():run.call_deferred()

func run():
 var w=load("res://studio.tscn").instantiate()
 root.add_child(w)
 w.set_process(false)
 w.expression.rng.seed=64
 w.expression.blink_wait=2.25
 w.pivot.visible=true
 for layer in w.find_children("*","CanvasLayer",true,false):layer.hide()
 w.camera.make_current()
 w.state.hue=2
 w.state.vest=1
 w.state.denims=1
 w.apply()
 var out=OS.get_environment("OUT")
 w.time=0.
 w.angle=0.
 w.spin=0.
 w.target=.52
 for i in 12:w.animate(1./24.)
 for i in 264:
  var portrait=i<144
  if i==144:
   w.target=1.91
   w.time=2.1
  w.animate(1./24.)
  w.camera.position=Vector3(.0,1.48 if portrait else .87,6.)
  w.camera.size=.56 if portrait else 1.94
  w.camera.rotation=Vector3.ZERO
  if i==17 or i==84:
   var p=root.get_visible_rect().size*Vector2(.86 if i!=84 else .13,.26 if i!=84 else .58)
   w.attend_at(p)
   print("tap ",i," ",w.expression.touch_target)
  if i%24==0:print("frame ",i," ",w.expression.gaze," ",w.expression.weights," ",w.living.shift)
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_jpg(out+"/%03d.jpg"%i,.96)
 w.queue_free()
 await process_frame
 quit()
