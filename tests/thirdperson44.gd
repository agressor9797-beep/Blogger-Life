extends SceneTree
# Godot 4.5.1 non-destructive integration check. Run in an isolated user data dir.
# All first-run and movement commands use indexed Godot Input events (window, GUI and touch-emulation pipeline). No physical device claims.
var stage
var roam
var hud
var body:CharacterBody3D
var cam:Camera3D
var passes:Array[String]=[]
var failures:Array[String]=[]
var measurements={}
var move_origin=Vector2(185,550)
var look_origin=Vector2(910,350)
var move_point=Vector2.ZERO
var look_point=Vector2.ZERO
var mid_samples:Array[float]=[]
var ground_samples:Array[float]=[]
var support_worst=0.
var contact_slip:Array[float]=[]
var previous_low_local=Vector3.ZERO
var previous_low_world=Vector3.ZERO
var previous_support=-1
var previous_support_point=Vector3.ZERO
var previous_step=-1
var actor_err=0.
var captured_count=0
var controlled_frames=0
var is_moving_touch=false
var initial_look:String
var slot_look:String
var sample_motion=false
var flags={}
var sole=preload("res://sole_profiles.gd")
func _initialize():
 call_deferred("run")
func check(test:bool,details:String):
 if test:
  passes.append(details)
  print("ok • ",details)
 else:
  failures.append(details)
  printerr("FAIL • ",details)
 return test
func ticks(n:int):
 for i in n:
  await physics_frame
  if sample_motion:
   measure()
func measure():
 controlled_frames+=1
 var w=stage.living.walk
 var p=stage.pivot.global_position
 actor_err=maxf(actor_err,Vector2(p.x-body.global_position.x,p.z-body.global_position.z).length())
 if not w.data_pose:
  previous_support=-1
  return
 captured_count+=1
 if w.weight<.92 or w.sample_u<.20 or w.sample_u>.70:
  previous_support=-1
  return
 var s=1-int(w.lifted)
 var rig:Skeleton3D=stage.rig
 var id=rig.find_bone("Foot.L" if s==0 else "Foot.R")
 var b:Transform3D=rig.get_bone_global_pose(id)
 var wr=rig.global_transform
 var ankle=wr*b.origin
 var b_rot=(wr.basis.orthonormalized()*b.basis.orthonormalized()*rig.get_bone_global_rest(id).basis.orthonormalized().inverse()).orthonormalized()
 var sc=stage.pivot.global_transform.basis.get_scale().y
 var lowest=INF
 var low=Vector3.ZERO
 var low_local=Vector3.ZERO
 # Real sole profile for the active footwear, transformed by the *actual* final ankle.
 for v in sole.terrain_points[sole.kind(stage.state.foot)][s]:
  var t=ankle+b_rot*v*sc
  var clearance=t.y # the test room has a physical floor at y = 0
  if clearance<lowest:
   lowest=clearance
   low=t
   low_local=v
 ground_samples.append(lowest)
 if previous_support==s and previous_step==w.step:
  # Ankle displacement is not equivalent to shoe-ground sliding: rolling is allowed.
  var d=Vector2(ankle.x-previous_support_point.x,ankle.z-previous_support_point.z).length()
  mid_samples.append(d)
  support_worst=maxf(support_worst,d)
  var same=ankle+b_rot*previous_low_local*sc
  if absf(previous_low_world.y)<.004 and absf(same.y)<.004:
   contact_slip.append(Vector2(same.x-previous_low_world.x,same.z-previous_low_world.z).length())
 previous_low_local=low_local
 previous_low_world=low
 previous_support=s
 previous_step=w.step
 previous_support_point=ankle
func touch(idx:int,p:Vector2,down:bool,cancel:bool=false):
 var e=InputEventScreenTouch.new()
 e.window_id=root.get_window_id();e.index=idx;e.position=root.get_final_transform()*p;e.pressed=down;e.canceled=cancel
 Input.parse_input_event(e);Input.flush_buffered_events()
