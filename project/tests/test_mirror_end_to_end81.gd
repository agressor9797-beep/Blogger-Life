extends SceneTree
# Real shipping title/creator/apartment. Starts as a fresh isolated career,
# uses native HUD interaction and hair salon controls. No direct salon.open.
const AppLife=preload("res://career/life.gd")
var st;var game;var roam;var sal
var fails:Array=[];var checked:Array=[];var art:={}
func _initialize():run.call_deferred()
func ck(ok:bool,which:String)->bool:
 checked.append(which)
 if not ok:fails.append(which);printerr("FAIL MIRROR ",which)
 return ok
func stop(msg:String):
 if msg!="":ck(false,msg)
 var res={"passes":checked.size()-fails.size(),"total":checked.size(),"failures":fails,"tests":checked,"artifacts":art}
 var out=OS.get_environment("MIRROR_QA_OUT")
 if out!="":
  var f=FileAccess.open(out.path_join("result.json"),FileAccess.WRITE);f.store_string(JSON.stringify(res,"  "));f.close()
 print("MIRROR_NATIVE_QA ",res.passes,"/",res.total," ",fails)
 if is_instance_valid(st):st.queue_free()
 await ticks(8)
 # The threaded Dummy audio backend drains playback in real time (fixed-fps headless can race it).
 var until_ms = Time.get_ticks_msec() + 450
 while Time.get_ticks_msec() < until_ms:
  OS.delay_msec(8)
  await process_frame
 quit(0 if fails.is_empty() else 2)
func ticks(n=3):
 for i in n:await process_frame
func pticks(n=4):
 for i in n:await physics_frame
func button(n,id):
 var found=n.find_child(id,true,false)
 if not is_instance_valid(found) or not found is Button:return null
 return found
func click(n,id:String)->bool:
 var b=button(n,id)
 if not ck(is_instance_valid(b) and b.is_visible_in_tree() and not b.disabled,"native button "+id):return false
 b.pressed.emit();await ticks(2);return true
func nonhair(d:Dictionary)->Dictionary:
 var t=d.duplicate(true);t.erase("hue");t.erase("hair");return t
func visuals():
 var out={}
 for k in st.parts:
  var n=st.parts[k]
  if k!="hair" and is_instance_valid(n):out[k]=[n.mesh.get_instance_id(),n.visible]
 return out
func read_game()->Dictionary:
 var reader=AppLife.new();reader.autosave=false
 if not reader.load_game():return {}
 return reader.s.duplicate(true)
func press_escape():
 var e=InputEventKey.new();e.keycode=KEY_ESCAPE;e.physical_keycode=KEY_ESCAPE;e.pressed=true
 root.push_input(e,true);await ticks(1)
 e=InputEventKey.new();e.keycode=KEY_ESCAPE;e.physical_keycode=KEY_ESCAPE;e.pressed=false;root.push_input(e,true);await ticks(2)
func walk(world:Vector3,n:int):
 var cmd:Vector3=world.rotated(Vector3.UP,-roam.movement_yaw())*.85
 for i in n:
  roam.hud.stick=Vector2(cmd.x,cmd.z)
  await physics_frame
 roam.hud.stick=Vector2.ZERO
 await pticks(16)
func raw_touch(control:Control,index:int):
 var pos:Vector2=control.get_global_rect().get_center()
 for down in [true,false]:
  var t:=InputEventScreenTouch.new()
  t.index=index;t.position=pos;t.pressed=down
  root.push_input(t,true)
  await ticks(1)
func emulated_tap(control:Control):
 var pos:Vector2=control.get_global_rect().get_center()
 for down in [true,false]:
  var m:=InputEventMouseButton.new()
  m.device=InputEvent.DEVICE_ID_EMULATION;m.position=pos;m.global_position=pos;m.button_index=MOUSE_BUTTON_LEFT;m.pressed=down;m.button_mask=MOUSE_BUTTON_MASK_LEFT if down else 0
  root.push_input(m,true)
  await ticks(1)
func open_near()->bool:
 if not ck(game.nearby=="mirror" and roam.hud.action_button.is_visible_in_tree(),"physical proximity exposes real action"):return false
 if not ck(not sal.visible and not game.is_modal(),"mirror starts closed"):return false
 await raw_touch(roam.hud.action_button,0);await ticks(3)
 return ck(sal.visible and game.is_modal() and roam.hud.modal_input,"context action opened only salon / locked HUD")
