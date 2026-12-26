extends SceneTree
## Actual studio/apartment native touch test. Godot 4.5.1; isolated profiles only.
## See README and run_bed_gui.sh. Witness camera is QA-only. All poses are from
## the actual character scene and game physics clock, not a viewport mock.
var stage
var game
var session
var hud
var life
var channel
var total:=0
var failures:Array[String]=[]

func _initialize():
 run.call_deferred()

func check(ok:bool,title:String,value:Variant="")->bool:
 total+=1
 if not ok:failures.append(title)
 print("BED_QA_",("PASS" if ok else "FAIL")," ",title," / ",value)
 return ok

func frames(n:=5):
 for i in n:await process_frame

func finish():
 print("BED_QA_RESULT ",total," checks, ",failures.size()," failures ",failures)
 if is_instance_valid(game) and is_instance_valid(session):session.director.shutdown()
 if is_instance_valid(stage):stage.queue_free()
 game=null;session=null;stage=null;hud=null;life=null;channel=null
 await frames(15)
 quit(0 if failures.is_empty() else 1)

func attach(stage_node):
 stage=stage_node
 game=stage.get("career_game")
 if is_instance_valid(game):
  session=game.audio_session
  life=game.life
  channel=game.channel
  life.real_seconds_per_game_hour=7200.0

func pick(base:Node,labels:Array,allow_inactive:=false)->Button:
 if not is_instance_valid(base):return null
 for n in base.find_children("*","Button",true,false):
  var b:=n as Button
  if not b.is_visible_in_tree() or (b.disabled and not allow_inactive):continue
  if b.text.strip_edges() in labels or str(b.name) in labels or b.tooltip_text in labels:return b
  for x in labels:
   if b.text.begins_with(str(x)+" ·") or b.text.begins_with(str(x)+" ("):return b
 return null

func bring(c:Control):
 var ancestor:=c.get_parent()
 while ancestor!=null and ancestor!=root:
  if ancestor is ScrollContainer:
   ancestor.ensure_control_visible(c)
   break
  ancestor=ancestor.get_parent()
 await frames(4)

func touch_at(p:Vector2):
 for value in [true,false]:
  var e:=InputEventScreenTouch.new()
  e.index=0;e.position=p;e.pressed=value
  Input.parse_input_event(e)
  Input.flush_buffered_events()
  await frames(3)
 await frames(11)

func touch_node(b:Control,description:String)->bool:
 if not check(is_instance_valid(b),"контрол доступен: "+description):return false
 await bring(b)
 if not check(is_instance_valid(b) and root.get_visible_rect().has_point(b.get_global_rect().get_center()),"контрол на экране: "+description):return false
 await touch_at(b.get_global_rect().get_center())
 return true

func press(base:Node,labels:Array)->bool:
 return await touch_node(pick(base,labels),str(labels))

func settle_world():
 for step in 120:
  if not hud.modal_input:return
  await process_frame

func launch_profile()->bool:
 if not await press(session.title,["Начать игру"]):return false
 if not check(session.context=="editor" and not game.is_created(),"новый игрок попал в редактор"):return false
 if not await press(stage.panel.root,["Начать игру"]):return false
 if not check(is_instance_valid(game.start_dialog) and game.start_dialog.visible,"создание подтверждается"):return false
 # Godot's nested native Window lives in its own viewport.
 game.start_dialog.get_ok_button().pressed.emit()
 await frames(16)
 if not check(game.is_created() and is_instance_valid(game.roam),"открылась сцена квартиры"):return false
 hud=game.roam.hud
 return true

func emit_touch(index:int, point:Vector2, pressed:bool):
 var e:=InputEventScreenTouch.new()
 e.index=index;e.position=point;e.pressed=pressed
 Input.parse_input_event(e);Input.flush_buffered_events()

func drag_finger(index:int, from:Vector2, to:Vector2):
 var e:=InputEventScreenDrag.new()
 e.index=index;e.position=to;e.relative=to-from
 e.screen_relative=to-from
 Input.parse_input_event(e);Input.flush_buffered_events()

func point_delta(target:Vector3)->Vector3:
 var current:Vector3=game.roam.body.position
 return Vector3(target.x-current.x,0,target.z-current.z)

