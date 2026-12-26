extends SceneTree
func _initialize():run.call_deferred()
func run():
 var w=load("res://studio.tscn").instantiate()
 root.add_child(w)
 w.set_process(false)
 var h=w.hair_motion
 var count=0
 var max_shift=0.
 var max_end=0.
 for style in [0,3]:
  for length in [0,65,100]:
   for pink in [false,true]:
    for rate in [30,60]:
     w.state.hair=style
     w.state.length=length
     w.state.pinkcozy=pink
     w.state.chest=95 if length==100 else 50
     w.state.weight=100 if length==100 else 38
     w.apply()
     h.ready=false
     var peak=0.
     for i in 4*rate:
      h.update(w.rig,PI*.5*smoothstep(.35,.76,float(i)/rate),1./rate)
      for d in h.shifts:
       if not d.is_finite():quit(2);return
       peak=maxf(peak,d.length())
     var residual=0.
     for d in h.shifts:residual=maxf(residual,d.length())
     if peak<.01 or residual>.08:
      print("Unexpected travel ",style," ",length," ",pink," ",rate," ",peak," ",residual)
      quit(3);return
     max_shift=maxf(max_shift,peak)
     max_end=maxf(max_end,residual)
     count+=1
 print("PASS cases=",count," native=",h.core85!=null," peak=",max_shift," end=",max_end)
 w.queue_free()
 await process_frame
 quit()
