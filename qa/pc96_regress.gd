extends SceneTree
var checks=0
var failures=0
var stage
var game
var session
var capture_dir=""
var resumed=false
var headless=false

func _initialize():
 run.call_deferred()

func check(value:bool,label:String):
 checks+=1
 if value:
  print("PASS ",label)
 else:
  failures+=1
  printerr("FAIL ",label)
 return value

func frames(n:int):
 for i in n:await process_frame

func capture(label:String):
 if headless:return
 for i in 4:await RenderingServer.frame_post_draw
 var img=root.get_texture().get_image()
 var calls=root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
 check(is_instance_valid(img) and not img.is_empty(),"Godot rendered "+label)
 if not img.is_empty() and not capture_dir.is_empty():
  var e=img.save_png(capture_dir.path_join(label+".png"))
  check(e==OK,"captured "+label)
 print("RENDER ",label," draw calls ",calls," size ",img.get_size()," disabled3D ",root.disable_3d)

func finish():
 print("PC96_ASTER_REGRESSION checks=",checks," failures=",failures," resumed=",resumed," renderer=",RenderingServer.get_current_rendering_method())
 quit(int(failures>0))

func run():
 resumed="--resume-fixture" in OS.get_cmdline_user_args()
 if not resumed:
  var old=ConfigFile.new()
  old.set_value("graphics","profile",3)
  for key in {"fps":30,"scale":1.0,"shadows":3,"textures":2,"lighting":2,"aa":2,"detail":3,"adaptive_30":true,"diagnostics_enabled":true}:
   old.set_value("graphics",key,{"fps":30,"scale":1.0,"shadows":3,"textures":2,"lighting":2,"aa":2,"detail":3,"adaptive_30":true,"diagnostics_enabled":true}[key])
  check(old.save("user://atelier-graphics.cfg")==OK,"legacy Ultra fixture written")
 headless=DisplayServer.get_name()=="headless"
 capture_dir=OS.get_environment("FIX1_CAPTURE")
 check(not ClassDB.class_exists("Motion85"),"unregistered Rust class before boot")
 check(not FileAccess.file_exists("res://native/atelier85.gdextension"),"inactive extension descriptor")
 check(ProjectSettings.get_setting("application/config/version")=="0.9.57-ivory96","96 version metadata")
 check(ProjectSettings.get_setting("application/config/name")=="Atelier Motion 84 Opt","preserved Godot save namespace")
 check(ProjectSettings.get_setting("rendering/renderer/rendering_method")=="forward_plus","Forward+ default renderer")
 if not check(change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))==OK,"actual boot.tscn entry point"):finish();return
 var deadline=Time.get_ticks_msec()+50000
 while Time.get_ticks_msec()<deadline:
  await process_frame
  if is_instance_valid(current_scene) and current_scene.scene_file_path=="res://studio.tscn":
   stage=current_scene
   await frames(8)
   break
  await create_timer(.02).timeout
 if not check(is_instance_valid(stage),"boot transitioned to studio.tscn"):finish();return
 var g=stage.graphics
 check(g.profile_index==3 and g.values.scale==1.0 and not g.values.adaptive_30,"Ultra fixed 100% after migration/reload")
 check(is_equal_approx(root.scaling_3d_scale,1.0),"actual viewport scale 100% in editor")
 check(g.values.shadows==3 and g.values.textures==2 and g.values.lighting==2 and g.values.aa==2 and g.values.detail==3,"all Ultra art settings preserved")
 var file=ConfigFile.new()
 check(file.load("user://atelier-graphics.cfg")==OK and int(file.get_value("graphics","schema",0))==3 and not file.get_value("graphics","adaptive_30",true),"native migration saved")
 game=stage.career_game
 if not check(is_instance_valid(game),"career initialized"):finish();return
 session=game.audio_session
 if not check(is_instance_valid(session) and session.title.is_visible_in_tree() and session.context=="title","title displayed"):finish();return
 check(root.disable_3d,"title suppresses hidden 3D")
 check(not ClassDB.class_exists("Motion85"),"Rust class absent after studio load")
 check(stage.hair_motion.core85==null,"hair simulation using GDScript fallback")
 check(game.is_created()==resumed,"expected save state")
 if resumed:
  check(game.life.s.profile.appearance.name=="Fix One","reloaded appearance name")
 await capture("resume-title" if resumed else "title")
 session.title._button.pressed.emit()
 await frames(10)
 if not resumed:
  check(session.context=="editor" and stage.panel.root.is_visible_in_tree() and not session.title.visible,"title play opens editor")
  check(not root.disable_3d,"editor restores 3D rendering")
  check(stage.rig.get_bone_count()>30,"One skeleton loaded")
  check(game.items.keys()==["aster","ivory"],"approved outfits present in catalog")
  check_editor_touch()
  stage.panel.navigate(4)
  stage.panel.choose("aster_color",2)
  check(stage.aster.shade==2,"editor mint selected")
  stage.state.name="Fix One"
  await capture("editor")
  game.confirm_creation()
  await frames(7)
  if not check(is_instance_valid(game.start_dialog),"creator confirmation opened"):finish();return
  var btn=game.start_dialog.find_child("SandboxMode",true,false)
  if not check(is_instance_valid(btn),"sandbox selector present"):finish();return
  btn.pressed.emit()
  game.start_dialog.confirmed.emit()
  for i in 20:await physics_frame
 else:
  for i in 20:await physics_frame
 if not check(game.is_created() and is_instance_valid(game.roam),"apartment entered"):finish();return
 check(session.context=="world" and not root.disable_3d,"world context with 3D")
 check(is_instance_valid(game.phone) and is_instance_valid(game.pc),"phone and desktop loaded")
 check(is_instance_valid(game.closet) and is_instance_valid(game.salon),"wardrobe and mirror salon loaded")
 check(stage.hair_motion.core85==null,"all motion backends remain script in world")
 check(game.shop_clothes().size()==2 and game.shop_clothes()[0].owned and not game.shop_clothes()[1].owned,"Aster owned, Ivory locked")
 check(not game.buy_clothes("Noir").ok and not game.buy_clothes("aster").ok,"no charge")
 check(game.life.s.wardrobe.owned==["aster"],"current inventory")
 check(stage.visible_footwear()==0 and not stage.parts.has("shirt") and not stage.parts.has("shorts") and not stage.parts.has("sneakers"),"no old gear")
 check(stage.aster.pieces.size()==2 and stage.aster.pieces.all(func(x):return x.visible),"two visible pieces")
 if OS.get_environment("LEGACY")=="1":
  var a=game.life._read_snapshot("user://atelier_life56.a")
  var b=game.life._read_snapshot("user://atelier_life56.b")
  var oldstate=a.state if a.revision>=b.revision else b.state
  check(game.life.s.cash==oldstate.cash,"legacy balance unchanged")
  check(game.life.s.gear==oldstate.gear,"legacy gear unchanged")
  var kept=true
  for key in stage.state:
   if key!="aster_color" and oldstate.profile.appearance.has(key) and oldstate.profile.appearance[key]!=stage.state[key]:kept=false
  check(kept,"legacy body, face, hair and name preserved")
 var before_hair=stage.state.hair
 game.salon.open()
 game.salon._choose_style((before_hair+1)%5)
 check(game.salon.pick_style==(before_hair+1)%5,"mirror changes style")
 game.salon.cancel()
 check(stage.state.hair==before_hair,"mirror cancel preserved hair")
 if not resumed:
  game.salon.open()
  game.salon._choose_style((before_hair+1)%5)
  game.salon.apply_choice()
  check(not game.salon.visible and stage.state.hair==(before_hair+1)%5,"mirror applied hairstyle")
  game.salon.open()
  game.salon._choose_style(before_hair)
  game.salon.apply_choice()
  check(stage.state.hair==before_hair,"mirror switched back")
 var prev=stage.aster.shade
 if not resumed:check(prev==2,"new game retained color")
 elif OS.get_environment("LEGACY")=="1":check(prev==0,"legacy color migrated")
 else:check(prev==3,"graphite retained")
 game.closet.open_closet()
 game.closet.dyes[1].pressed.emit()
 check(stage.aster.shade==1,"pink preview")
 game.closet.close_closet(false)
 check(stage.aster.shade==prev,"cancel preview")
 game.life.s.towel_mode=true
 game.apply_towel_mode()
 check(stage.aster.pieces.all(func(x):return not x.visible),"towel hides Aster")
 game.closet.open_closet()
 game.closet.dyes[3].pressed.emit()
 game.closet.close_closet(true)
 check(stage.aster.shade==3 and not game.towel_mode() and game.life.s.wardrobe.wear=={"aster_color":3,"outfit":"aster"},"dress after shower")
 var r=game.roam
 g.select_preset(3)
 check(g.profile_index==3 and not g.values.adaptive_30 and root.scaling_3d_scale==1.0,"Ultra reselect in apartment")
 for i in 40: await physics_frame
 check(not g._adaptive_active and root.scaling_3d_scale==1.0,"governor cannot lower Ultra during gameplay")
 g.set_adaptive_suspended(true)
 root.scaling_3d_scale=.5
 g.set_adaptive_suspended(false)
 check(root.scaling_3d_scale==1.0,"native restored after diagnostic override")
 var diag=load("res://diagnostics50.gd")
 check(diag._valid_clean_seed("native",1.0,true) and not diag._valid_clean_seed("native",.85,true),"native-only diagnostics")
 var protocol=diag._clean_protocol(false,true,1.0)
 check(protocol.allowed_scales==[1.0] and protocol.adaptive_policy==null and not protocol.pss and not protocol.diagnostic_hud,"native test profile clean and fixed")

 var fwd=RenderingServer.get_current_rendering_method()=="forward_plus"
 check(g.forward==fwd and g.values.fps==60 and Engine.max_fps==60,"desktop 60 fps preset")
 check(r.cam.environment.ssao_enabled==fwd and r.cam.environment.ssil_enabled==fwd and r.cam.environment.glow_enabled==fwd,"Ultra lighting")
 g.select_preset(0,false)
 check(not r.cam.environment.ssao_enabled and not r.cam.environment.ssil_enabled and not r.cam.environment.glow_enabled,"low cost lighting")
 g.select_preset(2,false)
 check(r.cam.environment.ssao_enabled==fwd and not r.cam.environment.ssil_enabled,"high contact shadows")
 g.set_option("fps",120)
 check(Engine.max_fps==120 and not g.values.adaptive_30,"120 fps limit")
 g.set_option("bloom",false)
 check(not r.cam.environment.glow_enabled,"independent glow")
 g.select_preset(3)
 var room=r.room
 if room.has_method("set_optimized_lighting87"):
  check(room.is_optimized_lighting87()==(not fwd),"renderer-specific light path active")
  var snapshot:Array=[]
  for node in stage.find_children("*","Light3D",true,false):
   snapshot.append([node,node.light_energy,node.light_color,node.visible,node.shadow_enabled,node.light_cull_mask])
  room.set_optimized_lighting87(false)
  check(not room.is_optimized_lighting87(),"native reference lighting accessible")
  room.set_optimized_lighting87(true)
  check(room.is_optimized_lighting87()==(not fwd),"renderer-specific lighting restored")
  var roundtrip=true
  for entry in snapshot:
   var l:Light3D=entry[0]
   roundtrip=roundtrip and is_equal_approx(l.light_energy,entry[1]) and l.light_color==entry[2] and l.visible==entry[3] and l.shadow_enabled==entry[4] and l.light_cull_mask==entry[5]
  check(roundtrip,"light values and masks restored after A/B")
  check(root.scaling_3d_scale==1.0,"light switching does not downscale")
 check_room_touch(r)
 await pc_checks(r)
 var pos=r.body.position
 if not resumed:
  r.hud.stick=Vector2(.6,.5)
  for i in 60:await physics_frame
  r.hud.stick=Vector2.ZERO
  for i in 20:await physics_frame
  check(r.body.position.distance_to(pos)>.025,"joystick walking moves One")
 check(r.body.position.is_finite(),"finite world position")
 await capture("resumed-world" if resumed else "apartment")
 check(game.life.save_game(),"save-write succeeded")
 finish()

