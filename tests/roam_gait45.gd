extends SceneTree
# Gather consecutive *final* skeleton poses at each physics tick after authentic
# GUI entry. A tight planted mid-stride contact is not proof of a smooth gait.
const SOLE=preload("res://sole_profiles.gd")
const NAMES=["Thigh.L","Shin.L","Foot.L","Thigh.R","Shin.R","Foot.R","Hips","Hand.L","Hand.R","Chest","Head"]
var stage
var roam
var hud
var ids=[]
var old={}
var rows=[]
var summaries={}
var section=""
var frame_index=0
var bad=[]
var stick_start=Vector2.ZERO
var stick_pos=Vector2.ZERO
var view_start=Vector2.ZERO
var view_pos=Vector2.ZERO
var timestep=1./60.
func _initialize():call_deferred("run")
func check(v:bool,n:String):
 if not v:bad.append(n);printerr("FAIL ",n)
func touch(p:Vector2,down:bool,id:int=0):
 var e=InputEventScreenTouch.new()
 e.index=id;e.window_id=root.get_window_id();e.position=root.get_final_transform()*p;e.pressed=down
 Input.parse_input_event(e);Input.flush_buffered_events()
func drag(p:Vector2,rel:Vector2,id:int=0):
 var e=InputEventScreenDrag.new()
 e.index=id;e.window_id=root.get_window_id();e.position=root.get_final_transform()*p;e.relative=root.get_final_transform().basis_xform(rel);e.screen_relative=e.relative
 Input.parse_input_event(e);Input.flush_buffered_events()
func tap(p:Vector2):
 touch(p,true);touch(p,false)
func start_left():
 stick_start=hud.stick_center();stick_pos=stick_start
 touch(stick_start,true,2)
func move_to(x:Vector2):
 var p=stick_start+x*hud.touch_radius
 drag(p,p-stick_pos,2);stick_pos=p
func release_left():
 touch(stick_pos,false,2)
func orbit_start():
 view_start=hud.size*Vector2(.73,.40);view_pos=view_start
 touch(view_start,true,6)
func orbit_delta(d:Vector2):
 drag(view_pos+d,d,6);view_pos+=d
func orbit_end():touch(view_pos,false,6)
func world_to_input(dir:Vector2,strength:float):
 var fy=-roam.cam.global_basis.z
 var f=Vector2(fy.x,fy.z).normalized()
 var x=roam.cam.global_basis.x
 var r=Vector2(x.x,x.z).normalized()
 return Vector2(dir.dot(r),-dir.dot(f))*strength
func ticks(label:String,n:int,cmd:Vector2=Vector2.ZERO,hold=false,panning=0.):
 section=label
 for i in n:
  if hold:move_to(world_to_input(cmd.normalized(),cmd.length()))
  if absf(panning)>.001:orbit_delta(Vector2(panning,0.))
  await physics_frame
  sample()
func route_to(label:String,at:Vector2,n:int,strength:float=.85,panning=false,eps=.12):
 section=label
 if panning:orbit_start()
 for i in n:
  var left=at-horiz(roam.body.global_position)
  if left.length()<eps:break
  if panning:orbit_delta(Vector2(-.97,0.))
  move_to(world_to_input(left.normalized(),strength if left.length()>.28 else strength*.55))
  await physics_frame
  sample()
 if panning:orbit_end()
func horiz(v:Vector3)->Vector2:return Vector2(v.x,v.z)
func pos(i:int):
 var r:Skeleton3D=stage.rig
 return r.global_transform*r.get_bone_global_pose(ids[i]).origin
func flex(a:Vector3,b:Vector3,c:Vector3)->float:
 return rad_to_deg((b-a).angle_to(c-b))