func walk_to(target:Vector3, tolerance:=.18)->bool:
 await settle_world()
 var start:Vector3=game.roam.body.position
 if not check(not hud.modal_input,"палец двигается только в игровом мире",target):return false
 var center:Vector2=hud.stick_center()
 var last:=center
 emit_touch(0,center,true)
 await frames(2)
 if hud.move_id != 0:
  emit_touch(0,center,false)
  return check(false,"джойстик принял палец",center)
 var reached:=false
 for turn in 60:
  var offset:=point_delta(target)
  if offset.length()<=tolerance:
   reached=true;break
  var local:=offset.rotated(Vector3.UP,-float(game.roam.movement_yaw()))
  var gain:=clampf(offset.length()*1.28,.32,1.0)
  var next:=center+Vector2(local.x,local.z).normalized()*float(hud.touch_radius)*gain
  drag_finger(0,last,next)
  last=next
  await frames(5)
 emit_touch(0,last,false)
 await frames(22)
 var finish_pos:Vector3=game.roam.body.position
 return check(reached and point_delta(target).length()<=tolerance+.17 and hud.move_id==-1 and hud.stick.is_zero_approx(),
   "дошли пальцем и отпустили джойстик",str(start)+" -> "+str(finish_pos)+" (цель "+str(target)+")")

func navigate(goals:Array)->bool:
 for target in goals:
  if not await walk_to(target):return false
 return true


const BED_HALL:=Vector3(-.84,0,.55)
const BED_ENTRY:=Vector3(-2.01,0,.62)
const BED_ALCOVE:=Vector3(-2.47,0,.27)
const BED_SITE:=Vector3(-2.48,0,-.20)
const WORK:String="sleep"
var witness:Camera3D
var samples:Array[Dictionary]=[]
var old_baseline:=false
var capture_dir:=""
var synthetic_width:=1280
var in_towel:=false

func open_bed()->bool:
 if not check(game.nearby=="bed" and hud.action_caption=="Кровать",
      "joystick physically reached bed context",game.nearby):return false
 if not await touch_node(hud.action_button,"Кровать"):return false
 return check(game.current_panel=="bed" and game.overlay.visible and hud.modal_input,
     "actual bed dialog shown",game.current_panel)

func bone_world(name:String)->Vector3:
 var rig:Skeleton3D=stage.rig
 var index:=rig.find_bone(name)
 if index<0:return Vector3.INF
 return rig.global_transform*rig.get_bone_global_pose(index).origin

func planar(v:Vector3)->Vector2:
 return Vector2(v.x,v.z)

func angle_at(a:Vector3,b:Vector3,c:Vector3)->float:
 return rad_to_deg((a-b).normalized().angle_to((c-b).normalized()))

func probe(label:String,at:int)->Dictionary:
 var left:=bone_world("Foot.L")
 var right:=bone_world("Foot.R")
 var hips:=bone_world("Hips")
 var head:=bone_world("Head")
 var near:=bone_world("Hand.L")
 var far:=bone_world("Hand.R")
 var row:Dictionary={
  "name":label,"frame":at,"hips":hips,"head":head,"foot_l":left,"foot_r":right,
  "hand_l":near,"hand_r":far,"pivot":stage.pivot.global_position,
  "ankle_mean_y":(left.y+right.y)*.5,"body":game.roam.body.global_position,
  "left_knee_degrees":angle_at(bone_world("Thigh.L"),bone_world("Shin.L"),left),
  "right_knee_degrees":angle_at(bone_world("Thigh.R"),bone_world("Shin.R"),right),
  "pose":game.last_pose,"activity":life.activity().get("kind",""),
  "phase":phase(),"clock":int(life.s.minute),
  "towel":bool(life.s.get("towel_mode",false))
 }
 samples.append(row)
 return row

func phase()->String:
 var current:Variant=game.get("bed_phase")
 if current is String:return str(current)
 var room_actions=game.roam.career_actions
 return str(room_actions.get("mode"))+":"+str(room_actions.get("blend"))

func witness_camera():
 if capture_dir.is_empty() or is_instance_valid(witness):return
 witness=Camera3D.new()
 witness.name="QAOnlyBedObserver"
 game.roam.add_child(witness)
 witness.global_position=Vector3(-1.68,2.03,1.12)
 witness.look_at(Vector3(-3.05,.95,-.53),Vector3.UP)
 witness.fov=55
 witness.near=.04
 witness.environment=game.roam.cam.environment
 witness.make_current()