func touch(pos:Vector2,down:bool,id:=0,canceled:=false):
 var e=InputEventScreenTouch.new()
 e.index=id
 e.position=pos
 e.pressed=down
 e.canceled=canceled
 root.push_input(e,true)

func drag_finger(pos:Vector2):
 var e=InputEventScreenDrag.new()
 e.position=pos
 root.push_input(e,true)

func check_editor_touch():
 var p:=Vector2(571,207)
 var face=stage.expression
 stage.time=0.
 stage.animate(.016)
 touch(p,true)
 touch(p,false)
 check(face.touch_left>0. and face.touch_target.x>0.,"editor touch through viewport")
 face.touch_left=0.
 touch(p,true)
 drag_finger(p+Vector2(80,0))
 touch(p,false)
 check(face.touch_left==0.,"drag returning to start ignored")
 touch(p,true)
 touch(p+Vector2(0,120),true,1)
 touch(p+Vector2(0,120),false,1)
 touch(p,false)
 check(face.touch_left==0.,"two fingers ignored")
 touch(p,true)
 touch(p,false,0,true)
 check(face.touch_left==0.,"cancel ignored")
 touch(Vector2(1112,145),true)
 touch(Vector2(1112,145),false)
 check(face.touch_left==0.,"editor pane ignored")

