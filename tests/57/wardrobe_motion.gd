extends SceneTree
## Real HUD and wardrobe buttons with viewport touches; only starting position
## and accelerated test clock are fixtures. Use a disposable XDG_DATA_HOME.
var world
var game
var roam
var checks:=0
var failures: PackedStringArray=[]

func _initialize()->void:run.call_deferred()

func check(ok:bool,label:String)->bool:
 checks+=1
 if not ok:failures.append(label);printerr("WARDROBE_MOTION57_FAIL ",label)
 return ok

func frames(n:=5)->void:
 for i in n:await physics_frame

func touch(point:Vector2,down:bool,id:=0)->void:
 var e:=InputEventScreenTouch.new();e.position=point;e.index=id;e.pressed=down;e.window_id=root.get_window_id()
 Input.parse_input_event(e);Input.flush_buffered_events()

func drag(from:Vector2,point:Vector2,id:int)->void:
 var e:=InputEventScreenDrag.new();e.position=point;e.index=id;e.relative=point-from;e.screen_relative=e.relative;e.window_id=root.get_window_id()
 Input.parse_input_event(e);Input.flush_buffered_events()

func tap(button:Control)->bool:
 if not is_instance_valid(button) or not button.is_visible_in_tree() or button.get_global_rect().size.x<=0:return false
 var p:=button.get_global_rect().get_center()
 if not root.get_visible_rect().has_point(p):return false
 touch(p,true);await frames(1);touch(p,false);await frames(4)
 return true

func button(in_node:Control,caption:String)->Button:
 for candidate in in_node.find_children("*","Button",true,false):
  if candidate is Button and candidate.is_visible_in_tree() and candidate.text.contains(caption):return candidate
 return null

func point(bone:String)->Vector3:
 var rig:Skeleton3D=world.rig
 return rig.to_global(rig.get_bone_global_pose(rig.find_bone(bone)).origin)

func finished(limit:=48)->bool:
 for i in limit:
  if game.last_pose.is_empty():return true
  await physics_frame
 return game.last_pose.is_empty()

func jog(target:Vector3)->bool:
 var center:Vector2=roam.hud.stick_center()
 var last:=center
 touch(center,true,1)
 for i in 45:
  var offset:Vector3=target-roam.body.position
  offset.y=0.
  if offset.length()<.10:
   touch(last,false,1);await frames(11);return true
  var local:=offset.normalized().rotated(Vector3.UP,-float(roam.movement_yaw()))
  var next:=center+Vector2(local.x,local.z)*clampf(offset.length()*110.,27.,65.)
  drag(last,next,1);last=next
  await frames(3)
 touch(last,false,1)
 return false

func drive_closet()->void:
 var saved:Dictionary=game.life.s.wardrobe.wear.duplicate(true)
 var revision:int=game.life._revision
 roam.body.position=Vector3(-3.19,0,1.60)
 roam.drive=Vector3.ZERO
 await frames(6)
 var target:Vector3=roam.career_actions.SITES.closet[0]
 check(await jog(target),"physical HUD joystick reaches existing wardrobe aisle")
 if not check(game.nearby=="closet" and roam.hud.action_caption=="Гардероб","real contact and wardrobe button"):return
 # Capture the planted baseline only after the unchanged walk controller
 # finishes its own inertial footfall; the reach itself does not pose legs.
 await frames(44)
 var body:Vector3=roam.body.position
 var lfoot:=point("Foot.L");var rfoot:=point("Foot.R")
 var left:=point("Hand.L");var right:=point("Hand.R")
 var last_l:=left;var last_r:=right
 if not check(await tap(roam.hud.action_button) and game.closet.visible and game.last_pose=="closet","user touch opens actual fitting UI and starts pose together"):return
 check(roam.hud.modal_input and roam.cam.current,"same player camera, movement locked by real panel")
 var excursion:=0.;var stride:=0.;var hand_step:=0.;var min_hand_x:=INF
 for i in 63:
  await physics_frame
  var l:=point("Hand.L");var r:=point("Hand.R")
  excursion=maxf(excursion,maxf(l.distance_to(left),r.distance_to(right)))
  hand_step=maxf(hand_step,maxf(l.distance_to(last_l),r.distance_to(last_r)))
  if i>0:min_hand_x=minf(min_hand_x,minf(l.x,r.x))
  stride=maxf(stride,maxf(point("Foot.L").distance_to(lfoot),point("Foot.R").distance_to(rfoot)))
  last_l=l;last_r=r
 check(game.closet.visible and roam.career_actions.wardrobe_phase_done(),"reach settles without delaying or replacing outfit controls")
 check(excursion>.078 and hand_step<.08,"observable reaching wrist excursion is smooth")
 check(roam.body.position.distance_to(body)<.035 and stride<.055,"gesture preserves physical capsule and planted foot positions")
 check(min_hand_x>-3.81,"wrists stay in front of the cabinet collision face")
 check(game.life.s.wardrobe.wear==saved and game.life._revision==revision,"motion alone cannot save or change wardrobe data")
 if not check(await tap(button(game.closet,"Отмена")) and not game.closet.visible and game.last_pose=="closet_exit","actual Cancel returns through the exit pose"):return
 var leave_age:float=roam.career_actions.wardrobe_motion._exit_age
 var blocked_body:Vector3=roam.body.position
 var phone:Vector2=roam.hud.phone_button.get_global_rect().get_center()
 touch(phone,true,2);touch(phone,false,2)
 check(not game.phone.visible and roam.hud.modal_input,"phone cannot tap through locked exit")
 roam.on_background()
 await frames(27)
 check(game.last_pose=="closet_exit" and is_equal_approx(roam.career_actions.wardrobe_motion._exit_age,leave_age) and roam.body.position.distance_to(blocked_body)<.01,"app suspend freezes exit and position")
 roam.on_foreground()
 check(await finished() and not roam.hud.modal_input and roam.hud.action_caption=="Гардероб","release restores proximity and HUD input with no stale gesture")
 check(await tap(roam.hud.phone_button) and game.phone.visible,"same real phone hitbox works after release")
 game.phone.close_phone();await create_timer(.25).timeout
 print("WARDROBE_MOTION57_CONTACT wrist=",excursion," wrist_step=",hand_step," feet=",stride," capsule=",roam.body.position.distance_to(body)," min_x=",min_hand_x)