func capture(label:String, fixed_camera:=true):
 if capture_dir.is_empty():return
 var filter:=OS.get_environment("ATELIER_BED_CAPTURE_FILTER")
 if not filter.is_empty() and label not in filter.split(",",false):return
 if fixed_camera:
  witness_camera()
  witness.make_current()
 else:game.roam.cam.make_current()
 var active_camera:Camera3D=root.get_camera_3d()
 if active_camera!=null:active_camera.force_update_transform()
 await process_frame
 RenderingServer.force_draw()
 var image:=root.get_texture().get_image()
 if not check(not image.is_empty() and image.get_size()==Vector2i(synthetic_width,720),
       "actual Godot capture "+label, image.get_size()):return
 check(image.save_png(capture_dir.path_join(label+".png"))==OK,"wrote "+label)

func raw_tap(b:Control)->bool:
 if not check(is_instance_valid(b),"bed sleep button present"):return false
 await bring(b)
 var point:=b.get_global_rect().get_center()
 if not check(root.get_visible_rect().has_point(point),"bed sleep duration button in viewport"):return false
 emit_touch(0,point,true)
 await frames(3)
 emit_touch(0,point,false)
 # No automation wait here: first physics update is included in our measurements.
 return true

func probe_for(label:String,n:int, capture_marks:Dictionary={}):
 for f in range(n):
  await process_frame
  probe(label,f)
  if capture_marks.has(f):
   var mark:=str(capture_marks[f])
   await capture(mark)
   if label=="entry" and ((old_baseline and f in [35,125]) or (not old_baseline and f in [54,90,229])):
    await capture(mark+"-playable",false)

func data_out():
 var target:=OS.get_environment("ATELIER_BED_SAMPLES")
 if target.is_empty():return
 var output:=FileAccess.open(target,FileAccess.WRITE)
 if output==null:return
 for row in samples:
  var columns=row.duplicate()
  for k in columns:
   if columns[k] is Vector3:
    var v:Vector3=columns[k]
    columns[k]=[v.x,v.y,v.z]
  output.store_line(JSON.stringify(columns))
 output.close()

func qa():
 if not await launch_profile():return
 in_towel=OS.get_environment("ATELIER_BED_TOWEL")=="1"
 if in_towel:
  if not await shower_before_bed():return
  if not check(towel_visible(),"actual shower equipped a visually rendered towel"):return
 if not await navigate([BED_HALL,BED_ENTRY,BED_ALCOVE,BED_SITE]):return
 var wear:Dictionary=life.s.wardrobe.wear.duplicate(true)
 var energy_at_bed:float=float(life.s.energy)
 if not await open_bed():return
 var start_minutes:int=int(life.s.minute)
 if not await press(game.overlay,["Назад"]):return
 if not check(not life.is_busy() and not game.overlay.visible and not hud.modal_input
     and int(life.s.minute)==start_minutes,"pre-sleep back cancels, clock and state unchanged"):return
 await frames(25)
 var start:=probe("standing",0)
 await capture("00-standing")
 await capture("00-standing-playable",false)
 if not await open_bed():return
 if not await raw_tap(pick(game.overlay,["2 ч · Спать","Спать 2 ч","Sleep2"])):return
 if not old_baseline and in_towel:
  await frames(2)
  if not await pause_during_transition("enter"):return
 var start_marks:Dictionary={16:"01-entry-early",35:"02-entry-middle",125:"03-asleep"}
 if not old_baseline:start_marks={54:"01-entry-early",90:"02-entry-middle",126:"02b-legs-through-air",168:"02c-settling",229:"03-asleep"}
 await probe_for("entry",192 if old_baseline else 246,start_marks)
 var activity:Dictionary=life.activity().duplicate(true)
 if not check(activity.get("kind")=="sleep" and int(activity.get("end",0))==start_minutes+120
    and not game.overlay.visible and hud.modal_input,
    "actual 2-hour game sleep active, movement blocked",activity):return
 var asleep:=probe("stable",0)
 var head:Vector3=asleep.head
 var hips:Vector3=asleep.hips
 var foot:Vector3=(asleep.foot_l+asleep.foot_r)*.5
 var pivot:Vector3=asleep.pivot
 var standing:Vector3=start.pivot
 print("BED_OBS stable_bones hips=",hips," head=",head," ankle=",foot," pivot=",pivot," floor_start=",standing)
 check(planar(head-foot).length()>.9 and absf(head.y-hips.y)<.45,
  "stable lying shape is approximately horizontal",str(head)+" vs "+str(foot))
 old_reproducer(start)
 if in_towel and not check(towel_visible() and life.s.wardrobe.wear==wear,"sleeping leaves towel on and ordinary clothes unchanged"):return
 if not old_baseline:
  validate_enter(start_minutes)
  if not await test_deny_move_and_phone():return
  if not await test_pause(activity):return
  if not await test_resume_saved(activity):return
 life.real_seconds_per_game_hour=35.
 for frame in 360:
  if not life.is_busy():break
  await process_frame
  probe("wait",frame)
 life.real_seconds_per_game_hour=7200.
 if not check(life.activity().is_empty() and int(life.s.minute)>=int(activity.end),
    "real clock expired naturally, no manual action completion",life.s.minute):return
 if not old_baseline and in_towel:
  await frames(2)
  if not await pause_during_transition("exit"):return
 await probe_for("exit",255,{17:"04-exit-early",46:"05-exit-middle",82:"05b-rise"})
 if not old_baseline:validate_exit(int(activity.end))
 if in_towel:check(towel_visible() and life.s.wardrobe.wear==wear,"woke up in the same towel with same saved clothes")
 check(float(life.s.energy)>energy_at_bed,"sleep restored energy",float(life.s.energy))
 var upright:=probe("upright",0)
 await capture("06-upright")
 check(absf((upright.head as Vector3).y-(upright.hips as Vector3).y)>.29
      and not hud.modal_input and not game.roam.career_actions.posing(),
      "got upright with joystick re-enabled",upright)
 if not old_baseline:await navigation_after_bed()

