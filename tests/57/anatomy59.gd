extends SceneTree
# Run with Godot 4.5.1 and a disposable XDG_DATA_HOME.
var failures=[]
var checks:=0

func _initialize():
 run.call_deferred()

func check(ok,label):
 checks+=1
 if not ok:
  failures.append(label)
  printerr("ANATOMY_FAIL ",label)

func run():
 if OS.get_environment("XDG_DATA_HOME").is_empty() or FileAccess.file_exists("user://atelier_life56.a") or FileAccess.file_exists("user://atelier_life56.b"):
  quit(2)
  return
 var s=load("res://studio.tscn").instantiate()
 root.add_child(s)
 for i in 4:await process_frame
 s.career_game.audio_session.title.play_requested.emit()
 for i in 4:await process_frame
 s.set_process(false)
 s.panel.navigate(3)
 var m=s.morphs
 var body=s.parts.body
 check(body.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX].size()>81000,"new base mesh")
 var before=s.state.duplicate(true)
 for title in m.PHYSIQUES:
  var buttons=s.panel.pane.find_children("*","Button",true,false).filter(func(b):return b.text==title)
  check(buttons.size()==1,"preset "+title)
  if buttons.is_empty():continue
  buttons[0].pressed.emit()
  for i in m.MEASUREMENTS.size():
   check(s.state[m.MEASUREMENTS[i]]==m.PHYSIQUES[title][i],"measurement "+m.MEASUREMENTS[i])
  for key in ["name","face","hair","height","skin","eye","vest","denims","foot"]:
   check(s.state[key]==before[key],"preserve "+key)
  s.panel.step_history(false)
  check(s.state==before,"undo "+title)
 s.state.vest=2
 s.state.denims=2
 s.state.chestLift=64
 s.state.seatLift=42
 s.apply()
 var saved=s.state.duplicate(true)
 var garments=[s.parts.shirt,s.parts.shorts]
 check(garments.all(func(node):return node.visible),"ordinary shirt and shorts visible")
 for key in ["chestLift","seatLift"]:
  check(garments.any(func(node):return node.find_blend_shape_by_name(key)>=0),"authored ordinary clothing morph "+key)
 for hz in [30,60,120]:
  var peak=Vector2.ZERO
  var aligned=true
  var dt=1./hz
  for i in hz*2:
   m.step_inertia(dt,.90+.019*sin(i*dt*TAU*2.),1.)
   peak=peak.max(m.displacement.abs())
   for piece in garments:
    for key in ["chestLift","seatLift"]:
     var idx=piece.find_blend_shape_by_name(key)
     if idx>=0 and piece.get_blend_shape_value(idx)!=body.get_blend_shape_value(body.find_blend_shape_by_name(key)):
      aligned=false
  check(aligned,"garment response "+str(hz))
  check(peak.x>.0002 and peak.x<=.00351 and peak.y>.0002 and peak.y<=.00261,"motion envelope "+str(hz))
  for i in hz*2:m.step_inertia(dt,.90,0.)
  check(not m.moving and m.displacement==Vector2.ZERO,"settle "+str(hz))
  check(s.state==saved,"no save drift")
  for axis in 2:
   var idx=body.find_blend_shape_by_name(["chestLift","seatLift"][axis])
   check(is_equal_approx(body.get_blend_shape_value(idx),m.neutral_lift[axis]),"restore authored weight")
 s.career_game.audio_session.director.shutdown()
 s.career_game.life.minute_hook=Callable()
 s.queue_free()
 for i in 8:await process_frame
 print("ANATOMY59 ",checks," checks, failures=",failures)
 quit(0 if failures.is_empty() else 1)
