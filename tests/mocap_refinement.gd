extends SceneTree
# Physics/pose acceptance on the real apartment scene. The independent
# skin/terrain verifier additionally checks skinned triangles and drift.
func _initialize():call_deferred("run")

func flex(rig,label):
 var hip=rig.get_bone_global_pose(rig.find_bone("Thigh"+label)).origin
 var knee=rig.get_bone_global_pose(rig.find_bone("Shin"+label)).origin
 var ankle=rig.get_bone_global_pose(rig.find_bone("Foot"+label)).origin
 return rad_to_deg((knee-hip).angle_to(ankle-knee))

func run():
 var app=load("res://studio.tscn").instantiate()
 root.add_child(app);app.set_process(false)
 app.panel.campus()
 var r=app.rig
 var id=r.find_bone("Hips")
 var tested=[]
 var failed=[]
 for cfg in [[0,30,12,4],[1,60,50,3],[2,120,90,4],[3,60,50,3],[4,60,50,3]]:
  app.time=0.
  app.living.phone=0.
  app.living.tidy=0.
  app.state.foot=cfg[0]
  app.state.legLength=cfg[2]
  app.apply()
  app.panel.enter_home()
  var h=app.panel.apartment
  h.set_process(false)
  var dt=1./cfg[1]
  for k in roundi(cfg[1]*.35):app.animate(dt)
  var start_height=r.get_bone_global_pose(id).origin.y
  var startup_dip=0.
  var finish_dip=0.
  var knee=0.
  var starts=0
  var stops=0
  h.go(cfg[3])
  for k in cfg[1]*18:
   app.animate(dt)
   var w=h.walk
   var c=r.get_bone_global_pose(id).origin
   if w.data_pose:
    var dip=maxf(0.,start_height-c.y)
    knee=maxf(knee,maxf(flex(r,".L"),flex(r,".R")))
    if w.step==0:
     startup_dip=maxf(startup_dip,dip)
     starts+=1
    if w.settling or w.step+3==w.landings.size():
     finish_dip=maxf(finish_dip,dip)
     stops+=1
   if not w.active:break
  var code=[cfg,1000.*startup_dip,1000.*finish_dip,knee,starts,stops]
  tested.append(code)
  if not (h.walk.node==cfg[3] and starts>3 and stops>3 and startup_dip<.031 and finish_dip<.018 and knee<68.):
   failed.append(code)
  h.exit_room()
 print("REFINEMENT ",tested)
 if failed.size()>0:
  printerr("REFINEMENT FAIL ",failed);quit(1);return
 print("PASS refinement: five shoe selections, three step rates, direct and turning starts, hip/stop and knee envelopes.")
 quit(0)