func old_reproducer(start:Dictionary):
 var max_ground_drift:=0.
 var max_vertical_knees_straight_xz:=0.
 var stand_left:Vector3=start.foot_l
 var stand_right:Vector3=start.foot_r
 var start_b:Vector3=start.body
 var max_body_displacement:=0.
 var min_knee:=180.
 for previous in samples:
  if previous.name!="entry" or int(previous.frame)>64:continue
  var left:Vector3=previous.foot_l
  var right:Vector3=previous.foot_r
  for pair in [[left,stand_left],[right,stand_right]]:
   var p:Vector3=pair[0];var s:Vector3=pair[1]
   if p.y<=s.y+.10:max_ground_drift=maxf(max_ground_drift,planar(p-s).length())
  var body:Vector3=previous.body
  max_body_displacement=maxf(max_body_displacement,planar(body-start_b).length())
  min_knee=minf(min_knee,minf(float(previous.left_knee_degrees),float(previous.right_knee_degrees)))
  if float(previous.left_knee_degrees)>147. and float(previous.right_knee_degrees)>147.:
   var p:Vector3=previous.pivot
   var stand:Vector3=start.pivot
   max_vertical_knees_straight_xz=maxf(max_vertical_knees_straight_xz,planar(p-stand).length())
 var metric:={"low_ankle_floor_drift_m":max_ground_drift,"straight_knee_root_travel_m":max_vertical_knees_straight_xz,
    "min_knee_degrees":min_knee,"capsule_planar_travel_m":max_body_displacement}
 print("BED_OBS baseline_metrics ",metric)
 if old_baseline:
  check(max_vertical_knees_straight_xz>.53 and max_body_displacement<.04 and min_knee>145.,
    "REPRODUCED: stiff straight-leg floating slide while the physics capsule stays put",metric)
 else:
  check(min_knee<140.,"transition articulates at least one knee rather than tipping a straight silhouette",metric)


func towel_visible()->bool:
 var mesh:Node=stage.find_child("BathTowel",true,false)
 return bool(life.s.get("towel_mode",false)) and mesh is MeshInstance3D and mesh.is_visible_in_tree()

