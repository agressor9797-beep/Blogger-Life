extends SceneTree
func _initialize():run.call_deferred()
func stats(label,t):
 t.sort()
 print(label," n=",t.size()," p50=",t[t.size()/2]," p95=",t[int(.95*t.size())]," p99=",t[int(.99*t.size())]," max=",t[-1])
func run():
 var w=load("res://studio.tscn").instantiate()
 root.add_child(w)
 for i in 4:await process_frame
 var g=w.career_game
 g.audio_session.title.play_requested.emit()
 await process_frame
 if g.is_created():quit(2);return
 g.start_mode63="sandbox"
 g.start_warn="QA"
 g._finish_creation()
 var r=g.roam
 if not is_instance_valid(r):quit(3);return
 for i in 8:await physics_frame
 r.set_physics_process(false)
 r.set_process(false)
 g.set_process(false)
 print("engine ",Engine.max_fps," physics ",Engine.physics_ticks_per_second," profile ",w.graphics.values)
 for hz in [30,60]:
  var frames=[]
  var mins=[]
  var normal=[]
  var ticks=60/hz
  for i in range(0,hz*24+60):
   var before=g.life.s.minute
   var t=Time.get_ticks_usec()
   for k in ticks:r._physics_process(1./60)
   if r.has_method("_present_idle"):r._process(1./hz)
   var physics=Time.get_ticks_usec()-t
   g._process(1./hz)
   var game=Time.get_ticks_usec()-t-physics
   if i>=60:
    frames.append(physics)
    if g.life.s.minute!=before:mins.append(game)
    else:normal.append(game)
   if i%90==0:await physics_frame
  stats(str(hz)+" physics",frames)
  if not mins.is_empty():stats("minute",mins)
  stats("normal",normal)
  print("time ",w.time," min ",g.life.s.minute," idle ",r.motion.state_key," pos ",r.body.position)
 var start=r.body.position
 var t0=w.time
 for i in 240:
  r.hud.stick=Vector2(.6,.5) if i>=9 and i<70 else Vector2.ZERO
  r._physics_process(1./60)
  if i%2==1 and r.has_method("_present_idle"):r._process(1./30)
  if i==40:print("walk ",r.motion.state_key," pos ",r.body.position)
 print("rest ",r.motion.state_key," pos ",r.body.position," elapsed ",w.time-t0)
 if r.body.position.distance_to(start)<.05 or abs(w.time-t0-4.)>.001:quit(4);return
 w.queue_free()
 await create_timer(.4).timeout
 quit()