func check_room_touch(r):
 var p:=Vector2(840,295)
 var face=stage.expression
 var old=r.cam.global_transform
 stage.living.attention=0.
 stage.living.tidy=0.
 stage.living.walk.active=false
 stage.living.walk.weight=0.
 var axis=stage.pivot.global_basis.z
 var target=stage.pivot.global_position+Vector3.UP*1.35
 r.cam.look_at_from_position(target+axis*2.,target)
 touch(p,true)
 touch(p,false)
 check(face.touch_left>0. and face.touch_target.x>0.,"room touch with camera facing One")
 face.touch_left=0.
 var yaw=r.yaw
 touch(p,true)
 drag_finger(p+Vector2(70,0))
 touch(p,false)
 check(face.touch_left==0. and r.yaw!=yaw,"orbit preserved, no tap")
 r.yaw=yaw
 r.cam.look_at_from_position(target-axis*2.,target)
 touch(p,true)
 touch(p,false)
 check(face.touch_left==0.,"back to camera ignored")
 r.cam.global_transform=old

func key_event(physical:Key,logical:Key,down:bool):
 var ev:=InputEventKey.new()
 ev.physical_keycode=physical
 ev.keycode=logical
 ev.pressed=down
 Input.parse_input_event(ev)
 Input.flush_buffered_events()

