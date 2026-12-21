extends SceneTree
# Simulated, indexed events through the same Input and actual UI used by players.
# Physics checks are observational: no teleports, asset swaps, forced pose or camera rewrites.
const LOOK_TITLE="Старый сохранённый компл" # #45 editor truncates labels to 24 characters
const SOLE=preload("res://sole_profiles.gd")
var stage
var room
var roam
var hud
var body:CharacterBody3D
var cam:Camera3D
var switch_count=0
var frame_count=0
var clear_probes=0
var collision_views=0
var first_bad={}
var max_ankle=0.0
var max_knee=0.0
var switch_ankle=0.0
var switch_knee=0.0
var ground_min=INF
var wall_inside=0
var actor_offset=0.
var actor_sample=0
var passes:Array[String]=[]
var failures:Array[String]=[]
var metrics={}
var records=[]
var name_of_case=""
var measuring=false
var m_origin=Vector2.ZERO
var m_pos=Vector2.ZERO
var v_origin=Vector2.ZERO
var v_pos=Vector2.ZERO
var held=false
var held_cam:Basis
var pitch_above_limit=0
var sample_invisible=0
var max_cam_rotation_deg=0.
var rapid_cam_frames=[]
var prev_cam_dir=Vector3.ZERO
var indices=[]
var prev={}
var save_state={}
var save_text=""
var look_text=""
func _initialize():call_deferred("run")
func check(v:bool,n:String):
 if v:passes.append(n);print("PASS ",n)
 else:failures.append(n);printerr("FAIL ",n)
 return v
func btn(label:String)->Button:
 for n in stage.find_children("*","Button",true,false):
  if n.is_visible_in_tree() and not n.disabled and n.text==label:return n
 return null
func touch(p:Vector2,down:bool,id:int=0,cancelled:bool=false):
 var a=InputEventScreenTouch.new()
 a.index=id;a.pressed=down;a.canceled=cancelled;a.window_id=root.get_window_id();a.position=root.get_final_transform()*p
 Input.parse_input_event(a);Input.flush_buffered_events()
func drag(p:Vector2,rel:Vector2,id:int):
 var a=InputEventScreenDrag.new()
 a.index=id;a.window_id=root.get_window_id();a.position=root.get_final_transform()*p;a.relative=root.get_final_transform().basis_xform(rel);a.screen_relative=a.relative
 Input.parse_input_event(a);Input.flush_buffered_events()
func tap(p:Vector2):
 touch(p,true);touch(p,false)
func click(p:Vector2):
 # Real default desktop GUI click with press and release preserved.
 for down in [true,false]:
  var t=InputEventMouseButton.new()
  t.button_index=MOUSE_BUTTON_LEFT;t.position=p;t.global_position=p;t.pressed=down;t.button_mask=MOUSE_BUTTON_MASK_LEFT if down else 0
  root.push_input(t,true)
func mouse_orbit(at:Vector2,v:Vector2):
 var d=InputEventMouseButton.new()
 d.window_id=root.get_window_id();d.button_index=MOUSE_BUTTON_RIGHT;d.position=at;d.global_position=at;d.pressed=true;d.button_mask=MOUSE_BUTTON_MASK_RIGHT
 root.push_input(d,true)
 var m=InputEventMouseMotion.new()
 m.position=at+v;m.global_position=m.position;m.relative=v;m.screen_relative=v;m.button_mask=MOUSE_BUTTON_MASK_RIGHT
 root.push_input(m,true)
 var u=InputEventMouseButton.new()
 u.button_index=MOUSE_BUTTON_RIGHT;u.position=m.position;u.global_position=u.position;u.pressed=false;u.button_mask=0
 root.push_input(u,true)
func key(code:int,down:bool):
 var t=InputEventKey.new()
 t.keycode=code;t.physical_keycode=code;t.pressed=down;t.window_id=root.get_window_id()
 Input.parse_input_event(t);Input.flush_buffered_events()
func left_down():
 if held:return
 held=true;m_origin=hud.stick_center();m_pos=m_origin;held_cam=cam.global_basis
 touch(m_origin,true,2)
func stick(v:Vector2):
 var b=m_origin+v*hud.touch_radius
 drag(b,b-m_pos,2);m_pos=b
