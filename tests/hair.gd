extends SceneTree

func _initialize():
 run.call_deferred()

func run():
 var app=load("res://studio.tscn").instantiate()
 root.add_child(app)
 app.set_process(false)
 var hair=app.hair_motion
 var start=app.state.duplicate()
 var worst=0.
 var impact=0
 var lag=0.
 var samples=[]
 for length in [0,65,100]:
  app.state.length=length
  app.state.volume=length
  app.state.density=length
  app.state.chest=length
  app.state.shoulder=length
  app.apply()
  for fps in [30,60]:
   app.angle=0.
   app.spin=0.
   app.time=0.
   app.expression.automatic=false
   app.expression.mood=0
   app.expression.weights=Vector4.ZERO
   app.expression.destination=Vector2.ZERO
   app.expression.look_wait=20.
   app.animate(.5)
   for step in fps*4:
    var t=float(step)/fps
    app.angle=1.6*sin(t*PI) if t<2. else 0.
    app.animate(1./fps)
    impact+=hair.contacts
    for lane in hair.LANES:
     var first=lane*hair.ROWS
     assert(hair.shifts[first]==Vector3.ZERO)
     for row in range(1,hair.ROWS):
      var i=first+row
      assert(hair.points[i].is_finite() and hair.shifts[i].is_finite())
      worst=max(worst,hair.shifts[i].length())
      var p=hair.last_chest.affine_inverse()*(hair.last_head*(hair.rest[i]+hair.shifts[i]))
      if abs(p.x)<hair.fit.z-.015 and p.y>=1.09 and p.y<=1.39:
       assert(p.distance_to(hair.resolve(p,lane>=hair.FRONT))<.0001)
     lag=max(lag,abs(hair.shifts[first+5].x))
    if step==fps-1:
     samples.append(hair.shifts[23])
   assert(hair.shifts[23].length()<.07)
  assert(samples[-1].distance_to(samples[-2])<.025)
 print("peak offset ",worst," lateral ",lag," contacts ",impact)
 assert(worst<.14 and lag>.01 and impact>0)
 app.state.merge(start,true)
 app.apply()
 app.queue_free()
 await process_frame
 print("HAIR PASS")
 quit()