func mouse_button(pos:Vector2,button:MouseButton,down:bool):
 var e:=InputEventMouseButton.new()
 e.button_index=button
 e.position=pos
 e.pressed=down
 root.push_input(e,true)

func pc_checks(r):
 var hud=r.hud
 check(hud.desktop and root.has_node("Desktop92"),"PC mode and window controller")
 var point=Vector2(130,550)
 var last_yaw=r.yaw
 mouse_button(point,MOUSE_BUTTON_RIGHT,true)
 var m=InputEventMouseMotion.new()
 m.relative=Vector2(56,0)
 m.position=point+m.relative
 root.push_input(m,true)
 mouse_button(m.position,MOUSE_BUTTON_RIGHT,false)
 check(r.yaw!=last_yaw and not hud.mouse_view,"orbit left of center, release")
 var dist=r.orbit_distance
 mouse_button(point,MOUSE_BUTTON_WHEEL_UP,true)
 mouse_button(point,MOUSE_BUTTON_WHEEL_UP,false)
 check(r.orbit_distance<dist,"zoom via wheel")
 var here=r.body.position
 key_event(KEY_W,0x0426,true)
 for i in 35:await physics_frame
 key_event(KEY_W,0x0426,false)
 for i in 25:await physics_frame
 check(here.distance_to(r.body.position)>.025,"physical W, Russian layout")
 key_event(KEY_P,0x0417,true)
 key_event(KEY_P,0x0417,false)
 await frames(3)
 check(game.phone.visible,"physical P opens phone")
 key_event(KEY_ESCAPE,KEY_ESCAPE,true)
 key_event(KEY_ESCAPE,KEY_ESCAPE,false)
 # Fade-out lasts 110 ms. Wait for the dismiss callback before the next Esc.
 for i in 60:
  if not game.phone.visible:break
  await process_frame
 await physics_frame
 check(not game.phone.visible,"Esc closes phone")
 key_event(KEY_ESCAPE,KEY_ESCAPE,true)
 key_event(KEY_ESCAPE,KEY_ESCAPE,false)
 await frames(3)
 check(session.menu.visible,"Esc opens menu")
 session._controls()
 await frames(3)
 check(hud.controls_open() and hud.controls_panel.sliders.size()==1,"desktop control guide")
 if not headless:
  await capture("controls")
  key_event(KEY_F11,KEY_F11,true)
  key_event(KEY_F11,KEY_F11,false)
  await frames(4)
  check(root.mode==Window.MODE_FULLSCREEN,"F11 during pause")
  key_event(KEY_F11,KEY_F11,true)
  key_event(KEY_F11,KEY_F11,false)
  await frames(4)
  check(root.mode==Window.MODE_WINDOWED,"restore window")
 hud.close_controls()
 session.resume()
 await frames(3)
 check(not hud.modal_input and not paused,"back to game")
