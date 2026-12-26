extends SceneTree
func _initialize():run.call_deferred()
func ticks(n):
 for i in n:await process_frame
func run():
 var w=load("res://studio.tscn").instantiate()
 root.add_child(w)
 var g=w.career_game
 if g.is_created():quit(3);return
 g.life.create_profile63("career",w.state,{"owned":g.FREE.duplicate(),"wear":w.panel.lookbook.snapshot()})
 g.open_world()
 var r=g.roam
 w.graphics.select_preset(3,false)
 g.life.autosave=false
 g.life.real_seconds_per_game_hour=1e8
 await ticks(5)
 for layer in w.find_children("*","CanvasLayer",true,false):layer.hide()
 r.cam.make_current()
 r.set_physics_process(false)
 w.expression.rng.seed=137
 w.expression.blink_wait=3.
 w.time=0.
 r.body.position=Vector3(.26,0,.73)
 w.pivot.position=r.body.position
 w.pivot.visible=true
 var room=r.room
 print("ULTRA ",root.scaling_3d_scale," ",root.msaa_3d," shaders ",room._lighting87.materials.size()," masks ",room._receivers87.rejected_pairs)
 var views=[
 [Vector3(.55,1.63,2.26),Vector3(-.05,.78,-1.42)],
 [Vector3(-.81,1.36,.55),Vector3(.45,.02,-1.27)],
 [Vector3(1.2,1.62,.1),Vector3(1.41,.96,-2.)],
 [Vector3(3.4,1.54,2.95),Vector3(2.06,.31,1.68)],
 [Vector3(-2.33,1.64,-.33),Vector3(-3.1,.4,1.61)]]
 # Entry camera and player location from the native diagnostic.
 views.append([Vector3(.38,1.468466,3.241261),Vector3(.38,1.468466,3.241261)+Vector3(0,-sin(.16),-cos(.16))])
 for minute in [1125,780,1350,1126]:
  var aa=0 if minute!=1126 else 2
  w.graphics.set_option("aa",aa)
  print("AA ",root.msaa_3d," scale ",root.scaling_3d_scale)
  r._clock_minute=-1
  r.career_set_clock(1125 if minute==1126 else minute)
  for j in views.size():
   r.body.position=Vector3(.38,0,2.34) if j==5 else Vector3(.26,0,.73)
   w.pivot.position=r.body.position
   room.set_actor_position(r.body.position)
   r.cam.look_at_from_position(views[j][0],views[j][1],Vector3.UP)
   r.cam.reset_physics_interpolation()
   await ticks(2)
   await RenderingServer.frame_post_draw
   var im=root.get_texture().get_image()
   var key="%d-%d"%[minute,j]
   print("FRAME ",key," ",im.get_size()," ",root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)," ",root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME))
   im.save_png(OS.get_environment("OUT")+"/"+key+".png")
 w.queue_free();await ticks(3);quit()