func drag(idx:int,p:Vector2,rel:Vector2):
 var e=InputEventScreenDrag.new()
 e.window_id=root.get_window_id();e.index=idx;e.position=root.get_final_transform()*p;e.relative=root.get_final_transform().basis_xform(rel);e.screen_relative=e.relative
 Input.parse_input_event(e);Input.flush_buffered_events()
func key(code:int,down:bool):
 var e=InputEventKey.new()
 e.window_id=root.get_window_id();e.keycode=code;e.physical_keycode=code;e.pressed=down
 Input.parse_input_event(e);Input.flush_buffered_events()
func mouse_orbit(a:Vector2,v:Vector2):
 var d=InputEventMouseButton.new()
 d.window_id=root.get_window_id();d.button_index=MOUSE_BUTTON_RIGHT;d.position=a;d.global_position=a;d.pressed=true;d.button_mask=MOUSE_BUTTON_MASK_RIGHT
 root.push_input(d,true)
 var m=InputEventMouseMotion.new()
 m.position=a+v;m.global_position=m.position;m.relative=v;m.screen_relative=v;m.button_mask=MOUSE_BUTTON_MASK_RIGHT
 root.push_input(m,true)
 var u=InputEventMouseButton.new()
 u.button_index=MOUSE_BUTTON_RIGHT;u.position=m.position;u.global_position=u.position;u.pressed=false;u.button_mask=0
 root.push_input(u,true)
func start_move():
 touch(7,move_origin,true)
 move_point=move_origin
 is_moving_touch=true
func stick(v:Vector2):
 var dest=move_origin+v*88.
 drag(7,dest,dest-move_point)
 move_point=dest
func stop_move(cancel=false):
 touch(7,move_point,false,cancel)
 is_moving_touch=false
func start_view():
 look_point=look_origin
 touch(19,look_point,true)
func swipe(v:Vector2):
 look_point+=v
 drag(19,look_point,v)
func stop_view(cancel=false):
 touch(19,look_point,false,cancel)
func tap(p:Vector2):
 touch(0,p,true)
 touch(0,p,false)
func click(p:Vector2):
 # Real Viewport mouse-button press and release (no direct pressed.emit or scene-entry method).
 var mm=InputEventMouseMotion.new();mm.position=p;mm.global_position=p;root.push_input(mm,true)
 for down in [true,false]:
  var e=InputEventMouseButton.new()
  e.button_index=MOUSE_BUTTON_LEFT;e.position=p;e.global_position=p;e.pressed=down
  e.button_mask=MOUSE_BUTTON_MASK_LEFT if down else 0
  root.push_input(e,true)
func button(tree:Node,substrings:Array)->Button:
 for n in tree.find_children("*","Button",true,false):
  if not n.is_visible_in_tree() or n.disabled:continue
  for sub in substrings:
   if n.text.to_lower().contains(sub):return n
 return null
func click_button(tree:Node,words:Array)->bool:
 var b=button(tree,words)
 if b==null:return false
 click(b.get_global_rect().get_center())
 return true
func world_move(w:Vector2):
 var desired=Vector3(w.x,0,w.y)
 var f=-cam.global_transform.basis.z
 f.y=0.;f=f.normalized()
 var right=cam.global_transform.basis.x
 right.y=0.;right=right.normalized()
 stick(Vector2(desired.dot(right),-desired.dot(f)).limit_length(1.))
func loc()->Vector2:
 return Vector2(body.global_position.x,body.global_position.z)
func towards(to:Vector2,max_ticks:int=250,radius:float=.105)->bool:
 if not is_moving_touch:start_move()
 for f in max_ticks:
  var left=to-loc()
  if left.length()<=radius:
   stop_move()
   await ticks(14)
   return true
  world_move(left.normalized()*clampf(left.length()*2.2,.35,1.))
  await ticks(1)
 stop_move()
 await ticks(14)
 return loc().distance_to(to)<=radius+.09
func get_cam_hit(from:Vector3,to:Vector3,mask:int=1)->Dictionary:
 var q=PhysicsRayQueryParameters3D.create(from,to,mask,[body.get_rid()])
 q.hit_from_inside=true
 return body.get_world_3d().direct_space_state.intersect_ray(q)