func left_up(cancel=false):
 if not held:return
 touch(m_pos,false,2,cancel);held=false
func right_down():
 v_origin=hud.size*Vector2(.73,.41);v_pos=v_origin
 touch(v_origin,true,7)
func orbit(d:Vector2):
 drag(v_pos+d,d,7);v_pos+=d
func right_up(cancel=false):touch(v_pos,false,7,cancel)
func xz(v:Vector3)->Vector2:return Vector2(v.x,v.z)
func pos()->Vector2:return xz(body.global_position)
func steer(v:Vector2,power:float):
 var f=xz(-held_cam.z).normalized()
 var r=xz(held_cam.x).normalized()
 stick(Vector2(v.dot(r),-v.dot(f)).limit_length(1.)*power)
func ticks(n:int):
 for i in n:
  await physics_frame
  if measuring:sample()
func until(label:String,to:Vector2,power:float=.93,n:int=460,radius:float=.13)->bool:
 name_of_case=label
 left_down();var hit=false
 for i in n:
  var left=to-pos()
  if left.length()<radius:hit=true;break
  steer(left.normalized(),power if left.length()>.23 else power*.55)
  await ticks(1)
 left_up()
 await ticks(18)
 metrics[label]={"arrived":hit,"to":str(to),"end":str(pos())}
 return hit
func deadend(label:String,at:Vector2,dir:Vector2,run_frames:int=112)->bool:
 if not (await until("approach "+label,at)):return check(false,"Couldn't approach barrier "+label+" from "+str(pos()))
 name_of_case=label;left_down()
 steer(dir,1.)
 await ticks(run_frames)
 var a=pos();var coll=body.get_slide_collision_count()
 await ticks(40)
 var d=a.distance_to(pos())
 left_up();await ticks(14)
 metrics[label]={"rest":str(pos()),"held_drift_m":d,"contact_count":coll}
 return check(d<.025 and coll>0,label+" blocks movement physically under sustained input")
func ray(a:Vector3,b:Vector3)->Dictionary:
 var q=PhysicsRayQueryParameters3D.create(a,b,1,[body.get_rid()])
 q.hit_from_inside=true
 return body.get_world_3d().direct_space_state.intersect_ray(q)
func sample_camera():
 if not body.global_transform.is_finite() or not cam.global_transform.is_finite():
  wall_inside+=1
  if first_bad.is_empty():first_bad={"case":name_of_case,"cam_invalid":true}
  return
 var pointing=cam.global_basis.z
 if not prev_cam_dir.is_zero_approx():
  var delta=rad_to_deg(prev_cam_dir.angle_to(pointing))
  max_cam_rotation_deg=maxf(max_cam_rotation_deg,delta)
  if delta>35.:rapid_cam_frames.append([frame_count,name_of_case,snappedf(delta,.01)])
 prev_cam_dir=pointing
 if absf(pointing.y)>sin(.70):pitch_above_limit+=1
 if not stage.pivot.visible:sample_invisible+=1
 var eye=cam.global_position
 var target=body.global_position+Vector3.UP*(roam.TARGET_HEIGHT*stage.pivot.scale.y)
 var css=root.get_visible_rect().size
 var bb=body.get_child(0)
 if bb is CollisionShape3D and bb.shape is CapsuleShape3D and stage.pivot.visible:
  var cy:Vector3=bb.global_position
  var half:float=maxf(0.,bb.shape.height*.5-bb.shape.radius)
  var nearest=Vector3(cy.x,clampf(eye.y,cy.y-half,cy.y+half),cy.z)
  if eye.distance_to(nearest)<bb.shape.radius-.012:wall_inside+=1
 var obstructed=false
 for norm in [Vector2(.5,.5),Vector2(.05,.05),Vector2(.05,.95),Vector2(.95,.05),Vector2(.95,.95)]:
  var edge=cam.project_position(css*norm,cam.near)
  var hit=ray(target,edge)
  if not hit.is_empty():
   obstructed=true
   if first_bad.is_empty():first_bad={"tick":frame_count,"case":name_of_case,"body":str(body.position),"camera":str(eye),"hit":str(hit.position)}
  clear_probes+=1
 if obstructed:collision_views+=1
