extends SceneTree
var w;var r;var g
var cam:=Camera3D.new()
func _initialize():
 launch.call_deferred()
func frames(n):
 for i in n:await process_frame
func launch():
 w=load("res://studio.tscn").instantiate();root.add_child(w);await frames(6)
 g=w.career_game
 g.audio_session.title.play_requested.emit();await frames(8);g.confirm_creation();await frames(6)
 g._select_start_mode("sandbox");g.start_dialog.confirmed.emit();await frames(20);r=g.roam
 g.life.autosave=false
 var d=g.audio_session.director
 for k in ["music","ambient","ui"]:d.set_level(k,0.)
 d.rng.seed=12371
 w.graphics.select_preset(1,false);w.graphics.set_option("scale",1.)
 for layer in w.find_children("*","CanvasLayer",true,false):layer.hide()
 r.add_child(cam);cam.environment=r.cam.environment;cam.fov=56;cam.make_current()
 g.life.real_seconds_per_game_hour=1.e8
 r.yaw=0.;r.set_physics_process(false)
 w.expression.rng.seed=64;w.expression.blink_wait=3.;w.time=0.
 r._clock_minute=-1;r.career_set_clock(1125)
 cam.fov=46
 w.state.length=96
 for style in [0,1]:
  w.state.hair=style;w.apply()
  r.body.position=Vector3(.32,.01,1.04);r.facing=PI;r.drive=Vector3.ZERO;r.body.velocity=Vector3.ZERO
  w.pivot.position=r.body.position;w.angle=PI;w.spin=PI;w.pivot.visible=true
  for i in 45:w.animate(1./60.)
  print("BEGIN ",Engine.get_frames_drawn(), " ",style)
  for i in 135:
   var t=i/30.
   if i<78:
    w.angle=PI+1.32*smoothstep(.15,.55,t)-2.55*smoothstep(.84,1.41,t)+1.23*smoothstep(1.75,2.13,t)
    for j in 2:w.animate(1./60.)
   else:
    r.set_physics_process(true)
    r.hud.stick=Vector2(0,-.8) if i<108 else Vector2.ZERO
   w.pivot.visible=true
   var p:Vector3=r.body.position
   var a=1.05*smoothstep(2.42,3.54,t)
   cam.look_at_from_position(p+Vector3(sin(a)*1.24,1.54,cos(a)*1.24),p+Vector3(0,1.34,0),Vector3.UP)
   cam.reset_physics_interpolation()
   await process_frame
  print("END ",Engine.get_frames_drawn(),r.body.position)
  r.set_physics_process(false)
 w.queue_free();await frames(4);quit()
