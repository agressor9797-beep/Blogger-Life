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
 print("BOOT_UI_RESULT checks=",checks," failures=",failures," resumed=",resumed," renderer=",RenderingServer.get_current_rendering_method())
 quit(int(failures>0))

func run():
 resumed="--resume-fixture" in OS.get_cmdline_user_args()
 headless=DisplayServer.get_name()=="headless"
 capture_dir=OS.get_environment("FIX1_CAPTURE")
 check(not ClassDB.class_exists("Motion85"),"unregistered Rust class before boot")
 check(not FileAccess.file_exists("res://native/atelier85.gdextension"),"inactive extension descriptor")
 check(ProjectSettings.get_setting("application/config/version")=="0.9.47-native-ultra86","Native Ultra 86 version metadata")
 check(ProjectSettings.get_setting("application/config/name")=="Atelier Motion 84 Opt","preserved Godot save namespace")
 check(ProjectSettings.get_setting("atelier/android/package_id")=="com.bloggerlife.atelier.nativeultra86.test","separate Android package metadata")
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
 game=stage.career_game
 if not check(is_instance_valid(game),"career initialized"):finish();return
 session=game.audio_session
 if not check(is_instance_valid(session) and session.title.is_visible_in_tree() and session.context=="title","title displayed"):finish();return
 check(root.disable_3d,"title suppresses hidden 3D")
 check(not ClassDB.class_exists("Motion85"),"Rust class absent after studio load")
 check(stage.hair_motion.core85==null and stage.hem.core85==null and stage.knit84.core85==null,"all three simulations using GDScript fallback")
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
  check(game.items.has("kittydreams") and game.items.has("pinkcozy"),"approved outfits present in catalog")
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
 check(stage.hair_motion.core85==null and stage.hem.core85==null and stage.knit84.core85==null,"all motion backends remain script in world")
 if not resumed:
  stage.graphics.select_preset(3,true)
  await frames(4)
 check(stage.graphics.profile_index==3,"Ultra selected (and restored across restart)")
 check(is_equal_approx(float(stage.graphics.values.scale),1.0),"saved Ultra is native 100%")
 check(not bool(stage.graphics.values.adaptive_30),"Ultra adaptive downscaler disabled")
 check(is_equal_approx(root.scaling_3d_scale,1.0),"actual engine Viewport 3D scale 1.0")
 var r=game.roam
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