func save_state():
 initial_look=FileAccess.get_file_as_string("user://one-look.json")
 slot_look=FileAccess.get_file_as_string("user://atelier-looks-v1.json")
func created(stage_node)->bool:
 roam=stage_node.get("roam")
 if not is_instance_valid(roam):return false
 hud=roam.get("hud")
 cam=roam.get("cam")
 body=roam.get("body")
 return is_instance_valid(hud) and is_instance_valid(cam) and is_instance_valid(body)
func camera_relative():
 # Two runs with identical joystick input but orthogonal camera headings, and enough room.
 var directions=[]
 for i in 2:
  var eye_forward=-cam.global_basis.z
  var intended=Vector2(eye_forward.x,eye_forward.z).normalized()
  var origin=loc()
  start_move();stick(Vector2.UP)
  await ticks(62)
  stop_move();await ticks(16)
  var d=loc()-origin
  var cosine=intended.dot(d.normalized())
  check(d.length()>.32 and cosine>.78,"same forward input follows current camera yaw (dot "+str(snappedf(cosine,.01))+")")
  directions.append(intended)
  if i==0:
   start_view();swipe(Vector2(-296.4,0));stop_view();await ticks(8)
 check(absf(directions[0].dot(directions[1]))<.09,"second reference direction differs by ninety degrees")
 check(await towards(Vector2(roam.room.spawn_point.x,roam.room.spawn_point.z)),"return to spawn after camera-relative walk")
func multitouch():
 var old_yaw=float(roam.yaw)
 var p=loc()
 start_move()
 stick(Vector2(0,-1))
 # Facing can initially be opposite the input; wait for One’s physical pivot turn.
 await ticks(50)
 p=loc()
 start_view()
 swipe(Vector2(66,-12))
 await ticks(20)
 check(hud.move_id==7 and hud.view_id==19 and hud.stick.length()>.6,"two indexed drags retained simultaneously")
 check(loc().distance_to(p)>.08 and absf(angle_difference(old_yaw,roam.yaw))>.05,"One translates while right finger orbits the camera")
 var foreign_yaw=float(roam.yaw)
 var third=look_origin+Vector2(45,28)
 touch(24,third,true);drag(24,third+Vector2(90,0),Vector2(90,0));touch(24,third,false)
 check(hud.move_id==7 and hud.view_id==19 and absf(angle_difference(foreign_yaw,roam.yaw))<.001,"third finger cannot steal the active camera or joystick")
 stop_view(true)
 await ticks(1)
 check(hud.view_id<0 and hud.move_id==7 and hud.stick.length()>.6,"cancel right finger leaves left motion held")
 p=loc()
 await ticks(12)
 check(loc().distance_to(p)>.06,"left keeps moving after right cancellation")
 stop_move()
 await ticks(22)
 p=loc()
 await ticks(20)
 check(hud.move_id<0 and hud.stick.length()<.001 and loc().distance_to(p)<.03,"release left settles without stuck motion")
 start_view()
 start_move();stick(Vector2(.8,0))
 var yaw=float(roam.yaw)
 stop_move(true)
 swipe(Vector2(-54,8))
 await ticks(5)
 check(hud.move_id<0 and hud.view_id==19 and hud.stick.length()<.001 and absf(angle_difference(yaw,roam.yaw))>.07,"reverse order: cancel left keeps camera orbit")
 stop_view()
 start_move();stick(Vector2(0,-1))
 start_view();swipe(Vector2(-12,5))
 root.propagate_notification(Node.NOTIFICATION_APPLICATION_PAUSED)
 await ticks(1)
 check(hud.move_id<0 and hud.view_id<0 and hud.stick.length()<.001,"Android-style pause notification clears both controllers")
 root.propagate_notification(Node.NOTIFICATION_APPLICATION_RESUMED)
 is_moving_touch=false
 await ticks(25)
func done():
 print("METRICS ",JSON.stringify(measurements))
 print("RESULT ",passes.size()," passed; ",failures.size()," failed: ",failures)
 quit(0 if failures.is_empty() else 1)