func shower_before_bed()->bool:
 if not await navigate([Vector3(.93,0,1.66),Vector3(1.48,0,2.22),Vector3(2.58,0,2.22),Vector3(3.46,0,1.81)]):return false
 if not check(game.nearby=="shower","towel test physically reaches real shower",game.nearby):return false
 if not await touch_node(hud.action_button,"Душ"):return false
 if not await press(game.overlay,["UseShower","Принять душ"]):return false
 if not check(life.activity().get("kind")=="shower","actual shower began"):return false
 life.real_seconds_per_game_hour=20.
 for i in 160:
  if not life.is_busy():break
  await process_frame
 life.real_seconds_per_game_hour=7200.
 await frames(22)
 if not check(towel_visible() and life.activity().is_empty(),"shower completed and left towel on"):return false
 return await navigate([Vector3(2.58,0,2.22),Vector3(1.48,0,2.22),Vector3(.42,0,1.22)])

func test_deny_move_and_phone()->bool:
 var before:Vector3=game.roam.body.global_position
 var center:Vector2=hud.stick_center()
 emit_touch(0,center,true)
 await frames(3)
 drag_finger(0,center,center+Vector2(70,0))
 await frames(25)
 emit_touch(0,center+Vector2(70,0),false)
 var phone_pos:Vector2=hud.phone_button.get_global_rect().get_center()
 await touch_at(phone_pos)
 return check(planar(game.roam.body.global_position-before).length()<.02 and
  hud.move_id==-1 and not game.phone.visible,"rest locks native movement and phone, without changing collision capsule")

func validate_enter(start_minute:int):
 var entering:=0
 var sleep_frames:=0
 var clock_never_advanced:=true
 var max_frame_jump:=0.
 var previous_hips:Vector3=Vector3.INF
 var contact_l:Vector2=Vector2.INF
 var contact_r:Vector2=Vector2.INF
 var contact_slide:=0.
 var rest_min_y:=INF
 var rest_max_y:=-INF
 for row in samples:
  if row.name!="entry":continue
  var hips:Vector3=row.hips
  if previous_hips.is_finite():max_frame_jump=maxf(max_frame_jump,hips.distance_to(previous_hips))
  previous_hips=hips
  if row.phase=="enter" and int(row.frame) in range(55,89):
   var l:=planar(row.foot_l)
   var r:=planar(row.foot_r)
   if not contact_l.is_finite():contact_l=l;contact_r=r
   contact_slide=maxf(contact_slide,maxf(l.distance_to(contact_l),r.distance_to(contact_r)))
  if row.phase=="enter":
   entering+=1
   clock_never_advanced=clock_never_advanced and int(row.clock)==start_minute
  elif row.phase=="sleep":
   sleep_frames+=1
   rest_min_y=minf(rest_min_y,hips.y)
   rest_max_y=maxf(rest_max_y,hips.y)
 check(entering>=25 and sleep_frames>=25 and clock_never_advanced,
  "authored entry precedes accelerated clock and settles into sleeping phase",str(entering)+" + "+str(sleep_frames))
 check(max_frame_jump<.20,"pelvis moves without pose teleport between adjacent 60 Hz samples",max_frame_jump)
 check(contact_l.is_finite() and contact_slide<.065,
  "plant support tests sole-zone horizontal drift after alignment and before lifting",contact_slide)
 check(sleep_frames>0 and rest_max_y-rest_min_y<.045,
  "settled pelvis remains supported, without hover oscillation",rest_max_y-rest_min_y)

func validate_exit(end_minute:int):
 var exiting:=0
 var frozen:=true
 var max_frame_jump:=0.
 var last_hips:Vector3=Vector3.INF
 for row in samples:
  if row.name!="exit":continue
  var hips:Vector3=row.hips
  if last_hips.is_finite():max_frame_jump=maxf(max_frame_jump,hips.distance_to(last_hips))
  last_hips=hips
  if row.phase=="exit":
   exiting+=1
   frozen=frozen and int(row.clock)==end_minute
 check(exiting>=25 and frozen,"authored exit runs before normal clock / controls resume",exiting)
 check(max_frame_jump<.20,"get-up has no adjacent-frame pelvis teleport",max_frame_jump)


