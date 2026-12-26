extends SceneTree
# Real Godot actor, wardrobe, creator and career. Private data directory is required.
const Salon=preload("res://career/mirror_salon.gd")
const Life=preload("res://career/life.gd")
var passed:=0
var failed:=0
func check(ok:bool,what:String):
 if ok:passed+=1;print("PASS ",what)
 else:failed+=1;printerr("FAIL ",what)
func ticks(n:=2):
 for i in n:await process_frame
func push(p:Node,id:String):
 var c=p.find_child(id,true,false)
 if not c is Button or not c.is_visible_in_tree() or c.disabled:check(false,"missing button "+id);return
 c.pressed.emit()
func _initialize():run.call_deferred()
func run():
 var stage=load("res://studio.tscn").instantiate();root.add_child(stage);await ticks(2)
 var g=stage.career_game
 if g.is_created():printerr("Refusing to overwrite an existing profile.");quit(2);return
 var save="user://mirror-test-"+str(Time.get_ticks_usec());g.life.save_path=save
 g.audio_session.title._button.pressed.emit();await ticks(2)
 stage.state.name="Тест зеркала";stage.state.waist=60;stage.state.ombre=27;stage.apply()
 g.confirm_creation();await ticks();push(g.start_dialog,"SandboxMode");g.start_dialog.confirmed.emit();await ticks(5)
 check(is_instance_valid(g.roam),"normal title, creator and world")
 if not is_instance_valid(g.roam):quit(2);return
 var existing=g.get("salon")
 var salon=existing
 if not is_instance_valid(salon):
  salon=Salon.new();g.closet.get_parent().add_child(salon);salon.setup(g)
 var start:Dictionary=stage.state.duplicate(true)
 var appearance:Dictionary=g.life.s.profile.appearance.duplicate(true)
 var wear:Dictionary=g.life.s.wardrobe.duplicate(true)
 var balance:int=g.life.s.cash
 if is_instance_valid(existing):
  g.roam.body.position=g.roam.career_actions.SITES["mirror"][0];await physics_frame;await ticks(3)
  g.roam.hud.action_button.pressed.emit()
 else:salon.open()
 await ticks(5)
 check(salon.visible and salon.portrait.subjects>=3,"live mesh portrait at mirror")
 check(salon.portrait.styles.material!=stage.styles.material,"portrait shader not shared with live One")
 for i in range(stage.styles.NAMES.size()):
  push(salon,"MirrorStyle%d"%i)
  check(i==salon.portrait.styles.current and salon.portrait.hair.mesh==salon.portrait.styles.cached_meshes[i],"style %d shown in real mesh"%i)
 for i in range(stage.hairs.size()):
  push(salon,"MirrorHue%d"%i)
  check(i==salon.pick_hue and salon.portrait.styles.material.get_shader_parameter("tint").is_equal_approx(Color(stage.hairs[i])),"dye %d uses real hair shader"%i)
 check(stage.state==start and g.life.s.profile.appearance==appearance,"no live or authoritative look mutation in preview")
 var ori:Transform3D=salon.portrait.cam.transform
 push(salon,"MirrorTurnRight");check(ori!=salon.portrait.cam.transform,"right rotation")
 push(salon,"MirrorTurnLeft");check(ori.is_equal_approx(salon.portrait.cam.transform),"left rotation")
 var disk=Life.new();disk.save_path=save;disk.autosave=false
 g.life.save_game()
 check(disk.load_game() and disk.s.profile.appearance==appearance,"unconfirmed appearance not saved")
 push(salon,"MirrorCancel")
 check(not salon.visible and salon.portrait==null and stage.state==start and g.life.s.wardrobe==wear,"cancel frees viewport and preserves outfit")
 salon.open();await ticks(2);push(salon,"MirrorStyle2");push(salon,"MirrorHue5")
 g.life.save_path="user://this-directory-does-not-exist/slot";push(salon,"MirrorApply")
 check(salon.visible and not salon.status.text.is_empty() and g.life.s.profile.appearance==appearance and stage.state==start,"disk error rolls back, supports retry")
 g.life.save_path=save;push(salon,"MirrorApply");await ticks(3)
 var changed:Dictionary=start.duplicate(true);changed.hair=2;changed.hue=5
 var saved:Dictionary=appearance.duplicate(true);saved.hair=2;saved.hue=5
 check(not salon.visible and salon.portrait==null and stage.state==changed and stage.styles.current==2,"apply changes only hairstyle and dye")
 check(stage.styles.material.get_shader_parameter("tint").is_equal_approx(Color(stage.hairs[5])),"live Godot mesh colored")
 check(disk.load_game() and disk.s.profile.appearance==saved and g.life.s.profile.appearance==saved,"confirmed hair survives disk reload")
 check(disk.s.wardrobe==wear and g.life.s.wardrobe==wear and disk.s.cash==balance,"unchanged wardrobe, inventory and wallet")
 salon.open();await ticks(2)
 check(salon.pick_style==2 and salon.pick_hue==5,"next visit starts from saved look")
 if not OS.get_environment("MIRROR_SHOT").is_empty():
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png(OS.get_environment("MIRROR_SHOT"))
 salon.cancel()
 stage.queue_free();await ticks(5)
 print("MIRROR_SALON_81 ",passed,"/",passed+failed);quit(0 if failed==0 else 1)