func sample():
 frame_count+=1
 sample_camera()
 var w=stage.living.walk
 var origin=body.global_position;var rig:Skeleton3D=stage.rig
 actor_offset=maxf(actor_offset,xz(origin-stage.pivot.global_position).length())
 if not w.data_pose:
  prev.clear()
  return
 actor_sample+=1
 var points=[]
 for id in indices:points.append(rig.global_transform*rig.get_bone_global_pose(id).origin)
 var current=[]
 for v in 2:
  var k=v*3
  current.append(rad_to_deg((points[k+1]-points[k]).angle_to(points[k+2]-points[k+1])))
 var e=1-int(w.lifted)
 var angle=rig.get_bone_global_pose(indices[e*3+2])
 var slope=(rig.global_basis.orthonormalized()*angle.basis.orthonormalized()*rig.get_bone_global_rest(indices[e*3+2]).basis.orthonormalized().inverse()).orthonormalized()
 var sc=stage.pivot.global_transform.basis.get_scale().y
 if w.weight>.96 and w.sample_u>.22 and w.sample_u<.74:
  for v in SOLE.terrain_points[SOLE.kind(stage.state.foot)][e]:
   var at=points[e*3+2]+slope*v*sc
   ground_min=minf(ground_min,at.y)
 if not prev.is_empty():
  var a=maxf((points[2]-prev.points[2]).length(),(points[5]-prev.points[5]).length())*1000.
  var k=maxf(absf(current[0]-prev.angles[0]),absf(current[1]-prev.angles[1]))
  max_ankle=maxf(max_ankle,a);max_knee=maxf(max_knee,k)
  if e!=prev.support or w.sample_u<float(prev.phase)-.25:
   switch_ankle=maxf(switch_ankle,a);switch_knee=maxf(switch_knee,k);switch_count+=1
  if a>90. or k>19.:records.append([frame_count,name_of_case,a,k])
 prev={"points":points,"angles":current,"support":e,"phase":w.sample_u}
func is_room()->bool:
 roam=stage.get("roam")
 if not is_instance_valid(roam):return false
 room=roam.room;body=roam.body;cam=roam.cam;hud=roam.hud
 return is_instance_valid(room) and is_instance_valid(cam) and is_instance_valid(body) and is_instance_valid(hud)
func entry(tab:String,mouse=false)->bool:
 var loc=btn(tab)
 if loc==null:return check(false,"missing editor tab "+tab)
 if mouse:click(loc.get_global_rect().get_center())
 else:tap(loc.get_global_rect().get_center())
 await ticks(5)
 check(btn("Прогулка")==null,"no alternate «Прогулка» entry in "+tab)
 var door=btn("Квартира")
 if door==null:return check(false,"missing apartment button in "+tab)
 if mouse:click(door.get_global_rect().get_center())
 else:tap(door.get_global_rect().get_center())
 await ticks(10)
 if not check(is_room(),"actual «Квартира» opens third-person mode from "+tab):return false
 var offset=xz(cam.global_position-body.global_position)
 var facing=Vector2(sin(roam.facing),cos(roam.facing))
 check(cam.current and root.get_camera_3d()==cam and cam.projection==Camera3D.PROJECTION_PERSPECTIVE and offset.length()>.3 and offset.normalized().dot(facing)<-.75,"direct perspective spawn behind One from "+tab)
 var world_cameras=stage.find_children("*","Camera3D",true,false)
 var alternatives=[]
 for c in world_cameras:
  if c!=stage.camera and c!=cam and c.is_inside_tree():alternatives.append(c)
 check(alternatives.is_empty(),"no old apartment camera instantiated")
 return true
func leave():
 measuring=false
 tap(hud.exit_button.get_global_rect().get_center())
 await ticks(8)
 check(stage.panel.root.visible and stage.camera.current and not is_instance_valid(stage.get("roam")),"return restores editor and disposes playable room")