func rewear()->void:
 var before:Dictionary=game.life.s.wardrobe.wear.duplicate(true)
 game.life.s.towel_mode=true
 game.apply_towel_mode()
 if not check(await tap(roam.hud.action_button) and game.closet.visible and game.closet.restore_button.visible,"wardrobe opens while towel is preserved"):return
 var fit_name:=""
 for row in game._clothes(true):
  if row.id=="Noir":fit_name=row.name;break
 if not check(not fit_name.is_empty() and await tap(button(game.closet,fit_name)),"real fitting item can be selected before animation settles"):return
 check(game.life.s.towel_mode and not world.towel_visible and game.life.s.wardrobe.wear==before,"preview is visual only, the save still contains towel and original clothes")
 if not check(await tap(button(game.closet,"Отмена")) and game.last_pose=="closet_exit", "quick close from mid-entry reverses into exit"):return
 check(game.life.s.towel_mode and world.towel_visible and game.life.s.wardrobe.wear==before,"Cancel restores saved outfit and towel")
 if not check(await finished() and await tap(roam.hud.action_button),"wardrobe reopens with a fresh touch after release"):return
 if not check(await tap(game.closet.restore_button) and not game.closet.visible and game.last_pose=="closet_exit","previous-outfit button saves and exits normally"):return
 check(not game.life.s.towel_mode and not world.towel_visible and game.life.s.wardrobe.wear==before,"explicit save clears towel atomically and keeps original clothing")
 check(await finished(),"all close routes finish motion and return control")

func run()->void:
 if OS.get_environment("XDG_DATA_HOME").is_empty() or FileAccess.file_exists("user://atelier_life56.a") or FileAccess.file_exists("user://atelier_life56.b"):
  printerr("Use an isolated empty XDG_DATA_HOME.");quit(2);return
 root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
 root.size=Vector2i(1280,720)
 Input.use_accumulated_input=false;Input.emulate_mouse_from_touch=true
 world=preload("res://studio.tscn").instantiate();root.add_child(world)
 for i in 7:await process_frame
 game=world.career_game
 game.life.real_seconds_per_game_hour=1.e8
 game.audio_session.title.play_requested.emit()
 await frames(5)
 game.confirm_creation();await frames(3)
 if game.has_method("_select_start_mode"):game._select_start_mode("sandbox")
 game.start_dialog.confirmed.emit();await frames(11)
 roam=game.roam
 if check(is_instance_valid(roam),"real apartment via title and character creation"):
  await drive_closet()
  await rewear()
 print("WARDROBE_MOTION57_RESULT ",checks," checks failures=",failures)
 game.life.minute_hook=Callable();game.audio_session.director.shutdown()
 world.queue_free();world=null;game=null;roam=null
 for i in 8:await process_frame
 quit(0 if failures.is_empty() else 1)