func pack_sample(arr:Array[float]):
 if arr.is_empty():return null
 arr.sort()
 return {"count":arr.size(),"min_mm":snappedf(arr[0]*1000,.001),"median_mm":snappedf(arr[arr.size()/2]*1000,.001),"p95_mm":snappedf(arr[clampi(ceili(arr.size()*.95)-1,0,arr.size()-1)]*1000,.001),"max_mm":snappedf(arr.back()*1000,.001)}
func stop_at(obstacle_name:String,p:Vector2,v:Vector2,n:int):
 var got=await towards(p)
 check(got,"reached approach to "+obstacle_name+" ("+str(loc())+")")
 if not got:return []
 start_move()
 world_move(v)
 await ticks(n)
 var blocked=loc()
 await ticks(35)
 var ended=loc()
 if obstacle_name=="desk tabletop":
  var control=hud.action_button
  var ok=roam.near_desk and control.is_visible_in_tree() and not control.disabled and hud.move_id==7
  if check(ok,"desk action stays available while One pushes against the desktop"):
   var before=roam.note_count
   var where=control.get_global_rect().get_center()
   touch(13,where,true);touch(13,where,false)
   await ticks(2)
   check(roam.note_count==before+1 and hud.move_id==7,"second finger can operate lamp without letting go of movement against desk")
 stop_move()
 await ticks(16)
 var index=body.get_slide_collision_count()
 measurements[obstacle_name]={"center":str(blocked),"continued_delta_m":snappedf(blocked.distance_to(ended),.0001)}
 check(blocked.distance_to(ended)<.04,obstacle_name+" actually stops sustained input")
 return [blocked,ended,index]
