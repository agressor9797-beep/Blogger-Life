extends SceneTree
# Regression: a destination change queued during an active walk used to sample
# a fresh B01 clip immediately after B02, moving a wrist over 30 cm in one frame.
func _initialize():call_deferred("run")
func knee(r,s):
 var a=r.get_bone_global_pose(r.find_bone("Thigh"+s)).origin
 var b=r.get_bone_global_pose(r.find_bone("Shin"+s)).origin
 var c=r.get_bone_global_pose(r.find_bone("Foot"+s)).origin
 return rad_to_deg((b-a).angle_to(c-b))
func run():
 var app=load("res://studio.tscn").instantiate()
 root.add_child(app);app.set_process(false);app.panel.campus()
 var r=app.rig
 var result=[]
 for fps in [30,60,120]:
  app.time=0.;app.living.phone=0.;app.living.tidy=0.
  app.state.foot=1;app.state.legLength=50;app.apply();app.panel.enter_home()
  var h=app.panel.apartment;h.set_process(false)
  var dt=1./fps
  for i in roundi(.35*fps):app.animate(dt)
  h.go(4)
  var hand=r.find_bone("Hand.L")
  var last=r.get_bone_global_pose(hand).origin
  var serial=h.walk.plan_serial
  var changed=false
  var jump=INF
  for i in 24*fps:
   if i==roundi(110.*fps/60.):h.go(1);changed=true
   app.animate(dt)
   var now=r.get_bone_global_pose(hand).origin
   if h.walk.plan_serial!=serial and changed:jump=now.distance_to(last)
   serial=h.walk.plan_serial
   last=now
   if not h.walk.active:break
  if h.walk.node!=1 or jump>.030:
   printerr("FAIL route handoff ",fps," jump m ",jump);quit(1);return
  result.append([fps,jump])
  h.exit_room()
 # Check the 60 Hz late swing on the first two short pivot steps. The moving
 # (not planted) leg must not straighten into a hard floor clamp, then bounce.
 app.time=0.;app.state.foot=4;app.living.phone=0.;app.living.tidy=0.;app.apply()
 app.panel.enter_home()
 var h=app.panel.apartment;h.set_process(false)
 for i in 21:app.animate(1./60.)
 h.go(3)
 var last_k=0.;var prev=0.;var old_u=0.;var old_step=-1;var peak=0.;var samples=0
 for i in 600:
  app.animate(1./60.)
  var angle=knee(r,".L")
  if old_step==1 and old_u>.61 and old_u<.89:
   peak=maxf(peak,absf(angle-2.*last_k+prev));samples+=1
  prev=last_k;last_k=angle;old_u=h.walk.sample_u;old_step=h.walk.step
  if not h.walk.active:break
 if samples<6 or peak>3.5 or h.walk.node!=3:
  printerr("FAIL pivot ",peak," ",samples);quit(1);return
 print("PASS replan handoff metres ",result," left pivot peak degree/frame^2 ",peak)
 quit()