func sample():
 frame_index+=1
 var w=stage.living.walk
 var pose=[]
 var angles=[]
 var sole_gap=[]
 var sole_points=[]
 var sole_transforms=[]
 var wp:Vector3=roam.body.global_position
 var yaw=float(stage.spin)
 for i in ids.size():pose.append(pos(i))
 for s in 2:
  var k=s*3
  angles.append(flex(pose[k],pose[k+1],pose[k+2]))
  var r:Skeleton3D=stage.rig
  var b=r.get_bone_global_pose(ids[k+2])
  var b_rot=(r.global_basis.orthonormalized()*b.basis.orthonormalized()*r.get_bone_global_rest(ids[k+2]).basis.orthonormalized().inverse()).orthonormalized()
  var sc=stage.pivot.global_transform.basis.get_scale().y
  var lowest=INF
  var local_point=Vector3.ZERO
  for v in SOLE.terrain_points[SOLE.kind(stage.state.foot)][s]:
   var t=pose[k+2]+b_rot*v*sc
   if t.y<lowest:lowest=t.y;local_point=v
  sole_gap.append(lowest)
  sole_points.append(local_point)
  sole_transforms.append(Transform3D(b_rot.scaled(Vector3.ONE*sc),pose[k+2]))
 var dv:Vector3=Vector3.ZERO if old.is_empty() else wp-old.body
 var lateral=Vector2(cos(yaw),-sin(yaw))
 # Positive .L-.R in One's right vector means feet have not crossed over.
 var width=(horiz(pose[2])-horiz(pose[5])).dot(lateral)
 var long_axis=Vector2(sin(yaw),cos(yaw))
 var spread=(horiz(pose[2])-horiz(pose[5])).dot(long_axis)
 var phase=float(w.sample_u)
 var support=1-int(w.lifted)
 var active=bool(w.data_pose)
 var d={"tick":frame_index,"case":section,"p":phase,"support":support,"active":active,"speed":horiz(dv).length()/timestep,"knee_flex_deg":angles,"sole_height_mm":sole_gap.map(func(v):return v*1000.),"stance_width_mm":width*1000.,"fore_aft_spread_mm":spread*1000.,"body_yaw_deg":rad_to_deg(yaw),"pelvis_height_mm":pose[6].y*1000.}
 if not old.is_empty():
  var prev:Array=old.pose
  var f:Array=old.knee_flex_deg
  var yaw_d=rad_to_deg(angle_difference(old.yaw,yaw))
  # Remove ordinary whole-body translation, but keep turn because a rotated
  # torso should not whirl planted feet on an otherwise stationary capsule.
  d["yaw_deg_per_frame"]=absf(yaw_d)
  d["phase_wrap"]=active and bool(old.active) and (support!=int(old.support) or phase+0.20<float(old.p))
  d["activity_change"]=(active!=bool(old.active))
  d["landings"]=[]
  for a in w.landings:
   d.landings.append([a.x,rad_to_deg(a.y),a.z])
  if active and old.active and support==old.support and phase>.18 and phase<.78:
   var prior:Vector3=old.sole_pts[support]
   var from:Vector3=old.sole_transforms[support]*prior
   var to:Vector3=sole_transforms[support]*prior
   if from.y<.004 and to.y<.004:d["support_groundpoint_drift_mm"]=horiz(to-from).length()*1000.
  d["ankle_world_mm"]=[prev[2].distance_to(pose[2])*1000.,prev[5].distance_to(pose[5])*1000.]
  d["ankle_vs_body_mm"]=[(pose[2]-prev[2]-dv).length()*1000.,(pose[5]-prev[5]-dv).length()*1000.]
  d["knee_world_mm"]=[prev[1].distance_to(pose[1])*1000.,prev[4].distance_to(pose[4])*1000.]
  d["knee_jump_deg"]=[absf(f[0]-angles[0]),absf(f[1]-angles[1])]
  d["pelvis_jump_mm"]=absf(old.pelvis_height_mm-d.pelvis_height_mm)
  d["hands_world_mm"]=[prev[7].distance_to(pose[7])*1000.,prev[8].distance_to(pose[8])*1000.]
  d["head_world_mm"]=prev[10].distance_to(pose[10])*1000.
  var fw:Vector3=Vector3(sin(yaw),0,cos(yaw))
  d["arms_relative_mm"]=[(pose[7]-pose[6]).dot(fw)*1000.,(pose[8]-pose[6]).dot(fw)*1000.]
  d["head_relative_mm"]=(pose[10]-pose[6]).dot(fw)*1000.
  rows.append(d)
 old=d.duplicate()
 old["body"]=wp;old["pose"]=pose;old["yaw"]=yaw
 old["sole_pts"]=sole_points;old["sole_transforms"]=sole_transforms
func measure(r:Array,key:String)->Dictionary:
 var a=[]
 var top=[]
 for v in r:
  if not v.has(key):continue
  var k=v[key];var n=0.
  if k is Array:
   n=maxf(k[0],k[1])
  else:n=k
  a.append(n)
  top.append([n,v.tick,v.case])
 if a.is_empty():return {"n":0}
 a.sort();top.sort_custom(func(x,y):return x[0]>y[0])
 return {"n":a.size(),"p95":snappedf(a[ceili(.95*a.size())-1],.01),"max":snappedf(a.back(),.01),"min":snappedf(a[0],.01),"peaks":top.slice(0,4)}