func route():
 # Start from actual editor entry and walk through portal under continuous input, not teleports.
 var got=await towards(Vector2(0,1.56))
 check(got,"return to a clear approach inside the studio")
 var jam=await stop_at("door jamb",Vector2(.86,1.57),Vector2.DOWN,85)
 if not jam.is_empty():check(jam[0].y<2.18 and jam[0].y>1.55,"solid jamb rejects direct passage outside the opening")
 var open=await towards(Vector2(0,1.56))
 check(open,"can step away from door jamb")
 var crossed=await towards(Vector2(0,2.88))
 check(crossed and loc().y>2.65,"One and collision body cross the one-metre doorway")
 var wall=await stop_at("hall end",Vector2(0,3.8),Vector2.DOWN,140)
 if not wall.is_empty():check(wall[0].y<5.40 and wall[0].y>4.70,"end wall blocks the player inside the corridor")
 var side=await stop_at("hall side",Vector2(0,4.35),Vector2.RIGHT,110)
 if not side.is_empty():check(side[0].x>.70 and side[0].x<1.22,"side wall blocks the player capsule")
 # At the hall edge orbit into / away from obstruction using right finger alone.
 var slim=INF;var wide=0.;var obstruction_fail=0;var probes=0;var view_shifts=0;var capsule_gap=INF
 var center:Vector2
 for j in 28:
  start_view();swipe(Vector2(70,0));stop_view()
  await ticks(8)
  var dist=float(roam.distance_now)
  slim=minf(slim,dist);wide=maxf(wide,dist)
  var eye=cam.global_position
  var shape:CollisionShape3D=body.get_child(0)
  var capsule:CapsuleShape3D=shape.shape
  var axis_half=maxf(0.,capsule.height*.5-capsule.radius)
  var centre=shape.global_position
  var nearest=Vector3(centre.x,clampf(eye.y,centre.y-axis_half,centre.y+axis_half),centre.z)
  capsule_gap=minf(capsule_gap,eye.distance_to(nearest)-capsule.radius)
  var view=-cam.global_basis.z
  var target=body.global_position+Vector3.UP*(roam.TARGET_HEIGHT*stage.pivot.scale.y)
  # Endpoint safe from obstructions in central and corner near-plane rays.
  var css=root.get_visible_rect().size
  var clear=true
  for norm in [Vector2(.5,.5),Vector2(.05,.05),Vector2(.05,.95),Vector2(.95,.05),Vector2(.95,.95)]:
   var edge=cam.project_position(css*norm,cam.near)
   if not get_cam_hit(target,edge).is_empty():clear=false
   probes+=1
  if not clear:obstruction_fail+=1
  if not cam.global_transform.is_finite():view_shifts+=1
 measurements["camera_orbit"]={"views":28,"rays":probes,"obstructed_views":obstruction_fail,"camera_capsule_min_clearance_m":snappedf(capsule_gap,.001),"min_m":snappedf(slim,.001),"max_m":snappedf(wide,.001)}
 check(wide-slim>.40 and slim<1.55,"camera shortens beside walls and expands when clear")
 check(capsule_gap>.015,"camera remains outside One’s player capsule in near-wall orbit (gap "+str(snappedf(capsule_gap,.001))+" m)")
 check(obstruction_fail==0 and view_shifts==0,"center/corners of camera near plane stay reachable in wall orbit")
 check(await towards(Vector2(0,3.46)),"walk back to corridor centre")
 check(await towards(Vector2(0,1.34)),"cross narrow doorway from the opposite direction")
 # Seek a desk action by actually approaching the furniture.
 check(not roam.near_desk,"desk action unavailable across room")
 var d=Vector2(roam.desk_point.x,roam.desk_point.z)
 check(await towards(d,260,.18),"reach workstation on foot")
 await ticks(15)
 var a=hud.get("action_button")
 var n=int(roam.note_count);var state0=roam.working
 var lighting0=float(roam.room._light.light_energy)
 var ring0=roam.room._ring.visible
 if check(roam.near_desk and is_instance_valid(a) and a.is_visible_in_tree() and not a.disabled,"desk action is offered at the workstation"):
  var ap=a.get_global_rect().get_center()
  touch(0,ap,true);touch(0,ap,false,true);await ticks(3)
  check(roam.note_count==n and roam.working==state0,"cancelled action press cannot activate the desk")
  tap(ap);await ticks(10)
  check(roam.note_count==n+1 and roam.working!=state0 and roam.room._light.light_energy>lighting0 and roam.room._ring.visible!=ring0,"desk button turns physical ring lamp/light on")
  tap(a.get_global_rect().get_center());await ticks(10)
  check(roam.note_count==n+2 and roam.working==state0 and is_equal_approx(roam.room._light.light_energy,lighting0) and roam.room._ring.visible==ring0,"desk button turns physical ring lamp/light off")
  key(KEY_E,true);key(KEY_E,false);await ticks(2)
  check(roam.note_count==n+3 and roam.working!=state0,"desktop E activates the same workstation")
 var deskstop=await stop_at("desk tabletop",d,Vector2.UP,70)
 if not deskstop.is_empty():check(deskstop[0].y>-1.6,"cannot move through desk collision")
 check(await towards(Vector2(.29,.92)),"leave workstation on foot")
 await ticks(12)
 check(not roam.near_desk and is_instance_valid(a) and (not a.is_visible_in_tree() or a.disabled),"desk action disappears after stepping away")
