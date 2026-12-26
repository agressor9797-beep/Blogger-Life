extends SceneTree
func _initialize():run.call_deferred()
func run():
 var w=load("res://studio.tscn").instantiate()
 root.add_child(w)
 var g=w.career_game
 if g.is_created():quit(3);return
 g.life.create_profile63("career",w.state,{"owned":g.FREE.duplicate(),"wear":w.panel.lookbook.snapshot()})
 g.open_world()
 var r=g.roam
 r.set_physics_process(false)
 w.graphics.select_preset(3,false)
 g.life.autosave=false
 for j in 8:await process_frame
 print("RAM ",OS.get_static_memory_usage()," nodes ",get_node_count()," city ",ResourceLoader.has_cached("res://data/canal/ormes.glb"))
 var room=r.room
 r.cam.look_at_from_position(Vector3(.1,1.5,.5),Vector3(.1,1.5,-2.),Vector3.UP)
 room.cull_exterior(r.cam)
 print("WINDOW ",room._new_sky54.visible)
 r.cam.look_at_from_position(Vector3(.1,1.5,.5),Vector3(.1,1.5,2.),Vector3.UP)
 room.cull_exterior(r.cam)
 print("AWAY ",room._new_sky54.visible)
 w.expression.rng.seed=1234;w.expression.blink_wait=3.;w.time=0.
 var samples=0
 var errors=0
 for look in [4,3,0]:
  w.state.merge({"vest":look,"denims":4,"foot":4,"rider":false,"belt":false,"trouser":0,"hair":0,"batch_top":"","pinkcozy":look==0,"kittydreams":false},true)
  w.apply()
  var m=w.knit84
  for hz in [30,60,120]:
   for i in hz*2:
    var t=float(i)/hz
    w.angle=sin(4.*t)
    w.pivot.position.x=sin(t)
    w.animate(1./hz,true)
    if i%4==3 or i==hz*2-1:
     r._flush_hair86()
     if m.current.is_empty():errors+=1;continue
     for mat in m.mats[m.current]:
      if mat.get_shader_parameter("flow84")!=m.local:errors+=1
     if w.parts.Muse.visible:
      for mat in w.skirt_materials:
       if mat.get_shader_parameter("pleats83")!=w.hem.folds:errors+=1
     print("TRACE ",look," ",hz," ",i," ",hash(m.local)," ",hash(w.hem.folds)," ",hash(m.twist))
     samples+=1
 print("SAMPLES ",samples," ERRORS ",errors)
 w.queue_free()
 for j in 5:await process_frame
 quit(int(errors>0))
