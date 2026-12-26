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
 var failures=0
 var runs=0
 for look in [4,3,0]:
  var key={4:"Haze",3:"Cloud",0:"PinkCozyHoodie"}[look]
  for hz in [30,60,120]:
   for shape in [0,50,100]:
    w.state.merge({"vest":look,"denims":4,"foot":4,"rider":false,"belt":false,"trouser":0,"hair":0,"batch_top":"","pinkcozy":look==0,"kittydreams":false,"weight":shape,"hip":shape,"arms":shape,"chest":shape},true)
    w.apply()
    w.time=0.;w.spin=0.;w.angle=0.;w.pivot.position=Vector3.ZERO
    var m=w.knit84
    m.current=""
    var peak=Vector3.ZERO;var twist=0.
    for i in 3*hz:
     var t=float(i)/hz
     w.angle=1.36*smoothstep(.04,.37,t)-2.68*smoothstep(.48,.97,t)+1.32*smoothstep(1.11,1.48,t)
     w.animate(1./hz)
     if m.current!=key or m.mats[key].is_empty():failures+=1
     for a in m.local:
      if not a.is_finite() or a.length()>.0401:failures+=1
     peak=peak.max(Vector3(m.local[2].length(),m.local[1].length(),m.local[4].length()))
     twist=maxf(twist,absf(m.twist))
    w.pivot.position.x+=4.;m.step(w,1./hz)
    if m.twist!=0. or m.local[2]!=Vector3.ZERO:failures+=1
    w.state.pinkcozy=false;w.state.vest=2;w.apply();w.animate(1./hz)
    if m.current!="":failures+=1
    print("CASE ",key," ",hz," ",shape," ",peak*1000," ",rad_to_deg(twist))
    runs+=1
 print("RESULT ",runs," failures ",failures)
 w.queue_free();await frames(6);quit(int(failures>0))
