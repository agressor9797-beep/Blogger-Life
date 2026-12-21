extends SceneTree
## Isolated real apartment interaction. Default: use the context action and
## desktop close as touch input; optional captures use a disposable shot.
const SOLES:=preload("res://sole_profiles.gd")
const BONES:=["Hips","Chest","Head","Thigh.L","Thigh.R","Shin.L","Shin.R","Foot.L","Foot.R","Hand.L","Hand.R"]
const SHOTS:=[1,12,24,36,47,58,68,80,96]
var stage
var game
var roam
var csv:FileAccess
var evidence:=""
var errors:PackedStringArray=[]
var previous:Dictionary={}
var fastest_foot:=0.
var fastest_hand:=0.
var lowest_sole:=INF
var capsule_drift:=0.
var origin:=Vector3.ZERO
var pc_closed:bool=false
var hand_clip_ticks:=0
var seat_ticks:=0
var peak_grounded_foot_drift:=0.
var footprint_previous:Dictionary={}

func _initialize() -> void:run.call_deferred()
func expect(ok:bool,what:String) -> void:
 if not ok:errors.append(what)
func frames(ticks:int) -> void:
 for i in ticks:await physics_frame
func tap(node:Node,caption:String) -> bool:
 for item in node.find_children("*","Button",true,false):
  var b:Button=item
  if not b.is_visible_in_tree() or b.disabled or (b.text!=caption and b.tooltip_text!=caption):continue
  var at:=b.get_global_rect().get_center()
  for down in [true,false]:
   var touch:=InputEventScreenTouch.new();touch.position=at;touch.index=0;touch.pressed=down
   Input.parse_input_event(touch)
   await frames(2)
  return true
 return false
func point(label:String) -> Vector3:
 var rig:Skeleton3D=stage.rig
 return rig.to_global(rig.get_bone_global_pose(rig.find_bone(label)).origin)
func shot(label:String) -> void:
 if evidence.is_empty() or DisplayServer.get_name()=="headless":return
 RenderingServer.force_draw()
 root.get_texture().get_image().save_png(evidence.path_join(label+".png"))
func sample(group:String,idx:int) -> void:
 capsule_drift=maxf(capsule_drift,origin.distance_to(roam.body.position))
 var rig:Skeleton3D=stage.rig
 var motion=roam.career_actions.desk_motion
 for label:String in BONES:
  var p:=point(label)
  var key:=group+label
  if previous.has(key):
   var delta:=p.distance_to(previous[key])
   if label.begins_with("Foot"):fastest_foot=maxf(fastest_foot,delta)
   if label.begins_with("Hand"):fastest_hand=maxf(fastest_hand,delta)
  previous[key]=p
  if csv!=null:csv.store_csv_line(PackedStringArray([group,str(idx),motion.phase,str(motion.progress),label,str(p.x),str(p.y),str(p.z)]))
 for i in [0,1]:
  var side: String=".L" if i==0 else ".R"
  var id:=rig.find_bone("Foot"+side)
  var world:=rig.global_transform*rig.get_bone_global_pose(id)
  var q:=world.basis*rig.get_bone_global_rest(id).basis.orthonormalized().inverse()
  var floor:=INF
  var highest:=-INF
  for raw:Vector3 in SOLES.flat_points[SOLES.kind(stage.visible_footwear())][i]:
   var p:=world.origin+q*raw
   var h:=p.y-SOLES.surface_at(p.x,p.z)
   floor=minf(floor,h);highest=maxf(highest,h)
  lowest_sole=minf(lowest_sole,floor)
  if floor<.012 and highest-floor<.075:
   var old:Vector3=footprint_previous.get(side,world.origin)
   peak_grounded_foot_drift=maxf(peak_grounded_foot_drift,Vector2(old.x-world.origin.x,old.z-world.origin.z).length())
   footprint_previous[side]=world.origin
  else:footprint_previous.erase(side)
 if motion.ready():
  seat_ticks+=1
  var hip:=point("Hips")
  expect(hip.x>-.44 and hip.x<-.09 and hip.z> -1.24 and hip.z<-.96 and hip.y>.57 and hip.y<.70,"pelvis on measured cushion")
  for label in ["Hand.L","Hand.R"]:
   var hand:=point(label)
   if hand.y<.77 or hand.y>.87 or hand.z>-1.47:hand_clip_ticks+=1