func pause_during_transition(expect:String)->bool:
 if not check(phase()==expect,"real animated phase is active at OS interruption",phase()):return false
 var motion=game.roam.career_actions.bed_motion
 var elapsed:float=motion.elapsed
 var clock:int=int(life.s.minute)
 var hips:=bone_world("Hips")
 root.propagate_notification(NOTIFICATION_APPLICATION_PAUSED)
 await frames(25)
 var quiet:bool=(game.roam.suspended and is_equal_approx(float(motion.elapsed),elapsed) and
  clock==int(life.s.minute) and hips.distance_to(bone_world("Hips"))<.004)
 root.propagate_notification(NOTIFICATION_APPLICATION_RESUMED)
 return check(quiet and not game.roam.suspended and phase()==expect,
   "OS background interrupted moving phase without skipping or advancing it",expect)

func test_pause(activity:Dictionary)->bool:
 if not await press(hud,["GameMenu","Меню"]):return false
 if not check(session.menu.visible and session.is_game_paused() and paused,"pause menu opens during sleeping via native tap"):return false
 var before:=probe("pause_before",0)
 await frames(33)
 var held:=probe("paused",0)
 if not check(before.clock==held.clock and (before.hips as Vector3).distance_to(held.hips)<.005,
   "pause menu freezes authored pose and game clock",str(before.clock)+" -> "+str(held.clock)):return false
 if not await press(session.menu,["Продолжить"]):return false
 if not check(not paused and not session.menu.visible and life.activity().get("end")==activity.end,
    "continue closes pause menu without altering pending sleep"):return false
 var app_before:=probe("background_before",0)
 root.propagate_notification(NOTIFICATION_APPLICATION_PAUSED)
 await frames(33)
 var app_held:=probe("background_held",0)
 var suspended:bool=game.roam.suspended
 root.propagate_notification(NOTIFICATION_APPLICATION_RESUMED)
 await frames(17)
 return check(suspended and not game.roam.suspended and app_before.clock==app_held.clock
  and (app_before.hips as Vector3).distance_to(app_held.hips)<.005
  and life.activity().get("end")==activity.end,
  "OS background pause freezes authored pose and game clock; resume preserves sleep")

func test_resume_saved(activity:Dictionary)->bool:
 var pre:=probe("before_resume",0)
 witness=null
 if not check(reload_current_scene()==OK,"recreate actual scene from recorded pending action"):return false
 await frames(70)
 attach(current_scene)
 if not check(life.activity().get("kind")=="sleep" and life.activity().get("end")==activity.end
    and session.title.visible,"title restores the same unfinished sleep"):return false
 if not await press(session.title,["Продолжить"]):return false
 hud=game.roam.hud
 var restore:=probe("restored",0)
 var diff:float=(pre.hips as Vector3).distance_to(restore.hips)
 check(life.is_busy() and hud.modal_input and game.nearby=="bed","pending load restores bed context and movement lock",game.nearby)
 check(diff<.25 and absf((restore.head as Vector3).y-(restore.hips as Vector3).y)<.44,
    "restored action begins already prone, not from standing/floating again",diff)
 if in_towel:check(towel_visible(),"pending restored sleep reapplies the towel")
 await capture("07-restored")
 return true

func navigation_after_bed():
 await frames(12)
 return await walk_to(BED_ALCOVE)

func run():
 var isolated:=ProjectSettings.globalize_path("user://")
 if OS.get_environment("ATELIER_BED_QA")!="1" or not (
    isolated.contains("/bed57/qa-local/") or isolated.begins_with("/tmp/atelier-bed-qa/")):
  print("Refusing to run without isolated XDG.")
  quit(2)
  return
 synthetic_width=int(OS.get_environment("ATELIER_BED_WIDTH"))
 if synthetic_width not in [1280,1600]:synthetic_width=1280
 old_baseline=OS.get_environment("ATELIER_BED_BASELINE")=="1"
 capture_dir=OS.get_environment("ATELIER_BED_CAPTURE")
 root.size=Vector2i(synthetic_width,720)
 Input.use_accumulated_input=false
 Input.set_emulate_mouse_from_touch(true)
 Input.set_emulate_touch_from_mouse(true)
 var world:Node=load("res://studio.tscn").instantiate()
 root.add_child(world)
 current_scene=world
 await frames(9)
 if not check(root.get_visible_rect().size==Vector2(synthetic_width,720),"actual viewport",root.get_visible_rect().size):finish();return
 attach(world)
 if not check(is_instance_valid(game) and is_instance_valid(session),"game controller loaded"):finish();return
 await qa()
 data_out()
 finish()