func burst_input():
 name_of_case="simultaneous movement and orbit"
 var y0=float(roam.yaw)
 var p0=pos()
 left_down();stick(Vector2.UP)
 await ticks(8)
 right_down();orbit(Vector2(51,-19))
 await ticks(14)
 check(hud.move_id==2 and hud.view_id==7 and pos().distance_to(p0)>.09 and absf(angle_difference(y0,roam.yaw))>.10,"indexed touches move and orbit concurrently")
 right_up(true)
 check(hud.move_id==2 and hud.view_id<0,"cancelling camera finger does not stop joystick")
 await ticks(5)
 right_down();left_up(true)
 check(hud.move_id<0 and hud.view_id==7,"cancelling joystick does not drop orbit")
 right_up()
 await ticks(18)
 left_down();stick(Vector2.RIGHT);right_down()
 root.propagate_notification(Node.NOTIFICATION_APPLICATION_PAUSED)
 await ticks(1)
 check(hud.move_id<0 and hud.view_id<0 and hud.stick.is_zero_approx(),"simulated Android pause clears both touch owners")
 held=false
 root.propagate_notification(Node.NOTIFICATION_APPLICATION_RESUMED)
 await ticks(10)
func lights():
 var list=[]
 for l in stage.find_children("*","Light3D",true,false):
  if l.is_inside_tree() and l.is_visible_in_tree():list.append([l.light_energy,l.light_color])
 if cam.environment!=null:list.append([cam.environment.ambient_light_energy,cam.environment.ambient_light_color])
 return list
func lights_near(a:Array,b:Array,tol:float=.008)->bool:
 if a.size()!=b.size():return false
 for j in a.size():
  if absf(a[j][0]-b[j][0])>tol:return false
  var x:Color=a[j][1];var y:Color=b[j][1]
  if maxf(absf(x.r-y.r),maxf(absf(x.g-y.g),absf(x.b-y.b)))>tol:return false
 return true
func go_home():
 var lamp=hud.get("light_button")
 if not check(is_instance_valid(lamp) and lamp.is_visible_in_tree(),"day/evening control is visible"):return
 var day=roam.evening;var values=lights()
 tap(lamp.get_global_rect().get_center());await ticks(30)
 check(roam.evening!=day and lights()!=values,"night/day control changes actual apartment lighting")
 tap(lamp.get_global_rect().get_center());await ticks(100)
 check(roam.evening==day and lights_near(lights(),values),"day/evening lighting restored on toggle back")
 for n in ["Thigh.L","Shin.L","Foot.L","Thigh.R","Shin.R","Foot.R"]:
  indices.append(stage.rig.find_bone(n))
 if indices.has(-1):check(false,"missing legacy MoCap bone");return
 measuring=true
 await burst_input()
 check(await until("kitchen approach",Vector2(1.87,-.58)),"can reach and actually walk in the kitchen")
 await deadend("kitchen cabinetry",Vector2(1.87,-.58),Vector2.UP,102)
 check(await until("return from kitchen",Vector2(1.24,.47)),"can leave kitchen")
 check(await until("desk",Vector2(.32,-.87)),"can walk to working desk")
 var d=hud.action_button
 if check(roam.near_desk and is_instance_valid(d) and d.is_visible_in_tree(),"desk action appears when One approaches"):
  var on=roam.working;var cnt=roam.note_count;var light=lights()
  tap(d.get_global_rect().get_center());await ticks(12)
  check(roam.working!=on and roam.note_count==cnt+1 and lights()!=light,"touch toggles real ring/desk light")
  key(KEY_E,true);key(KEY_E,false);await ticks(10)
  check(roam.working==on and roam.note_count==cnt+2,"keyboard E toggles same desk")
 check(await until("central transit",Vector2(-.87,.55)),"reaches bedroom entrance from common space")
 check(await until("bedroom doorway west",Vector2(-1.70,.55)),"crosses bedroom door left")
 check(await until("bedside",Vector2(-2.13,.46)),"walks up to bed in bedroom")
 await deadend("bed collision",Vector2(-2.12,-.15),Vector2.LEFT,103)
 check(await until("bedroom doorway east",Vector2(-.88,.55)),"returns through bedroom door")
 check(await until("living room and entry landing",Vector2(.25,3.17)),"can walk to the entry landing")
 await deadend("exterior entrance wall",Vector2(.25,3.17),Vector2.DOWN,97)
 check(await until("bath common side",Vector2(1.62,2.22)),"arrives at bathroom approach")
 check(await until("bathroom door",Vector2(2.42,2.22)),"crosses bathroom door")
 check(await until("bathroom interior",Vector2(3.13,2.22)),"can walk in bathroom")
 var wall_target=Vector2(3.50,2.22)
 await deadend("bath itself",wall_target,Vector2.RIGHT)
 name_of_case="continuous hallway/wall orbit"
 var min_boom=INF;var max_boom=0.;var pitch=0.;var avatar_hidden=0
 for i in 35:
  right_down();orbit(Vector2(54,0));right_up()
  await ticks(4)
  var camera_pitch=asin(clampf(absf(cam.global_basis.z.y),0.,1.))
  pitch=maxf(pitch,camera_pitch)
  min_boom=minf(min_boom,cam.global_position.distance_to(body.global_position+Vector3.UP*(roam.TARGET_HEIGHT*stage.pivot.scale.y)))
  max_boom=maxf(max_boom,cam.global_position.distance_to(body.global_position+Vector3.UP*(roam.TARGET_HEIGHT*stage.pivot.scale.y)))
  if not stage.pivot.visible:avatar_hidden+=1
 right_down();orbit(Vector2(0,320));right_up();await ticks(9)
 var camera_pitch=asin(clampf(absf(cam.global_basis.z.y),0.,1.))
 pitch=maxf(pitch,camera_pitch)
 check(cam.projection==Camera3D.PROJECTION_PERSPECTIVE and pitch<.70,"orbit cannot reach a top-down pose, even against a wall")
 metrics["wall_orbit"]={"minimum_distance_m":min_boom,"maximum_distance_m":max_boom,"observed_pitch_deg":rad_to_deg(pitch),"avatar_hidden_at_sampled_views":avatar_hidden}
 # Release extreme pitch before walking back. No camera state mutation.
 right_down();orbit(Vector2(0,-95));right_up();await ticks(8)
 # Bathroom traversal from the far rim via center/door, not through joinery.
 check(await until("bathroom interior return",Vector2(3.13,2.22)),"moves away from bathroom wall")
 check(await until("bathroom exit",Vector2(1.55,2.22)),"can walk back through bathroom doorway")
 check(await until("finish",Vector2(.40,1.02)),"route ends where play began, no old top view")
 measuring=false