func run():
 if FileAccess.file_exists("user://one-look.json") or FileAccess.file_exists("user://atelier-looks-v1.json"):
  printerr("Refusing to overwrite an existing profile. Run with a fresh XDG_DATA_HOME.")
  quit(2)
  return
 root.size=Vector2i(1600,720) if OS.get_cmdline_user_args().has("wide") else Vector2i(1280,720)
 stage=load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
 root.add_child(stage)
 await ticks(2)
 if not check(is_instance_valid(stage.rig) and stage.camera.current and stage.panel.root.visible,"packaged main scene starts at One’s real editor"):
  done();return
 var panel=stage.panel
 # Pre-existing non-default figure, footwear and a named look in a private test profile.
 stage.state.name="Контроль 44"
 stage.state.foot=4
 stage.state.legLength=61
 for opt in OS.get_cmdline_user_args():
  if opt.begins_with("shoe="):stage.state.foot=int(opt.get_slice("=",1))
  if opt.begins_with("leg="):stage.state.legLength=int(opt.get_slice("=",1))
 stage.state.skin=2
 stage.state.chain=true
 stage.apply()
 panel.persist()
 panel.lookbook.draft_name="Сохранённый комплект"
 panel.lookbook.store_slot(2)
 save_state()
 var snap=stage.state.duplicate(true)
 var home_pivot=stage.pivot.position
 var source=button(panel.root,["прогул","треть","3-е","3-го","3е лицо"])
 if not check(is_instance_valid(source),"Russian third-person entry button visible in editor"):
  done();return
 tap(source.get_global_rect().get_center())
 await ticks(12)
 if not check(created(stage) and cam.current and not panel.root.visible,"touch on editor button opens the playable room with its camera"):
  done();return
 if hud.has_method("stick_center"):move_origin=hud.stick_center()
 look_origin=root.get_visible_rect().size*Vector2(.71,.49)
 check(not roam.near_desk,"no desk trigger at initial spawn")
 sample_motion=true
 await camera_relative()
 await multitouch()
 await route()
 sample_motion=false
 measurements["actor_motion"]={"physics_samples":controlled_frames,"captured_pose_frames":captured_count,"pivot_vs_capsule_max_xz_mm":snappedf(actor_err*1000,.001),"support_ankle_horizontal_per_60hz_frame":pack_sample(mid_samples),"planted_shoepoint_per_60hz_frame":pack_sample(contact_slip),"sampled_stance_sole_clearance_flat_floor":pack_sample(ground_samples),"shoe_id":stage.state.foot,"leg_length_slider":stage.state.legLength}
 check(actor_err<.04 and captured_count>70,"rig origin follows actual capsule; captured pose used during movement")
 check(ground_samples.size()>12 and ground_samples.front()>-.0035,"sampled supporting shoe sole does not penetrate the flat floor >3.5 mm")
 var exitb=hud.get("exit_button")
 if not check(is_instance_valid(exitb) and exitb.is_visible_in_tree(),"visible exit in the playable room"):
  done();return
 tap(exitb.get_global_rect().get_center())
 await ticks(15)
 check(stage.camera.current and panel.root.visible and stage.pivot.position.distance_to(home_pivot)<.001 and stage.state==snap,"editor camera, pivot, proportions, footwear, appearance restored on exit")
 check(FileAccess.get_file_as_string("user://one-look.json")==initial_look and FileAccess.get_file_as_string("user://atelier-looks-v1.json")==slot_look,"old appearance and named-look files unmodified by test mode")
 var legacy=button(panel.root,["квартира"])
 if check(is_instance_valid(legacy),"original apartment entry retained"):
  click(legacy.get_global_rect().get_center());await ticks(8)
  var home=panel.apartment
  if check(is_instance_valid(home) and home.visible and home.cam.current,"original apartment still opens"):
   home.exit_room();await ticks(4)
 for cycle in 2:
  var btn=button(panel.root,["прогул","треть","3-е","3-го","3е лицо"])
  if not is_instance_valid(btn):check(false,"missing on re-entry");continue
  click(btn.get_global_rect().get_center());await ticks(4)
  if not check(created(stage) and cam.current and loc().distance_to(Vector2(roam.room.spawn_point.x,roam.room.spawn_point.z))<.08,"fresh, single control on repeat entry "+str(cycle)):break
  if cycle==0:
   var y0=float(roam.yaw)
   mouse_orbit(look_origin,Vector2(70,-3));await ticks(2)
   check(absf(angle_difference(y0,roam.yaw))>.12,"desktop right mouse drag orbits the camera")
   var p0=loc()
   key(KEY_W,true);await ticks(46);key(KEY_W,false);await ticks(14)
   check(loc().distance_to(p0)>.38,"desktop W key moves One and releases")
   key(KEY_ESCAPE,true);key(KEY_ESCAPE,false);await ticks(6)
   check(panel.root.visible and stage.camera.current,"desktop Escape returns to the editor")
  else:
   var b=hud.get("exit_button");click(b.get_global_rect().get_center());await ticks(6)
 stage.queue_free();await ticks(4)
 var restored=load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
 root.add_child(restored);await ticks(3)
 check(restored.state==snap and restored.panel.lookbook.looks[2].name=="Сохранённый комплект","fresh main scene reloads original appearance and named look from disk")
 done()
