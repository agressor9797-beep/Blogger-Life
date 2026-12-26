extends SceneTree
# Real Godot Compatibility viewport capture, authentic joysticks, cycle and career appearance.
# Only the route's initial position and camera orbit are chosen for framing.
var stage
var g
var roam
var sal
var out:=OS.get_environment("MIRROR_QA_OUT")
var first:=0
var marks:Dictionary={}
var recording:=true
var counter:Dictionary={}
func _initialize():run.call_deferred()
func ticks(n:int):
 for i in n:await physics_frame
func snap(name:String):
 await process_frame;await RenderingServer.frame_post_draw
 var img:=root.get_texture().get_image()
 if img==null or img.is_empty():push_error("No image "+name);quit(2);return
 img.save_png(out.path_join(name+".png"))
func sequence(key:String,n:int,stick:Vector2=Vector2.ZERO):
 marks[key]=first
 for i in n:
  if is_instance_valid(roam):roam.hud.stick=stick
  await process_frame;await RenderingServer.frame_post_draw
  var img:=root.get_texture().get_image()
  if img==null or img.is_empty():push_error("Empty frame "+key);quit(2);return
  img.save_jpg(out.path_join("frames/%05d.jpg"%first),.94);first+=1
 if is_instance_valid(roam):roam.hud.stick=Vector2.ZERO
func button(n,name:String):
 var b:Button=n.find_child(name,true,false)
 if not is_instance_valid(b) or not b.is_visible_in_tree() or b.disabled:push_error("Unavailable native button "+name);quit(2);return
 b.pressed.emit()
func open_salon()->bool:
 if g.nearby!="mirror" or not roam.hud.action_button.is_visible_in_tree():return false
 roam.hud.action_button.pressed.emit()
 return sal.visible
func run():
 if out.is_empty() or not DirAccess.dir_exists_absolute(out.path_join("frames")):quit(2);return
 stage=load("res://studio.tscn").instantiate();root.add_child(stage);await process_frame
 g=stage.career_game
 if g.is_created():push_error("Refusing to overwrite an existing profile");quit(2);return
 g.audio_session.title._button.pressed.emit();await process_frame
 stage.state.name="One";stage.apply();g.confirm_creation();await process_frame;button(g.start_dialog,"SandboxMode");g.start_dialog.confirmed.emit();await ticks(7)
 roam=g.roam;sal=g.salon
 g.life.real_seconds_per_game_hour=1e6
 if g.buy_clothes("kittydreams").ok:
  stage.panel.lookbook.apply_item(stage.state,g.items.kittydreams);stage.apply();g.save_wear()
 var mirror=roam.room.get_node_or_null("BedroomMirror")
 if not is_instance_valid(mirror):push_error("Real BedroomMirror prop missing");quit(2);return
 var c0=int(mirror.capture_count);await ticks(30);counter["capture_requests_at_spawn_30_physics_ticks"]=int(mirror.capture_count)-c0
 roam.body.position=Vector3(-2.12,0,.49);roam.facing=0.;roam.yaw=-2.76;roam.pitch=.11;roam.orbit_distance=1.92;await ticks(12)
 var dir:=Vector3.BACK.rotated(Vector3.UP,-float(roam.movement_yaw()))*.85
 await sequence("approach",16,Vector2(dir.x,dir.z))
 await sequence("prompt",15)
 await snap("01-zercalo")
 counter["capture_requests_after_approach"]=int(mirror.capture_count);counter["reflective_face_in_frustum"]=roam.cam.is_position_in_frustum(mirror.PLANE)
 counter["actual_camera_position"]=str(roam.cam.global_position);counter["body_position"]=str(roam.body.position)
 counter["last_reflection_beat"]=bool(mirror.live)
 if is_instance_valid(mirror.cap):
  await RenderingServer.frame_post_draw
  var refl=mirror.cap.get_texture().get_image()
  if refl and not refl.is_empty():refl.save_png(out.path_join("reflection-buffer.png"));counter["actor_texture"]=str(refl.get_size())
 var through=int(mirror.capture_count)

 if not open_salon():push_error("Mirror prompt absent: "+str(g.nearby));quit(2);return
 await sequence("original",18)
 button(sal,"MirrorStyle1");button(sal,"MirrorHue3");await sequence("temporary",17)
 button(sal,"MirrorTurnRight");await sequence("temporary-side",12)
 counter["capture_requests_modal_before_cancel"]=int(mirror.capture_count)-through
 button(sal,"MirrorCancel");await sequence("cancelled",18)
 if not open_salon():quit(2);return
 await sequence("reopened-original",15)
 button(sal,"MirrorStyle2");button(sal,"MirrorHue5");await sequence("bob-selected",24)
 await snap("02-choose")
 button(sal,"MirrorApply");await sequence("applied",18)
 if stage.state.hair!=2 or stage.state.hue!=5:push_error("Apply did not reach actual One");quit(2);return
 await snap("03-saved")
 # Store a checkpoint, rebuild the shipping scene and continue via its normal title button.
 var result:=FileAccess.open(out.path_join("marks.json"),FileAccess.WRITE);result.store_string(JSON.stringify(marks));result.close()
 stage.queue_free();await process_frame;await process_frame;roam=null;stage=load("res://studio.tscn").instantiate();root.add_child(stage);await ticks(4);g=stage.career_game
 if not g.is_created() or stage.state.hair!=2 or stage.state.hue!=5:push_error("Cold scene failure");quit(2);return
 await sequence("restart",16)
 g.audio_session.title._button.pressed.emit();await ticks(8);roam=g.roam;sal=g.salon
 # Revisit same station after a genuine cold reload of character data, not a staged mesh.
 roam.body.position=Vector3(-2.12,0,1.48);roam.yaw=-2.76;roam.facing=0.;roam.pitch=.11;roam.orbit_distance=1.92;await ticks(10)
 await sequence("after-reload",14)
 if not open_salon():quit(2);return
 await sequence("persisted",24);await snap("04-after-reload")
 result=FileAccess.open(out.path_join("marks.json"),FileAccess.WRITE);result.store_string(JSON.stringify(marks));result.close()
 result=FileAccess.open(out.path_join("capture-stats.json"),FileAccess.WRITE);result.store_string(JSON.stringify(counter,"  "));result.close()
 print("NATIVE_CAPTURE ",first," frames: ",marks," ",counter)
 stage.queue_free();await process_frame;await process_frame;quit()
