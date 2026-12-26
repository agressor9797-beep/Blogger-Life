extends SceneTree
func _initialize():go.call_deferred()
func ticks(n):
 for i in n:await physics_frame
func go():
 for i in 6:
  var st=load("res://studio.tscn").instantiate();root.add_child(st)
  await process_frame;await process_frame
  var game=st.career_game;game.life.save_path="user://reopen-prop";game.life.autosave=false
  if not game.is_created():
   game.confirm_creation();game._select_start_mode("sandbox");game._finish_creation()
  else:game.open_world()
  await ticks(5)
  var r=game.roam;var p=r.room.get_node("BedroomMirror")
  r.body.position=Vector3(-2.52,0,1.38);r.facing=0;r.pitch=.02;r.yaw=2.15;r.orbit_distance=1.5
  await ticks(12);print("REFLOAT ",i," ",p.live," allocated ",is_instance_valid(p.cap))
  p._ensure() # Exercise reflection allocation on headless, irrespective of vram-less frustum culling.
  var world=weakref(st.get_world_3d());var ns=[weakref(p.glass),weakref(p.eye.environment),weakref(p.cap.get_texture()),weakref(p)]
  st.queue_free();await ticks(7)
  var alive=[]
  for w in ns:alive.append(w.get_ref()!=null)
  print("WEAK AFTER CYCLE: ",alive)
 quit()
