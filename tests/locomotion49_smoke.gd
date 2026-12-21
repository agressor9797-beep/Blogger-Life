extends SceneTree
var stage
var roam
var failures=[]
var counts={}
var counter=0
var max_speed={}
var center=Vector2(175,530)
var last_sample=Vector2.ZERO
var mode="start"
var trace=[]
var original_state={}
var before_graphics=false
func _initialize():
 root.size=Vector2i(1280,720)
 run.call_deferred()
func expect(b:bool,text: String):
 if not b:failures.append(text)
 print("48 | ",b," | ",text)
func physics(n):
 for i in n:
  await physics_frame
  if is_instance_valid(roam) and roam.motion:
   var m=roam.motion
   var key=m.state_key
   counts[key]=counts.get(key,0)+1
   max_speed[key]=maxf(max_speed.get(key,0.),m.kinematic_speed)
   counter+=1
   var bones=[]
   for b in stage.rig.get_bone_count():
    var q=stage.rig.get_bone_pose_rotation(b)
    var p=stage.rig.get_bone_pose_position(b)
    bones.append([q.x,q.y,q.z,q.w,p.x,p.y,p.z])
   var loc:Vector3=roam.body.position
   trace.append([key,m.active_clip,m.active_time,m.kinematic_speed,loc.x,loc.y,loc.z,roam.facing,bones])
   if counter%20==0:print("F ",counter," ",mode," ",key," / ",m.active_clip," @ ",m.active_time," v ",m.kinematic_speed," rate ",m.playback_rate," contact ",m.contacts," at ",roam.body.position," hip ",stage.rig.get_bone_global_pose(stage.rig.find_bone("Hips")).origin)
func push(p:Vector2,index:int,pressed:bool):
 var e=InputEventScreenTouch.new()
 e.window_id=root.get_window_id();e.position=root.get_final_transform()*p;e.index=index;e.pressed=pressed
 Input.parse_input_event(e);Input.flush_buffered_events()
func drag(p:Vector2,index:int,delta:Vector2):
 var e=InputEventScreenDrag.new()
 e.window_id=root.get_window_id();e.position=root.get_final_transform()*p;e.index=index;e.relative=root.get_final_transform().basis_xform(delta);e.screen_relative=e.relative
 Input.parse_input_event(e);Input.flush_buffered_events()
func stick(v:Vector2):
 var next=center+v*66.
 drag(next,8,next-last_sample);last_sample=next
func click(p:Vector2):
 for val in [true,false]:
  var ui=InputEventMouseButton.new()
  ui.window_id=root.get_window_id();ui.position=root.get_final_transform()*p
  ui.button_index=MOUSE_BUTTON_LEFT;ui.pressed=val
  Input.parse_input_event(ui);Input.flush_buffered_events()
  await physics(2)
func tap(b:Button):
 var p=b.get_global_rect().get_center()
 push(p,2,true);await physics(1);push(p,2,false);await physics(3)
func run():
 seed(24849)
 stage=load("res://studio.tscn").instantiate()
 if not stage:quit(3);return
 root.add_child(stage);await physics(3)
 original_state=stage.state.duplicate(true)
 var button:Button
 for b in stage.panel.root.find_children("*","Button",true,false):
  if b.text=="Квартира":button=b;break
 if not button:push_error("entrance missing");quit(4);return
 await click(button.get_global_rect().get_center())
 await physics(5)
 roam=stage.roam
 expect(roam!=null and roam.cam.current,"actual button opens perspective")
 if not roam or not roam.motion or roam.motion.missing_bank:quit(5);return
 if OS.has_environment("ASSERT_NO_RUN"):
  expect(roam.motion.tracks.size()==13,"only active walking/pivot records")
  for key in ["run01","run02","run_start","run_stop","run_to_walk"]:
   expect(not ResourceLoader.exists("res://data/mocap48/"+key+".json"),"removed gameplay resource "+key)
  expect(not "sprint_button" in roam.hud,"no retained sprint control")
 last_sample=center;push(center,8,true);await physics(1)
 mode="slow";stick(Vector2(0,-.37));await physics(64)
 mode="normal";stick(Vector2(0,-.66));await physics(65)
 mode="release";stick(Vector2.ZERO);await physics(126)
 mode="turn-back";stick(Vector2(0,.98));await physics(97)
 mode="fast";await physics(28)
 mode="stop";push(last_sample,8,false);await physics(116)
 expect(counts.get("pivot",0)>4,"recorded pivot")
 expect(counts.get("start",0)>4,"recorded start")
 expect(counts.get("slow",0)>4,"slow walk")
 expect(counts.get("walk",0)>4,"normal walk")
 expect(counts.get("fast",0)>4,"fast walk")
 expect(counts.get("run",0)==0,"walk only")
 expect(counts.get("stop",0)>4 and roam.motion.state_key=="idle","recorded stop and idle")
 print("STATES: ",counts," max speeds ",max_speed)
 var trace_path=OS.get_environment("ATELIER_TRACE49")
 if trace_path!="":
  var ticker=FileAccess.open(trace_path,FileAccess.WRITE)
  if ticker:ticker.store_string(JSON.stringify(trace))
 if is_instance_valid(stage.get("graphics")):
  await tap(roam.hud.graphics_button)
  expect(stage.graphics.is_menu_open() and roam.hud.modal_input,"real graphics touch opens modal")
  stage.graphics.close()
  await physics(2)
  expect(not roam.hud.modal_input,"closing settings returns control")
 await tap(roam.hud.exit_button);await physics(5)
 expect(stage.roam==null and stage.camera.current,"return unchanged studio")
 expect(stage.state==original_state,"unchanged editor appearance")
 print("RESULT ",failures)
 quit(failures.size())
