extends SceneTree
func _initialize():
 run.call_deferred()
func run():
 var w=load("res://studio.tscn").instantiate()
 root.add_child(w)
 w.set_process(false)
 w.expression.rng.seed=64
 w.time=0.
 var trace=HashingContext.new()
 trace.start(HashingContext.HASH_SHA256)
 for style in [0,2,3]:
  w.state.merge({"vest":4 if style!=0 else 0,"denims":4,"hair":style,"pinkcozy":style==0},true)
  w.apply()
  for mode in ["animate","hair"]:
   var times=PackedInt64Array()
   for i in 840:
    var angle=sin(i*.042)*1.6
    w.angle=angle
    var t=Time.get_ticks_usec()
    if mode=="animate":w.animate(1./60.)
    else:w.hair_motion.update(w.rig,angle,1./60.)
    var elapsed=Time.get_ticks_usec()-t
    if i>=120:times.append(elapsed)
    trace.update(w.hair_motion.shifts.to_byte_array())
   times.sort()
   print("BENCH ",style," ",mode," us median ",times[360]," p95 ",times[684])
 print("TRACE ",trace.finish().hex_encode())
 w.queue_free()
 await process_frame
 quit()
