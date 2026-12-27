extends SceneTree
func _initialize():run.call_deferred()
func transform(t):
 return [t.basis.x.x,t.basis.y.x,t.basis.z.x,t.origin.x,t.basis.x.y,t.basis.y.y,t.basis.z.y,t.origin.y,t.basis.x.z,t.basis.y.z,t.basis.z.z,t.origin.z,0,0,0,1]
func run():
 var w=load("res://studio.tscn").instantiate()
 root.add_child(w)
 w.career_game.audio_session.title._button.pressed.emit()
 w.set_process(false)
 w.panel.root.hide()
 w.state.merge({"vest":1,"denims":1,"foot":2},true)
 w.apply()
 var walk=load("res://motion_response53.gd").new()
 walk.bind_bank(w)
 w.living.walk=walk
 w.mocap=load("res://mocap_pose48.gd").new()
 var pos=Vector3.ZERO
 var dt=1./30.
 var r=w.rig
 var data={"bones":[],"frames":[]}
 for i in r.get_bone_count():data.bones.append([r.get_bone_name(i),r.get_bone_parent(i),transform(r.get_bone_global_rest(i))])
 for k in 110:
  pos.z+=dt
  walk.read_intent(1.,0.)
  walk.sync_physical(pos,0.,Vector3.BACK,dt)
  w.animate(dt)
  if k<35:continue
  var frame=[]
  for i in r.get_bone_count():frame.append(transform(r.get_bone_global_pose(i)))
  data.frames.append(frame)
 FileAccess.open(OS.get_environment("D")+"/rig.json",FileAccess.WRITE).store_string(JSON.stringify(data))
 print("BONES ",data.bones.size())
 quit()