func verdict():
 var walking=rows.filter(func(r):return r.active or r.activity_change)
 var transfers=rows.filter(func(r):return r.phase_wrap or r.activity_change)
 var crossing=walking.filter(func(r):return r.stance_width_mm< -20.)
 var ground=walking.filter(func(r):return minf(r.sole_height_mm[0],r.sole_height_mm[1])< -3.)
 var stationary=rows.filter(func(r):return r.case=="wall_held" and r.speed<.015)
 var stationary_motion=stationary.filter(func(r):return r.active)
 var by_case={}
 for r in walking:
  if not by_case.has(r.case):by_case[r.case]=[]
  by_case[r.case].append(r)
 var case_output={}
 for c in by_case:case_output[c]={"ankle":measure(by_case[c],"ankle_world_mm"),"knee":measure(by_case[c],"knee_jump_deg")}
 summaries={"support_midphase_drift_mm":measure(walking,"support_groundpoint_drift_mm"),"case":case_output,"worst_consecutive":{"ankle_mm":measure(walking,"ankle_world_mm"),"knee_deg":measure(walking,"knee_jump_deg"),"pelvis_mm":measure(walking,"pelvis_jump_mm"),"wrist_mm":measure(walking,"hands_world_mm"),"head_mm":measure(walking,"head_world_mm")},"support_switch":{"ankle_mm":measure(transfers,"ankle_world_mm"),"knee_deg":measure(transfers,"knee_jump_deg")},"crossed_over_by_20mm":crossing.size(),"floor_penetration_gt_3mm":ground.size(),"wall_stationary_frames":stationary.size(),"wall_stationary_animated_frames":stationary_motion.size(),"total_frames":rows.size()}
 var trace_path=OS.get_environment("GAIT45_TRACE")
 if trace_path!="":
  var file=FileAccess.open(trace_path,FileAccess.WRITE)
  if file!=null:file.store_string(JSON.stringify(rows))
 print("GAIT45 ",JSON.stringify(summaries))
 check(walking.size()>245 and transfers.size()>16,"adequate consecutive motion / phase-switch sample")
 if not OS.get_cmdline_user_args().has("baseline"):
  check(summaries.worst_consecutive.ankle_mm.max<100.,"maximum ankle displacement <10 cm per 60 Hz frame (catches snapping, not an aesthetic score)")
  check(summaries.worst_consecutive.knee_deg.max<23.,"consecutive knee angular change <23°")
  check(summaries.support_switch.ankle_mm.max<75.,"maximum ankle displacement <7.5 cm on step/idle transition")
  check(crossing.size()<walking.size()*.03,"feet not crossing severely on repeated turns")
  check(ground.size()<3,"no sustained ground penetration >3 mm")
  check(summaries.support_midphase_drift_mm.n>90 and summaries.support_midphase_drift_mm.p95<1.6,"no widespread mid-stance contact drift")
  check(case_output["straight_door"].knee.max<15. and case_output["approach_desk"].knee.max<15.,"straight leg flex does not exhibit large per-frame jumps")
 print("RESULT ",("PASS" if bad.is_empty() else "FAIL")," ",bad)
 quit(0 if bad.is_empty() else 1)
func run():
 root.size=Vector2i(1280,720)
 stage=load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
 root.add_child(stage)
 for i in 4:await process_frame
 if OS.get_cmdline_user_args().has("bare"):
  stage.state.foot=0;stage.state.legLength=15;stage.apply()
 else:
  stage.state.foot=4;stage.state.legLength=71;stage.apply()
 var found
 for b in stage.panel.root.find_children("*","Button",true,false):
  if b.text=="Прогулка" and b.is_visible_in_tree():found=b;break
 if not is_instance_valid(found):printerr("Editor has no Walk entry");quit(2);return
 tap(found.get_global_rect().get_center())
 for i in 4:await physics_frame
 if not is_instance_valid(stage.roam):printerr("Editor did not open Walk");quit(2);return
 roam=stage.roam;hud=roam.hud
 for n in NAMES:
  var id=stage.rig.find_bone(n)
  if id<0:printerr("Missing bone ",n);quit(2);return
  ids.append(id)
 await ticks("idle",18)
 # Forward start, slow analogue, abrupt reversal, narrow entrance and wall.
 start_left();await ticks("forward_launch",36,Vector2.UP,true)
 await ticks("slow_walk",36,Vector2.UP*.53,true)
 await ticks("reverse_180",72,Vector2.DOWN,true)
 await route_to("straight_door",Vector2(0,3.55),315,.90)
 check(roam.body.position.z>3.1,"route crosses doorway into hall")
 await ticks("turn_90_and_wall",85,Vector2.RIGHT,true)
 await ticks("wall_held",70,Vector2.RIGHT,true)
 release_left();await ticks("wall_stop",66)
 start_left();await route_to("reverse_from_wall",Vector2(.0,3.55),160,.93)
 await route_to("door_return_rotating_camera",Vector2(.0,1.33),235,.93,true)
 check(roam.body.position.z<1.6,"route returns through doorway")
 await route_to("approach_desk",Vector2(.31,-.85),240,.82)
 release_left();await ticks("desk_handoff",100)
 check(roam.near_desk,"route reaches desk")
 var button=hud.action_button
 if is_instance_valid(button) and button.is_visible_in_tree():
  var n=roam.note_count
  tap(button.get_global_rect().get_center())
  check(roam.note_count==n+1,"desk interaction preserved")
 tap(hud.exit_button.get_global_rect().get_center())
 await process_frame
 check(stage.panel.root.visible and stage.camera.current,"editor return preserved")
 verdict()
