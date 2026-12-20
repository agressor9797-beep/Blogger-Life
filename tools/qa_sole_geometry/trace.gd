extends SceneTree
func _initialize():call_deferred("run")
func run():
 var app=load("res://studio.tscn").instantiate();root.add_child(app);app.set_process(false);app.panel.campus()
 var joints=["Foot.L","Foot.R","Shin.L","Shin.R","Thigh.L","Thigh.R","Knee.L","Knee.R"]
 var ids=[];var inv=[]
 for name in joints:
  var id=app.rig.find_bone(name);ids.append(id);inv.append(app.rig.get_bone_global_rest(id).affine_inverse())
 var dst=OS.get_environment("TRACE_OUT")
 for mode in 5:
  app.state.foot=mode;app.state.height=[50,15,85,10,100][mode];app.state.legLength=[50,10,100,0,100][mode];app.apply()
  app.panel.enter_home();var home=app.panel.apartment;var w=app.living.walk;home.set_process(false)
  var f=FileAccess.open(dst+"/trace%d.bin"%mode,FileAccess.WRITE)
  for goal in [3,4,0]:
   home.go(goal)
   for tick in 1000:
    app.animate(1./60.)
    if tick%3==0 or not w.active:
     var row=PackedFloat32Array()
     for i in ids.size():
      var t=app.rig.global_transform*app.rig.get_bone_global_pose(ids[i])*inv[i]
      row.append_array(PackedFloat32Array([t.basis.x.x,t.basis.y.x,t.basis.z.x,t.origin.x,t.basis.x.y,t.basis.y.y,t.basis.z.y,t.origin.y,t.basis.x.z,t.basis.y.z,t.basis.z.z,t.origin.z]))
     f.store_buffer(row.to_byte_array())
    if not w.active:break
  f.close();home.exit_room()
  print("wrote trace ",mode)
 quit()