func snapshot():return [game.life.s.profile.duplicate(true),game.life.s.wardrobe.duplicate(true),game.life.s.cash,game.life.s.ledger.duplicate(true),st.state.duplicate(true)]
func run():
 st=load("res://studio.tscn").instantiate();root.add_child(st);await ticks()
 game=st.career_game
 if not ck(is_instance_valid(game.audio_session) and game.audio_session.title.visible,"normal shipping title, no legacy flags"):stop("");return
 game.audio_session.title._button.pressed.emit();await ticks(2)
 if not ck(not paused and not game.is_created(),"fresh isolated profile"):stop("");return
 st.state.name="Тест зеркала";st.state.waist=73;st.state.eye=2;st.state.ombre=48;st.state.roots=22;st.state.tips=4;st.apply()
 game.confirm_creation();await ticks(2)
 if not is_instance_valid(game.start_dialog):stop("native creation dialog missing");return
 if not await click(game.start_dialog,"SandboxMode"):stop("");return
 game.start_dialog.confirmed.emit();await pticks(6)
 if not ck(game.is_created() and is_instance_valid(game.roam),"sandbox started from creation dialog"):stop("");return
 roam=game.roam;sal=game.salon
 if not is_instance_valid(sal):stop("integrated salon absent");return
 if not ck(game.buy_clothes("kittydreams").ok and st.panel.lookbook.apply_item(st.state,game.items.kittydreams),"equip actual paid test outfit"):stop("");return
 st.apply();ck(game.save_wear(),"commit pre-existing outfit")
 game.life.real_seconds_per_game_hour=1e6
 var base=snapshot();var prior_pieces=visuals();var old_mat=st.styles.material.get_shader_parameter("tint");var old_mesh=st.parts.hair.mesh
 var saved_before=read_game();ck(saved_before.wardrobe==base[1] and "kittydreams" in saved_before.wardrobe.owned,"fixture currency and purchases persisted")
 ck(game.nearby!="mirror" and st.parts.KittyPants.visible,"no mirror prompt at original spawn")
 roam.hud.interact.emit();await pticks(3);ck(not sal.visible,"remote interact cannot open salon")
 # Also check exterior side of the bedroom wall near the station.
 var approach=roam.career_actions.SITES["mirror"][0]
 roam.body.position=Vector3(approach.x,0,2.52);await pticks(4)
 ck(game.nearby!="mirror","mirror cannot activate from wrong side of bedroom wall")
 roam.body.position=Vector3(-2.12,0,.49);await pticks(10)
 ck(game.nearby!="mirror","outside reach in room")
 var from:Vector3=roam.body.position
 await walk(Vector3.BACK,40)
 art["actual_walk_m"]=float(from.distance_to(roam.body.position))
 ck(from.distance_to(roam.body.position)>.35,"character walked into reach")
 ck(roam.hud.action_button.text.to_lower().contains("зерк") or roam.hud.action_button.text.to_lower().contains("прич"),"readable native action prompt")
 var facing=roam.facing;var orbit=roam.yaw;var pitch=roam.pitch;var distance=roam.orbit_distance
 if not await open_near():stop("");return
 ck(not game.phone.visible and not game.closet.visible and not game.pc.visible,"other screens closed")
 var p=sal.portrait
 if not ck(is_instance_valid(p) and is_instance_valid(p.hair) and p.hair!=st.parts.hair,"preview is actual separate 3D One hair mesh"):stop("");return
 ck(p.hair.mesh==old_mesh and p.styles.material!=st.styles.material,"initial preview shares original geometry but not its material")
 var live_pos=roam.body.position;var time=game.life.s.minute
 var old_energy=game.life.s.energy;var old_food=game.life.s.satiety
 game.life.real_seconds_per_game_hour=.20
 for i in 12:
  roam.hud.stick=Vector2(1,0);await physics_frame
 ck(roam.body.position.distance_to(live_pos)<.002,"no drift/steps while mirror open")
 ck(game.life.s.minute==time and game.life.s.energy==old_energy and game.life.s.satiety==old_food,"time and both needs frozen under real monitor")
 game.life.real_seconds_per_game_hour=1e6;roam.hud.stick=Vector2.ZERO
 game.open_phone("clothes");game.audio_session.open_menu();await ticks(2)
 ck(sal.visible and not game.phone.visible and not game.audio_session.menu.visible,"phone and pause menu cannot stack on mirror")
 for i in range(5):
  if not await click(sal,"MirrorStyle%d"%i):stop("");return
  ck(p.styles.current==i and p.hair.mesh==p.styles.cached_meshes.get(i),"real selectable mesh "+str(i))
 for i in range(9):
  if not await click(sal,"MirrorHue%d"%i):stop("");return
  ck(p.styles.material.get_shader_parameter("tint")==Color(st.hairs[i]),"individual private dye "+str(i))
 await emulated_tap(button(sal,"MirrorStyle1"));ck(p.styles.current==1,"native mobile-equivalent mouse hit testing selects real button by pixel")
 var angle=p.angle
 if not await click(sal,"MirrorTurnRight"):stop("");return
 ck(p.angle!=angle and is_equal_approx(roam.yaw,orbit),"turn changes only portrait")
 ck(snapshot()==base and visuals()==prior_pieces and st.parts.hair.mesh==old_mesh and st.styles.material.get_shader_parameter("tint")==old_mat,"preview never edits actual One, finances or wear")
 ck(read_game().profile==saved_before.profile,"preview was not persisted")
 if not await click(sal,"MirrorCancel"):stop("");return
 ck(not sal.visible and not game.is_modal() and not roam.hud.modal_input and not paused,"cancel releases movement without leaving game paused")
 ck(snapshot()==base and sal.portrait==null,"cancel restores and frees the preview")
 if not await open_near():stop("");return
 if not await click(sal,"MirrorStyle3"):stop("");return
 await press_escape()
 ck(not sal.visible and not game.audio_session.menu.visible and snapshot()==base,"native Escape cancels, does not commit or open pause")
 if not await open_near():stop("");return
 if not await click(sal,"MirrorStyle2"):stop("");return
 if not await click(sal,"MirrorHue5"):stop("");return
 var good_path=game.life.save_path;game.life.save_path="user://missing-directory/not-writable-for-test/slot"
 if not await click(sal,"MirrorApply"):stop("");return
 ck(sal.visible and game.life.s.profile==base[0] and st.state==base[4],"save failure keeps previous live and stored appearance")
 game.life.save_path=good_path
 if not await click(sal,"MirrorApply"):stop("");return
 ck(not sal.visible and st.state.hair==2 and st.state.hue==5 and st.styles.current==2 and st.styles.material.get_shader_parameter("tint")==Color(st.hairs[5]),"confirmed bob and color visible on live Godot One")
 ck(nonhair(st.state)==nonhair(base[4]) and nonhair(game.life.s.profile.appearance)==nonhair(base[0].appearance) and visuals()==prior_pieces,"face, body, ombre, nails, apparel, and their meshes kept")
 ck(game.life.s.cash==base[2] and game.life.s.ledger==base[3] and game.life.s.wardrobe==base[1],"no charge, no receipt, no wardrobe mutation")
 var disk=read_game();ck(disk.profile.appearance.hair==2 and disk.profile.appearance.hue==5 and disk.cash==base[2] and disk.wardrobe==base[1],"cold load from alternating saves confirms appearance & outfit")
 ck(is_equal_approx(roam.yaw,orbit) and is_equal_approx(roam.pitch,pitch) and is_equal_approx(roam.orbit_distance,distance) and is_equal_approx(roam.facing,facing),"camera and heading unchanged by preview/confirm")
 if not await click(roam.hud,"GameMenu"):stop("");return
 ck(paused and game.audio_session.menu.visible and not sal.visible,"pause menu opens after leaving mirror")
 await press_escape()
 ck(not game.audio_session.menu.visible and not paused,"pause resumes normally")
 from=roam.body.position;await walk(Vector3.FORWARD,60)
 ck(roam.body.position.distance_to(from)>.5 and game.nearby!="mirror" and not game.is_modal(),"free walking restored; prompt disappears after leaving")
 roam.hud.interact.emit();await ticks(3);ck(not sal.visible,"cannot reopen after walking out of reach")
 st.queue_free();await ticks(8);st=load("res://studio.tscn").instantiate();root.add_child(st);await ticks(3);game=st.career_game
 ck(game.audio_session.title.visible and game.is_created() and st.state.hair==2 and st.state.hue==5 and st.styles.current==2,"full boot reconstructs accepted appearance")
 game.audio_session.title._button.pressed.emit();await pticks(4)
 ck(is_instance_valid(game.roam) and st.parts.KittyPants.visible and game.life.s.cash==base[2] and game.life.s.wardrobe==base[1] and nonhair(st.state)==nonhair(base[4]),"continued save: One, paid outfit, finances, apartment preserved")
 stop("")
