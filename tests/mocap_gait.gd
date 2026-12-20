extends SceneTree
var failures=[]
func check(value,note):
 if not value:failures.append(note)
func _initialize():call_deferred("run")
func run():
 var app=load("res://studio.tscn").instantiate()
 root.add_child(app)
 app.set_process(false)
 app.panel.campus()
 var w=app.living.walk
 var m=app.mocap
 var straight_samples=0
 var corner_samples=0
 var loaded=false
 var max_y=-INF
 var min_y=INF
 for cfg in [[30,0,12],[60,4,50],[120,1,86]]:
  app.state.legLength=cfg[2]
  app.state.foot=cfg[1]
  app.apply()
  var before=app.state.duplicate()
  var root_before=app.pivot.position
  app.panel.enter_home()
  var apartment=app.panel.apartment
  apartment.set_process(false)
  for goal in [3,4,0]:
   apartment.go(goal)
   for frame in 20*cfg[0]:
    app.animate(1./cfg[0])
    if w.data_pose:
     loaded=true
     if w.route_gain>.78 and abs(w.turn_gain)<.12:straight_samples+=1
     if abs(w.turn_gain)>.5:corner_samples+=1
     var id=app.rig.find_bone("Foot.L")
     var leg=app.rig.get_bone_global_pose(id)
     if not leg.is_finite() or not m.targets[0].is_finite():
      printerr("nonfinite foot pose");quit(1);return
     max_y=maxf(max_y,leg.origin.y)
     min_y=minf(min_y,leg.origin.y)
    if not w.active:break
   check(not w.active and w.node==goal,"missed destination")
   check(Vector2(app.pivot.position.x,app.pivot.position.z).distance_to(w.POINTS[goal])<.001,"route endpoint")
  apartment.go(4)
  for f in cfg[0]:app.animate(1./cfg[0])
  apartment.go(2)
  for f in 16*cfg[0]:
   app.animate(1./cfg[0])
   if not w.active:break
  check(w.node==2,"redirect")
  apartment.exit_room()
  check(app.state==before and app.pivot.position==root_before,"wardrobe/morph or room exit")
 check(loaded and m.ids.size()==19 and m.variants.size()==6,"captured tracks absent")
 check(straight_samples>20 and corner_samples>20,"insufficient gait coverage")
 check(max_y-min_y>.055,"no vertical swing")
 if failures.is_empty():print("PASS Mocap runtime, idle/walk/stop, gain for actual turn clips, route/redirection, three FPS, shoes, leg morphs and outfit. ",straight_samples," straight and ",corner_samples," corner samples.")
 else:printerr(failures)
 quit(0 if failures.is_empty() else 1)