func run() -> void:
 if OS.get_environment("XDG_DATA_HOME").is_empty() or FileAccess.file_exists("user://atelier_life56.a") or FileAccess.file_exists("user://atelier_life56.b"):
  printerr("DESK_MOTION: supply a disposable XDG_DATA_HOME, not a player profile.");quit(2);return
 root.size=Vector2i(1280,720)
 Input.emulate_mouse_from_touch=true
 evidence=OS.get_environment("ATELIER_DESK_EVIDENCE")
 if not evidence.is_empty():
  csv=FileAccess.open(evidence.path_join("motion.csv"),FileAccess.WRITE)
  if csv!=null:csv.store_line("group,frame,phase,progress,bone,x,y,z")
 stage=load("res://studio.tscn").instantiate()
 root.add_child(stage)
 await frames(3)
 game=stage.career_game
 game.audio_session.title.play_requested.emit()
 await frames(4)
 game.confirm_creation()
 await frames(4)
 game.start_dialog.get_ok_button().pressed.emit()
 await frames(8)
 roam=game.roam
 if not is_instance_valid(roam):printerr("No apartment.");quit(1);return
 game.life.real_seconds_per_game_hour=1.0e8
 var start:=Vector3(.229,.009,-.944)
 var variant:=OS.get_environment("ATELIER_DESK_START").split(",",false)
 if variant.size()==2:start.x=float(variant[0]);start.z=float(variant[1])
 if OS.get_environment("ATELIER_DESK_LOOK")=="towel":
  game.life.s["towel_mode"]=true;game.apply_towel_mode()
 roam.body.position=start;roam.body.velocity=Vector3.ZERO
 await frames(12)
 origin=roam.body.position
 expect(game.nearby=="desk","physical station recognises the computer at "+str(origin))
 if not await tap(roam.hud,"Компьютер"):
  printerr("Could not touch the live Computer context at ",origin,", game nearby ",game.nearby);quit(1);return
 expect(game.pc.visible,"computer opens on original input timing")
 var motion=roam.career_actions.desk_motion
 if not evidence.is_empty() and DisplayServer.get_name()!="headless":
  # Audit-only witness: keep the actual desktop logically open during the
  # sit, but show hands against the authored fixture for screenshot evidence.
  game.pc.modulate.a=0.
  var camera:=Camera3D.new();roam.add_child(camera)
  camera.fov=52.;camera.environment=roam.cam.environment
  camera.global_position=Vector3(1.13,1.56,-.03)
  camera.look_at(Vector3(-.25,.78,-1.17));camera.make_current()
  roam.hud.hide()
 for i in 160:
  await physics_frame
  sample("enter",i)
  if i in SHOTS:shot("enter-%03d"%i)
 expect(motion.ready(),"whole sit reaches its held desk pose")
 expect(game.pc.visible,"same desktop remains open after seating")
 if not evidence.is_empty():game.pc.modulate.a=1.
 if not await tap(game.pc,"Закрыть ПК"):
  printerr("Could not touch the live desktop close.");quit(1);return
 expect(not game.pc.visible,"desktop closes through existing button")
 for i in 160:
  await physics_frame
  sample("exit",i)
  if i in SHOTS:shot("exit-%03d"%i)
 expect(not motion.active() and not roam.career_actions.posing(),"vanilla locomotion unlocks after feet return")
 expect(capsule_drift<.003,"scripted pose does not move physical capsule")
 expect(fastest_foot<.105 and fastest_hand<.105,"no visible joint discontinuity")
 expect(lowest_sole>-.050,"no significant shoe penetration below floor")
 expect(hand_clip_ticks==0 and seat_ticks>=15,"hands held on desk without clipping through its top")
 expect(peak_grounded_foot_drift<.035,"stance feet do not skate between consecutive flat frames")
 var before:Vector3=roam.body.position
 var key:=InputEventKey.new();key.physical_keycode=KEY_D;key.pressed=true;Input.parse_input_event(key)
 await frames(17)
 key=InputEventKey.new();key.physical_keycode=KEY_D;Input.parse_input_event(key)
 expect(roam.body.position.distance_to(before)>.04,"physical movement works after closing")
 if csv!=null:csv.close();csv=null
 print("DESK_MOTION ",errors," origin=",origin," feet=",fastest_foot," hands=",fastest_hand," sole=",lowest_sole," grounded drift/tick=",peak_grounded_foot_drift," capsule=",capsule_drift," seated=",seat_ticks," contact misses=",hand_clip_ticks)
 game.audio_session.director.shutdown()
 stage.queue_free();stage=null;game=null;roam=null;motion=null
 await frames(4)
 quit(0 if errors.is_empty() else 1)
