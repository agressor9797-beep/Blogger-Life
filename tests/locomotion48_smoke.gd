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
 stage=load("res://studio.tscn").instantiate()
 if not stage:quit(3);return
 root.add_child(stage);await physics(3)
 var button:Button
 for b in stage.panel.root.find_children("*","Button",true,false):
  if b.text=="Квартира":button=b;break
 if not button:push_error("entrance missing");quit(4);return
 await click(button.get_global_rect().get_center())
 await physics(5)
 roam=stage.roam
 expect(roam!=null and roam.cam.current,"actual button opens perspective")
 if not roam or not roam.motion or roam.motion.missing_bank:quit(5);return
 expect(roam.motion.tracks.size()>=17,"all bank tracks")
 last_sample=center;push(center,8,true);await physics(1)
 mode="slow";stick(Vector2(0,-.37));await physics(64)
 mode="normal";stick(Vector2(0,-.66));await physics(65)
 mode="release";stick(Vector2.ZERO);await physics(126)
 mode="turn-back";stick(Vector2(0,.98));await physics(97)
 mode="sprint";await tap(roam.hud.sprint_button);await physics(56)
 expect(roam.sprint,"mobile sprint switch")
 mode="stop";push(last_sample,8,false);await physics(116)
 expect(counts.get("pivot",0)>4,"recorded pivot")
 expect(counts.get("start",0)>4,"recorded start")
 expect(counts.get("slow",0)>4,"slow walk")
 expect(counts.get("walk",0)>4,"normal walk")
 expect(counts.get("fast",0)>4,"fast walk")
 expect(counts.get("run",0)>4,"run")
 expect(counts.get("stop",0)>4 and roam.motion.state_key=="idle","recorded stop and idle")
 print("STATES: ",counts," max speeds ",max_speed)
 await tap(roam.hud.exit_button);await physics(5)
 expect(stage.roam==null and stage.camera.current,"return unchanged studio")
 print("RESULT ",failures)
 quit(failures.size())