func snapshot_saves():
 save_state=stage.state.duplicate(true)
 save_text=FileAccess.get_file_as_string("user://one-look.json")
 look_text=FileAccess.get_file_as_string("user://atelier-looks-v1.json")
func exported_fixture():
 stage.state.name="Проверка 46"
 stage.state.foot=0 if OS.get_cmdline_user_args().has("bare") else 4
 stage.state.skin=2
 stage.state.chest=61
 stage.state.legLength=15 if OS.get_cmdline_user_args().has("bare") else 71
 stage.state.chain=true
 stage.apply()
 var ok=stage.panel.persist()
 stage.panel.lookbook.draft_name="Старый сохранённый комплект"
 stage.panel.lookbook.store_slot(2)
 return ok
func run():
 root.size=Vector2i(2048,921) if OS.get_cmdline_user_args().has("wide") else Vector2i(1280,720)
 var scene=ProjectSettings.get_setting("application/run/main_scene")
 var src_save=OS.get_environment("ATELIER46_PRESERVE_FIXTURE")
 if src_save!="":
  for name in ["one-look.json","atelier-looks-v1.json"]:
   if FileAccess.file_exists("user://"+name) or not FileAccess.file_exists(src_save+"/"+name):
    printerr("Missing #45 fixture or targeted profile already has saves.");quit(2);return
  for name in ["one-look.json","atelier-looks-v1.json"]:
   if DirAccess.copy_absolute(src_save+"/"+name,OS.get_user_data_dir()+"/"+name)!=OK:
    printerr("Couldn't copy #45 fixture");quit(2);return
 stage=load(scene).instantiate()
 root.add_child(stage)
 await ticks(8)
 print("PROJECT ",ProjectSettings.get_setting("application/config/version")," RES ",root.size," USER ",OS.get_user_data_dir())
 var opts=OS.get_cmdline_user_args()
 if "save45" in opts:
  if FileAccess.file_exists("user://one-look.json"):printerr("Seed profile is not empty.");quit(2);return
  check(exported_fixture(),"saved appearance and named outfit using real #45 editor")
  quit(0 if failures.is_empty() else 1);return
 if "import45" in opts:
  check(stage.state.name=="Проверка 46" and stage.state.legLength==71 and stage.panel.lookbook.looks[2]!=null and stage.panel.lookbook.looks[2].name==LOOK_TITLE,"existing #45 save loads unchanged on #46")
 else:
  if FileAccess.file_exists("user://one-look.json") or FileAccess.file_exists("user://atelier-looks-v1.json"):
   printerr("Refusing to overwrite an existing profile. Use a fresh XDG_DATA_HOME.");quit(2);return
  check(exported_fixture(),"save fixture written through real editor")
 snapshot_saves()
 for tab in ["Лицо","Волосы","Тело","Стиль","Общее"]:
  if await entry(tab,tab=="Волосы"):
   if tab=="Общее" and not ("entry-only" in opts):
    await go_home()
   if tab=="Волосы":
    var y=float(roam.yaw)
    mouse_orbit(hud.size*Vector2(.74,.42),Vector2(65,0));await ticks(4)
    check(absf(angle_difference(y,roam.yaw))>.1,"desktop right mouse orbits camera")
    var p=pos();key(KEY_W,true);await ticks(43);key(KEY_W,false);await ticks(13)
    check(p.distance_to(pos())>.3,"desktop W key moves One")
    key(KEY_ESCAPE,true);key(KEY_ESCAPE,false);await ticks(9)
    check(stage.panel.root.visible and stage.camera.current and not is_instance_valid(stage.get("roam")),"Escape restores editor")
   else:
    await leave()
 check(FileAccess.get_file_as_string("user://one-look.json")==save_text and FileAccess.get_file_as_string("user://atelier-looks-v1.json")==look_text,"entering and leaving does not mutate appearance or named outfit")
 check(stage.state==save_state,"editor state matches original after all visit cycles")
 stage.queue_free();await ticks(5)
 stage=load(scene).instantiate();root.add_child(stage);await ticks(6)
 check(stage.state==save_state and stage.panel.lookbook.looks[2]!=null and stage.panel.lookbook.looks[2].name==LOOK_TITLE,"fresh main scene reloads original appearance and outfit")
 if "entry-only" in opts:
  print("RESULT ",passes.size()," passed; ",failures.size()," failed: ",failures)
  quit(0 if failures.is_empty() else 1);return
 metrics["camera_continuous"]={"frames":frame_count,"rays":clear_probes,"hit_frames":collision_views,"camera_in_visible_capsule_frames":wall_inside,"avatar_hidden_frames":sample_invisible,"frames_pitch_over_40_degrees":pitch_above_limit,"max_camera_rotation_per_tick_deg":max_cam_rotation_deg,"camera_rotation_over_35_deg":rapid_cam_frames,"first_hit":first_bad}
 metrics["mocap"]={"captured_frames":actor_sample,"switches":switch_count,"max_ankle_mm":max_ankle,"max_knee_deg":max_knee,"switch_ankle_mm":switch_ankle,"switch_knee_deg":switch_knee,"support_min_floor_mm":ground_min*1000.,"pivot_capsule_error_mm":actor_offset*1000.,"notable_frames":records}
 check(frame_count>350 and collision_views==0 and wall_inside==0,"camera rays safe on every sampled frame while crossing walls and furniture")
 check(pitch_above_limit==0,"no top-down fallback on any sampled frame")
 check(actor_sample>240 and switch_count>10 and actor_offset<.018,"same captured gait follows physical motion and passes foot phase")
 check(switch_ankle<75. and switch_knee<23. and max_ankle<105. and max_knee<24.,"retargeted gait has no large pose snaps on the apartment route")
 check(ground_min>=-.003,"supporting shoes do not clip the floor")
 print("METRICS ",JSON.stringify(metrics))
 print("RESULT ",passes.size()," passed; ",failures.size()," failed: ",failures)
 quit(0 if failures.is_empty() else 1)
