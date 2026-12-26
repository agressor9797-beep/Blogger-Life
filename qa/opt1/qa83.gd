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
 w.state.merge({"vest":2,"denims":4,"foot":4,"rider":false,"belt":false,"trouser":0,"hair":1,"batch_top":"","pinkcozy":false,"kittydreams":false},true)
 w.apply()
 var failed=0
 for hz in [30,60,120]:
  for shape in [0,50,100]:
   w.state.merge({"hip":shape,"legs":shape,"weight":shape,"legLength":shape,"denims":4},true)
   w.apply()
   w.hem.active=false
   w.pivot.position=Vector3.ZERO
   w.time=0.;w.spin=0.;w.angle=0.
   var peak=0.;var twist=0.;var uneven=0.;var lift=0.;var residual=0.
   for i in 5*hz:
    var t=float(i)/hz
    w.angle=1.38*smoothstep(.15,.55,t)-2.65*smoothstep(.82,1.4,t)+1.27*smoothstep(1.72,2.1,t)
    w.animate(1./hz)
    if not w.hem.active or w.hem.folds.size()!=24:failed+=1
    for j in 24:
     var v:Vector3=w.hem.folds[j]
     if not v.is_finite():failed+=1
     peak=maxf(peak,v.x);twist=maxf(twist,absf(v.y));lift=maxf(lift,v.z)
     uneven=maxf(uneven,absf(v.x-w.hem.folds[(j+1)%24].x))
     if t>4.5:residual=maxf(residual,absf(v.x))
   print("TEST ",hz," ",shape," radial_mm ",peak*1000," twist_deg ",rad_to_deg(twist)," lift_mm ",lift*1000," adjacent_mm ",uneven*1000," remaining_mm ",residual*1000)
   w.pivot.position.x+=4.
   w.hem.step(w,1./hz)
   for v in w.hem.folds:
    if v!=Vector3.ZERO:failed+=1
   w.state.denims=3;w.apply();w.animate(1./hz)
   if w.hem.active:failed+=1
 print("FAILURES ",failed)
 w.queue_free();await frames(5);quit(int(failed>0))
